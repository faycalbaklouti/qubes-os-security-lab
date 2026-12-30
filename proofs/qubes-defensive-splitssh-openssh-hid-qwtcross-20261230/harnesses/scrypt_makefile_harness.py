#!/usr/bin/env python3
"""Runs the real Makefile of qubes-linux-scrypt offline.

A throwaway OpenPGP key stands in for the Tarsnap signing keys: it is put
into the scratch checkout as test-key-1.asc, which the Makefile imports like
the checked-in keys. FETCH_CMD, which the Makefile lets the caller set, copies
files from a local directory instead of using curl.

REPO_DIR  checkout of qubes-linux-scrypt
"""
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest

REPO = os.environ["REPO_DIR"]
NAME = "scrypt-1.3.3.tgz"


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


class MakefileTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.base = tempfile.mkdtemp(prefix="scrypt")
        cls.gnupg = cls.base + "/gnupg"
        os.mkdir(cls.gnupg, 0o700)
        env = dict(os.environ, GNUPGHOME=cls.gnupg)
        r = run(["gpg", "--batch", "--pinentry-mode", "loopback",
                 "--passphrase", "", "--quick-gen-key", "test@example.invalid",
                 "ed25519", "sign", "never"], env=env)
        assert r.returncode == 0, r.stderr
        r = run(["gpg", "--batch", "--armor", "--export", "test@example.invalid"],
                env=env)
        cls.pubkey = r.stdout

    @classmethod
    def tearDownClass(cls):
        run(["gpgconf", "--kill", "all"], env=dict(os.environ, GNUPGHOME=cls.gnupg))
        shutil.rmtree(cls.base, ignore_errors=True)

    def setUp(self):
        self.work = tempfile.mkdtemp(prefix="co", dir=self.base)
        self.checkout = self.work + "/checkout"
        shutil.copytree(REPO, self.checkout, ignore=shutil.ignore_patterns(".git"))
        with open(self.checkout + "/test-key-1.asc", "w") as f:
            f.write(self.pubkey)
        self.remote = self.work + "/remote"
        os.mkdir(self.remote)
        with open(self.work + "/fetch", "w") as f:
            f.write('#!/bin/sh\nout="$1"; shift 2\ncp -- "%s/${1##*/}" "$out"\n'
                    % self.remote)
        os.chmod(self.work + "/fetch", 0o755)
        self.env = dict(os.environ, GNUPGHOME=self.work + "/home")
        os.mkdir(self.work + "/home", 0o700)

    def tearDown(self):
        run(["gpgconf", "--kill", "all"], env=self.env)

    def publish(self, tarball, listed):
        """upload tarball with a signed list that names the hash `listed`"""
        with open(self.remote + "/" + NAME, "wb") as f:
            f.write(tarball)
        digest = hashlib.sha256(listed).hexdigest()
        text = "SHA256 (%s) = %s\n" % (NAME, digest)
        # the signing key is the one of setUpClass, not of the Makefile's keyring
        r = run(["gpg", "--batch", "--yes", "--clearsign", "-u",
                 "test@example.invalid", "-o",
                 self.remote + "/scrypt-sigs-1.3.3.asc"],
                input=text, env=dict(os.environ, GNUPGHOME=self.gnupg))
        self.assertEqual(r.returncode, 0, r.stderr)

    def pin(self, content):
        with open(self.checkout + "/%s.sha256" % NAME, "w") as f:
            f.write(hashlib.sha256(content).hexdigest() + "\n")

    def get_sources(self):
        return run(["make", "-C", self.checkout, "get-sources",
                    "FETCH_CMD=" + self.work + "/fetch"], env=self.env)

    def test_tarball_that_matches_signature_and_pin_is_accepted(self):
        tarball = b"genuine scrypt tarball\n"
        self.publish(tarball, tarball)
        self.pin(tarball)
        r = self.get_sources()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue(os.path.exists(self.checkout + "/" + NAME))

    def test_tarball_with_another_hash_than_the_pin_is_refused(self):
        signed = b"tarball the signed list names\n"
        pinned = b"tarball the repository pins\n"
        self.publish(signed, signed)
        self.pin(pinned)
        r = self.get_sources()
        self.assertNotEqual(r.returncode, 0, "accepted a tarball that is not the pinned one")
        self.assertFalse(os.path.exists(self.checkout + "/" + NAME))
        self.assertFalse(os.path.exists(self.checkout + "/downloads.UNTRUSTED"))

    def test_tarball_that_does_not_match_the_signed_list_is_refused(self):
        tarball = b"modified tarball\n"
        self.publish(tarball, b"another tarball\n")
        self.pin(tarball)
        r = self.get_sources()
        self.assertNotEqual(r.returncode, 0)
        self.assertFalse(os.path.exists(self.checkout + "/" + NAME))

    def test_changing_the_pin_makes_a_kept_tarball_be_checked_again(self):
        tarball = b"genuine scrypt tarball\n"
        self.publish(tarball, tarball)
        self.pin(tarball)
        self.assertEqual(self.get_sources().returncode, 0)
        self.pin(b"another tarball\n")
        os.utime(self.checkout + "/" + NAME + ".sha256", (2**31, 2**31))
        r = self.get_sources()
        self.assertNotEqual(r.returncode, 0, "a kept tarball was not checked against the new pin")

    def test_keyring_path_has_no_leading_space(self):
        for gnupghome in ("/some/gnupg", ""):
            env = dict(os.environ, HOME="/home/x")
            env.pop("GNUPGHOME", None)
            if gnupghome:
                env["GNUPGHOME"] = gnupghome
            r = run(["make", "-C", self.checkout, "--no-print-directory", "--eval",
                     "show: ; @echo '[$(keyring-file)]'", "show"], env=env)
            want = (gnupghome or "/home/x/.gnupg") + "/scrypt-trustedkeys.gpg"
            self.assertEqual(r.stdout.strip(), "[%s]" % want, r.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
