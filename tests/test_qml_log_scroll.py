import os
import sys
import unittest
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from PySide6.QtCore import QObject, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

from whisper_app.qt_controller import WhisperQtController


class QmlLogScrollTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QGuiApplication.instance() or QGuiApplication([])

    def setUp(self):
        self.controller = WhisperQtController()
        self.controller._log_lines = [
            f"{index:03d} | test log line with enough content for scrolling"
            for index in range(180)
        ]
        self.engine = QQmlApplicationEngine()
        self.engine.rootContext().setContextProperty("controller", self.controller)
        qml_path = Path(__file__).resolve().parents[1] / "whisper_app" / "qml" / "Main.qml"
        self.engine.load(QUrl.fromLocalFile(str(qml_path)))
        self.assertTrue(self.engine.rootObjects())
        self.root = self.engine.rootObjects()[0]
        self._events(12)

    def tearDown(self):
        self.root.close()
        self.engine.deleteLater()
        self._events(4)

    def _events(self, count=12):
        for _ in range(count):
            self.app.processEvents()

    @staticmethod
    def _scroll_values(flickable):
        content_y = float(flickable.property("contentY"))
        height = float(flickable.property("height"))
        content_height = float(flickable.property("contentHeight"))
        return content_y, max(0.0, content_height - height)

    def test_live_updates_preserve_manual_position_and_follow_tail(self):
        button = self.root.findChild(QObject, "logButton")
        scroll = self.root.findChild(QObject, "logScroll")
        self.assertIsNotNone(button)
        self.assertIsNotNone(scroll)
        button.clicked.emit()
        self._events(20)

        flickable = next(
            child
            for child in scroll.findChildren(QObject)
            if child.metaObject().className() == "QQuickFlickable"
        )
        open_y, open_maximum = self._scroll_values(flickable)
        self.assertAlmostEqual(open_y, open_maximum, delta=2.0)

        manual_y = min(240.0, max(0.0, open_maximum - 100.0))
        flickable.setProperty("contentY", manual_y)
        self._events(8)
        for index in range(5):
            self.controller._append_log(f"manual update {index} " + "x" * 80)
        self._events(20)

        kept_y, kept_maximum = self._scroll_values(flickable)
        self.assertAlmostEqual(kept_y, manual_y, delta=2.0)

        flickable.setProperty("contentY", kept_maximum)
        self._events(8)
        for index in range(5):
            self.controller._append_log(f"tail update {index} " + "y" * 80)
        self._events(20)

        tail_y, tail_maximum = self._scroll_values(flickable)
        self.assertGreater(tail_maximum, kept_maximum)
        self.assertAlmostEqual(tail_y, tail_maximum, delta=2.0)


if __name__ == "__main__":
    unittest.main()
