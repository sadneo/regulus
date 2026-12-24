"""Run with python3 -B src/home/features/dev-networking/test-dev-clipboard.py."""
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "clipboard", Path(__file__).with_name("dev-clipboard.py")
)
clip = importlib.util.module_from_spec(spec)
spec.loader.exec_module(clip)

A = b"\x89PNG\r\n\x1a\nimage A"
B = b"\xff\xd8\xffimage B"
PNG = "/tmp/waka-dev-images-1000/image.1234567890.png"
JPEG = "/tmp/waka-dev-images-1000/image.1234567890.jpg"


class ClipboardTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.state = Path(self.temp.name) / "dev-clipboard"
        self.state.mkdir()

    def test_only_image_bytes_are_uploaded_and_only_current_image_can_paste(self):
        with patch.object(clip, "upload", side_effect=[PNG, JPEG]) as upload:
            clip.record(self.state, "data", io.BytesIO(A))
            self.assertEqual(clip.ready_path(self.state, A), PNG)
            clip.record(self.state, "data", io.BytesIO(b"text"))
            self.assertIsNone(clip.ready_path(self.state, b"text"))
            self.assertIsNone(clip.ready_path(self.state, A))
            clip.record(self.state, "data", io.BytesIO(B))
            self.assertIsNone(clip.ready_path(self.state, A))
            self.assertEqual(clip.ready_path(self.state, B), JPEG)
        self.assertEqual([call.args for call in upload.call_args_list], [(A, ".png"), (B, ".jpg")])

    def test_startup_image_is_skipped_once_and_sensitive_or_oversized_data_never_sends(self):
        (self.state / "initial").write_text(clip.digest(A))
        with patch.object(clip, "upload", return_value=PNG) as upload, patch.object(clip, "MAX_BYTES", len(A)):
            for kind, data in [("data", A), ("sensitive", A), ("data", A + b"x")]:
                clip.record(self.state, kind, io.BytesIO(data))
            upload.assert_not_called()
            clip.record(self.state, "data", io.BytesIO(A))
            upload.assert_called_once()

    def test_failed_transfer_cannot_leave_a_pastable_path(self):
        with patch.object(clip, "upload", side_effect=[PNG, None]):
            clip.record(self.state, "data", io.BytesIO(A))
            with self.assertRaises(ValueError):
                clip.record(self.state, "data", io.BytesIO(A))
        self.assertIsNone(clip.ready_path(self.state, A))

    def test_shell_metacharacters_and_extra_output_are_not_accepted_as_paths(self):
        self.assertEqual(clip.path_from_output(PNG + "\n", ".png"), PNG)
        for bad in [PNG + "\nextra", PNG + ";echo unsafe\n", JPEG + "\n", "/tmp/other.png\n"]:
            self.assertIsNone(clip.path_from_output(bad, ".png"))

    def test_clipboard_changed_during_hotkey_cannot_inject_a_paste(self):
        with patch.object(clip, "upload", return_value=PNG):
            clip.record(self.state, "data", io.BytesIO(A))
        with (patch.object(clip, "focused_foot", return_value=3),
              patch.object(clip, "watcher_active", return_value=True),
              patch.object(clip, "current_image", side_effect=[A, B]),
              patch.object(clip.subprocess, "run") as run):
            clip.paste_path(self.state)
        self.assertFalse(any(call.args[0][0] == "wtype" for call in run.call_args_list))

    def test_second_paste_while_one_runs_does_nothing(self):
        with (self.state.with_name("dev-clipboard-paste.lock").open("w") as held,
              patch.object(clip, "locked_paste_path") as inner):
            clip.fcntl.flock(held, clip.fcntl.LOCK_EX)
            self.assertIsNone(clip.paste_path(self.state))
            inner.assert_not_called()
        with patch.object(clip, "locked_paste_path", return_value="msg") as inner:
            self.assertEqual(clip.paste_path(self.state), "msg")


if __name__ == "__main__":
    unittest.main()
