import logging
import os
import tempfile

log = logging.getLogger(__name__)


class TempWavFile:
    """Context manager wrapping tempfile.NamedTemporaryFile with .wav suffix.

    Uses delete=False because we need to write/close/reopen for wave + faster_whisper,
    but cleans up in __exit__ regardless.
    """

    def __init__(self):
        self.path = None

    def __enter__(self):
        f = tempfile.NamedTemporaryFile(suffix=".wav", delete=False)
        self.path = f.name
        f.close()
        return self.path

    def __exit__(self, exc_type, exc_val, exc_tb):
        if self.path and os.path.exists(self.path):
            try:
                os.unlink(self.path)
            except OSError as e:
                log.debug("Could not delete temp file %s: %s", self.path, e)
        return False
