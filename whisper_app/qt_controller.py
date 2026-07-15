"""Qt-facing controller for the modern QML shell.

The controller reuses the existing inference services and owns the small amount of
state needed by the batch and hold-to-talk Live workflows.
"""

from __future__ import annotations

import logging
import os
import threading
from pathlib import Path
from typing import Callable, Iterable

import keyboard
from PySide6.QtCore import Property, QObject, QUrl, Signal, Slot
from PySide6.QtGui import QDesktopServices
from PySide6.QtWidgets import QFileDialog

from whisper_app.config import (
    DEFAULT_HOTKEY,
    HOTKEY_MAX_KEYS,
    HOTKEY_RECORD_TIMEOUT_MS,
    LANGUAGE_MAP,
    LIVE_LANGUAGE,
    MEDIA_EXTENSIONS,
)
from whisper_app.core.batch_processor import BatchProcessor
from whisper_app.core.live_recorder import LiveRecorder
from whisper_app.core.model_manager import ModelManager

log = logging.getLogger(__name__)


class WhisperQtController(QObject):
    """Bridge QML actions and worker callbacks onto the Qt GUI thread."""

    filesChanged = Signal()
    busyChanged = Signal()
    statusChanged = Signal()
    progressChanged = Signal()
    logChanged = Signal()
    currentFileChanged = Signal()
    liveChanged = Signal()
    hotkeyChanged = Signal()
    workloadChanged = Signal()

    _progressEvent = Signal(float, str)
    _logEvent = Signal(str)
    _fileStartEvent = Signal(int, int, str)
    _fileCompleteEvent = Signal(int, str, bool, object)
    _completeEvent = Signal(bool, object)
    _liveStateEvent = Signal(str)
    _liveStoppedEvent = Signal()
    _hotkeyKeyEvent = Signal(str)
    _hotkeyFinishEvent = Signal()

    def __init__(
        self,
        model_manager: ModelManager | None = None,
        parent: QObject | None = None,
        live_recorder_factory: Callable[..., LiveRecorder] = LiveRecorder,
    ):
        super().__init__(parent)
        self.model_manager = model_manager or ModelManager()

        self._selected_files: list[str] = []
        self._file_states: list[str] = []
        self._busy = False
        self._stopping = False
        self._status = "Готов к работе"
        self._progress = 0.0
        self._eta = ""
        self._current_file = ""
        self._log_lines: list[str] = ["R1k AI готов. Данные обрабатываются только локально."]
        self._processor: BatchProcessor | None = None
        self._worker_thread: threading.Thread | None = None

        self._live_running = False
        self._live_stopping = False
        self._live_state = "OFFLINE"
        self._live_thread: threading.Thread | None = None
        self._live_hotkey = list(DEFAULT_HOTKEY)
        self._live_recorder = live_recorder_factory(
            self.model_manager,
            on_state=lambda state: self._liveStateEvent.emit(str(state)),
            on_log=lambda message: self._logEvent.emit(str(message)),
            on_stopped=lambda: self._liveStoppedEvent.emit(),
        )

        self._hotkey_capturing = False
        self._capture_keys: list[str] = []
        self._capture_callback_keys: set[str] = set()
        self._hotkey_hook = None
        self._hotkey_timeout: threading.Timer | None = None
        self._hotkey_finish_timer: threading.Timer | None = None

        self._reduced_motion = os.environ.get("WHISPER_REDUCED_MOTION", "").strip() == "1"

        self._progressEvent.connect(self._apply_progress)
        self._logEvent.connect(self._append_log)
        self._fileStartEvent.connect(self._apply_file_start)
        self._fileCompleteEvent.connect(self._apply_file_complete)
        self._completeEvent.connect(self._apply_complete)
        self._liveStateEvent.connect(self._apply_live_state)
        self._liveStoppedEvent.connect(self._apply_live_stopped)
        self._hotkeyKeyEvent.connect(self._apply_hotkey_key)
        self._hotkeyFinishEvent.connect(self._finish_hotkey_capture)

    @staticmethod
    def filter_media_paths(paths: Iterable[str], existing: Iterable[str] = ()) -> list[str]:
        """Return unique, existing media files while preserving input order."""
        seen = {os.path.normcase(os.path.abspath(path)) for path in existing}
        accepted: list[str] = []
        for raw_path in paths:
            if not raw_path:
                continue
            path = os.path.abspath(os.path.normpath(str(raw_path)))
            key = os.path.normcase(path)
            if key in seen or not path.lower().endswith(MEDIA_EXTENSIONS):
                continue
            if not os.path.isfile(path):
                continue
            seen.add(key)
            accepted.append(path)
        return accepted

    def _file_items(self) -> list[dict[str, str]]:
        return [
            {
                "name": os.path.basename(path),
                "path": path,
                "type": Path(path).suffix.lstrip(".").upper() or "MEDIA",
                "state": self._file_states[index] if index < len(self._file_states) else "ready",
            }
            for index, path in enumerate(self._selected_files)
        ]

    @Property("QVariantList", notify=filesChanged)
    def fileItems(self):  # noqa: N802
        return self._file_items()

    @Property(int, notify=filesChanged)
    def fileCount(self) -> int:  # noqa: N802
        return len(self._selected_files)

    @Property(bool, notify=filesChanged)
    def hasFiles(self) -> bool:  # noqa: N802
        return bool(self._selected_files)

    @Property(str, notify=filesChanged)
    def fileCountText(self) -> str:  # noqa: N802
        count = len(self._selected_files)
        if count == 0:
            return "Файлы не выбраны"
        ending = "файл" if count % 10 == 1 and count % 100 != 11 else "файлов"
        if count % 10 in (2, 3, 4) and count % 100 not in (12, 13, 14):
            ending = "файла"
        return f"{count} {ending} готово"

    @Property(bool, notify=busyChanged)
    def busy(self) -> bool:
        return self._busy

    @Property(bool, notify=busyChanged)
    def stopping(self) -> bool:
        return self._stopping

    @Property(bool, notify=filesChanged)
    def canStart(self) -> bool:  # noqa: N802
        return bool(self._selected_files) and not self._busy and not self._live_running

    @Property(str, notify=statusChanged)
    def statusText(self) -> str:  # noqa: N802
        return self._status

    @Property(float, notify=progressChanged)
    def progress(self) -> float:
        return self._progress

    @Property(str, notify=progressChanged)
    def etaText(self) -> str:  # noqa: N802
        return self._eta

    @Property(str, notify=currentFileChanged)
    def currentFile(self) -> str:  # noqa: N802
        return self._current_file

    @Property(str, notify=logChanged)
    def logText(self) -> str:  # noqa: N802
        return "\n".join(self._log_lines)

    @Property(bool, notify=liveChanged)
    def liveRunning(self) -> bool:  # noqa: N802
        return self._live_running

    @Property(bool, notify=liveChanged)
    def liveStopping(self) -> bool:  # noqa: N802
        return self._live_stopping

    @Property(str, notify=liveChanged)
    def liveState(self) -> str:  # noqa: N802
        return self._live_state

    @Property(str, notify=liveChanged)
    def liveStateText(self) -> str:  # noqa: N802
        return {
            "OFFLINE": "Выключен",
            "STARTING": "Подготовка",
            "ACTIVE": "Готов",
            "LISTENING": "Слушаю",
            "THINKING": "Распознаю",
            "STOPPED": "Выключен",
        }.get(self._live_state, self._live_state.title())

    @Property(str, notify=liveChanged)
    def liveHint(self) -> str:  # noqa: N802
        if self._live_state == "STARTING":
            return "Загружаем модель и подключаем микрофон"
        if self._live_state == "ACTIVE":
            return f"Удерживайте {self.hotkeyText}, говорите и отпустите"
        if self._live_state == "LISTENING":
            return "Говорите. Отпустите клавиши, когда закончите"
        if self._live_state == "THINKING":
            return "Преобразуем речь и вставляем текст в активное окно"
        return "После активации удерживайте горячую клавишу для записи"

    @Property(str, notify=hotkeyChanged)
    def hotkeyText(self) -> str:  # noqa: N802
        keys = self._capture_keys if self._hotkey_capturing else self._live_hotkey
        if self._hotkey_capturing and not keys:
            return "Нажмите сочетание…"
        return " + ".join(key.title() for key in keys)

    @Property(bool, notify=hotkeyChanged)
    def hotkeyCapturing(self) -> bool:  # noqa: N802
        return self._hotkey_capturing

    @Property(bool, notify=workloadChanged)
    def workloadActive(self) -> bool:  # noqa: N802
        return self._busy or self._live_running or self._hotkey_capturing

    @Property(bool, constant=True)
    def reducedMotion(self) -> bool:  # noqa: N802
        return self._reduced_motion

    def _set_busy(self, value: bool) -> None:
        if self._busy == value:
            return
        self._busy = value
        self.busyChanged.emit()
        self.filesChanged.emit()
        self.workloadChanged.emit()

    def _set_live_running(self, value: bool) -> None:
        if self._live_running == value:
            return
        self._live_running = value
        self.liveChanged.emit()
        self.filesChanged.emit()
        self.workloadChanged.emit()

    def _set_status(self, value: str) -> None:
        if self._status == value:
            return
        self._status = value
        self.statusChanged.emit()

    def _add_paths(self, paths: Iterable[str]) -> int:
        if self._live_running:
            return 0
        new_paths = self.filter_media_paths(paths, self._selected_files)
        if not new_paths:
            return 0
        self._selected_files.extend(new_paths)
        self._file_states.extend(["ready"] * len(new_paths))
        self.filesChanged.emit()
        self._set_status(self.fileCountText)
        return len(new_paths)

    @Slot()
    def chooseFiles(self) -> None:  # noqa: N802
        if self._busy or self._live_running:
            return
        filters = "Медиа (*.mp4 *.mkv *.mp3 *.wav *.flac *.m4a *.ogg);;Все файлы (*.*)"
        files, _ = QFileDialog.getOpenFileNames(None, "Выберите аудио или видео", "", filters)
        if files:
            self._add_paths(files)

    @Slot("QVariantList")
    def addDroppedFiles(self, urls) -> None:  # noqa: N802
        if self._busy or self._live_running:
            return
        paths: list[str] = []
        for value in urls:
            url = value if isinstance(value, QUrl) else QUrl(str(value))
            local_path = url.toLocalFile()
            if local_path:
                paths.append(local_path)
        added = self._add_paths(paths)
        if not added:
            self._set_status("Поддерживаемые медиафайлы не найдены")

    @Slot(int)
    def removeFile(self, index: int) -> None:  # noqa: N802
        if self._busy or self._live_running or index < 0 or index >= len(self._selected_files):
            return
        removed = os.path.basename(self._selected_files.pop(index))
        self._file_states.pop(index)
        self.filesChanged.emit()
        self._set_status(f"Убрано из очереди: {removed}")

    @Slot()
    def clearFiles(self) -> None:  # noqa: N802
        if self._busy or self._live_running or not self._selected_files:
            return
        self._selected_files.clear()
        self._file_states.clear()
        self.filesChanged.emit()
        self._set_status("Очередь очищена")

    @Slot()
    def openResults(self) -> None:  # noqa: N802
        if not self._selected_files:
            self._set_status("Сначала выберите файл")
            return
        folder = os.path.dirname(self._selected_files[0])
        if not QDesktopServices.openUrl(QUrl.fromLocalFile(folder)):
            self._set_status("Не удалось открыть папку результатов")

    @Slot(str, str, str, str)
    def startBatch(self, model: str, language: str, task: str, device: str) -> None:  # noqa: N802
        if self._busy:
            return
        if self._live_running:
            self._set_status("Сначала остановите живой ввод")
            return
        if not self._selected_files:
            self._set_status("Добавьте хотя бы один медиафайл")
            return

        self._stopping = False
        self._progress = 0.0
        self._eta = ""
        self._current_file = ""
        self._file_states = ["ready"] * len(self._selected_files)
        self.progressChanged.emit()
        self.currentFileChanged.emit()
        self.filesChanged.emit()
        self._set_busy(True)
        self._set_status("Подготавливаем модель…")

        self._processor = BatchProcessor(
            self.model_manager,
            on_progress=lambda pct, eta: self._progressEvent.emit(float(pct), str(eta)),
            on_log=lambda message: self._logEvent.emit(str(message)),
            on_file_start=lambda index, total, name: self._fileStartEvent.emit(index, total, name),
            on_file_complete=lambda index, name, success, error: self._fileCompleteEvent.emit(
                index, name, success, error
            ),
            on_complete=lambda stopped, error: self._completeEvent.emit(stopped, error),
        )
        self._worker_thread = threading.Thread(
            target=self._processor.process,
            args=(list(self._selected_files), model, language, task, device),
            daemon=True,
            name="whisper-qt-batch",
        )
        self._worker_thread.start()

    @Slot()
    def stopBatch(self) -> None:  # noqa: N802
        if not self._busy or self._processor is None or self._stopping:
            return
        self._stopping = True
        self.busyChanged.emit()
        self._set_status("Останавливаем после текущего сегмента…")
        self._processor.stop()

    @Slot(str, str, str)
    def startLive(self, model: str, language: str, device: str) -> None:  # noqa: N802
        if self._live_running:
            return
        if self._busy:
            self._set_status("Дождитесь завершения обработки файлов")
            return
        if self._hotkey_capturing:
            self._set_status("Сначала завершите запись горячей клавиши")
            return
        if not self._live_hotkey:
            self._set_status("Сначала задайте горячую клавишу")
            return

        language_code = LANGUAGE_MAP.get(language, LIVE_LANGUAGE) or LIVE_LANGUAGE
        self._live_stopping = False
        self._live_state = "STARTING"
        self._set_live_running(True)
        self.liveChanged.emit()
        self._set_status("Подготавливаем живой ввод…")
        self._live_thread = threading.Thread(
            target=self._live_recorder.run,
            args=(model, list(self._live_hotkey), language_code, device),
            daemon=True,
            name="whisper-qt-live",
        )
        self._live_thread.start()

    @Slot()
    def stopLive(self) -> None:  # noqa: N802
        if not self._live_running or self._live_stopping:
            return
        self._live_stopping = True
        self.liveChanged.emit()
        self._set_status("Останавливаем живой ввод…")
        self._live_recorder.stop()

    @Slot()
    def beginHotkeyCapture(self) -> None:  # noqa: N802
        if self._busy or self._live_running or self._hotkey_capturing:
            return

        self._capture_keys = []
        self._capture_callback_keys = set()
        self._hotkey_capturing = True
        self.hotkeyChanged.emit()
        self.workloadChanged.emit()
        self._set_status("Нажмите нужное сочетание клавиш")

        try:
            self._hotkey_hook = keyboard.hook(self._on_hotkey_event)
        except Exception as error:
            log.warning("keyboard.hook failed: %s", error)
            self._end_hotkey_capture(apply=False)
            self._set_status(f"Не удалось записать клавиши: {error}")
            return

        self._hotkey_timeout = threading.Timer(
            HOTKEY_RECORD_TIMEOUT_MS / 1000.0,
            lambda: self._hotkeyFinishEvent.emit(),
        )
        self._hotkey_timeout.daemon = True
        self._hotkey_timeout.start()

    @Slot()
    def cancelHotkeyCapture(self) -> None:  # noqa: N802
        self._end_hotkey_capture(apply=False)

    def _on_hotkey_event(self, event) -> None:
        if not self._hotkey_capturing:
            return
        name = str(getattr(event, "name", "") or "").strip()
        if not name:
            return

        if event.event_type == keyboard.KEY_DOWN:
            if name not in self._capture_callback_keys and len(self._capture_callback_keys) < HOTKEY_MAX_KEYS:
                self._capture_callback_keys.add(name)
                self._hotkeyKeyEvent.emit(name)
        elif event.event_type == keyboard.KEY_UP and self._capture_callback_keys:
            if self._hotkey_finish_timer is not None:
                self._hotkey_finish_timer.cancel()
            self._hotkey_finish_timer = threading.Timer(0.12, lambda: self._hotkeyFinishEvent.emit())
            self._hotkey_finish_timer.daemon = True
            self._hotkey_finish_timer.start()

    @Slot(str)
    def _apply_hotkey_key(self, name: str) -> None:
        if not self._hotkey_capturing or name in self._capture_keys:
            return
        if len(self._capture_keys) < HOTKEY_MAX_KEYS:
            self._capture_keys.append(name)
            self.hotkeyChanged.emit()

    @Slot()
    def _finish_hotkey_capture(self) -> None:
        self._end_hotkey_capture(apply=True)

    def _end_hotkey_capture(self, apply: bool) -> None:
        if not self._hotkey_capturing:
            return
        if self._hotkey_timeout is not None:
            self._hotkey_timeout.cancel()
            self._hotkey_timeout = None
        if self._hotkey_finish_timer is not None:
            self._hotkey_finish_timer.cancel()
            self._hotkey_finish_timer = None
        if self._hotkey_hook is not None:
            try:
                keyboard.unhook(self._hotkey_hook)
            except Exception as error:
                log.debug("keyboard.unhook failed: %s", error)
            self._hotkey_hook = None

        if apply and self._capture_keys:
            self._live_hotkey = list(self._capture_keys)
            status = f"Горячая клавиша: {self.hotkeyText if not self._hotkey_capturing else 'сохранена'}"
        else:
            status = "Запись горячей клавиши отменена"

        self._hotkey_capturing = False
        self._capture_callback_keys = set()
        self.hotkeyChanged.emit()
        self.workloadChanged.emit()
        if apply and self._capture_keys:
            self._set_status(f"Горячая клавиша: {self.hotkeyText}")
        else:
            self._set_status(status)
        self._capture_keys = []

    @Slot(float, str)
    def _apply_progress(self, pct: float, eta: str) -> None:
        self._progress = min(max(pct, 0.0), 1.0)
        self._eta = eta
        self.progressChanged.emit()

    @Slot(str)
    def _append_log(self, message: str) -> None:
        self._log_lines.append(message)
        if len(self._log_lines) > 500:
            self._log_lines = self._log_lines[-500:]
        self.logChanged.emit()

    @Slot(int, int, str)
    def _apply_file_start(self, index: int, total: int, name: str) -> None:
        self._current_file = name
        self.currentFileChanged.emit()
        if 0 < index <= len(self._file_states):
            self._file_states[index - 1] = "processing"
            self.filesChanged.emit()
        self._set_status(f"Расшифровываем {index} из {total}")

    @Slot(int, str, bool, object)
    def _apply_file_complete(self, index: int, _name: str, success: bool, _error) -> None:
        if 0 < index <= len(self._file_states):
            self._file_states[index - 1] = "done" if success else "error"
            self.filesChanged.emit()

    @Slot(bool, object)
    def _apply_complete(self, stopped: bool, error) -> None:
        self._stopping = False
        self._set_busy(False)
        self._eta = ""
        if stopped:
            self._set_status("Расшифровка остановлена")
        elif error:
            self._set_status(f"Готово с замечаниями: {error}")
        else:
            self._progress = 1.0
            self._set_status("Расшифровка завершена")
        self.progressChanged.emit()
        self._processor = None
        self._worker_thread = None

    @Slot(str)
    def _apply_live_state(self, state: str) -> None:
        self._live_state = state
        self.liveChanged.emit()
        if state == "ACTIVE":
            self._set_status(f"Live активен · удерживайте {self.hotkeyText}")
        elif state == "LISTENING":
            self._set_status("Слушаем…")
        elif state == "THINKING":
            self._set_status("Распознаём речь…")

    @Slot()
    def _apply_live_stopped(self) -> None:
        self._live_stopping = False
        self._live_state = "OFFLINE"
        self._live_thread = None
        self._set_live_running(False)
        self.liveChanged.emit()
        self._set_status("Живой ввод выключен")

    @Slot()
    def prepareClose(self) -> None:  # noqa: N802
        if self._hotkey_capturing:
            self._end_hotkey_capture(apply=False)
        if self._busy and self._processor is not None:
            self._processor.stop()
        if self._live_running:
            self._live_recorder.stop()
