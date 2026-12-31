"""Helpers shared by the before/after harnesses.

Every harness checks a defect on a base revision ("before") and on the fixed
revision ("after"). A check returns True when the defect is present. The
harness exits non-zero when the defect is missing before or still there after.
"""
import io
import os
import subprocess
import sys
import tarfile
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.environ.get("WORK", os.path.join(HERE, "..", "..", "work"))


def repo_path(name):
    return os.path.join(WORK, name)


def git(repo, *args, text=True):
    return subprocess.run(
        ["git", "-C", repo_path(repo), *args],
        check=True, capture_output=True, text=text).stdout


def export_tree(repo, ref, dest, *paths):
    """Write the files of repo at ref (only paths, if given) into dest."""
    data = git(repo, "archive", ref, *paths, text=False)
    with tarfile.open(fileobj=io.BytesIO(data)) as tar:
        tar.extractall(dest, filter="data")


class Harness:
    def __init__(self, title):
        self.title = title
        self.problems = 0
        print("== " + title)

    def check(self, name, defect_before, defect_after):
        """Print one line per phase and count the unexpected results."""
        for phase, present, want in (("before", defect_before, True),
                                     ("after", defect_after, False)):
            state = "defect present" if present else "no defect"
            ok = present == want
            print("  [%s] %-58s %s%s" % (
                phase, name, state, "" if ok else "   <-- UNEXPECTED"))
            if not ok:
                self.problems += 1

    def keep(self, name, works_before, works_after):
        for phase, works in (("before", works_before), ("after", works_after)):
            print("  [%s] %-58s %s%s" % (
                phase, name, "ok" if works else "BROKEN",
                "" if works else "   <-- UNEXPECTED"))
            if not works:
                self.problems += 1

    def once(self, name, ok):
        print("  [after] %-58s %s%s" % (
            name, "ok" if ok else "FAILED", "" if ok else "   <-- UNEXPECTED"))
        if not ok:
            self.problems += 1

    def note(self, text):
        print("  note: " + text)

    def finish(self):
        print("== %s: %s" % (self.title, "OK" if not self.problems else
                             "%d unexpected result(s)" % self.problems))
        sys.exit(1 if self.problems else 0)


def tmpdir(prefix):
    return tempfile.mkdtemp(prefix=prefix, dir=os.environ.get("TMPDIR"))
