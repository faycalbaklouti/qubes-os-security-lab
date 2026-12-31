#!/usr/bin/python3
"""Checks that qubes-auto-keyring follows changes of the secret subkeys of the
source keyring, with real GnuPG in a temporary home.

usage: keyboxd-subkeys.py CHECKOUT
  CHECKOUT is a checkout of qubes-app-linux-split-gpg2. It is only read.

load_config() keeps qubes-auto-keyring when the source keyring was not
modified after it. In the default keybox mode, gpg changes the home directory
whenever it changes a key. With keyboxd (use-keyboxd in common.conf) it changes
only private-keys-v1.d and public-keys.d. Cases:
  - keybox: a deleted secret subkey is gone after the next load
  - keyboxd: a deleted secret subkey is gone after the next load
  - keyboxd: a new secret subkey is there after the next load
The keyboxd cases are skipped when GnuPG has no keyboxd.
Exit status: 0 if every case passes, 1 otherwise.
"""
import configparser
import os
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, sys.argv[1])
from splitgpg2 import GpgServer  # pylint: disable=wrong-import-position


def run_gpg(home, *args):
    env = dict(os.environ, GNUPGHOME=home, LC_ALL="C")
    return subprocess.run(
        ("gpg", "--batch", "--yes", "--pinentry-mode", "loopback",
         "--passphrase", "") + args,
        check=True, capture_output=True, text=True, env=env).stdout


def secret_subkeys(home):
    """Fingerprints and keygrips of the secret subkeys, in the order of gpg."""
    rows = [line.split(":") for line in run_gpg(
        home, "--with-colons", "--with-keygrip", "--list-secret-keys").splitlines()]
    return [(rows[i + 1][9], rows[i + 2][9])
            for i, row in enumerate(rows) if row[0] == "ssb"]


def load(home):
    """Run load_config() and return the key files in qubes-auto-keyring."""
    config = configparser.ConfigParser()
    config.read_dict({"DEFAULT": {"gnupghome": home}})
    GpgServer(None, None, "testvm").load_config(config["DEFAULT"])
    return os.listdir(os.path.join(home, "qubes-auto-keyring", "private-keys-v1.d"))


def new_home(parent, keyboxd):
    home = tempfile.mkdtemp(dir=parent)
    if keyboxd:
        with open(os.path.join(home, "common.conf"), "w", encoding="utf-8") as conf:
            conf.write("use-keyboxd\n")
    run_gpg(home, "--quick-gen-key", "test@localhost", "rsa2048", "sign", "never")
    fpr = [line.split(":")[9] for line in run_gpg(
        home, "--with-colons", "--list-keys").splitlines() if line.startswith("fpr:")][0]
    run_gpg(home, "--quick-add-key", fpr, "rsa2048", "sign", "never")
    return home, fpr


def kill_agents(home):
    for path in (home, home + "/qubes-auto-keyring"):
        subprocess.run(["gpgconf", "--kill", "all"], check=False, capture_output=True,
                       env=dict(os.environ, GNUPGHOME=path))


def case_delete(parent, keyboxd):
    home, _ = new_home(parent, keyboxd)
    try:
        (fpr, grip), = secret_subkeys(home)
        assert grip + ".key" in load(home), "the subkey was not exported"
        # a modification time has the resolution of the kernel clock
        time.sleep(0.05)
        run_gpg(home, "--delete-secret-keys", fpr + "!")
        return grip + ".key" not in load(home)
    finally:
        kill_agents(home)


def case_add(parent):
    home, fpr = new_home(parent, True)
    try:
        load(home)
        time.sleep(0.05)
        run_gpg(home, "--quick-add-key", fpr, "rsa2048", "encr", "never")
        (_, _), (_, grip) = secret_subkeys(home)
        return grip + ".key" in load(home)
    finally:
        kill_agents(home)


def main():
    has_keyboxd = "keyboxd:" in subprocess.run(
        ["gpgconf", "--list-components"], capture_output=True, text=True,
        check=False).stdout
    cases = [("keybox: a deleted secret subkey is gone after the next load",
              lambda parent: case_delete(parent, False))]
    if has_keyboxd:
        cases += [
            ("keyboxd: a deleted secret subkey is gone after the next load",
             lambda parent: case_delete(parent, True)),
            ("keyboxd: a new secret subkey is there after the next load", case_add),
        ]
    else:
        print("SKIP keyboxd cases: GnuPG has no keyboxd")
    failures = 0
    with tempfile.TemporaryDirectory() as parent:
        for name, case in cases:
            ok = case(parent)
            print(("PASS " if ok else "FAIL ") + name)
            failures += not ok
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
