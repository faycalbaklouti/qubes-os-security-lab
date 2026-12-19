#!/usr/bin/python3
"""Pool the bench3.py results of each arm per running-qubes level: median (min-max) of every sample."""
import glob
import json
import os
import statistics
import sys

d = sys.argv[1]
rows = {}
for f in sorted(glob.glob(os.path.join(d, "r*-*-?.json"))):
    j = json.load(open(f))
    level, arm = j["label"].split("-")[0][1:], j["label"].split("-")[1]
    r = rows.setdefault((int(level), arm), {"restart": [], "cold block": [], "warm block": [], "cold pci": [],
                                            "warm pci": [], "env": []})
    r["restart"] += j["restart_ms"]
    for c in ("cold", "warm"):
        for k in ("block", "pci"):
            r[f"{c} {k}"] += j[c][k]
    e = j["env"]
    r["env"].append(f"{j['label']}: running {e['qubes_running']} (+{e['qubes_paused']} paused), xen domains "
                    f"{e['xen_domains']}, libvirt active {e['libvirt_active']}, defined {e['qubes_defined']}, "
                    f"block {e['block_devices']}, pci {e['pci_devices']}, {e['package']}")


def fmt(s):
    return f"{statistics.median(s):.0f} ms ({min(s):.0f}-{max(s):.0f}, n={len(s)})"


print("== pooled: median (min-max) of all samples of the two blocks of an arm; main fb2b66d8, pr = this branch")
for (level, arm), r in sorted(rows.items()):
    print(f"-- {level} running, {arm}")
    for k in ("cold block", "warm block", "cold pci", "warm pci", "restart"):
        print(f"  {k:11s} {fmt(r[k])}")
print("== environment per block")
for (level, arm), r in sorted(rows.items()):
    for e in r["env"]:
        print("  " + e)
print("== with-cache median of each qubesd start (20 listings each)")
for f in sorted(glob.glob(os.path.join(d, "r*-*-?.json"))):
    j = json.load(open(f))
    print(f"  {j['label']:12s} block {statistics.median(j['warm']['block']):.0f} ms, "
          f"pci {statistics.median(j['warm']['pci']):.0f} ms")
print("== first listing output of every block compared with the level's first main block")
for kind in ("block", "pci"):
    for f in sorted(glob.glob(os.path.join(d, f"r*-*-?.{kind}.txt"))):
        level = os.path.basename(f).split("-")[0]
        ref = os.path.join(d, f"{level}-main-a.{kind}.txt")
        same = open(f).read() == open(ref).read()
        print(f"  {os.path.basename(f):22s} {'same' if same else 'DIFFERS'}")
for f in sorted(glob.glob(os.path.join(d, "attach-*.json"))):
    j = json.load(open(f))
    print(f"== {j['label']} ({j['package']}, {j['running']} running, {len(j['errors'])} errors)")
    for k, v in j["summary"].items():
        if v["n"]:
            print(f"  {k:22s} {v['median']:.0f} ms ({v['min']:.0f}-{v['max']:.0f}, n={v['n']})")
