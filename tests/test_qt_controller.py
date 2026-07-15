import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from whisper_app.qt_controller import WhisperQtController


class QtControllerTests(unittest.TestCase):
    def test_filter_media_paths_keeps_supported_unique_existing_files(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            audio = root / "voice.wav"
            video = root / "clip.MP4"
            text = root / "notes.txt"
            for file_path in (audio, video, text):
                file_path.write_bytes(b"test")

            result = WhisperQtController.filter_media_paths(
                [str(audio), str(video), str(text), str(audio), str(root / "missing.mp3")]
            )

            self.assertEqual(result, [os.path.abspath(audio), os.path.abspath(video)])

    def test_add_paths_ignores_duplicates_and_remove_is_guarded(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            audio = Path(temp_dir) / "voice.wav"
            audio.write_bytes(b"test")
            controller = WhisperQtController()

            self.assertEqual(controller._add_paths([str(audio), str(audio)]), 1)
            self.assertEqual(controller.fileCount, 1)

            controller.removeFile(10)
            self.assertEqual(controller.fileCount, 1)
            controller.removeFile(0)
            self.assertEqual(controller.fileCount, 0)

    def test_start_batch_without_files_recovers_to_idle(self):
        controller = WhisperQtController()
        controller.startBatch("small", "Russian", "transcribe", "Auto")

        self.assertFalse(controller.busy)
        self.assertIn("Добавьте", controller.statusText)


if __name__ == "__main__":
    unittest.main()
