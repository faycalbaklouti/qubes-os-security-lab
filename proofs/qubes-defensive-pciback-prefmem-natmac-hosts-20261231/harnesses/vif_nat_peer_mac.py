#!/usr/bin/env python3
"""Run the real vif-route-qubes and vif-qubes-nat.sh for a qube with its own MAC.

Usage: vif_nat_peer_mac.py TREE

TREE holds qubes-core-agent-linux. The scripts run with stand-ins for ip, nft,
conntrack, xenstore-read, qubesdb-read and the Xen helper functions, and the
paths below /proc, /sys and /rw move into a scratch directory. The qube has a
visible IP address that differs from its real one, so NAT is set up, and a MAC
address other than the default. Exit code 1 means the NAT namespace was set up
with another MAC address than the one in Xenstore, 0 means it used the same
one, 2 means the scripts did not run as expected.
"""
import os
import re
import subprocess
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
network = os.path.join(tree, "qubes-core-agent-linux/network")
MAC = "00:16:3e:aa:bb:cc"
DEFAULT_MAC = "00:16:3e:5e:6c:00"

STUBS = {
    "ip": 'echo "ip $*" >> "$CMD_LOG"',
    "nft": 'echo "nft $*" >> "$CMD_LOG"',
    "conntrack": "echo 'conntrack v1.4.8 (conntrack-tools): 0 flow entries "
                 "have been deleted.' >&2",
    "xenstore-read": (
        'case "$*" in\n'
        "*/mac) echo %s;;\n"
        "*/type) echo vif;;\n"
        "*) exit 1;;\n"
        "esac" % MAC
    ),
    "qubesdb-read": (
        'if [ "$1" = -- ]; then shift; fi\n'
        'case "$1" in\n'
        "/qubes-netvm-gateway) echo 10.137.0.1;;\n"
        "/qubes-netvm-primary-dns) echo 10.139.1.1;;\n"
        "/qubes-netvm-secondary-dns) echo 10.139.1.2;;\n"
        "/mapped-ip/*/visible-ip) echo 192.168.50.10;;\n"
        "/mapped-ip/*/visible-gateway) echo 192.168.50.1;;\n"
        "/qubes-service/*) exit 2;;\n"
        "*) exit 1;;\n"
        "esac"
    ),
}

COMMON = """
fatal() { echo "fatal: $*" >&2; exit 1; }
log() { :; }
success() { :; }
do_without_error() { "$@" || :; }
"""

with tempfile.TemporaryDirectory() as work:
    bin_dir = os.path.join(work, "bin")
    scripts = os.path.join(work, "scripts")
    log = os.path.join(work, "commands.log")
    os.makedirs(bin_dir)
    os.makedirs(scripts)
    for path in ("proc/sys/net/ipv4/conf/vif1.0",
                 "proc/sys/net/ipv6/conf/vif1.0",
                 "proc/sys/net/ipv6/conf/vif1.0-p",
                 "sys/class/net", "rw"):
        os.makedirs(os.path.join(work, path))
    with open(os.path.join(work, "proc/sys/net/ipv6/conf/vif1.0/disable_ipv6"),
              "w", encoding="ascii") as out:
        out.write("0\n")
    for name, body in STUBS.items():
        path = os.path.join(bin_dir, name)
        with open(path, "w", encoding="ascii") as out:
            out.write("#!/bin/sh\n" + body + "\n")
        os.chmod(path, 0o755)
    with open(os.path.join(scripts, "vif-common.sh"), "w",
              encoding="ascii") as out:
        out.write(COMMON)
    for name in ("vif-route-qubes", "vif-qubes-nat.sh"):
        with open(os.path.join(network, name), encoding="utf-8") as src:
            text = src.read()
        text = re.sub(r"(?<![\w.])/(proc|sys|rw)/", work + r"/\1/", text)
        with open(os.path.join(scripts, name), "w", encoding="utf-8") as out:
            out.write(text)

    env = dict(
        os.environ,
        PATH=bin_dir + ":" + os.environ["PATH"],
        CMD_LOG=log,
        vif="vif1.0",
        command="online",
        ip="10.137.0.5",
        XENBUS_PATH="/local/domain/0/backend/vif/1/0",
    )
    result = subprocess.run(
        ["bash", os.path.join(scripts, "vif-route-qubes")], env=env,
        capture_output=True, text=True, check=False,
    )
    print(result.stderr.replace(work, "TMP"), end="")
    if result.returncode != 0:
        print("vif-route-qubes failed with exit code", result.returncode)
        sys.exit(2)
    with open(log, encoding="ascii") as commands:
        lines = commands.read().replace(work, "TMP").splitlines()
    nat_lines = [line for line in lines
                 if "veth" in line or "neighbour" in line or "arp saddr" in line]
    for line in nat_lines:
        print(line.strip())
    if not nat_lines:
        print("no NAT commands ran")
        sys.exit(2)
    if any(DEFAULT_MAC in line for line in nat_lines) or not any(
            MAC in line for line in nat_lines):
        sys.exit(1)
    sys.exit(0)
