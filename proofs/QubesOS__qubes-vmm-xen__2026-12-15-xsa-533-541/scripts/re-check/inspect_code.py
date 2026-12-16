#!/usr/bin/env python3
import datetime
import json
import os
import re
import subprocess
import urllib.request

W = "./work"
T43 = f"{W}/trees/q-release4.3"
T44 = f"{W}/trees/q-main"
XEN = f"{W}/repos/xen.git"
QLK = f"{W}/repos/qubes-linux-kernel"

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

print("\n================ Q1: XSA-537 DECISIVE CODE ================")
show_lines(f"{T43}/xen/common/memory.c", 865, 940)
show_lines(f"{T44}/xen/common/memory.c", 995, 1075)

for label, tree in [("R4.3", T43), ("R4.4", T44)]:
    _, out = run(["git", "grep", "-n", "iommu_dont_flush_iotlb"], cwd=tree)
    print(f"--- {label} iommu_dont_flush_iotlb refs ---\n{out.strip()}")

show_lines(f"{T43}/xen/arch/x86/mm/p2m-ept.c", 955, 1020)
show_lines(f"{T43}/xen/drivers/passthrough/iommu.c", 470, 560)
show_lines(f"{T43}/xen/arch/x86/hvm/dm.c", 230, 290)

print("\n================ Q2: XSA-538 DECISIVE CODE ================")
show_lines(f"{T43}/xen/arch/x86/mm/p2m-pt.c", 560, 680)
show_lines(f"{T43}/xen/arch/x86/mm/p2m-pt.c", 120, 210)
_, out = run(["git", "grep", "-n", "p2m_pt_init"], cwd=T43)
print("--- R4.3 p2m_pt_init refs ---\n" + out.strip())
show_lines(f"{T43}/xen/arch/x86/mm/p2m.c", 145, 210)

print("\n================ Q3: XSA-534 DECISIVE CODE ================")
show_lines(f"{T43}/xen/arch/x86/domain_page.c", 40, 120)
show_lines(f"{T43}/xen/arch/x86/include/asm/config.h", 170, 270)
_, out = run(["git", "grep", "-n", "CONFIG_BIGMEM"], cwd=T43)
print("--- R4.3 CONFIG_BIGMEM refs ---\n" + out.strip())
_, out = run(["git", "grep", "-n", "CONFIG_SCRUB_DEBUG"], cwd=T43)
print("--- R4.3 CONFIG_SCRUB_DEBUG refs ---\n" + out.strip())

print("\n================ Q4: XSA-540 DECISIVE CODE ================")
show_lines(f"{T43}/xen/common/grant_table.c", 1345, 1385)
show_lines(f"{T44}/xen/common/grant_table.c", 1345, 1385)
show_lines(f"{T43}/xen/common/grant_table.c", 90, 220)
show_lines(f"{T43}/xen/common/grant_table.c", 1875, 1945)
_, out = run(["git", "grep", "-n", "max_grant_version"], cwd=T43)
print("--- R4.3 max_grant_version refs ---\n" + out.strip())
show_lines(f"{T43}/xen/common/grant_table.c", 2050, 2140)
show_lines(f"{T43}/xen/common/domain.c", 640, 710)

print("\n================ Q4b: XSA-540 HUNK-BY-HUNK VERIFICATION ================")
def split_hunks(patch_path):
    txt = open(patch_path).read()
    diffs = re.split(r"(?=^diff --git )", txt, flags=re.M)
    hunks = []
    for d in diffs:
        if not d.startswith("diff --git "):
            continue
        lines = d.splitlines(keepends=True)
        hdr = []
        i = 0
        while i < len(lines) and not lines[i].startswith("@@ "):
            hdr.append(lines[i])
            i += 1
        fname = hdr[0].strip().split()[-1]
        hnum = 0
        while i < len(lines):
            if lines[i].startswith("@@ "):
                hnum += 1
                h = [lines[i]]
                i += 1
                while i < len(lines) and not lines[i].startswith("@@ "):
                    if lines[i].startswith("-- "):
                        break
                    h.append(lines[i])
                    i += 1
                hunks.append((fname, hnum, h[0].strip(), "".join(hdr + h)))
            else:
                i += 1
    return hunks

for label, tree, pfile in [
    ("R4.3", T43, f"{W}/xsa/patches/xsa540-4.21.patch"),
    ("R4.4", T44, f"{W}/xsa/patches/xsa540.patch"),
]:
    print(f"--- Hunk check {label} vs {os.path.basename(pfile)} ---")
    for fname, hnum, hhdr, htxt in split_hunks(pfile):
        hp = f"{W}/tmp_hunk.diff"
        open(hp, "w").write(htxt)
        rc_f, _ = run(["git", "apply", "--check", hp], cwd=tree)
        rc_r, _ = run(["git", "apply", "--check", "-R", hp], cwd=tree)
        print(f"  {fname} hunk#{hnum} ({hhdr}): fwd={'OK' if rc_f==0 else 'FAIL'} rev={'OK' if rc_r==0 else 'FAIL'}")

print("\n================ Q5: CHECK 1c07278d9083 (special pages) vs #11325 ================")
_, out = run(["git", "show", "1c07278d9083"], cwd=XEN)
print(out[:2500])
