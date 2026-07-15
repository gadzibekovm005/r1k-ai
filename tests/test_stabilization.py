import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from whisper_app.core.batch_processor import BatchProcessor
from whisper_app.core.live_recorder import LiveRecorder


class _BatchModel:
    def load(self, *_args, **_kwargs):
        return None

    def transcribe(self, file_path, **_kwargs):
        if "bad" in file_path:
            raise RuntimeError("broken media")
        info = SimpleNamespace(language="en", language_probability=0.99, duration=1.0)
        segments = [SimpleNamespace(start=0.0, end=1.0, text="hello")]
        return iter(segments), info


class _AudioStream:
    def __init__(self, on_read=None):
        self.on_read = on_read

    def read(self, *_args, **_kwargs):
        if self.on_read:
            self.on_read()
        return b"\x00\x00" * 1024

    def stop_stream(self):
        return None

    def close(self):
        return None


class _Audio:
    def __init__(self, stream):
        self.stream = stream

    def open(self, **_kwargs):
        return self.stream

    def get_sample_size(self, _format):
        return 2


class StabilizationTests(unittest.TestCase):
    def test_batch_reports_partial_failure(self):
        completions = []
        processor = BatchProcessor(
            _BatchModel(),
            on_log=lambda _message: None,
            on_complete=lambda stopped, error: completions.append((stopped, error)),
        )
        with patch("whisper_app.core.batch_processor.save_result"):
            processor.process(["good.wav", "bad.wav"], "small", "English", "transcribe", "CPU")

        self.assertEqual(len(completions), 1)
        self.assertFalse(completions[0][0])
        self.assertIn("1 of 2 file(s) failed", completions[0][1])
        self.assertIn("Successfully completed: 1", completions[0][1])

    def test_live_stop_during_capture_skips_inference_and_typing(self):
        transcribe_calls = []
        typed = []
        model = SimpleNamespace(transcribe=lambda *_args, **_kwargs: transcribe_calls.append(True))
        recorder = LiveRecorder(model, on_text=typed.append)
        recorder._running.set()
        stream = _AudioStream(on_read=recorder.stop)

        with (
            patch("whisper_app.core.live_recorder.keyboard.is_pressed", return_value=True),
            patch("whisper_app.core.live_recorder.winsound.Beep"),
        ):
            recorder._handle_hotkey_session(_Audio(stream), {}, ["right shift"])

        self.assertEqual(transcribe_calls, [])
        self.assertEqual(typed, [])

    def test_live_stop_during_inference_skips_typing(self):
        typed = []
        recorder = None

        def segments():
            recorder.stop()
            yield SimpleNamespace(text="must not be typed")

        model = SimpleNamespace(transcribe=lambda *_args, **_kwargs: (segments(), None))
        recorder = LiveRecorder(model, on_text=typed.append)
        recorder._running.set()
        stream = _AudioStream()

        with (
            patch("whisper_app.core.live_recorder.keyboard.is_pressed", side_effect=[True, False]),
            patch("whisper_app.core.live_recorder.winsound.Beep"),
        ):
            recorder._handle_hotkey_session(_Audio(stream), {}, ["right shift"])

        self.assertEqual(typed, [])


if __name__ == "__main__":
    unittest.main()
