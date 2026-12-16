#!/usr/bin/env python3
import datetime
import json
import os
import re
import shutil
import subprocess
import urllib.request

W = "./work"
REPOS = f"{W}/repos"
XSA = f"{W}/xsa"
os.makedirs(REPOS, exist_ok=True)
os.makedirs(f"{XSA}/extra", exist_ok=True)

print("TIMESTAMP_UTC:", datetime.datetime.now(datetime.timezone.utc).isoformat())
print("HOST:", os.uname().nodename, "BOOT_ID:", open("/proc/sys/kernel/random/boot_id").read().strip())

def run(cmd, cwd=None, check=True):
    p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd failed ({p.returncode}): {cmd}\n{p.stdout}")
    return p.returncode, p.stdout

def clone_or_fetch(name, url, ref_local=None):
    dst = f"{REPOS}/{name}"
    if not os.path.exists(dst):
        cmd = ["git", "clone", "--no-checkout"]
        if ref_local and os.path.exists(ref_local):
            cmd += ["--reference-if-able", ref_local]
        cmd += [url, dst]
        run(cmd)
    else:
        run(["git", "fetch", "--all", "--tags"], cwd=dst)
    return dst

print("\n=== 1. CLONING / FETCHING UPSTREAM REPOS ===")
qvx = clone_or_fetch("qubes-vmm-xen", "https://github.com/QubesOS/qubes-vmm-xen.git", "./ref/qubes-vmm-xen")
qlk = clone_or_fetch("qubes-linux-kernel", "https://github.com/QubesOS/qubes-linux-kernel.git", "./ref/qubes-linux-kernel")
qsp = clone_or_fetch("qubes-secpack", "https://github.com/QubesOS/qubes-secpack.git", "./ref/qubes-secpack")
xen = clone_or_fetch("xen.git", "https://xenbits.xenproject.org/git-http/xen.git", "./ref/xen.git")

for name, path, refs in [
    ("qubes-vmm-xen", qvx, ["origin/release4.3", "origin/main"]),
    ("qubes-linux-kernel", qlk, ["origin/main", "origin/stable-6.18", "origin/stable-6.12"]),
    ("qubes-secpack", qsp, ["origin/main"]),
    ("xen.git", xen, ["origin/staging", "origin/master", "origin/staging-4.22", "origin/staging-4.21", "origin/staging-4.20", "origin/staging-4.19", "origin/stable-4.22", "origin/stable-4.19"]),
]:
    print(f"--- {name} ---")
    for r in refs:
        rc, out = run(["git", "log", "-1", "--format=%H %ci %s", r], cwd=path, check=False)
        print(f"  {r}: {out.strip()}")

print("\n=== 2. CHECK XEN.GIT COMMITS SINCE 2026-12-11 (FOR #11325 AND HELD ITEMS) ===")
for br in ["origin/staging", "origin/staging-4.22", "origin/staging-4.21", "origin/staging-4.20", "origin/staging-4.19"]:
    _, out = run(["git", "log", "--since=2026-12-11", "--format=%H %ci %s", br], cwd=xen)
    print(f"--- {br} since 2026-12-11 ---")
    print(out.strip())
    _, stat = run(["git", "log", "--since=2026-12-11", "--name-only", "--format=", br], cwd=xen)
    files = sorted(set(l.strip() for l in stat.splitlines() if l.strip()))
    watched = [f for f in files if any(k in f for k in ["ioreq", "msi", "time.c", "vpic", "p2m", "memory.c", "grant_table", "9pfsd", "genid", "dom0less"])]
    print("  watched touched files:", watched)

print("\n=== 3. CHECK COMMIT e0a0823ee0 (CITED FOR XSA-540 HUNK 1) ===")
rc, out = run(["git", "show", "--stat", "e0a0823ee0"], cwd=xen, check=False)
print(f"rc={rc}\n{out.strip()}")

print("\n=== 4. INSPECT qubes-vmm-xen SPEC, CONFIGS, AND PATCH LISTS ===")
def parse_xen_spec(branch):
    _, spec = run(["git", "show", f"{branch}:xen.spec.in"], cwd=qvx)
    _, ver = run(["git", "show", f"{branch}:version"], cwd=qvx)
    _, rel = run(["git", "show", f"{branch}:rel"], cwd=qvx)
    ver = ver.strip()
    rel = rel.strip()
    patches = {}
    for m in re.finditer(r"^Patch(\d+):\s*(\S+)", spec, re.M):
        patches[int(m.group(1))] = m.group(2)
    applied = []
    for m in re.finditer(r"^%patch\s+-P\s*(\d+)|^%patch(\d+)", spec, re.M):
        num = int(m.group(1) or m.group(2))
        applied.append((num, patches.get(num)))
    if not applied and "%autosetup" in spec:
        applied = sorted(patches.items())
    build_stubdom = re.findall(r".*build_stubdom.*", spec)
    dom0less = re.findall(r".*dom0less.*", spec)
    p9fs = re.findall(r".*9pfs.*", spec)
    cfg = {}
    for fname in ["config", "xen-config", "config-xen", "qubes-config"]:
        rc_c, txt_c = run(["git", "show", f"{branch}:{fname}"], cwd=qvx, check=False)
        if rc_c == 0:
            cfg[fname] = txt_c
    _, ls_tree = run(["git", "ls-tree", "--name-only", branch], cwd=qvx)
    cfg_files = [l for l in ls_tree.splitlines() if "config" in l.lower() or "1015" in l]
    print(f"\n--- {branch}: version={ver} rel={rel} total_patches={len(patches)} applied={len(applied)} ---")
    print("  build_stubdom lines:", build_stubdom[:5])
    print("  dom0less lines:", dom0less)
    print("  9pfs lines:", p9fs)
    print("  config/1015 files:", cfg_files)
    for cf in cfg_files:
        rc_c, txt_c = run(["git", "show", f"{branch}:{cf}"], cwd=qvx, check=False)
        if rc_c == 0:
            hits = [l for l in txt_c.splitlines() if re.search(r"BIGMEM|DEBUG|GNTTAB|XPTI|PV_SHIM|GRANT|9P", l)]
            if hits:
                print(f"  [{cf}] matches:")
                for h in hits[:25]:
                    print("   ", h)
    xsa_patches = [(k, v) for k, v in sorted(patches.items()) if "xsa" in v.lower() or k >= 500]
    print(f"  XSA / >=500 patches ({len(xsa_patches)}):")
    for k, v in xsa_patches:
        print(f"    Patch{k}: {v}")
    return ver, rel, patches, applied, spec

spec_info = {}
for br in ["origin/release4.3", "origin/main"]:
    spec_info[br] = parse_xen_spec(br)

print("\n=== 5. BUILD CLEAN QUBES XEN TREES FROM UPSTREAM XEN.GIT TAGS + SPEC PATCHES ===")
for tag in ["RELEASE-4.19.6", "RELEASE-4.22.0"]:
    rc, out = run(["git", "rev-parse", f"{tag}^{{commit}}"], cwd=xen, check=False)
    print(f"tag {tag}: rc={rc} {out.strip()}")

def build_qubes_xen_tree(name, tag, qvx_branch):
    tdir = f"{W}/trees/{name}"
    if os.path.exists(tdir):
        shutil.rmtree(tdir)
    os.makedirs(os.path.dirname(tdir), exist_ok=True)
    run(["git", "clone", "--no-checkout", xen, tdir])
    run(["git", "checkout", "-q", "-B", name, tag], cwd=tdir)
    ver, rel, patches, applied, spec = spec_info[qvx_branch]
    prep_m = re.search(r"^%prep\b(.*?)^%build\b", spec, re.S | re.M)
    prep = prep_m.group(1) if prep_m else ""
    print(f"  [{name}] %prep snippet:")
    for line in prep.splitlines():
        if any(k in line for k in ["%autosetup", "%setup", "%patch", "Patch", "patch", "rm ", "cp "]):
            print("   ", line)
    ok_cnt = 0
    skip_list = []
    for num, pname in sorted(patches.items()):
        if not pname:
            continue
        rc_p, ptxt = run(["git", "show", f"{qvx_branch}:{pname}"], cwd=qvx, check=False)
        if rc_p != 0:
            skip_list.append((num, pname, "missing-in-git"))
            continue
        pfile = f"{W}/tmp_patch.diff"
        with open(pfile, "w") as f:
            f.write(ptxt)
        rc_a, out_a = run(["patch", "-p1", "--batch", "--forward", "--silent", "-i", pfile], cwd=tdir, check=False)
        if rc_a != 0:
            skip_list.append((num, pname, f"patch-failed(rc={rc_a})"))
        else:
            ok_cnt += 1
    run(["git", "add", "-A"], cwd=tdir)
    run(["git", "-c", "user.name=ver", "-c", "user.email=ver@local", "commit", "-q", "-m", f"qubes {qvx_branch} applied ({ok_cnt} patches)"], cwd=tdir)
    print(f"  [{name}] applied={ok_cnt}, skipped={len(skip_list)}")
    for s in skip_list:
        print("    SKIP:", s)
    return tdir

t_r43 = build_qubes_xen_tree("q-release4.3", "RELEASE-4.19.6", "origin/release4.3")
t_main = build_qubes_xen_tree("q-main", "RELEASE-4.22.0", "origin/main")

print("\n=== 6. INDEPENDENT PATCH-APPLY TESTS FOR XSA-533, 534, 536-541 ===")
tests = [
    (533, "xsa533.patch", "xsa533.patch"),
    (534, "xsa534-4.20.patch", "xsa534.patch"),
    (536, "xsa536.patch", "xsa536.patch"),
    (537, "xsa537-4.19.patch", "xsa537.patch"),
    (538, "xsa538.patch", "xsa538.patch"),
    (539, "xsa539.patch", "xsa539.patch"),
    (540, "xsa540-4.21.patch", "xsa540.patch"),
    (541, "xsa541.patch", "xsa541.patch"),
]
for n, p43, pmain in tests:
    for label, tdir, pfile in [("R4.3(4.19.6)", t_r43, f"{XSA}/patches/{p43}"), ("R4.4(4.22.0)", t_main, f"{XSA}/patches/{pmain}")]:
        rc_f, out_f = run(["git", "apply", "--check", pfile], cwd=tdir, check=False)
        rc_r, out_r = run(["git", "apply", "--check", "-R", pfile], cwd=tdir, check=False)
        print(f"  XSA-{n} {label:12s} ({os.path.basename(pfile):18s}): fwd={'OK' if rc_f==0 else 'FAIL'} rev={'OK' if rc_r==0 else 'FAIL'}")
        if rc_f != 0 and rc_r != 0:
            print("    fwd err:", out_f.strip().replace("\n", " | "))
