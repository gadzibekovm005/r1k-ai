"""Thin entry point for the parallel Qt Quick interface."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from whisper_app.qt_app import run


if __name__ == "__main__":
    raise SystemExit(run())
