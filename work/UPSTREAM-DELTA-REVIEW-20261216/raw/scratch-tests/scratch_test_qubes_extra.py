# Lane scratch test (UPSTREAM-DELTA-REVIEW-20261216), run inside the qrexec-emu
# container against the merged main (a2cc57b) and the base (12fc331).
# Our 15 Dec case for #274: a copy-out destination the builder cannot write
# (a read-only bind mount when running as root, mode 0555 otherwise).
# Before #276 the failure came from qfile-unpacker, as an ExecutorError, and
# run() removed the disposable. The assertions encode that behaviour, so a
# failure of this test on merged main is the regression, not a harness error.
import os
import subprocess
import tempfile
from pathlib import Path

from qubesbuilder.executors import ExecutorError
from qubesbuilder.executors.qubes import LinuxQubesExecutor

LOG = Path("/tmp/qrexec-emu.log")


def admin_calls():
    return [
        line.split()[1]
        for line in LOG.read_text().splitlines()
        if len(line.split()) > 1 and line.split()[1].startswith("admin.")
    ]


def test_qubes_copy_out_unwritable_destination():
    executor = LinuxQubesExecutor("builder-dvm")
    builder_dir = executor.get_builder_dir()
    with tempfile.TemporaryDirectory() as temp_dir:
        dst = Path(temp_dir) / "dst"
        dst.mkdir(mode=0o555)
        if os.getuid() == 0:
            subprocess.run(["mount", "--bind", dst, dst], check=True)
            subprocess.run(["mount", "-o", "remount,bind,ro", dst], check=True)
        LOG.write_text("")
        cmd = [
            f"mkdir -p {builder_dir}/titi",
            f"echo titi > {builder_dir}/titi/file",
        ]
        raised = None
        try:
            executor.run(cmd, copy_out=[(builder_dir / "titi", dst)])
        except Exception as e:
            raised = e
        calls = admin_calls()
        entries = sorted(p.name for p in dst.iterdir())
        if os.getuid() == 0:
            subprocess.run(["umount", dst], check=True)
        print(f"RESULT raised={type(raised).__name__}: {raised}")
        print(f"RESULT admin calls after the failure: {calls}")
        print(f"RESULT dst entries: {entries}")
        assert raised is not None
        assert isinstance(raised, ExecutorError), f"{type(raised).__name__}: {raised}"
        assert "admin.vm.Kill" in calls or "admin.vm.Remove" in calls
