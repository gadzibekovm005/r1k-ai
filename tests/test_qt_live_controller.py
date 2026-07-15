import os
import sys
import threading
import time
import unittest
from pathlib import Path
from unittest.mock import patch

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from PySide6.QtCore import QCoreApplication

from whisper_app.qt_controller import WhisperQtController


class FakeLiveRecorder:
    def __init__(self, _model_manager, on_state, on_log, on_stopped):
        self.on_state = on_state
        self.on_log = on_log
        self.on_stopped = on_stopped
        self.started = threading.Event()
        self.stop_requested = threading.Event()
        self.args = None

    def run(self, model, hotkeys, language, device):
        self.args = (model, hotkeys, language, device)
        self.on_state("ACTIVE")
        self.started.set()
        self.stop_requested.wait(2)
        self.on_state("STOPPED")
        self.on_stopped()

    def stop(self):
        self.stop_requested.set()


class QtLiveControllerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QCoreApplication.instance() or QCoreApplication([])

    def make_controller(self):
        return WhisperQtController(live_recorder_factory=FakeLiveRecorder)

    def wait_until(self, predicate, timeout=2.0):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            self.app.processEvents()
            if predicate():
                return True
            time.sleep(0.01)
        return False

    def test_live_start_and_stop_use_expected_settings(self):
        controller = self.make_controller()
        controller.startLive("small", "Russian", "Auto")

        self.assertTrue(controller._live_recorder.started.wait(1))
        self.assertTrue(self.wait_until(lambda: controller.liveState == "ACTIVE"))
        self.assertTrue(controller.liveRunning)
        self.assertEqual(
            controller._live_recorder.args,
            ("small", ["right shift"], "ru", "Auto"),
        )

        controller.stopLive()
        self.assertTrue(self.wait_until(lambda: not controller.liveRunning))
        self.assertEqual(controller.liveState, "OFFLINE")
        self.assertFalse(controller.workloadActive)

    def test_hotkey_capture_applies_keys_and_unhooks(self):
        controller = self.make_controller()
        with patch("whisper_app.qt_controller.keyboard.hook", return_value="hook-id") as hook:
            with patch("whisper_app.qt_controller.keyboard.unhook") as unhook:
                controller.beginHotkeyCapture()
                self.assertTrue(controller.hotkeyCapturing)
                hook.assert_called_once()

                controller._apply_hotkey_key("ctrl")
                controller._apply_hotkey_key("shift")
                controller._finish_hotkey_capture()

                self.assertFalse(controller.hotkeyCapturing)
                self.assertEqual(controller.hotkeyText, "Ctrl + Shift")
                unhook.assert_called_once_with("hook-id")

    def test_batch_cannot_start_while_live_is_active(self):
        controller = self.make_controller()
        controller.startLive("small", "Russian", "Auto")
        self.assertTrue(controller._live_recorder.started.wait(1))
        self.assertTrue(self.wait_until(lambda: controller.liveRunning))

        controller.startBatch("small", "Russian", "transcribe", "Auto")
        self.assertFalse(controller.busy)
        self.assertIn("остановите живой ввод", controller.statusText.lower())

        controller.stopLive()
        self.assertTrue(self.wait_until(lambda: not controller.liveRunning))


if __name__ == "__main__":
    unittest.main()
