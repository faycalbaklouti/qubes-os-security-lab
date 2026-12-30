#!/usr/bin/env python3
"""
Checks for the export code of securedrop-client. Usage: securedrop-client-export.py REPO_DIR

The mimetype check uses a stand-in for the `mimetype` program of File::MimeInfo
that follows its documented behavior: the file name suffix decides unless -M is
given, and then `file` reads the content. The mount, close and entrypoint checks
run the real code with a canned udisksctl and a real archive.
"""

import atexit
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
repo = Path(sys.argv[1]).resolve() / "export"
sys.path.insert(0, str(repo))
os.chdir(repo)
TMP = tempfile.mkdtemp(prefix="sdc-export-")
atexit.register(shutil.rmtree, TMP, ignore_errors=True)
os.environ["HOME"] = TMP

from securedrop_export.archive import Archive  # noqa: E402
from securedrop_export.disk.cli import CLI  # noqa: E402
from securedrop_export.disk.volume import EncryptionScheme, MountedVolume, Volume  # noqa: E402
from securedrop_export.print.service import Service  # noqa: E402

failed = 0


def report(ok, text):
    global failed
    print(("PASS: " if ok else "FAIL: ") + text)
    if not ok:
        failed += 1


def check_mimetype_uses_content():
    tmp = Path(tempfile.mkdtemp(dir=TMP))
    bin_dir = tmp / "bin"
    bin_dir.mkdir()
    (bin_dir / "mimetype").write_text(
        "#!/bin/sh\n"
        'if [ "$1" = "-M" ]; then shift; echo "$1: $(file -b --mime-type "$1")"; exit 0; fi\n'
        'case "$1" in\n'
        '  *.pdf) echo "$1: application/pdf" ;;\n'
        '  *) echo "$1: $(file -b --mime-type "$1")" ;;\n'
        "esac\n"
    )
    (bin_dir / "mimetype").chmod(0o755)
    spoofed = tmp / "benign_note.pdf"
    spoofed.write_text("%!PS\n@PJL SET RET=ON\nnot a PDF at all\n")
    service = Service(Archive("unused"))
    with (
        mock.patch.dict(os.environ, {"PATH": f"{bin_dir}:{os.environ['PATH']}"}),
        mock.patch.object(
            service, "_get_supported_mimetypes_libreoffice", return_value={"text/plain"}
        ),
    ):
        try:
            skipped = not service._needs_pdf_conversion(spoofed)
            outcome = "sent to CUPS without conversion" if skipped else "converted to PDF first"
        except Exception as err:
            skipped, outcome = False, f"refused ({type(err).__name__})"
    print(f"info: PostScript data in benign_note.pdf: {outcome}")
    report(not skipped, "a file with a .pdf name and other content does not skip the conversion")


class FakeChild:
    outputs = {
        "info": b"PreferredDevice:   /dev/sda1\r\n",
        "mount": b"Mounted /dev/dm-0 at /media/user/disk at home\r\n",
    }

    def __init__(self, command, args):
        self.output = self.outputs[args[0]]
        self.match = None

    def expect(self, patterns):
        for index, pattern in enumerate(patterns):
            if isinstance(pattern, str):
                self.match = re.search(pattern.encode(), self.output)
                if self.match:
                    return index
        return len(patterns) - 1

    def close(self):
        pass


def check_mount_point_with_at_in_label():
    cli = CLI()
    volume = Volume("/dev/sda1", EncryptionScheme.LUKS)
    with mock.patch("pexpect.spawn", FakeChild), mock.patch("time.sleep"):
        mounted = cli._mount_volume(volume, "/dev/dm-0")
    print(f"info: mount point for a label with ' at ': {mounted.mountpoint!r}")
    report(
        mounted.mountpoint == "/media/user/disk at home",
        "the whole mount point is taken when the label has ' at ' in it",
    )


def check_close_volume_name():
    cli = CLI()
    mounted = MountedVolume("/dev/sda1", "/dev/dm-0", EncryptionScheme.LUKS, "/media/user/disk")
    with mock.patch("subprocess.check_call"):
        closed = cli._close_volume(mounted)
    print(f"info: name of the closed volume: {closed.device_name}")
    report(closed.device_name == "/dev/sda1", "the closed volume keeps its device name")


def check_start_vm_writes_no_error():
    tmp = Path(tempfile.mkdtemp(dir=TMP))
    archive = tmp / "start.sd-export"
    payload = json.dumps({"device": ""}).encode()
    with tarfile.open(archive, "w") as tar:
        info = tarfile.TarInfo("metadata.json")
        info.size = len(payload)
        tar.addfile(info, io.BytesIO(payload))
    result = subprocess.run(
        [
            sys.executable,
            "-B",
            "-c",
            "from securedrop_export.main import entrypoint; entrypoint()",
            str(archive),
        ],
        env={**os.environ, "PYTHONPATH": str(repo)},
        capture_output=True,
        text=True,
    )
    print(f"info: exit status {result.returncode}, stderr {result.stderr.strip()!r}")
    report(
        result.returncode == 0 and result.stderr.strip() == "",
        "the start-vm command exits 0 and writes no status",
    )


check_mimetype_uses_content()
check_mount_point_with_at_in_label()
check_close_volume_name()
check_start_vm_writes_no_error()
print(f"checks failed: {failed}")
sys.exit(1 if failed else 0)
