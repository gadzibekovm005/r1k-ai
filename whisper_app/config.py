WINDOW_TITLE = "R1k AI v3.0 Ultra (Cyber-Ocean)"
WINDOW_GEOMETRY = "1100x700"

DEFAULT_HOTKEY = ["right shift"]
HOTKEY_RECORD_TIMEOUT_MS = 4000
HOTKEY_MAX_KEYS = 3
HOTKEY_POLL_INTERVAL = 0.05
LIVE_COOLDOWN = 0.3

LIVE_MODEL = "small"
LIVE_LANGUAGE = "ru"
BEAM_SIZE_BATCH = 5
BEAM_SIZE_LIVE = 1

SAMPLE_RATE = 16000
FRAMES_PER_BUFFER = 1024
CHANNELS = 1

BEEP_LISTEN_FREQ = 600
BEEP_THINK_FREQ = 800
BEEP_DURATION_MS = 100

MEDIA_EXTENSIONS = (".mp4", ".mkv", ".mp3", ".wav", ".flac", ".m4a", ".ogg")

MODELS = ["tiny", "base", "small", "medium", "large"]
LANGUAGES = ["Russian", "English", "Auto"]
LANGUAGE_MAP = {"Russian": "ru", "English": "en", "Auto": None}
TASKS = ["transcribe", "translate"]
DEVICES = ["Auto", "GPU", "CPU"]
