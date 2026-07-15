import logging


def setup_logging(level: int = logging.WARNING) -> None:
    """Configure concise console logging for diagnostics and library warnings."""
    root = logging.getLogger()
    if root.handlers:
        return
    root.setLevel(level)
    handler = logging.StreamHandler()
    handler.setFormatter(logging.Formatter("[%(levelname)s] %(name)s: %(message)s"))
    root.addHandler(handler)
