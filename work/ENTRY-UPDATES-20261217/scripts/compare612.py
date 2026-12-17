#!/usr/bin/env python3
"""List Xen-related fixes present in v6.18.68 but absent from v6.12.122.

Run inside a bare linux-stable clone that has v6.12, v6.12.122 and v6.18.68.
Read-only: uses only commit metadata and tree paths (no blobs needed).
"""
import json
import re
import subprocess
import sys

PATHS = [
    "drivers/block/xen-blkback", "drivers/block/xen-blkfront.c",
    "drivers/net/xen-netback", "drivers/net/xen-netfront.c",
    "drivers/xen", "drivers/pci/xen-pcifront.c",
    "drivers/input/misc/xen-kbdfront.c", "drivers/tty/hvc/hvc_xen.c",
    "drivers/scsi/xen-scsifront.c", "arch/x86/xen", "include/xen",
    "arch/x86/include/asm/xen",
]
UP_RE = re.compile(
    r"(?:^commit ([0-9a-f]{12,40}) upstream|\[ ?[Uu]pstream commit ([0-9a-f]{12,40}) ?\]"
    r"|^\(cherry picked from commit ([0-9a-f]{12,40})\))", re.M)
FIXES_RE = re.compile(r"^Fixes:\s*([0-9a-f]{8,40})", re.M)
CVE_RE = re.compile(r"CVE-\d{4}-\d+")
XSA_RE = re.compile(r"XSA-\d+")


def git(*args):
    return subprocess.run(("git",) + args, check=True, capture_output=True,
                          text=True, errors="replace").stdout


def commits(rng):
    out = git("log", "--no-merges", "--format=%H%x00%s%x00%B%x1e", rng, "--", *PATHS)
    res = []
    for rec in out.split("\x1e"):
        rec = rec.strip("\n")
        if not rec:
            continue
        sha, subj, body = rec.split("\x00", 2)
        res.append((sha, subj, body))
    return res


def upstream_of(sha, body):
    m = UP_RE.search(body)
    if m:
        return next(g for g in m.groups() if g)
    return sha


def files_of(sha):
    return [f for f in git("show", "--format=", "--name-only", "--no-renames", sha).split("\n") if f]


def exists(sha):
    return subprocess.run(("git", "cat-file", "-e", sha + "^{commit}"),
                          capture_output=True).returncode == 0


def is_ancestor(a, b):
    return subprocess.run(("git", "merge-base", "--is-ancestor", a, b),
                          capture_output=True).returncode == 0


def main():
    new = commits("v6.12..v6.18.68")
    old = commits("v6.12..v6.12.122")
    old_up = {}
    old_subj = {}
    for sha, subj, body in old:
        old_up[upstream_of(sha, body)[:12]] = sha
        old_subj[subj.strip()] = sha
    rows = []
    for sha, subj, body in new:
        fixes = FIXES_RE.findall(body)
        cves = CVE_RE.findall(body)
        xsas = XSA_RE.findall(body)
        stable = "stable@vger.kernel.org" in body or "<email>" in body
        is_fix = bool(fixes or cves or xsas or stable)
        if not is_fix:
            continue
        up = upstream_of(sha, body)
        in_612 = old_up.get(up[:12]) or old_subj.get(subj.strip())
        status = "present" if in_612 else "absent"
        fix_targets = []
        for f in fixes:
            if exists(f):
                in_old = is_ancestor(f, "v6.12.122")
                in_base = is_ancestor(f, "v6.12")
                fix_targets.append({"sha": f, "in_6.12.122": in_old, "in_v6.12": in_base})
            else:
                # older than the shallow boundary (Nov 2024), so part of v6.12
                fix_targets.append({"sha": f, "in_6.12.122": True, "in_v6.12": True,
                                    "note": "older than clone boundary"})
        applies = (not fixes) or any(t["in_6.12.122"] for t in fix_targets)
        rows.append({
            "sha": sha[:12], "upstream": up[:12], "subject": subj.strip(),
            "files": files_of(sha), "fixes": fix_targets, "cves": sorted(set(cves)),
            "xsas": sorted(set(xsas)), "stable_tag": stable, "in_6.12.122": status,
            "backport_sha": (in_612 or "")[:12], "bug_in_6.12": applies,
        })
    json.dump(rows, sys.stdout, indent=1)


if __name__ == "__main__":
    main()
