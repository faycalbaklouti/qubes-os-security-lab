"""qubes-attachment-host must remove its staging directory on SIGTERM.

The host runs with the commands replaced by a stand-in viewer, and TMPDIR
points to a private directory. The viewer stands for qvm-open-in-dvm: it
reports that it started, then waits. Nothing talks to Qubes.  TREE is the
checkout under test.
"""
import base64
import json
import os
import select
import signal
import struct
import subprocess
import sys
from pathlib import Path

import pytest

TREE = Path(os.environ["TREE"])

RUNNER = """
import importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader("host", sys.argv[1])
spec = importlib.util.spec_from_loader("host", loader)
host = importlib.util.module_from_spec(spec)
loader.exec_module(host)
host.COMMANDS["open-in-dvm"] = [sys.argv[2]]
host.main()
"""


def start_host(tmp_path, viewer_body):
    viewer = tmp_path / "viewer"
    viewer.write_text("#!/bin/bash\n" + viewer_body)
    viewer.chmod(0o755)
    tmpdir = tmp_path / "tmp"
    tmpdir.mkdir()
    ready = tmp_path / "ready"
    os.mkfifo(ready)
    ready_fd = os.open(ready, os.O_RDONLY | os.O_NONBLOCK)
    proc = subprocess.Popen(
        [
            sys.executable,
            "-c",
            RUNNER,
            str(TREE / "native/qubes-attachment-host"),
            str(viewer),
        ],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        env={"PATH": "/usr/bin:/bin", "TMPDIR": str(tmpdir), "READY": str(ready)},
    )
    message = json.dumps(
        {
            "action": "open-in-dvm",
            "files": [
                {"name": "secret.txt", "data": base64.b64encode(b"x").decode()}
            ],
        }
    ).encode()
    proc.stdin.write(struct.pack("<I", len(message)) + message)
    proc.stdin.flush()
    return proc, tmpdir, ready_fd


def staged(tmpdir):
    return sorted(p.name for p in tmpdir.glob("qubes-attachment-*"))


def test_sigterm_removes_staging_directory(tmp_path):
    proc, tmpdir, ready_fd = start_host(
        tmp_path, 'echo started > "$READY"\nexec sleep 60\n'
    )
    try:
        assert select.select([ready_fd], [], [], 20)[0], "viewer did not start"
        assert len(staged(tmpdir)) == 1
        proc.send_signal(signal.SIGTERM)
        proc.wait(timeout=20)
        assert staged(tmpdir) == []
    finally:
        proc.kill()
        proc.wait()
        os.close(ready_fd)


def test_normal_run_still_replies_and_cleans_up(tmp_path):
    proc, tmpdir, ready_fd = start_host(tmp_path, "exit 0\n")
    try:
        out, _ = proc.communicate(timeout=20)
        (length,) = struct.unpack("<I", out[:4])
        assert json.loads(out[4 : 4 + length]) == {"ok": True}
        assert staged(tmpdir) == []
    finally:
        os.close(ready_fd)
