#!/usr/bin/env python3
"""Run bin/yk-auth of a checkout against stubbed qvm-run and sudo.

Usage: yk-auth-harness.py CHECKOUT
Prints one result line per scenario.
"""
import base64
import hashlib
import os
import stat
import subprocess
import sys
import tempfile

RAW_SECRET = b"123456789012345678"


def write_exec(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    os.chmod(path, os.stat(path).st_mode | stat.S_IXUSR)


def run_scenario(checkout, name, secret, hashed_hex, sudo_works,
                 saved_counter="1\n"):
    with tempfile.TemporaryDirectory(prefix="yk-auth.") as tmp:
        cfg = os.path.join(tmp, "etc/qubes/yk-keys")
        bin_dir = os.path.join(tmp, "bin")
        os.makedirs(cfg)
        os.makedirs(bin_dir)
        with open(os.path.join(checkout, "bin/yk-auth"), encoding="utf-8") as f:
            script = f.read().replace('PREFIX=""', 'PREFIX="%s"' % tmp)
        yk_auth = os.path.join(tmp, "yk-auth")
        write_exec(yk_auth, script)
        saved = os.path.join(cfg, "nk-hotp-counter")
        for fname, text in (
            ("nk-hotp-secret", secret + "\n"),
            ("nk-hotp-counter", saved_counter),
            ("login-pass-hashed.hex", hashed_hex),
        ):
            if text is None:
                continue
            with open(os.path.join(cfg, fname), "w", encoding="utf-8") as f:
                f.write(text)
        key_counter = os.path.join(tmp, "key_counter")
        with open(key_counter, "w", encoding="utf-8") as f:
            f.write("1")
        # the stub key releases a code and moves its own counter on
        write_exec(os.path.join(bin_dir, "qvm-run"), "\n".join([
            "#!/usr/bin/env python3",
            "import hashlib, hmac, struct",
            "c = int(open(%r).read())" % key_counter,
            "open(%r, 'w').write(str(c + 1))" % key_counter,
            "d = hmac.new(%r, struct.pack('>Q', c), hashlib.sha256).digest()" % RAW_SECRET,
            "o = d[-1] & 0x0f",
            "print('%08d' % ((struct.unpack('>I', d[o:o+4])[0] & 0x7fffffff) % 10**8))",
            ""]))
        if sudo_works:
            sudo = "#!/bin/sh\nif [ \"$1\" = -n ]; then shift; fi\nexec \"$@\"\n"
        else:
            sudo = "#!/bin/sh\necho 'sudo: a terminal is required' >&2\nexit 1\n"
        write_exec(os.path.join(bin_dir, "sudo"), sudo)
        env = dict(os.environ, PATH=bin_dir + ":" + os.environ["PATH"],
                   YKAUTH_REXEC="1")
        res = subprocess.run(["/bin/bash", yk_auth], input="anypassword",
                             env=env, capture_output=True, text=True,
                             check=False)
        with open(key_counter, encoding="utf-8") as f:
            key_value = f.read().strip()
        saved_value = "missing"
        if os.path.exists(saved):
            with open(saved, encoding="utf-8") as f:
                saved_value = f.read().strip()
        print("%s: exit=%d key_counter=%s saved_counter=%s" % (
            name, res.returncode, key_value, saved_value))


def main():
    checkout = os.path.abspath(sys.argv[1])
    padded = base64.b32encode(RAW_SECRET).decode("ascii")
    unpadded = padded.rstrip("=")
    run_scenario(checkout, "padded secret", padded, "", True)
    run_scenario(checkout, "unpadded secret", unpadded, "", True)
    run_scenario(checkout, "blank line with spaces in hashed password file",
                 padded, "# comment\n   \n", True)
    run_scenario(checkout, "sudo cannot write the counter", padded, "", False)
    run_scenario(checkout, "no saved counter yet", padded, "", True,
                 saved_counter=None)
    right = hashlib.sha1(b"anypassword").hexdigest()
    run_scenario(checkout, "matching password hash", padded,
                 "# comment\n%s\n" % right, True)
    run_scenario(checkout, "other password hash", padded,
                 "# comment\n%s\n" % ("0" * 40), True)


main()
