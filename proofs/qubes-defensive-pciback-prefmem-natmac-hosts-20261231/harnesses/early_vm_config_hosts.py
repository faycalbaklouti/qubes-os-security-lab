#!/usr/bin/env python3
"""Run the real qubes-early-vm-config.sh on several /etc/hosts layouts.

Usage: early_vm_config_hosts.py TREE

TREE holds qubes-core-agent-linux. The script runs with stand-ins for the Qubes
init functions, qubesdb-read and hostname, and every path below /etc, /rw, /proc
and /usr/bin is moved into a scratch directory. Exit code 1 means a "localhost"
name was lost, 0 means every layout came out as expected, 2 means a layout
that must not change did change.
"""
import os
import subprocess
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
script = os.path.join(
    tree, "qubes-core-agent-linux/vm-systemd/qubes-early-vm-config.sh"
)
NAME = "work"

CASES = {
    # Arch and minimal templates: one name per line.
    "two columns": (
        False,
        "127.0.0.1\tlocalhost\n::1\t\tlocalhost\n",
        "127.0.0.1\tlocalhost work\n::1\t\tlocalhost work\n",
    ),
    # Fedora: the name replaces the last alias, as before.
    "fedora aliases": (
        False,
        "127.0.0.1   localhost localhost.localdomain localhost4\n"
        "::1         localhost localhost.localdomain localhost6\n",
        "127.0.0.1   localhost localhost.localdomain work\n"
        "::1         localhost localhost.localdomain work\n",
    ),
    # Debian: the 127.0.1.1 line carries the host name.
    "debian": (
        True,
        "127.0.0.1\tlocalhost\n127.0.1.1\told\n::1\tlocalhost ip6-loopback\n",
        "127.0.0.1\tlocalhost\n127.0.1.1\twork\n::1\tlocalhost work\n",
    ),
}


def run_script(work, debian, hosts):
    etc = os.path.join(work, "etc")
    os.makedirs(etc, exist_ok=True)
    for name in os.listdir(etc):
        os.unlink(os.path.join(etc, name))
    with open(os.path.join(etc, "hosts"), "w", encoding="ascii") as out:
        out.write(hosts)
    if debian:
        with open(os.path.join(etc, "debian_version"), "w") as out:
            out.write("12\n")

    with open(script, encoding="utf-8") as src:
        text = src.read()
    text = text.replace("/usr/lib/qubes/init/functions",
                        os.path.join(work, "functions"))
    for path in ("/etc/", "/rw/", "/proc/"):
        text = text.replace(path, work + path)
    text = text.replace("/usr/bin/hostname", os.path.join(work, "bin/hostname"))
    patched = os.path.join(work, "early.sh")
    with open(patched, "w", encoding="utf-8") as out:
        out.write(text)
    result = subprocess.run(
        ["bash", patched],
        env=dict(os.environ, PATH=os.path.join(work, "bin") + ":" +
                 os.environ["PATH"]),
        capture_output=True, text=True, check=False,
    )
    if result.returncode != 0:
        print(result.stderr.replace(work, "TMP"), end="")
        sys.exit(2)
    with open(os.path.join(etc, "hosts"), encoding="ascii") as hosts_file:
        return hosts_file.read()


with tempfile.TemporaryDirectory() as work:
    os.makedirs(os.path.join(work, "bin"))
    os.makedirs(os.path.join(work, "proc/sys/kernel"))
    stubs = {
        "hostname": "true",
        "qubesdb-read": 'if [ "$1" = /name ]; then echo %s; else exit 1; fi'
                        % NAME,
    }
    for name, body in stubs.items():
        path = os.path.join(work, "bin", name)
        with open(path, "w", encoding="ascii") as out:
            out.write("#!/bin/sh\n" + body + "\n")
        os.chmod(path, 0o755)
    with open(os.path.join(work, "functions"), "w", encoding="ascii") as out:
        out.write(
            "is_custom_persist_enabled() { return 0; }\n"
            "is_protected_file() { return 1; }\n"
        )

    status = 0
    for label, (debian, before, want) in CASES.items():
        got = run_script(work, debian, before)
        again = run_script(work, debian, got)
        print("%s: %r" % (label, got))
        if got != want or again != want:
            print("  expected %r" % want)
            status = 1
    sys.exit(status)
