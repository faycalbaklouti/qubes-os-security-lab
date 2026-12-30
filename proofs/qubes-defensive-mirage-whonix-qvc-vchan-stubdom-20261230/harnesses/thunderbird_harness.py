#!/usr/bin/env python3
"""Checks for qubes-app-thunderbird native/qubes-attachment-host.

Usage: REPO_DIR=<qubes-app-thunderbird checkout> python3 thunderbird_harness.py
"""
import base64
import json
import os
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])


def frame(message):
    raw = json.dumps(message).encode()
    return struct.pack("<I", len(raw)) + raw


def unframe(data):
    (length,) = struct.unpack("<I", data[:4])
    return json.loads(data[4 : 4 + length])


class AttachmentHost(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        tmp = Path(self._tmp.name)
        self.seen = tmp / "seen"
        self.seen.mkdir()
        # Like the real qvm-open-in-dvm, accepts exactly one file
        self.opener = tmp / "qvm-open-in-dvm"
        self.opener.write_text(
            f"""#!/bin/sh
[ "$#" -eq 1 ] || {{ echo "Usage: $0 filename" >&2; exit 2; }}
case "$1" in *bad*) exit 1 ;; esac
cp "$1" "{self.seen}/$(basename "$1")"
"""
        )
        self.opener.chmod(0o755)
        self.host = tmp / "qubes-attachment-host"
        text = (REPO_DIR / "native/qubes-attachment-host").read_text()
        self.host.write_text(
            text.replace('"/usr/bin/qvm-open-in-dvm"', f'"{self.opener}"')
        )
        self.host.chmod(0o755)

    def send(self, names):
        files = [
            {"name": n, "data": base64.b64encode(n.encode()).decode()}
            for n in names
        ]
        proc = subprocess.run(
            [sys.executable, str(self.host)],
            input=frame({"action": "open-in-dvm", "files": files}),
            capture_output=True, timeout=30,
        )
        return unframe(proc.stdout)

    def test_several_attachments_are_all_opened(self):
        reply = self.send(["doc1.pdf", "doc2.pdf"])
        self.assertEqual(reply, {"ok": True})
        self.assertEqual(
            sorted(p.name for p in self.seen.iterdir()), ["doc1.pdf", "doc2.pdf"]
        )

    def test_single_attachment_is_opened(self):
        self.assertEqual(self.send(["doc1.pdf"]), {"ok": True})
        self.assertEqual([p.name for p in self.seen.iterdir()], ["doc1.pdf"])

    def test_failure_of_one_attachment_is_reported(self):
        reply = self.send(["doc1.pdf", "bad.pdf"])
        self.assertFalse(reply["ok"])
        self.assertIn("returned non-zero exit status 1", reply["error"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
