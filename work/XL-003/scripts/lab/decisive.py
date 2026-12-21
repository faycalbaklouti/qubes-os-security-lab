#!/usr/bin/python3
# XL-003: print the decisive lines of one run, verbatim, from the logs fetch-logs.sh copied.
# usage: decisive.py LOGDIR
import glob
import os
import re
import sys

d = sys.argv[1]


def lines(name, pattern):
    path = os.path.join(d, name)
    if not os.path.exists(path):
        return [f"(missing {name})"]
    with open(path, errors="replace") as f:
        return [l.rstrip("\n") for l in f if re.search(pattern, l)]


print(f"### {os.path.basename(d.rstrip('/'))}")
for l in lines(f"boot-{os.path.basename(d.rstrip('/'))}.log", r"^== 20.*boot_id|xen-hypervisor|^xen_version|^nr_cpus"):
    print(l)
    if "xen_version" in l:
        break
for f in sorted(glob.glob(os.path.join(d, "xl003-pae-l3-*.console"))):
    print(f"-- {os.path.basename(f)}")
    for l in lines(os.path.basename(f), r"Environment|normal path|^[AB][0-9] |arms changed|^Fail|^Success|^Error|Test result"):
        print(l)
print("-- normal use")
for l in lines(f"normal-use-{os.path.basename(d.rstrip('/'))}.log", r"normal use:|qvm-run exit"):
    print(l)
for f in sorted(glob.glob(os.path.join(d, "xl003-msileak-*.console"))):
    print(f"-- {os.path.basename(f)}")
    for l in lines(os.path.basename(f), r"^target|RESULT|pirq changed|Test result"):
        print(l)
sn = f"sysnet-{os.path.basename(d.rstrip('/'))}.log"
print("-- sys-net after the pool was used up")
for l in lines(sn, r"IRQ: .*d[0-9]+:|qvm-start sys-net exit|ens5|PCI-MSIX|Mapping of MSI-X"):
    print(l)
