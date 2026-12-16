#!/usr/bin/python3
"""Per-arm summary of the 711 run logs: what each upstream server received from each client socket, per phase."""
import re
import sys

SOCKETS = [
    ("40053", "UDP socket to the primary Qubes DNS address"),
    ("40054", "UDP socket to the secondary Qubes DNS address"),
    ("40153", "TCP connection to the primary address, port 53"),
    ("40155", "TCP connection to the secondary address, port 53"),
    ("40154", "TCP connection to the primary address, opened in phase B"),
    ("40057", "UDP socket straight to OLD, port 53 (not a Qubes DNS address)"),
    ("40180", "TCP connection straight to OLD, port 8080"),
]
PHASES = ["A OLD", "A2 OLD+NEW", "B NEW", "C none"]


def parse(path):
    counts = {}
    meta = {}
    for line in open(path, encoding="utf-8", errors="replace"):
        m = re.match(r"count \| phase (.+?) \| (\S+) (\S+) \| client port (\d+) \| (\d+)", line)
        if m:
            counts[(m.group(1).strip(), m.group(4), m.group(3))] = int(m.group(5))
            continue
        m = re.search(r"([0-9a-f]{64})  /usr/lib/qubes/qubes-setup-dnat-to-ns", line)
        if m:
            meta["sha"] = m.group(1)[:12]
        m = re.match(r"qubes-core-agent-networking[- ](\S+)", line)
        if m:
            meta["pkg"] = m.group(1)
        m = re.match(r"(tcp|udp) client (\S+) sport=(\d+): (.*)", line)
        if m:
            meta.setdefault("clients", {})[m.group(3)] = m.group(4)
        m = re.search(r"lines from conntrack in this qube's journal since it started: (\d+)", line)
        if m:
            meta["journal"] = m.group(1)
        m = re.search(r"SELinux denials since [^:]+:[^:]+:[^:]+: (\d+)", line)
        if m:
            meta["avc"] = m.group(1)
        m = re.search(r"exit status with a failing (nft|conntrack): (\d+)", line)
        if m:
            meta["fail-" + m.group(1)] = m.group(2)
    return counts, meta


for path in sys.argv[1:]:
    counts, meta = parse(path)
    phases = [p for p in PHASES if any(k[0] == p for k in counts)]
    print(f"## {path.split('/')[-1]}: package {meta.get('pkg', '?')}, script sha256 {meta.get('sha', '?')}...")
    print("| client socket | " + " | ".join(f"{p}: OLD / NEW" for p in phases) + " | client's own count |")
    print("|---|" + "---|" * (len(phases) + 1))
    for port, name in SOCKETS:
        if not any(k[1] == port for k in counts) and port not in meta.get("clients", {}):
            continue
        cells = [f"{counts.get((p, port, 'OLD'), 0)} / {counts.get((p, port, 'NEW'), 0)}" for p in phases]
        print(f"| {name} | " + " | ".join(cells) + f" | {meta.get('clients', {}).get(port, '-')} |")
    extra = [f"{k}={v}" for k, v in meta.items() if k in ("journal", "avc", "fail-nft", "fail-conntrack")]
    print("other: " + ", ".join(extra))
    print()
