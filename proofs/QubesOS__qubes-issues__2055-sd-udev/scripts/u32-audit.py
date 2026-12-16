#!/usr/bin/env python3
"""Summarise audit records (keys u32dev, u32exec) between two journalctl times: u32-audit.py SINCE UNTIL."""
import collections
import json
import re
import subprocess
import sys

out = subprocess.run(["journalctl", "_TRANSPORT=audit", "--since", sys.argv[1], "--until", sys.argv[2],
                      "-o", "json", "--no-pager"], capture_output=True, text=True, check=False).stdout
events = collections.defaultdict(list)
for line in out.splitlines():
    try:
        entry = json.loads(line)
    except ValueError:
        continue
    msg = entry.get("MESSAGE") or ""
    if isinstance(msg, list):
        msg = bytes(msg).decode("utf-8", "replace")
    rtype = str(entry.get("_AUDIT_TYPE_NAME", entry.get("_AUDIT_TYPE", "")))
    events[entry.get("_AUDIT_ID", "")].append((rtype, msg))

opened, execs = collections.Counter(), collections.Counter()
for recs in events.values():
    key = next((m.group(1) for _, r in recs for m in [re.search(r'key="([^"]+)"', r)] if m), None)
    if key not in ("u32dev", "u32exec"):
        continue
    sysc = next((r for t, r in recs if t in ("SYSCALL", "1300")), "")
    if not sysc or 'comm="auditctl"' in sysc:
        continue
    comm = (re.search(r'comm="([^"]*)"', sysc) or [None, "?"])[1]
    exe = (re.search(r'exe="([^"]*)"', sysc) or [None, "?"])[1]
    if key == "u32dev":
        devs = sorted({m.group(1) for t, r in recs if t in ("PATH", "1302")
                       for m in [re.search(r'name="(/dev/[^"]*)"', r)] if m})
        opened[(comm, exe, ",".join(devs))] += 1
    else:
        ex = next((r for t, r in recs if t in ("EXECVE", "1309")), "")
        args = [m.group(3) if m.group(3) is not None else bytes.fromhex(m.group(4)).decode("utf-8", "replace")
                for m in re.finditer(r'\ba(\d+)=("([^"]*)"|([0-9A-F]+))', ex)]
        execs[" ".join(args)[:220]] += 1

print("audit events seen: %d" % len(events))
print("## opened a card device node (count, comm, exe, nodes)")
for (comm, exe, nodes), count in opened.most_common():
    print("%5d %s %s %s" % (count, comm, exe, nodes))
print("## watched programs executed (count, argv)")
for argv, count in execs.most_common(40):
    print("%5d %s" % (count, argv))
