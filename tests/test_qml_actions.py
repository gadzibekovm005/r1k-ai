import os
import sys
import tempfile
import unittest
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from PySide6.QtCore import QObject, QUrl, Slot
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

from whisper_app.qt_controller import WhisperQtController


class ProbeController(WhisperQtController):
    def __init__(self):
        super().__init__()
        self.choose_hits = 0
        self.start_args = None
        self.live_args = None
        self.hotkey_capture_hits = 0

    @Slot()
    def chooseFiles(self):  # noqa: N802
        self.choose_hits += 1

    @Slot(str, str, str, str)
    def startBatch(self, model, language, task, device):  # noqa: N802
        self.start_args = (model, language, task, device)

    @Slot(str, str, str)
    def startLive(self, model, language, device):  # noqa: N802
        self.live_args = (model, language, device)

    @Slot()
    def beginHotkeyCapture(self):  # noqa: N802
        self.hotkey_capture_hits += 1


class QmlActionWiringTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QGuiApplication.instance() or QGuiApplication([])

    def setUp(self):
        self.controller = ProbeController()
        self.engine = QQmlApplicationEngine()
        self.engine.rootContext().setContextProperty("controller", self.controller)
        qml_path = Path(__file__).resolve().parents[1] / "whisper_app" / "qml" / "Main.qml"
        self.engine.load(QUrl.fromLocalFile(str(qml_path)))
        self.assertTrue(self.engine.rootObjects())
        self.root = self.engine.rootObjects()[0]

    def tearDown(self):
        self.root.close()
        self.engine.deleteLater()
        self.app.processEvents()

    def find(self, object_name):
        item = self.root.findChild(QObject, object_name)
        self.assertIsNotNone(item, object_name)
        return item

    def test_batch_actions_are_wired_and_stateful(self):
        choose = self.find("chooseFilesButton")
        start = self.find("startBatchButton")
        clear = self.find("clearFilesButton")

        choose.clicked.emit()
        self.assertEqual(self.controller.choose_hits, 1)
        self.assertFalse(start.property("enabled"))

        with tempfile.TemporaryDirectory() as temp_dir:
            audio = Path(temp_dir) / "probe.wav"
            audio.write_bytes(b"test")
            self.controller._add_paths([str(audio)])
            self.app.processEvents()

            self.assertTrue(start.property("enabled"))
            start.clicked.emit()
            self.assertEqual(
                self.controller.start_args,
                ("small", "Russian", "transcribe", "Auto"),
            )

            clear.clicked.emit()
            self.assertEqual(self.controller.fileCount, 0)
            self.assertFalse(start.property("enabled"))

    def test_live_mode_actions_are_wired(self):
        live_mode = self.find("liveModeButton")
        live_start = self.find("startLiveButton")
        hotkey = self.find("hotkeyCaptureButton")

        live_mode.clicked.emit()
        self.app.processEvents()
        self.assertEqual(self.root.property("activeMode"), 1)

        live_start.clicked.emit()
        self.assertEqual(self.controller.live_args, ("small", "Russian", "Auto"))

        hotkey.clicked.emit()
        self.assertEqual(self.controller.hotkey_capture_hits, 1)


if __name__ == "__main__":
    unittest.main()
