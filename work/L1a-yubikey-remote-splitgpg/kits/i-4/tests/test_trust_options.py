#!/usr/bin/python3
#
# The Qubes OS Project, https://www.qubes-os.org/
#
# Copyright (C) 2026  faycalbaklouti <faycalbaklouti@users.noreply.github.com>
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
"""Tests for the trust options that clients can pass to the backend.

The tests run gpg-server with the real gpg and a temporary backend
GNUPGHOME, without Qubes.  A request goes either through gpg-client, with
QREXEC_CLIENT_PATH pointing to a stub that starts gpg-server, or straight
to gpg-server, the way a client that skips gpg-client's checks can send
it.  Run them with "make -C src check".
"""

import os
import re
import shlex
import shutil
import struct
import subprocess
import tempfile
import unittest

SRCDIR = os.path.dirname(os.path.abspath(__file__))
GPG = shutil.which("gpg")
ENV = dict(os.environ, LC_ALL="C")
COMMAND_MAX_LEN = 1024  # gpg-common.h
FRAME = struct.Struct("=iI")  # struct header in multiplex.h


def gpg(homedir, *args, stdin=None):
    """Run gpg directly on homedir, as the owner of the backend does."""
    return subprocess.run(
        [GPG, "--homedir", homedir, "--batch", "--no-tty", *args],
        input=stdin, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        env=ENV, check=True).stdout


def stop_gpg_agent(homedir):
    """Stop the gpg-agent of homedir and remove its socket directory."""
    socketdir = subprocess.run(
        ["gpgconf", "--homedir", homedir, "--list-dirs", "socketdir"],
        stdout=subprocess.PIPE, env=ENV, check=True).stdout.decode().strip()
    subprocess.run(["gpgconf", "--homedir", homedir, "--kill", "all"],
                   env=ENV, check=True)
    # the agent leaves its (now empty) directory below /run/user behind
    if (os.path.commonpath([socketdir, homedir]) != homedir and
            os.path.isdir(socketdir)):
        os.rmdir(socketdir)


class TC_TrustOptions(unittest.TestCase):
    """Requests with trust options against a temporary backend."""

    @classmethod
    def setUpClass(cls):
        cls.tmpdir = tempfile.mkdtemp(prefix="split-gpg-test.")
        cls.addClassCleanup(shutil.rmtree, cls.tmpdir)
        cls.template = os.path.join(cls.tmpdir, "backend")
        third_party = os.path.join(cls.tmpdir, "third-party")
        for homedir, uid in ((cls.template, "Backend <backend@example.org>"),
                             (third_party, "Third <third@example.org>")):
            os.mkdir(homedir, 0o700)
            cls.addClassCleanup(stop_gpg_agent, homedir)
            gpg(homedir, "--pinentry-mode", "loopback", "--passphrase", "",
                "--quick-gen-key", uid, "ed25519", "sign", "never")
        listing = gpg(third_party, "--with-colons", "--list-keys").decode()
        cls.fpr = next(line.split(":")[9] for line in listing.splitlines()
                       if line.startswith("fpr:"))
        gpg(cls.template, "--import", stdin=gpg(third_party, "--export"))
        recipient = os.path.join(cls.tmpdir, "recipient")
        os.mkdir(recipient, 0o700)
        cls.addClassCleanup(stop_gpg_agent, recipient)
        gpg(recipient, "--pinentry-mode", "loopback", "--passphrase", "",
            "--quick-gen-key", "Recipient <recipient@example.org>",
            "default", "default", "never")
        listing = gpg(recipient, "--with-colons", "--list-keys").decode()
        cls.recipient = next(line.split(":")[9] for line in listing.splitlines()
                             if line.startswith("fpr:"))
        gpg(cls.template, "--import", stdin=gpg(recipient, "--export"))
        cls.signed = gpg(third_party, "--clearsign", stdin=b"message\n")
        # update the trustdb after the import, as the owner's next
        # request would
        gpg(cls.template, "--check-trustdb")
        cls.stub = os.path.join(cls.tmpdir, "qrexec-client-vm")
        with open(cls.stub, "w", encoding="utf-8") as stub:
            # called as: qrexec-client-vm <domain> qubes.Gpg
            stub.write('#!/bin/sh\nexec {} {} "$1"\n'.format(
                shlex.quote(os.path.join(SRCDIR, "gpg-server")),
                shlex.quote(GPG)))
        os.chmod(cls.stub, 0o755)
        # for requests that gpg-client must reject on its own: a stub that
        # reports it if gpg-client starts qrexec-client-vm anyway
        cls.no_backend = os.path.join(cls.tmpdir, "qrexec-client-vm-unused")
        with open(cls.no_backend, "w", encoding="utf-8") as stub:
            stub.write('#!/bin/sh\necho "backend contacted" >&2\nexit 99\n')
        os.chmod(cls.no_backend, 0o755)
        cls.bindir = os.path.join(cls.tmpdir, "bin")
        os.mkdir(cls.bindir)
        os.symlink(os.path.join(SRCDIR, "gpg-client"),
                   os.path.join(cls.bindir, "qubes-gpg-client"))

    def setUp(self):
        # each test gets its own copy of the backend GNUPGHOME
        self.backend = os.path.join(self.tmpdir, self._testMethodName)
        shutil.copytree(self.template, self.backend,
                        ignore=shutil.ignore_patterns("S.*"))

    def client(self, *args, stdin=b"", domain="client-b", stub=None):
        """Run gpg-client; the stub qrexec-client-vm starts gpg-server."""
        proc = subprocess.run(
            [os.path.join(SRCDIR, "gpg-client"), *args], input=stdin,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            env=dict(ENV, GNUPGHOME=self.backend, QUBES_GPG_DOMAIN=domain,
                     QREXEC_CLIENT_PATH=stub or self.stub), check=False)
        return proc.returncode, proc.stdout.decode(), proc.stderr.decode()

    def wrapper(self, *args, stdin=b""):
        """Run gpg-client-wrapper, which runs qubes-gpg-client from PATH."""
        proc = subprocess.run(
            [os.path.join(SRCDIR, "..", "gpg-client-wrapper"), *args],
            input=stdin, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            env=dict(ENV, GNUPGHOME=self.backend, QUBES_GPG_DOMAIN="client-b",
                     QREXEC_CLIENT_PATH=self.stub,
                     PATH=self.bindir + os.pathsep + ENV.get("PATH", "")),
            check=False)
        return proc.returncode, proc.stdout.decode(), proc.stderr.decode()

    def server(self, *args, domain="client-a"):
        """Send a request straight to gpg-server, without gpg-client.

        Returns the exit status and messages of gpg-server and the
        messages of gpg.
        """
        command = b"".join(b"\0" + arg.encode() for arg in args) + b"\0"
        request = (struct.pack("=I", len(command) - 1) +
                   command.ljust(COMMAND_MAX_LEN, b"\0") +
                   FRAME.pack(0, 0))  # end of gpg's stdin
        with tempfile.TemporaryFile() as errors, subprocess.Popen(
                [os.path.join(SRCDIR, "gpg-server"), GPG, domain],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=errors,
                env=dict(ENV, GNUPGHOME=self.backend)) as proc:
            proc.stdin.write(request)
            proc.stdin.flush()
            # gpg-server exits when its input ends, so keep it open
            # until gpg-server is done
            output = proc.stdout.read()
            proc.stdin.close()
            proc.wait()
            errors.seek(0)
            server_errors = errors.read().decode()
        gpg_errors = b""
        while output:
            fd_num, length = FRAME.unpack_from(output)
            if fd_num == 1:  # gpg's stderr
                gpg_errors += output[FRAME.size:FRAME.size + length]
            output = output[FRAME.size + length:]
        return proc.returncode, server_errors, gpg_errors.decode()

    def trust(self):
        """TRUST_ status of a later --verify of the third-party message."""
        status, out, err = self.client("--status-fd", "1", "--verify",
                                       stdin=self.signed)
        found = re.findall(r"^\[GNUPG:\] (TRUST_[A-Z]+)", out, re.M)
        return found[0] if found else "exit {}: {}".format(status, err)

    def assert_rejected(self, args, message, later_state, expected,
                        via_client=False):
        """The backend must reject args and later_state() stay expected."""
        if via_client:
            status, _, errors = self.client(*args, domain="client-a",
                                            stub=self.no_backend)
            details = errors
        else:
            status, errors, details = self.server(*args)
        rejected = "rejected with " + repr(message)
        self.assertEqual(
            {"exit status": status,
             rejected: message in errors,
             "backend contacted": "backend contacted" in errors,
             "later request": later_state()},
            {"exit status": 1,
             rejected: True,
             "backend contacted": False,
             "later request": expected},
            details)

    def test_000_verify(self):
        """the third-party signature is good, but its key is not trusted"""
        status, out, err = self.client("--status-fd", "1", "--verify",
                                       stdin=self.signed)
        self.assertEqual(status, 0, err)
        self.assertIn("[GNUPG:] GOODSIG", out)
        self.assertEqual(self.trust(), "TRUST_UNDEFINED")

    def test_010_trusted_key(self):
        """--trusted-key would stay ultimately trusted in trustdb.gpg"""
        self.assert_rejected(
            ["--trusted-key", self.fpr, "-k"],
            "Forbidden option: --trusted-key", self.trust, "TRUST_UNDEFINED")

    def test_011_trusted_key_with_equals(self):
        """--trusted-key=KEY would stay ultimately trusted in trustdb.gpg"""
        self.assert_rejected(
            ["--trusted-key=" + self.fpr, "-k"],
            "Forbidden option: --trusted-key", self.trust, "TRUST_UNDEFINED")

    def test_012_trusted_key_via_client(self):
        """gpg-client rejects --trusted-key before contacting the backend"""
        self.assert_rejected(
            ["--trusted-key", self.fpr, "-k"],
            "Forbidden option: --trusted-key", self.trust, "TRUST_UNDEFINED",
            via_client=True)

    def test_013_sops_through_wrapper(self):
        """sops still encrypts through gpg-client-wrapper, storing no trust"""
        # the command line sops builds (getsops/sops pgp/keysource.go)
        status, out, err = self.wrapper(
            "--no-default-recipient", "--yes", "--encrypt", "-a",
            "-r", self.recipient, "--trusted-key", self.recipient[-16:],
            "--no-encrypt-to", stdin=b"secret\n")
        later, _, later_err = self.client(
            "--no-default-recipient", "--encrypt", "-a", "-r", self.recipient,
            "--no-encrypt-to", stdin=b"secret\n")
        self.assertEqual(
            {"exit status": status,
             "encrypted": "-----BEGIN PGP MESSAGE-----" in out,
             "later request without --trusted-key":
                 "refused" if later else "encrypted"},
            {"exit status": 0,
             "encrypted": True,
             "later request without --trusted-key": "refused"},
            err + later_err)


if __name__ == "__main__":
    unittest.main()
