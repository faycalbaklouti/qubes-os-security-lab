#!/usr/bin/env python3
"""Cache and remove the slaves of a device mapper device.

Usage: udev_block_remove.py TREE_DIR
TREE_DIR holds a checkout of qubes-linux-utils.

The scripts run with stand-in directories for /run/qubes-block-slaves and
/run/qubes. The second one is writable by group qubes, so a member can plant
files there. Planted files are used only by the unfixed scripts.
"""
import os
import subprocess
import sys
import tempfile
import unittest

TREE = sys.argv.pop(1)
REMOVE = os.path.join(TREE, "qubes-linux-utils/udev/udev-block-remove")
ADD = os.path.join(TREE, "qubes-linux-utils/udev/udev-block-add-change")
TOOLS = {
    "qubesdb-rm": "#!/bin/sh\n",
    "qubesdb-write": "#!/bin/sh\n",
    "udevadm": '#!/bin/sh\necho "udevadm $*" >> "$LOG"\n',
    # the stand-in drops owner options, which need root
    "install": '#!/bin/sh\nfor last; do :; done\nexec /usr/bin/install -d -m 0755 "$last"\n',
}


class Base(unittest.TestCase):
    def setUp(self):
        self.td = tempfile.mkdtemp()
        self.addCleanup(subprocess.run, ["rm", "-rf", self.td])
        self.cache_dir = os.path.join(self.td, "run", "qubes-block-slaves")
        self.run_qubes = os.path.join(self.td, "run", "qubes")
        os.makedirs(os.path.join(self.td, "bin"))
        os.makedirs(self.run_qubes)
        self.log = os.path.join(self.td, "log")
        for name, body in TOOLS.items():
            path = os.path.join(self.td, "bin", name)
            with open(path, "w") as out:
                out.write(body)
            os.chmod(path, 0o755)

    def patched(self, source, name):
        with open(source) as src:
            text = src.read()
        text = (text.replace("/run/qubes-block-slaves", self.cache_dir)
                .replace("/run/qubes/", self.run_qubes + "/"))
        path = os.path.join(self.td, name)
        with open(path, "w") as out:
            out.write(text)
        return path

    def env(self, **extra):
        env = {"PATH": os.path.join(self.td, "bin") + ":/usr/bin:/bin",
               "LOG": self.log, "DEVNAME": "/dev/dm-0"}
        env.update(extra)
        return env

    def triggered(self):
        if not os.path.exists(self.log):
            return []
        with open(self.log) as logfile:
            return logfile.read().splitlines()


class UdevBlockRemove(Base):
    def run_remove(self):
        script = self.patched(REMOVE, "udev-block-remove")
        subprocess.run(["sh", script], env=self.env(), check=True, timeout=10)

    def test_01_only_plain_device_names_are_triggered(self):
        os.makedirs(self.cache_dir)
        cache = os.path.join(self.cache_dir, "block-slave-cache-dm-0")
        with open(cache, "w") as out:
            out.write("sda\n../../devices/pci0000:00/0000:00:14.0\n.hidden\n"
                      "sd b\nsdb\n")
        self.run_remove()
        self.assertEqual(self.triggered(),
                         ["udevadm trigger /sys/class/block/sda",
                          "udevadm trigger /sys/class/block/sdb"])
        self.assertFalse(os.path.exists(cache))

    def test_02_fifo_in_the_cache_path_does_not_hang(self):
        # A qubes group member planted a FIFO in the old, writable directory.
        # Opening it for reading would block forever.
        for directory in (self.cache_dir, self.run_qubes):
            os.makedirs(directory, exist_ok=True)
            os.mkfifo(os.path.join(directory, "block-slave-cache-dm-0"))
        self.run_remove()
        self.assertEqual(self.triggered(), [])

    def test_03_symlink_in_the_cache_path_is_not_read(self):
        secret = os.path.join(self.td, "secret")
        with open(secret, "w") as out:
            out.write("sda\n")
        for directory in (self.cache_dir, self.run_qubes):
            os.makedirs(directory, exist_ok=True)
            os.symlink(secret, os.path.join(directory,
                                            "block-slave-cache-dm-0"))
        self.run_remove()
        self.assertEqual(self.triggered(), [])

    def test_04_device_name_with_a_slash_is_ignored(self):
        os.makedirs(self.cache_dir)
        os.makedirs(os.path.join(self.cache_dir, "block-slave-cache-x"))
        with open(os.path.join(self.cache_dir, "block-slave-cache-x", "y"),
                  "w") as out:
            out.write("sda\n")
        script = self.patched(REMOVE, "udev-block-remove")
        subprocess.run(["sh", script], env=self.env(DEVNAME="/dev/x/y"),
                       check=True, timeout=10)
        self.assertEqual(self.triggered(), [])


class UdevBlockAddChange(Base):
    """Run the block of udev-block-add-change that writes the slave cache."""

    def run_cache_block(self, name="dm-0"):
        with open(ADD) as src:
            text = src.read()
        start = text.index("# cache slave devices for remove event")
        end = text.index("# then take care of this device:")
        slaves = os.path.join(self.td, "sys", "slaves")
        os.makedirs(slaves, exist_ok=True)
        for slave in ("sda", "sdb"):
            os.makedirs(os.path.join(slaves, slave), exist_ok=True)
        block = (text[start:end].replace("/sys$DEVPATH", self.td + "/sys")
                 .replace("/run/qubes-block-slaves", self.cache_dir))
        script = os.path.join(self.td, "cache-block")
        with open(script, "w") as out:
            out.write("#!/bin/bash\n" + block)
        subprocess.run(["bash", script], timeout=10, check=True,
                       env=self.env(NAME=name, DM_NAME="vg-root"))

    def test_01_cache_is_written_outside_run_qubes(self):
        self.run_cache_block()
        cache = os.path.join(self.cache_dir, "block-slave-cache-dm-0")
        with open(cache) as cachefile:
            self.assertEqual(cachefile.read().split(), ["sda", "sdb"])
        self.assertEqual(sorted(os.listdir(self.cache_dir)),
                         ["block-slave-cache-dm-0"])
        self.assertEqual(os.listdir(self.run_qubes), [])

    def test_02_symlink_in_the_cache_path_is_not_followed(self):
        os.makedirs(self.cache_dir)
        victim = os.path.join(self.td, "victim")
        with open(victim, "w") as out:
            out.write("keep me\n")
        for directory in (self.cache_dir, self.run_qubes):
            os.makedirs(directory, exist_ok=True)
            os.symlink(victim, os.path.join(directory,
                                            "block-slave-cache-dm-0"))
        self.run_cache_block()
        with open(victim) as victimfile:
            self.assertEqual(victimfile.read(), "keep me\n")

    def test_03_device_name_with_a_slash_is_not_cached(self):
        self.run_cache_block(name="x/../y")
        self.assertEqual(os.listdir(self.run_qubes), [])
        self.assertFalse(os.path.exists(self.cache_dir)
                         and os.listdir(self.cache_dir))


if __name__ == "__main__":
    unittest.main(verbosity=2)
