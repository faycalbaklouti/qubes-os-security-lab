#!/usr/bin/env python3
"""Applies the patch series of qubes-python-u2flib-host to the real
python-u2flib-host 3.0.3 sources and tests the HID write loop and the device
table of the result, with a stand-in for the hid module.

REPO_DIR   checkout of qubes-python-u2flib-host
U2F_SDIST  python-u2flib-host-3.0.3.tar.gz (optional, else downloaded and
           checked against the .sha256 of the repository)
"""
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import types
import unittest
import urllib.request

REPO = os.environ["REPO_DIR"]
URL = ("https://files.pythonhosted.org/packages/source/p/python-u2flib-host/"
       "python-u2flib-host-3.0.3.tar.gz")


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


class Handle:
    def close(self):
        pass


class Series(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = tempfile.mkdtemp(prefix="u2f")
        tarball = os.environ.get("U2F_SDIST")
        if not tarball:
            tarball = cls.work + "/sdist.tar.gz"
            urllib.request.urlretrieve(URL, tarball)
        with open(tarball, "rb") as f:
            digest = hashlib.sha256(f.read()).hexdigest()
        with open(REPO + "/python-u2flib-host-3.0.3.tar.gz.sha256") as f:
            assert f.read().split()[0] == digest, "sdist does not match the pin"
        run(["tar", "xzf", tarball, "-C", cls.work])
        cls.src = cls.work + "/python-u2flib-host-3.0.3"
        with open(REPO + "/python3-u2flib-host.spec.in") as f:
            cls.spec = f.read()
        for name in re.findall(r"^Patch\d+:\s*(\S+)", cls.spec, re.M):
            r = run(["patch", "-p1", "--fuzz=0", "--no-backup-if-mismatch",
                     "--silent", "-i", os.path.join(REPO, name)], cwd=cls.src)
            assert r.returncode == 0, "%s: %s%s" % (name, r.stdout, r.stderr)
        fake = types.ModuleType("hid")
        fake.enumerate = lambda: []
        sys.modules["hid"] = fake
        sys.path.insert(0, cls.src)
        from u2flib_host import hid_transport
        cls.hid_transport = hid_transport

    @classmethod
    def tearDownClass(cls):
        sys.path.remove(cls.src)
        shutil.rmtree(cls.work, ignore_errors=True)

    def device(self, handle):
        dev = self.hid_transport.HIDDevice.__new__(self.hid_transport.HIDDevice)
        dev.handle = handle
        return dev

    def test_complete_write_does_not_sleep(self):
        class Writer(Handle):
            def write(self, data):
                return len(data)
        sleeps = []
        ht = self.hid_transport
        orig = ht.sleep
        ht.sleep = sleeps.append
        try:
            self.device(Writer())._write_to_device([0] * 65)
        finally:
            ht.sleep = orig
        self.assertEqual(sleeps, [])

    def test_short_write_is_retried_after_a_pause(self):
        class Writer(Handle):
            calls = 0

            def write(self, data):
                self.calls += 1
                return 0 if self.calls < 3 else len(data)
        sleeps = []
        ht = self.hid_transport
        orig = ht.sleep
        ht.sleep = sleeps.append
        handle = Writer()
        try:
            self.device(handle)._write_to_device([0] * 65)
        finally:
            ht.sleep = orig
        self.assertEqual((handle.calls, sleeps), (3, [0.025, 0.025]))

    def test_timeout_follows_the_monotonic_clock(self):
        class Writer(Handle):
            def write(self, data):
                return -1
        ht = self.hid_transport
        wall, mono = [1000.0], [50.0]

        def sleep(seconds):
            mono[0] += 1.0
            if mono[0] > 100.0:
                self.fail("no timeout after 50 retries")
        saved = (ht.sleep, getattr(ht, "monotonic", None), ht.time)
        ht.time = lambda: wall.__setitem__(0, wall[0] - 3600.0) or wall[0]
        ht.monotonic = lambda: mono[0]
        ht.sleep = sleep
        try:
            with self.assertRaises(ht.exc.DeviceError):
                self.device(Writer())._write_to_device([0] * 65, timeout=2.0)
        finally:
            ht.sleep, ht.monotonic, ht.time = saved
        self.assertLessEqual(mono[0], 54.0)

    def test_the_tests_of_the_library_still_pass(self):
        stub = self.work + "/stub"
        os.mkdir(stub)
        with open(stub + "/hid.py", "w") as f:
            f.write("def enumerate():\n    return []\n")
        r = run([sys.executable, "-m", "unittest", "discover", "-s", "test",
                 "-p", "test_hid_transport.py"], cwd=self.src,
                env=dict(os.environ, PYTHONPATH=stub + ":" + self.src))
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_every_device_id_is_listed_once(self):
        devices = self.hid_transport.DEVICES
        self.assertEqual(len(devices), len(set(devices)))

    def test_the_spec_names_a_license(self):
        self.assertNotRegex(self.spec, r"(?m)^License:\s*None\s*$")
        self.assertRegex(self.spec, r"(?m)^License:\s*BSD-2-Clause\s*$")


if __name__ == "__main__":
    unittest.main(verbosity=2)
