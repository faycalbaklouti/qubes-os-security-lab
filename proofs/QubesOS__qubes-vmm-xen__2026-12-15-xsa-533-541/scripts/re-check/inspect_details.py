#!/usr/bin/env python3
import datetime
import hashlib
import json
import os
import re
import subprocess
import urllib.request

W = "./work"
T43 = f"{W}/trees/q-release4.3"
T44 = f"{W}/trees/q-main"
QLK = f"{W}/repos/qubes-linux-kernel"
QVX = f"{W}/repos/qubes-vmm-xen"
LINUX = "./ref/linux.git"

print("TIMESTAMP_UTC:", datetime.datetime.now(datetime.timezone.utc).isoformat())

def run(cmd, cwd=None, check=False):
    p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd failed: {cmd}\n{p.stdout}")
    return p.returncode, p.stdout

def show_lines(path, start, end):
    with open(path) as f:
        lines = f.readlines()
    print(f"--- {path}:{start}-{end} ---")
    for i in range(max(1, start), min(len(lines), end) + 1):
        print(f"{i:5d}: {lines[i-1]}", end="")

print("\n=== A. XSA-537: XEN_DMOP_relocate_memory & xenmem_add_to_physmap_one & p2m-ept ===")
_, out = run(["git", "grep", "-n", "XEN_DMOP_relocate_memory\\|relocate_memory"], cwd=T43)
print("relocate_memory refs:\n" + out.strip())
show_lines(f"{T43}/xen/arch/x86/mm/p2m.c", 2060, 2175)
show_lines(f"{T43}/xen/arch/x86/mm/p2m-ept.c", 900, 965)

print("\n=== B. XSA-538: p2m-basic.c & rest of p2m_pt_set_entry & shadow mode check ===")
show_lines(f"{T43}/xen/arch/x86/mm/p2m-basic.c", 1, 75)
show_lines(f"{T43}/xen/arch/x86/mm/p2m-pt.c", 681, 825)
show_lines(f"{T43}/xen/arch/x86/mm/p2m-pt.c", 826, 910)

print("\n=== C. XSA-534: mapcache_domain_init & per-domain slot layout ===")
_, out = run(["git", "grep", "-n", "mapcache_domain_init\\|PERDOMAIN_VIRT_SLOT"], cwd=T43)
print("mapcache/PERDOMAIN refs:\n" + out.strip())
show_lines(f"{T43}/xen/arch/x86/domain_page.c", 260, 355)

print("\n=== D. XSA-540: grant_table_init max_grant_version enforcement ===")
show_lines(f"{T43}/xen/common/grant_table.c", 1985, 2045)
show_lines(f"{T44}/xen/common/grant_table.c", 1985, 2045)
show_lines(f"{T43}/tools/libs/light/libxl_create.c", 525, 550)

print("\n=== E. XSA-533 & XSA-539: 9pfsd & libxl_genid in Xen trees ===")
show_lines(f"{T43}/tools/9pfsd/io.c", 1360, 1405)
show_lines(f"{T44}/tools/9pfsd/io.c", 1360, 1405)
show_lines(f"{T43}/tools/libs/light/libxl_genid.c", 75, 115)

print("\n=== F. qubes-linux-kernel REVERTS & UPSTREAM LINUX v7.3.9/v6.18.68/v6.12.122 ===")
for br in ["origin/main", "origin/stable-6.18", "origin/stable-6.12"]:
    print(f"--- qubes-linux-kernel {br} ---")
    _, log = run(["git", "log", "-n", "6", "--stat", br], cwd=QLK)
    print(log.strip())
    _, series = run(["git", "show", f"{br}:series.conf"], cwd=QLK)
    xsa_lines = [l for l in series.splitlines() if "xsa" in l.lower() or "xen" in l.lower()]
    print(f"  series.conf xen/xsa lines ({len(xsa_lines)}):")
    for l in xsa_lines:
        print("   ", l)

xsa_json = json.load(open(f"{W}/xsa/xsa.json"))[0]["xsas"]
by_id = {int(x["xsa"]): x for x in xsa_json if str(x.get("xsa", "")).isdigit()}

def fetch_extra(name):
    dst = f"{W}/xsa/extra/{name}"
    if not os.path.exists(dst):
        req = urllib.request.Request(f"https://xenbits.xen.org/xsa/{name}", headers={"User-Agent": "qubes-audit-ver/1.0"})
        with urllib.request.urlopen(req, timeout=30) as r:
            open(dst, "wb").write(r.read())
    return dst

linux_patches = []
for n in [544, 545, 546, 547]:
    for f in by_id[n].get("files", []):
        if f.get("project") == "linux" or "linux" in f["name"]:
            p = fetch_extra(f["name"])
            linux_patches.append((n, f["name"], p))

print("\n--- Linux upstream tag checks (fetch tags into worktree-less ref check) ---")
if os.path.exists(LINUX):
    for tag in ["v7.3.9", "v6.18.68", "v6.12.122"]:
        rc_t, sha = run(["git", "rev-parse", f"{tag}^{{commit}}"], cwd=LINUX)
        print(f"tag {tag}: rc={rc_t} {sha.strip()}")
        if rc_t != 0:
            continue
        _, llog = run(["git", "log", "--oneline", "-n", "120", tag, "--", "drivers/xen/", "drivers/block/xen-blkback/", "drivers/net/xen-netback/"], cwd=LINUX)
        hits = [l for l in llog.splitlines() if any(k in l.lower() for k in ["xenbus", "pciback", "multicast", "hash configuration", "blkback", "event"])]
        print(f"  matching upstream commits in {tag}:")
        for h in hits[:10]:
            print("   ", h)
        wt = f"{W}/linux-wt-{tag}"
        if not os.path.exists(wt):
            run(["git", "worktree", "add", "--detach", "-q", wt, tag], cwd=LINUX, check=True)
        for n, pname, ppath in linux_patches:
            rc_r, out_r = run(["git", "apply", "--check", "-R", ppath], cwd=wt)
            rc_f, _ = run(["git", "apply", "--check", ppath], cwd=wt)
            print(f"  XSA-{n} {pname:22s} on {tag}: rev={'OK' if rc_r==0 else 'FAIL'} fwd={'OK' if rc_f==0 else 'FAIL'}")
        run(["git", "worktree", "remove", "--force", wt], cwd=LINUX)

print("\n=== G. rdevel-gap RECHECK (XSA-524, 525, 535, 543) ===")
for n in [524, 525, 535, 543]:
    print(f"--- XSA-{n} files in xsa.json ---")
    files = by_id[n].get("files", [])
    print(" ", json.dumps(files))
    for f in files:
        if f.get("project") != "xen":
            continue
        pp = fetch_extra(f["name"])
        for label, tree in [("R4.3", T43), ("R4.4", T44)]:
            rc_f, _ = run(["git", "apply", "--check", pp], cwd=tree)
            rc_r, _ = run(["git", "apply", "--check", "-R", pp], cwd=tree)
            print(f"  {f['name']:24s} on {label}: fwd={'OK' if rc_f==0 else 'FAIL'} rev={'OK' if rc_r==0 else 'FAIL'}")
