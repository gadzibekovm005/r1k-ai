import logging
import os
import threading
import time

from whisper_app.config import BEAM_SIZE_BATCH, LANGUAGE_MAP
from whisper_app.core.exporters import save_result

log = logging.getLogger(__name__)


class BatchProcessor:
    """Runs Whisper transcription over a list of files through UI-safe callbacks."""

    def __init__(
        self,
        model_manager,
        on_progress=lambda pct, eta: None,
        on_log=print,
        on_file_start=lambda idx, total, name: None,
        on_file_complete=lambda idx, name, success, error: None,
        on_complete=lambda stopped, error: None,
    ):
        self.model_manager = model_manager
        self.on_progress = on_progress
        self.on_log = on_log
        self.on_file_start = on_file_start
        self.on_file_complete = on_file_complete
        self.on_complete = on_complete
        self._stop = threading.Event()

    def stop(self) -> None:
        self._stop.set()
        self.on_log("\n[INFO] Stopping request sent. Waiting for current segment to finish...")

    def process(self, files: list[str], model_name: str, language_label: str, task: str, device_pref: str) -> None:
        self._stop.clear()
        try:
            self.model_manager.load(model_name, device_pref=device_pref, on_log=self.on_log)
            language = LANGUAGE_MAP.get(language_label)
            total = len(files)
            success_count = 0
            failure_count = 0

            for idx, file_path in enumerate(files):
                if self._stop.is_set():
                    break
                name = os.path.basename(file_path)
                self.on_file_start(idx + 1, total, name)
                self.on_log(f"Processing ({idx + 1}/{total}): {name}...")
                self.on_progress(0.0, "")

                try:
                    segments_iter, info = self.model_manager.transcribe(
                        file_path,
                        language=language,
                        task=task,
                        beam_size=BEAM_SIZE_BATCH,
                    )
                    self.on_log(
                        f"Detected language '{info.language}' with probability {info.language_probability:.2f}"
                    )
                    self.on_progress(0.0, "ETA: Calculating...")

                    result_segments = []
                    start_time = time.time()
                    for segment in segments_iter:
                        if self._stop.is_set():
                            self.on_log(f"\n[INFO] Process stopped for: {name}")
                            break
                        self.on_log(f"[{segment.start:.2f}s -> {segment.end:.2f}s] {segment.text}")
                        result_segments.append(
                            {"start": segment.start, "end": segment.end, "text": segment.text}
                        )
                        if info.duration > 0:
                            pct = min(segment.end / info.duration, 1.0)
                            elapsed = time.time() - start_time
                            eta_text = ""
                            if segment.end > 0 and elapsed > 0.5:
                                speed = segment.end / elapsed
                                remaining = info.duration - segment.end
                                eta_secs = remaining / speed if speed > 0 else 0
                                mins = int(eta_secs // 60)
                                secs = int(eta_secs % 60)
                                eta_text = f"ETA: ~{mins}m {secs}s"
                            self.on_progress(pct, eta_text)

                    if self._stop.is_set():
                        self.on_file_complete(idx + 1, name, False, "stopped")
                        break

                    self.on_progress(1.0, "Saving...")
                    save_result(file_path, {"segments": result_segments}, on_log=self.on_log)
                    self.on_log(f"✓ Completed: {name}")
                    success_count += 1
                    self.on_file_complete(idx + 1, name, True, None)
                except Exception as e:
                    failure_count += 1
                    log.exception("Batch file failed: %s", name)
                    self.on_log(f"✗ Error: {name} - {e}")
                    self.on_file_complete(idx + 1, name, False, str(e))

            summary_error = None
            if failure_count:
                summary_error = (
                    f"{failure_count} of {total} file(s) failed. "
                    f"Successfully completed: {success_count}. Check the log for details."
                )
            self.on_complete(self._stop.is_set(), summary_error)
        except Exception as e:
            log.exception("Batch process critical failure")
            self.on_log(f"Critical: {e}")
            self.on_complete(self._stop.is_set(), str(e))
        finally:
            self._stop.clear()
