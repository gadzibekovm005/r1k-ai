import logging
import threading
import time
import wave

import keyboard
import pyaudio
import winsound

from whisper_app.config import (
    BEAM_SIZE_LIVE,
    BEEP_DURATION_MS,
    BEEP_LISTEN_FREQ,
    BEEP_THINK_FREQ,
    CHANNELS,
    FRAMES_PER_BUFFER,
    HOTKEY_POLL_INTERVAL,
    LIVE_COOLDOWN,
    LIVE_LANGUAGE,
    SAMPLE_RATE,
)
from whisper_app.utils.temp_files import TempWavFile

log = logging.getLogger(__name__)


class LiveRecorder:
    """Hold-to-talk live transcription loop with cooperative cancellation."""

    def __init__(
        self,
        model_manager,
        on_state=lambda state: None,
        on_log=print,
        on_text=None,
        on_stopped=lambda: None,
    ):
        self.model_manager = model_manager
        self.on_state = on_state
        self.on_log = on_log
        self.on_text = on_text if on_text is not None else self._default_on_text
        self.on_stopped = on_stopped
        self._running = threading.Event()
        self._language = LIVE_LANGUAGE

    @staticmethod
    def _default_on_text(text: str) -> None:
        keyboard.write(text + " ")

    def is_running(self) -> bool:
        return self._running.is_set()

    def stop(self) -> None:
        self._running.clear()

    @staticmethod
    def _check_hotkey_pressed(hotkeys: list[str]) -> bool:
        return all(keyboard.is_pressed(key) for key in hotkeys)

    def run(
        self,
        model_name: str,
        hotkeys: list[str],
        language: str = LIVE_LANGUAGE,
        device_pref: str = "Auto",
    ) -> None:
        self._running.set()
        self._language = language
        audio = None
        try:
            self.model_manager.load(model_name, device_pref=device_pref, on_log=self.on_log)
            hotkey_display = " + ".join(key.title() for key in hotkeys)
            audio = pyaudio.PyAudio()
            stream_config = dict(
                format=pyaudio.paInt16,
                channels=CHANNELS,
                rate=SAMPLE_RATE,
                input=True,
                frames_per_buffer=FRAMES_PER_BUFFER,
            )

            self.on_log(f"Live System Ready. Hotkey: {hotkey_display}")
            self.on_state("ACTIVE")

            while self._running.is_set():
                if self._check_hotkey_pressed(hotkeys):
                    self._handle_hotkey_session(audio, stream_config, hotkeys)
                time.sleep(HOTKEY_POLL_INTERVAL)
        except Exception as e:
            log.exception("Live loop crashed")
            self.on_log(f"Live Error: {e}")
        finally:
            self._running.clear()
            if audio is not None:
                try:
                    audio.terminate()
                except Exception as e:
                    log.debug("PyAudio terminate failed: %s", e)
            self.on_state("STOPPED")
            self.on_stopped()

    def _handle_hotkey_session(
        self,
        audio: "pyaudio.PyAudio",
        stream_config: dict,
        hotkeys: list[str],
    ) -> None:
        self.on_state("LISTENING")
        winsound.Beep(BEEP_LISTEN_FREQ, BEEP_DURATION_MS)
        frames: list[bytes] = []

        stream = audio.open(**stream_config)
        try:
            while self._check_hotkey_pressed(hotkeys) and self._running.is_set():
                frames.append(stream.read(FRAMES_PER_BUFFER, exception_on_overflow=False))
        finally:
            try:
                stream.stop_stream()
            except Exception as e:
                log.debug("stream.stop_stream failed: %s", e)
            try:
                stream.close()
            except Exception as e:
                log.debug("stream.close failed: %s", e)

        # A stop request must never continue into inference or keyboard injection.
        if not self._running.is_set():
            return

        self.on_state("THINKING")
        winsound.Beep(BEEP_THINK_FREQ, BEEP_DURATION_MS)

        if frames and self._running.is_set():
            with TempWavFile() as temp_path:
                wav_file = wave.open(temp_path, "wb")
                try:
                    wav_file.setnchannels(CHANNELS)
                    wav_file.setsampwidth(audio.get_sample_size(pyaudio.paInt16))
                    wav_file.setframerate(SAMPLE_RATE)
                    wav_file.writeframes(b"".join(frames))
                finally:
                    wav_file.close()

                segments_iter, _info = self.model_manager.transcribe(
                    temp_path,
                    language=self._language,
                    beam_size=BEAM_SIZE_LIVE,
                )
                texts = []
                for segment in segments_iter:
                    if not self._running.is_set():
                        return
                    texts.append(segment.text)

                recognized_text = " ".join(texts).strip()
                if recognized_text and self._running.is_set():
                    self.on_log(f"You said: {recognized_text}")
                    try:
                        self.on_text(recognized_text)
                    except Exception as e:
                        log.exception("on_text callback failed")
                        self.on_log(f"[WARN] Could not type text: {e}")

        if self._running.is_set():
            self.on_state("ACTIVE")
            time.sleep(LIVE_COOLDOWN)
