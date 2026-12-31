#!/usr/bin/env python3
"""Stop an AppVM on a file pool while its template runs.

Usage: destroy_snapshot.py TREE_DIR
TREE_DIR holds a checkout of qubes-core-admin.
"""
import os
import subprocess
import sys
import tempfile
import unittest

TREE = sys.argv.pop(1)
SCRIPT = os.path.join(TREE, "qubes-core-admin/linux/system-config/destroy-snapshot")

DMSETUP = """#!/bin/bash
echo "dmsetup $*" >> "$LOG"
last=${!#}
case " $* " in
  *" deps "*)
    case $last in
      *snapshot-fd00:10-fd00:20-fd00:30) echo "2 dependencies	: (dm-42) (loop9)";;
      *) echo "1 dependencies	: (loop8)";;
    esac;;
  *" -o name "*)
    case $last in
      */dm-42) echo "snapshot-fd00:10-fd00:20";;
    esac;;
  *" info "*) echo "Open count:        0";;
esac
"""


class DestroySnapshot(unittest.TestCase):
    def run_script(self, template_running):
        td = tempfile.mkdtemp()
        self.addCleanup(subprocess.run, ["rm", "-rf", td])
        mapper = os.path.join(td, "dev/mapper")
        os.makedirs(mapper)
        os.makedirs(os.path.join(td, "bin"))
        nodes = ["dev/mapper/snapshot-fd00:10-fd00:20-fd00:30", "dev/dm-42",
                 "dev/loop9"]
        if template_running:
            nodes.append("dev/mapper/origin-fd00:10")
        for name in nodes:
            open(os.path.join(td, name), "w").close()
        log = os.path.join(td, "log")
        for name, body in (("dmsetup", DMSETUP),
                           ("losetup", '#!/bin/bash\necho "losetup $*" >> "$LOG"\n')):
            path = os.path.join(td, "bin", name)
            with open(path, "w") as out:
                out.write(body)
            os.chmod(path, 0o755)
        with open(SCRIPT) as src:
            text = src.read()
        text = (text.replace("/dev/", td + "/dev/")
                .replace('[[ ! -b "$1" ]]', '[[ ! -e "$1" ]]')
                .replace('[[ -b "$dev" ]]', '[[ -e "$dev" ]]'))
        script = os.path.join(td, "destroy-snapshot")
        with open(script, "w") as out:
            out.write(text)
        env = {"PATH": os.path.join(td, "bin") + ":/usr/bin:/bin", "LOG": log}
        subprocess.run(["bash", script, nodes[0].replace("dev/", td + "/dev/")],
                       env=env, check=True)
        with open(log) as logfile:
            return [line.replace(td + "/", "") for line in logfile.read().splitlines()]

    def test_01_template_snapshot_kept_while_origin_runs(self):
        actions = self.run_script(template_running=True)
        self.assertIn("dmsetup remove --retry -- dev/mapper/snapshot-fd00:10-fd00:20-fd00:30", actions)
        self.assertIn("losetup -d dev/loop9", actions)
        self.assertNotIn("dmsetup remove --retry -- dev/dm-42", actions)

    def test_02_template_snapshot_removed_after_origin_is_gone(self):
        actions = self.run_script(template_running=False)
        self.assertIn("dmsetup remove --retry -- dev/dm-42", actions)
        self.assertIn("losetup -d dev/loop9", actions)


if __name__ == "__main__":
    unittest.main(verbosity=2)
