import contextlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from wrf_source_tools.cli import main


class ExtractionCliTests(unittest.TestCase):
    def test_bad_path_has_a_readable_cli_error(self):
        with tempfile.TemporaryDirectory() as directory:
            errors = io.StringIO()
            arguments = ["wrf-source", "extract", "--wrf", directory, "--path", "missing.F90",
                         "--output", str(Path(directory)/"result.json")]
            with patch.object(sys, "argv", arguments), contextlib.redirect_stderr(errors), self.assertRaises(SystemExit) as failure:
                main()
            self.assertEqual(failure.exception.code, 2)
            self.assertIn("missing.F90", errors.getvalue())
            self.assertNotIn("Traceback", errors.getvalue())

    def test_selection_flags_are_mutually_exclusive(self):
        arguments = ["wrf-source", "extract", "--wrf", ".", "--path", "file.F90",
                     "--include-untracked", "--output", "result.json"]
        with patch.object(sys, "argv", arguments), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as failure:
            main()
        self.assertEqual(failure.exception.code, 2)

    def test_repeatable_paths_generate_a_focused_index(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ("driver.F90", "closure.F90", "unrelated.F90"):
                (root/name).write_text("subroutine demo\nend subroutine demo\n")
            output = root/"result.json"
            arguments = ["wrf-source", "extract", "--wrf", str(root), "--path", "driver.F90",
                         "--path", "closure.F90", "--output", str(output)]
            with patch.object(sys, "argv", arguments), contextlib.redirect_stdout(io.StringIO()):
                main()
            result = json.loads(output.read_text())
            self.assertEqual([item["path"] for item in result["files"]], ["closure.F90", "driver.F90"])

    def test_untracked_cli_is_opt_in(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/"new.F90").write_text("subroutine new\nend subroutine new\n")
            subprocess.run(["git", "init", "-q", str(root)], check=True)
            output = root/"result.json"
            arguments = ["wrf-source", "extract", "--wrf", str(root), "--include-untracked", "--output", str(output)]
            with patch.object(sys, "argv", arguments), contextlib.redirect_stdout(io.StringIO()):
                main()
            self.assertEqual(json.loads(output.read_text())["file_count"], 1)


if __name__ == "__main__":
    unittest.main()
