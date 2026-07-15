"""Application bootstrap for the PySide6 / QML interface."""

from __future__ import annotations

import os
import sys
import warnings
from pathlib import Path


def run() -> int:
    """Start the Qt shell, or load it briefly when ``--smoke-test`` is used."""
    warnings.filterwarnings("ignore")
    smoke_test = "--smoke-test" in sys.argv
    qt_args = [arg for arg in sys.argv if arg != "--smoke-test"]

    from PySide6.QtCore import QCoreApplication, QTimer, QUrl
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtWidgets import QApplication

    from whisper_app.qt_controller import WhisperQtController
    from whisper_app.utils.logging_setup import setup_logging

    if smoke_test and not os.environ.get("QT_QPA_PLATFORM"):
        os.environ["QT_QPA_PLATFORM"] = "offscreen"

    setup_logging()
    app = QApplication(qt_args)
    QCoreApplication.setApplicationName("R1k AI")
    QCoreApplication.setOrganizationName("R1k AI")

    engine = QQmlApplicationEngine()
    controller = WhisperQtController()
    engine.rootContext().setContextProperty("controller", controller)

    qml_path = Path(__file__).resolve().parent / "qml" / "Main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_path)))
    if not engine.rootObjects():
        return 2

    app.aboutToQuit.connect(controller.prepareClose)
    if smoke_test:
        QTimer.singleShot(900, app.quit)
    return app.exec()

