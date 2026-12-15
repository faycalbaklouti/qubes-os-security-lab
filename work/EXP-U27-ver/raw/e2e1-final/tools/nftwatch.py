#!/usr/bin/env python3
"""Runs in the firewall qube: print the client's nftables chain (the rules really enforced) whenever
it changes. One process: libnftables through its Python module when present, otherwise "nft monitor".
usage: nftwatch.py CHAIN"""
import subprocess
import sys
import time

chain = sys.argv[1]


def emit(rules):
    sys.stdout.write("|".join(rules) + "\n")
    sys.stdout.flush()


def listing(text):
    rows = [line.strip() for line in text.splitlines()]
    return [r for r in rows if r and r != "}" and not r.startswith(("table ", "chain "))]


try:
    import nftables
except ImportError:
    nftables = None

if nftables is not None:
    nft = nftables.Nftables()
    last = None
    while True:
        rc, out, err = nft.cmd("list chain ip qubes-firewall %s" % chain)
        cur = listing(out) if rc == 0 else ["error: " + err.strip()]
        if cur != last:
            emit(cur)
            last = cur
        time.sleep(0.1)
else:
    first = subprocess.run(["nft", "list", "chain", "ip", "qubes-firewall", chain], capture_output=True, text=True)
    emit(listing(first.stdout) if first.returncode == 0 else ["error: " + first.stderr.strip()])
    key = "ip qubes-firewall %s" % chain
    adds, changed = [], False
    monitor = subprocess.Popen(["nft", "monitor"], stdout=subprocess.PIPE, text=True, bufsize=1)
    for line in monitor.stdout:
        line = line.strip()
        if line.startswith("add rule " + key + " "):
            adds.append(line[len("add rule " + key + " "):])
            changed = True
        elif line.startswith(("delete rule " + key + " ", "flush chain " + key)):
            changed = True
        elif line.startswith("# new generation"):
            if changed:
                emit(adds)
            adds, changed = [], False
