#!/usr/bin/python3
# Read-only: size of dom0's QubesDB copy for every running qube, counted as the PR counts it
# (entries x sizeof(struct qubesdb_entry) = 96 bytes on x86_64, plus value bytes).
import subprocess
import qubesdb

out = subprocess.run(["qvm-ls", "--raw-data", "--running", "--fields", "NAME,CLASS"],
                     capture_output=True, text=True).stdout.split()
sizes = []
for line in out:
    name, cls = line.split("|")
    if cls == "AdminVM":
        continue
    try:
        d = qubesdb.QubesDB(name).multiread("/")
    except Exception as e:
        print(f"{name}: unreadable ({e})")
        continue
    size = len(d) * 96 + sum(len(v) for v in d.values())
    sizes.append((size, name, len(d)))
for size, name, n in sorted(sizes, reverse=True):
    print(f"{name}: {n} entries, counted size {size}")
