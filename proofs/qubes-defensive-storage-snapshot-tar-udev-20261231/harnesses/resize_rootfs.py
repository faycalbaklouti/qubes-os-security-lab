#!/usr/bin/env python3
"""Resize the root volume while a qubes group member prepared /run/qubes.

The script runs with a stand-in for /run (root-owned, mode 755) that has a
group-writable run/qubes directory inside, like the real one. The stand-in
partprobe tries to rename and replace the wrapper directory as an
unprivileged user, as a qubes group member could do.

Usage: resize_rootfs.py TREE_DIR
TREE_DIR holds a checkout of qubes-core-agent-linux.
"""
import os
import subprocess
import sys
import tempfile
import unittest

TREE = sys.argv.pop(1)
SCRIPT = os.path.join(TREE, "qubes-core-agent-linux/qubes-rpc/resize-rootfs")

MOCKS = {
    "readlink": "#!/bin/sh\necho /dev/xvda3\n",
    "blockdev": """#!/bin/sh
case "$1" in
  --getro) echo 0;;
  --getsz) case "$2" in *3) echo 1878;; *) echo 99999;; esac;;
esac
""",
    "stat": '#!/bin/sh\n[ "$1" = -Lc ] && echo ca:3 || exec /usr/bin/stat "$@"\n',
    "sfdisk": """#!/bin/sh
case "$1" in
  -l) echo "/dev/xvda3 123 2000 1878 1G 83 Linux";;
  *) cat >/dev/null;;
esac
""",
    "udevadm": "#!/bin/sh\n",
    "blkid": "#!/bin/sh\necho ext4\n",
    "resize2fs": '#!/bin/sh\necho "resize2fs $*" >> "$LOG"\n',
    "partprobe": """#!/bin/sh
wrapper=${PATH%%:*}
echo "partprobe-from-bin dir-mode=$(stat -c %a "$wrapper")" >> "$LOG"
echo "wrapper-parent-mode=$(stat -c %a "$(dirname "$wrapper")")" >> "$LOG"
if [ "$(id -u)" -eq 0 ] && command -v setpriv >/dev/null; then
    as_member="setpriv --reuid=65534 --regid=65534 --clear-groups"
    $as_member mv "$wrapper" "$RUN_QUBES/aside" 2>/dev/null &&
        echo "member-renamed-wrapper" >> "$LOG"
    $as_member mkdir "$wrapper.new" 2>/dev/null &&
        echo "member-created-in-run" >> "$LOG"
fi
exit 0
""",
}


class ResizeRootfs(unittest.TestCase):
    def test_01_planted_files_in_run_qubes_are_not_used(self):
        td = tempfile.mkdtemp()
        self.addCleanup(subprocess.run, ["rm", "-rf", td])
        run_dir = os.path.join(td, "run")
        run_qubes = os.path.join(run_dir, "qubes")
        os.makedirs(os.path.join(td, "bin"))
        os.makedirs(run_qubes)
        os.chmod(td, 0o755)
        os.chmod(run_dir, 0o755)
        os.chmod(run_qubes, 0o775)
        log = os.path.join(td, "log")
        victim = os.path.join(td, "victim")
        with open(victim, "w") as out:
            out.write("keep me\n")
        os.symlink(victim, os.path.join(run_qubes, "udevadm"))
        planted = os.path.join(run_qubes, "partprobe")
        with open(planted, "w") as out:
            out.write('#!/bin/sh\necho planted-partprobe >> "$LOG"\n')
        os.chmod(planted, 0o755)
        for name, body in MOCKS.items():
            path = os.path.join(td, "bin", name)
            with open(path, "w") as out:
                out.write(body)
            os.chmod(path, 0o755)
        with open(os.path.join(td, "devices"), "w") as out:
            out.write("252 device-mapper\n")
        with open(SCRIPT) as src:
            text = src.read()
        text = (text.replace("/run/qubes-resize-rootfs", run_dir + "/qubes-resize-rootfs")
                .replace("/run/qubes/", run_qubes + "/")
                .replace("/proc/devices", os.path.join(td, "devices")))
        script = os.path.join(td, "resize-rootfs")
        with open(script, "w") as out:
            out.write(text)
        env = {"PATH": os.path.join(td, "bin") + ":/usr/bin:/bin", "LOG": log,
               "RUN_QUBES": run_qubes}
        subprocess.run(["sh", script], env=env, check=True, timeout=60)
        with open(log) as logfile:
            lines = logfile.read().splitlines()
        with open(victim) as vfile:
            self.assertEqual(vfile.read(), "keep me\n")
        self.assertNotIn("planted-partprobe", lines)
        self.assertIn("partprobe-from-bin dir-mode=700", lines)
        self.assertIn("wrapper-parent-mode=755", lines)
        self.assertNotIn("member-renamed-wrapper", lines)
        self.assertNotIn("member-created-in-run", lines)
        self.assertIn("resize2fs /dev/xvda3", lines)
        self.assertEqual(sorted(os.listdir(run_qubes)), ["partprobe", "udevadm"])
        self.assertEqual(
            [name for name in os.listdir(run_dir) if name != "qubes"], [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
