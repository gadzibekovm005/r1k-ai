import gc
import logging
import threading

log = logging.getLogger(__name__)


class ModelManager:
    """Own and reuse the active faster-whisper model instance."""

    def __init__(self):
        self.model = None
        self.model_name_loaded: str | None = None
        self.model_device_loaded: str | None = None
        self._lock = threading.Lock()

    @staticmethod
    def _cuda_available() -> bool:
        """Use CTranslate2 directly instead of pulling in the full PyTorch stack."""
        import ctranslate2

        try:
            return ctranslate2.get_cuda_device_count() > 0
        except Exception as exc:
            log.debug("CUDA detection failed: %s", exc)
            return False

    def load(self, name: str, device_pref: str = "Auto", on_log=print) -> None:
        # Keep heavy inference imports out of the GUI startup path.
        from faster_whisper import WhisperModel

        cuda_available = self._cuda_available()
        if device_pref == "GPU":
            target_device = "cuda"
        elif device_pref == "CPU":
            target_device = "cpu"
        else:
            target_device = "cuda" if cuda_available else "cpu"

        if target_device == "cuda" and not cuda_available:
            on_log("[WARN] CUDA not available, falling back to CPU.")
            target_device = "cpu"

        with self._lock:
            if self.model_name_loaded == name and self.model_device_loaded == target_device:
                return

            if self.model is not None:
                del self.model
                self.model = None
                gc.collect()

            on_log(f"Loading AI Model: {name} (CTranslate2) on {target_device.upper()}...")
            compute_type = "float16" if target_device == "cuda" else "int8"
            self.model = WhisperModel(name, device=target_device, compute_type=compute_type)
            self.model_name_loaded = name
            self.model_device_loaded = target_device
            on_log("Model Ready.")

    def transcribe(self, *args, **kwargs):
        if self.model is None:
            raise RuntimeError("Model not loaded. Call load() first.")
        return self.model.transcribe(*args, **kwargs)
