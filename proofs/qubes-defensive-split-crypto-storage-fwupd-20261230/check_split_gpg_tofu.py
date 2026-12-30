#!/usr/bin/env python3
"""Run a built split-gpg gpg-server against a real gpg and check that a client
cannot make it create tofu.db in the keyring, while the pgp model still works.

Usage: check_split_gpg_tofu.py PATH-TO-gpg-server
Exit status 0 only when every model behaves as expected.
"""
import os
import shutil
import struct
import subprocess
import sys
import tempfile


def payload(args, stdin_data):
    cmd = b"\x00" + b"".join(a.encode() + b"\x00" for a in args)
    cmd_len = len(cmd) - 1
    wire = struct.pack("=I", cmd_len) + cmd.ljust(1024, b"\x00")
    wire += struct.pack("=iI", 0, len(stdin_data)) + stdin_data
    wire += struct.pack("=iI", 0, 0)
    return wire


def run_server(server, home, args, stdin_data):
    # The server stops as soon as its input ends, so keep stdin open until it
    # has closed its output.
    proc = subprocess.Popen(
        [server, shutil.which("gpg"), "untrusted-vm"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=dict(os.environ, GNUPGHOME=home),
    )
    proc.stdin.write(payload(args, stdin_data))
    proc.stdin.flush()
    out = proc.stdout.read()
    proc.stdin.close()
    err = proc.stderr.read()
    return proc.wait(timeout=60), out, err


def gpg(home, *args, data=b""):
    return subprocess.run(
        ["gpg", "--homedir", home, "--batch", "--no-tty", *args],
        input=data, capture_output=True, check=True,
    ).stdout


def main():
    server = os.path.abspath(sys.argv[1])
    failures = 0
    tmp = tempfile.mkdtemp()
    try:
        sender = os.path.join(tmp, "sender")
        os.mkdir(sender, 0o700)
        gpg(sender, "--passphrase", "", "--quick-generate-key",
            "Sender <sender@example.org>", "ed25519", "sign", "never")
        pub = gpg(sender, "--export", "sender@example.org")
        signed = gpg(sender, "--clearsign", data=b"hello\n")
        for model, want_refused in (("tofu", True), ("tofu+pgp", True),
                                    ("TOFU", True), ("pgp", False)):
            vault = os.path.join(tmp, "vault-" + model.replace("+", "-"))
            os.mkdir(vault, 0o700)
            gpg(vault, "--import", data=pub)
            rc, out, err = run_server(
                server, vault, ["--trust-model=" + model, "--verify"], signed)
            made = os.path.exists(os.path.join(vault, "tofu.db"))
            refused = rc != 0 and b"Forbidden" in err + out
            ok = (not made and refused) if want_refused else (not made and rc == 0)
            print("trust model %-8s server exit %d, tofu.db created: %-5s -> %s" % (
                model, rc, made, "ok" if ok else "WRONG"))
            failures += 0 if ok else 1
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    sys.exit(1 if failures else 0)


main()
