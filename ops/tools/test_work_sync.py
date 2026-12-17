"""Tests for work_sync.py: its mirror runs on made-up lab and receiver folders, and stand-ins replace every other
remote step."""
import contextlib
import io
import json
import os
import re
import shlex
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

import work_sync

ops_sync = work_sync.ops_sync
DOT, AT = ".", "@"
OWN = DOT.join(("10", "99", "254", "254"))
HOST = "ip-" + "-".join(("10", "99", "255", "255"))
ROOT_LINE = "ROOT = '/srv/qubes-lab/runs/completion-20261212'"
MANIFEST = ops_sync.manifest({"ops/x.md": "workstation `x`"}, {})


def write(root, rel, text):
    path = os.path.join(root, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def run_mirror(root, args, script=work_sync.MIRROR):
    """Runs the mirror script the way the lab host does, on root instead of the lab's run folder."""
    local = script.replace(ROOT_LINE, f"ROOT = {root!r}")
    assert local != script
    return subprocess.run([sys.executable, "-c", local], input=json.dumps(args), capture_output=True, text=True)


def mirror(root, dest, published, drop=()):
    args = {"scrub": [[rx.pattern, rep] for rx, rep in ops_sync.SCRUB_RE], "own": ops_sync._exact_rx({OWN}).pattern,
            "ops_stage": os.path.join(root, "ops-stage"), "stage_mark": ops_sync.MANIFEST_TITLE,
            "published": published, "secrets": [], "dry": False, "readme": "readme\n", "dest": dest}
    for key in drop:
        del args[key]
    return run_mirror(root, args)


def mirrored(dest):
    return {os.path.relpath(os.path.join(d, f), dest) for d, _, names in os.walk(dest) for f in names}


class MirrorTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root, self.dest, self.published = (os.path.join(tmp.name, d) for d in ("runs", "dest", "published"))
        escaped = OWN.replace(DOT, "\\" + DOT)
        write(self.root, "LANE-A/NOTES.md", f"lab {OWN}, regex \\b{escaped}\\b, prompt ubuntu{AT}{HOST}:~$\n")
        write(self.root, ".extra-scrub-ips", OWN + "\n")
        write(self.root, "ops-stage/ops/FILES.md", MANIFEST)
        write(self.root, "ops-stage/skills/x/SKILL.md", "a staged skill\n")
        write(self.root, "LANE-B/README.md", "genuine work\n")
        write(self.root, "LANE-B/copy/ops/FILES.md", MANIFEST)
        write(self.root, "LANE-B/copy/skills/y.md", "a copied skill\n")
        write(self.root, "LANE-C/ops/FILES.md", "# Notes on what the ops folder holds\n")
        write(self.root, "LANE-C/ops/notes.md", "genuine notes\n")
        write(self.root, "LANE-D/ops-stage/skills/z.md", "part of an older stage copy\n")
        write(self.dest, "ops-stage/skills/old.md", "mirrored by an older run\n")
        # The receiver's work/ folder, which the mirror only reads to report the copies of the export there.
        write(self.published, "ops-stage/skills/old.md", "published by an older run\n")
        write(self.published, "LANE-E/copy/ops/FILES.md", MANIFEST)
        write(self.published, "LANE-C/ops/FILES.md", "# Notes on what the ops folder holds\n")

    def test_mirror_scrubs_our_addresses_and_leaves_out_every_export_copy(self):
        p = mirror(self.root, self.dest, self.published)
        self.assertEqual(p.returncode, 0, p.stderr)
        stats = json.loads(p.stdout.splitlines()[-1])
        self.assertEqual(set(stats["stages"]), {"ops-stage", os.path.join("LANE-B", "copy"), os.path.join("LANE-D", "ops-stage")})
        self.assertEqual(set(stats["published_stages"]), {"ops-stage", os.path.join("LANE-E", "copy")})
        self.assertEqual(mirrored(self.dest), {"README.md", "LANE-A/NOTES.md", "LANE-B/README.md",
                                               "LANE-C/ops/FILES.md", "LANE-C/ops/notes.md"})
        with open(os.path.join(self.dest, "LANE-A", "NOTES.md"), encoding="utf-8") as fh:
            notes = fh.read()
        self.assertNotIn(OWN, notes.replace("\\", ""))
        self.assertNotIn(HOST, notes)
        self.assertEqual(notes.count("<host-ip>"), 2)
        self.assertIn("<cloud-host>", notes)

    def test_mirror_does_not_run_without_our_addresses(self):
        p = mirror(self.root, self.dest, self.published, drop=("own",))
        self.assertNotEqual(p.returncode, 0)
        self.assertEqual(mirrored(self.dest), {"ops-stage/skills/old.md"})


class MainTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root, self.published, self.dest = (os.path.join(tmp.name, d) for d in ("runs", "work", "staging"))
        # ops_sync.py's staging folder isn't in the lab folder this run; the receiver's work/ holds two older copies.
        write(self.root, "LANE-A/NOTES.md", "genuine work\n")
        write(self.published, "LANE-A/NOTES.md", "genuine work\n")
        write(self.published, "ops-stage/skills/old.md", "published by an older run\n")
        write(self.published, "LANE-B/copy/ops/FILES.md", MANIFEST)
        write(self.published, "LANE-B/copy/skills/y.md", "a copied skill\n")
        self.calls = []

    def remote(self, cmd, inp=None, timeout=300):
        """The lab host: the mirror runs for real on the folders here, and each tracker step only records its command."""
        self.calls.append(cmd)
        if not cmd.startswith("nice -n 10 python3 -c "):
            return subprocess.CompletedProcess(cmd, 0, "", "")
        args = json.loads(inp)
        self.assertEqual((args["dest"], args["published"]), (work_sync.STAGE, work_sync.TRK + "/work"))
        args.update(dest=self.dest, published=self.published)
        return run_mirror(self.root, args, shlex.split(cmd)[-1])

    def run_main(self, remote, own):
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(ops_sync, "own_pattern", **own), \
                mock.patch.object(work_sync, "aws", side_effect=remote), \
                mock.patch.object(work_sync, "LOCK", os.path.join(tmp, "lock")), \
                mock.patch.object(work_sync.gate_push, "secret_tokens", return_value=[]), \
                mock.patch.object(sys, "argv", ["work_sync.py"]), contextlib.redirect_stdout(io.StringIO()):
            return work_sync.main()

    def test_no_lab_step_runs_without_our_address_list(self):
        calls = []
        with self.assertRaises(SystemExit):
            self.run_main(lambda *a, **k: calls.append(a), {"side_effect": SystemExit("list missing")})
        self.assertEqual(calls, [])

    def test_published_export_copies_are_kept_as_they_are(self):
        self.assertEqual(self.run_main(self.remote, {"return_value": re.compile("(?!)")}), 0)
        rsync = next(c for c in self.calls if c.startswith("rsync "))
        # rsync --delete neither sends nor deletes what an exclude rule matches; this checks the rules, not rsync.
        self.assertEqual(set(re.findall(r"'--filter=- (\S+)'", rsync)), {"ops-stage/", "/ops-stage/", "/LANE-B/copy/"})

    def test_an_unreadable_marker_stops_the_run_before_the_tracker(self):
        for tree in (self.root, self.published):
            marker = os.path.join(tree, "LANE-C", "ops", "FILES.md")
            write(tree, os.path.relpath(marker, tree), MANIFEST)
            os.chmod(marker, 0)
            self.addCleanup(os.chmod, marker, 0o600)
            with self.subTest(tree=os.path.basename(tree)):
                self.calls.clear()
                self.assertEqual(self.run_main(self.remote, {"return_value": re.compile("(?!)")}), 1)
                self.assertEqual(len(self.calls), 1)  # the mirror only: no step touched the tracker
            os.chmod(marker, 0o600)


if __name__ == "__main__":
    unittest.main()
