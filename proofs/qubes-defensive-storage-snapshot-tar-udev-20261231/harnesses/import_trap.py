#!/usr/bin/env python3
"""Cut an admin.vm.volume.Import call short, and run a normal one.

Usage: import_trap.py TREE_DIR
TREE_DIR holds a checkout of qubes-core-admin.
"""
import os
import signal
import subprocess
import sys
import tempfile
import time
import unittest

TREE = sys.argv.pop(1)
SCRIPT = os.path.join(TREE, "qubes-core-admin/qubes-rpc/admin.vm.volume.Import")

QUERY = """#!/bin/bash
echo "qubesd-query $*" >> "$LOG"
case "$*" in
  *ImportBegin*) printf '0\\0%s %s\\0' 5 /dev/null;;
  *ImportEnd*) echo "status: $(cat)" >> "$LOG"; printf '0\\0';;
esac
"""


class ImportRpc(unittest.TestCase):
    def setUp(self):
        self.td = tempfile.mkdtemp()
        self.addCleanup(subprocess.run, ["rm", "-rf", self.td])
        os.makedirs(os.path.join(self.td, "bin"))
        self.log = os.path.join(self.td, "log")
        open(self.log, "w").close()
        self.env = {"PATH": os.path.join(self.td, "bin") + ":/usr/bin:/bin",
                    "LOG": self.log,
                    "QREXEC_REMOTE_DOMAIN": "work",
                    "QREXEC_REQUESTED_TARGET": "vm1",
                    "TMPDIR": self.td}
        self.mock("qubesd-query", QUERY)

    def mock(self, name, body):
        path = os.path.join(self.td, "bin", name)
        with open(path, "w") as out:
            out.write(body)
        os.chmod(path, 0o755)

    def log_lines(self):
        with open(self.log) as logfile:
            return logfile.read().splitlines()

    def test_01_import_cut_short_is_reported_to_qubesd(self):
        self.mock("sudo", "#!/bin/bash\nsleep 10 & wait\n")
        proc = subprocess.Popen(["bash", SCRIPT, "private"], env=self.env,
                                stdin=subprocess.PIPE)
        self.addCleanup(proc.stdin.close)
        deadline = time.monotonic() + 30
        while not any("ImportBegin" in line for line in self.log_lines()):
            self.assertLess(time.monotonic(), deadline)
            time.sleep(0.05)
        # give bash time to start the data copy
        deadline = time.monotonic() + 30
        while subprocess.run(["pgrep", "-P", str(proc.pid)], capture_output=True
                             ).returncode != 0 or not os.path.exists(
                os.path.join(self.td, "bin", "sudo")):
            self.assertLess(time.monotonic(), deadline)
            time.sleep(0.05)
        proc.send_signal(signal.SIGTERM)
        proc.wait(timeout=30)
        ends = [line for line in self.log_lines() if "ImportEnd" in line]
        self.assertEqual(len(ends), 1, self.log_lines())
        self.assertIn("status: fail", "\n".join(self.log_lines()))

    def test_02_normal_import_reports_success_once(self):
        self.mock("sudo", "#!/bin/bash\necho '5 bytes (5 B) copied' >&2\n")
        subprocess.run(["bash", SCRIPT, "private"], env=self.env, check=True,
                       stdin=subprocess.DEVNULL)
        lines = self.log_lines()
        self.assertEqual(len([l for l in lines if "ImportEnd" in l]), 1, lines)
        self.assertIn("status: ok", lines)


if __name__ == "__main__":
    unittest.main(verbosity=2)
