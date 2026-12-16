#!/usr/bin/env python3
import datetime
import json
import os
import subprocess
import urllib.request

W = "./work"
T43 = f"{W}/trees/q-release4.3"
T44 = f"{W}/trees/q-main"
LINUX_REF = "./ref/linux.git"
LINUX_WORK = f"{W}/repos/linux-stable"

print("TIMESTAMP_UTC:", datetime.datetime.now(datetime.timezone.utc).isoformat())

def run(cmd, cwd=None, check=False):
    p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd failed ({p.returncode}): {cmd}\n{p.stdout}")
    return p.returncode, p.stdout

def show_lines(path, start, end):
    with open(path) as f:
        lines = f.readlines()
    print(f"--- {path}:{start}-{end} ---")
    for i in range(max(1, start), min(len(lines), end) + 1):
        print(f"{i:5d}: {lines[i-1]}", end="")

print("\n=== 1. XSA-534: mapcache_domain_init (R4.3 & R4.4) ===")
show_lines(f"{T43}/xen/arch/x86/domain_page.c", 220, 265)
show_lines(f"{T44}/xen/arch/x86/domain_page.c", 220, 265)

print("\n=== 2. XSA-538: CHECK SHADOW PAGING / INTEL BOUNDARY ===")
show_lines(f"{T43}/xen/arch/x86/mm/p2m-ept.c", 660, 740)
_, out = run(["git", "grep", "-n", "p2m_pt_set_entry\\|ept_set_entry"], cwd=T43)
print("set_entry refs:\n" + out.strip())

print("\n=== 3. rdevel-gap FULL RECHECK (XSA-524, 525, 535, 543) ===")
xsa_json = json.load(open(f"{W}/xsa/xsa.json"))[0]["xsas"]
by_id = {int(x["xsa"]): x for x in xsa_json if str(x.get("xsa", "")).isdigit()}

def fetch_extra(name):
    dst = f"{W}/xsa/extra/{name}"
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if not os.path.exists(dst):
        req = urllib.request.Request(f"https://xenbits.xen.org/xsa/{name}", headers={"User-Agent": "qubes-audit-ver/1.0"})
        with urllib.request.urlopen(req, timeout=30) as r:
            open(dst, "wb").write(r.read())
    return dst

for n in [524, 525, 535, 543]:
    print(f"--- XSA-{n} ---")
    for f in by_id[n].get("files", []):
        if f.get("project") != "xen":
            continue
        pp = fetch_extra(f["name"])
        for label, tree in [("R4.3", T43), ("R4.4", T44)]:
            rc_f, _ = run(["git", "apply", "--check", pp], cwd=tree)
            rc_r, _ = run(["git", "apply", "--check", "-R", pp], cwd=tree)
            print(f"  {f['name']:28s} ({f.get('versions')}) on {label}: fwd={'OK' if rc_f==0 else 'FAIL'} rev={'OK' if rc_r==0 else 'FAIL'}")

print("\n=== 4. LINUX UPSTREAM TAGS v7.3.9, v6.18.68, v6.12.122 (XSA-544..547) ===")
if not os.path.exists(LINUX_WORK):
    os.makedirs(LINUX_WORK, exist_ok=True)
    run(["git", "init", "--bare", LINUX_WORK], check=True)
    if os.path.exists(LINUX_REF):
        alt = os.path.join(LINUX_WORK, "objects/info/alternates")
        open(alt, "w").write(os.path.join(LINUX_REF, ".git/objects") + "\n")
    run(["git", "remote", "add", "origin", "https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git"], cwd=LINUX_WORK, check=True)

rc_fetch, out_fetch = run([
    "git", "fetch", "--no-tags", "--depth=50", "origin",
    "refs/tags/v7.3.9:refs/tags/v7.3.9",
    "refs/tags/v6.18.68:refs/tags/v6.18.68",
    "refs/tags/v6.12.122:refs/tags/v6.12.122",
], cwd=LINUX_WORK)
print(f"fetch rc={rc_fetch}")
if rc_fetch != 0:
    print(out_fetch[-1000:])

linux_patches = []
for n in [544, 545, 546, 547]:
    for f in by_id[n].get("files", []):
        if f.get("project") == "linux" or "linux" in f["name"]:
            linux_patches.append((n, f["name"], fetch_extra(f["name"])))

for tag in ["v7.3.9", "v6.18.68", "v6.12.122"]:
    rc_t, sha = run(["git", "rev-parse", f"{tag}^{{commit}}"], cwd=LINUX_WORK)
    print(f"\n--- Linux {tag}: {sha.strip()} ---")
    if rc_t != 0:
        continue
    _, llog = run(["git", "log", "--oneline", "-n", "50", tag, "--", "drivers/xen/", "drivers/block/xen-blkback/", "drivers/net/xen-netback/"], cwd=LINUX_WORK)
    print("  recent xen commits:")
    for line in llog.splitlines()[:12]:
        print("   ", line)
    wt = f"{W}/linux-wt-{tag}"
    if os.path.exists(wt):
        run(["git", "worktree", "remove", "--force", wt], cwd=LINUX_WORK)
    run(["git", "worktree", "add", "--detach", "-q", wt, tag], cwd=LINUX_WORK, check=True)
    for n, pname, ppath in linux_patches:
        rc_r, _ = run(["git", "apply", "--check", "-R", ppath], cwd=wt)
        rc_f, _ = run(["git", "apply", "--check", ppath], cwd=wt)
        print(f"  XSA-{n} {pname:22s}: rev={'OK' if rc_r==0 else 'FAIL'} fwd={'OK' if rc_f==0 else 'FAIL'}")
    run(["git", "worktree", "remove", "--force", wt], cwd=LINUX_WORK)
