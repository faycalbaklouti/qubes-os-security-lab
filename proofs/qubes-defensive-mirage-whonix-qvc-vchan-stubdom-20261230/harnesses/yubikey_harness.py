#!/usr/bin/env python3
"""Checks for qubes-app-yubikey bin/yk-auth.

Usage: REPO_DIR=<qubes-app-yubikey checkout> python3 yubikey_harness.py
"""
import hashlib
import hmac
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])


def make_exec(path, text):
    path.write_text(text)
    path.chmod(0o755)


def hotp_sha256(key, counter):
    digest = hmac.new(key, counter.to_bytes(8, "big"), hashlib.sha256).digest()
    offset = digest[-1] & 0x0F
    code = int.from_bytes(digest[offset:offset + 4], "big") & 0x7FFFFFFF
    return f"{code % 10**8:08d}"


class YkAuth(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        tmp = Path(self._tmp.name)
        self.cfg = tmp / "yk-keys"
        self.cfg.mkdir()
        bin_dir = tmp / "bin"
        bin_dir.mkdir()
        sock = tmp / "qubesd.sock"
        sock.write_text("")
        text = (REPO_DIR / "bin/yk-auth").read_text()
        text = text.replace(
            'CONFIG_DIR="$PREFIX/etc/qubes/yk-keys"', f'CONFIG_DIR="{self.cfg}"'
        ).replace("/run/qubesd.sock", str(sock))
        self.script = tmp / "yk-auth"
        make_exec(self.script, text)
        make_exec(bin_dir / "sudo", '#!/bin/sh\nexec "$@"\n')
        # qvm-run answers a NitroKey3 request with the OTP in MOCK_NK_OTP
        make_exec(bin_dir / "qvm-run", '#!/bin/sh\necho "$MOCK_NK_OTP"\n')
        self.env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}"}

    def auth(self, password=b"\0", otp="00000000"):
        return subprocess.run(
            ["bash", str(self.script)], input=password,
            env={**self.env, "MOCK_NK_OTP": otp}, capture_output=True,
        ).returncode

    def test_hashed_password_made_with_the_documented_command(self):
        text = (REPO_DIR / "etc/qubes/yk-keys/login-pass-hashed.hex").read_text()
        command = next(
            line.lstrip("# ") for line in text.splitlines()
            if "openssl dgst" in line
        )
        command = command.replace("PASSWORD", "CorrectPass")
        out = subprocess.check_output(["bash", "-c", command], text=True)
        (self.cfg / "login-pass-hashed.hex").write_text(out)
        self.nitrokey("JBSWY3DP")
        otp = hotp_sha256(b"Hello", 1)
        self.assertEqual(self.auth(b"WrongPass\0", otp), 1)
        self.assertEqual(self.auth(b"CorrectPass\0", otp), 0)

    def nitrokey(self, secret):
        (self.cfg / "nk-hotp-secret").write_text(secret + "\n")
        (self.cfg / "nk-hotp-counter").write_text("1\n")

    def test_valid_nitrokey_secret_authenticates(self):
        self.nitrokey("JBSWY3DP")  # base32 of "Hello"
        otp = hotp_sha256(b"Hello", 1)
        self.assertEqual(self.auth(otp=otp), 0)

    def test_corrupted_nitrokey_secret_is_rejected(self):
        self.nitrokey("JBSW!Y3DP")
        # the decoded prefix of the secret is 0x4865
        otp = hotp_sha256(bytes.fromhex("4865"), 1)
        self.assertEqual(self.auth(otp=otp), 1)


if __name__ == "__main__":
    unittest.main(verbosity=2)
