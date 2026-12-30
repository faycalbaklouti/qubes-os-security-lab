#!/usr/bin/env python3
"""Runs the real Makefile of qubes-python-lockfile (make get-sources) offline.
A curl stand-in in PATH records its arguments and copies a local file to the
output name. The scratch checkout gets a digest file made for the test
tarball.

REPO_DIR         checkout of qubes-python-lockfile
LOCKFILE_SDIST   lockfile-0.11.0.tar.gz (optional, else downloaded)
"""
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
import urllib.request

REPO = os.environ["REPO_DIR"]
NAME = "lockfile-0.11.0.tar.gz"
URL = ("https://files.pythonhosted.org/packages/source/l/lockfile/" + NAME)


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


class Makefile(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.mkdtemp(prefix="lockfile")
        self.checkout = self.work + "/checkout"
        shutil.copytree(REPO, self.checkout, ignore=shutil.ignore_patterns(".git"))
        os.mkdir(self.work + "/bin")
        self.served = self.work + "/served"
        self.args = self.work + "/curl-args"
        with open(self.work + "/bin/curl", "w") as f:
            f.write('#!/bin/bash\necho "$@" >> "%s"\n'
                    'while [ "$1" != -o ]; do shift; done\n'
                    'cp -- "%s" "$2"\n' % (self.args, self.served))
        os.chmod(self.work + "/bin/curl", 0o755)
        self.env = dict(os.environ, PATH=self.work + "/bin:" + os.environ["PATH"])

    def tearDown(self):
        shutil.rmtree(self.work, ignore_errors=True)

    def serve(self, content, pin=None):
        with open(self.served, "wb") as f:
            f.write(content)
        with open(self.checkout + "/" + NAME + ".sha256", "w") as f:
            f.write((pin or hashlib.sha256(content).hexdigest()) + "\n")

    def get_sources(self):
        return run(["make", "-C", self.checkout, "get-sources"], env=self.env)

    def test_tarball_that_matches_the_sha256_file_is_accepted(self):
        self.serve(b"genuine tarball\n")
        r = self.get_sources()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue(os.path.exists(self.checkout + "/" + NAME))

    def test_tarball_with_another_sha256_is_refused_and_not_kept(self):
        self.serve(b"modified tarball\n", pin=hashlib.sha256(b"genuine\n").hexdigest())
        r = self.get_sources()
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("Wrong SHA256 checksum", r.stdout + r.stderr)
        self.assertFalse(os.path.exists(self.checkout + "/" + NAME))

    def test_download_and_redirects_are_limited_to_https(self):
        self.serve(b"genuine tarball\n")
        self.get_sources()
        with open(self.args) as f:
            args = f.read()
        self.assertIn("--proto =https", args)
        self.assertIn("--proto-redir =https", args)

    def test_the_shipped_digest_is_the_sha256_of_the_published_tarball(self):
        tarball = os.environ.get("LOCKFILE_SDIST")
        if tarball:
            with open(tarball, "rb") as f:
                data = f.read()
        else:
            with urllib.request.urlopen(URL, timeout=60) as f:
                data = f.read()
        with open(REPO + "/" + NAME + ".sha256") as f:
            self.assertEqual(f.read().strip(), hashlib.sha256(data).hexdigest())


if __name__ == "__main__":
    unittest.main(verbosity=2)
