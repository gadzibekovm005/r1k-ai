import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from whisper_app.core.model_manager import ModelManager


class FakeWhisperModel:
    calls = []

    def __init__(self, name, *, device, compute_type):
        self.name = name
        self.device = device
        self.compute_type = compute_type
        self.__class__.calls.append((name, device, compute_type))

    def transcribe(self, *args, **kwargs):
        return args, kwargs


class ModelManagerTests(unittest.TestCase):
    def setUp(self):
        FakeWhisperModel.calls.clear()
        self.faster_whisper = SimpleNamespace(WhisperModel=FakeWhisperModel)

    def test_auto_uses_cpu_int8_without_cuda(self):
        manager = ModelManager()
        with (
            patch.dict(sys.modules, {"faster_whisper": self.faster_whisper}),
            patch.object(manager, "_cuda_available", return_value=False),
        ):
            manager.load("small", "Auto", on_log=lambda _message: None)

        self.assertEqual(FakeWhisperModel.calls, [("small", "cpu", "int8")])

    def test_requested_gpu_falls_back_and_reports_warning(self):
        manager = ModelManager()
        messages = []
        with (
            patch.dict(sys.modules, {"faster_whisper": self.faster_whisper}),
            patch.object(manager, "_cuda_available", return_value=False),
        ):
            manager.load("base", "GPU", on_log=messages.append)

        self.assertEqual(FakeWhisperModel.calls, [("base", "cpu", "int8")])
        self.assertTrue(any("falling back to CPU" in message for message in messages))

    def test_auto_uses_cuda_float16_when_available(self):
        manager = ModelManager()
        with (
            patch.dict(sys.modules, {"faster_whisper": self.faster_whisper}),
            patch.object(manager, "_cuda_available", return_value=True),
        ):
            manager.load("medium", "Auto", on_log=lambda _message: None)

        self.assertEqual(FakeWhisperModel.calls, [("medium", "cuda", "float16")])


if __name__ == "__main__":
    unittest.main()
