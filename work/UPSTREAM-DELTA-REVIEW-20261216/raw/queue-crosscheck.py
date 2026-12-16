#!/usr/bin/env python3
"""Cross-check the judge queue against the upstream delta of 14-16 Dec 2026.

For every queued item whose target names a repository that moved, list the
files its planned patch files touch (parsed from `diff --git` lines), the
files the delta changed in that repository, and the overlap. Items whose
planned files are missing on this host are reported as such.
Run on the lab host: queue-crosscheck.py <items dir> <delta-files.tsv> <tips.tsv>
"""
import glob
import json
import os
import re
import sys

items_dir, delta_tsv, tips_tsv = sys.argv[1:4]

REPOS = [
    "qubes-app-linux-usb-proxy", "qubes-builder-rpm", "qubes-builderv2",
    "qubes-core-admin-client", "qubes-core-admin-linux", "qubes-core-admin",
    "qubes-desktop-linux-menu", "qubes-linux-kernel", "qubes-mirage-firewall",
    "qubes-secpack",
]

delta = {}
for line in open(delta_tsv):
    line = line.rstrip("\n")
    if not line:
        continue
    repo, path = line.split("\t", 1)
    delta.setdefault(repo, set()).add(path)

tips = {}
for line in open(tips_tsv):
    parts = line.rstrip("\n").split("\t")
    if len(parts) >= 3:
        tips[parts[0]] = (parts[1], parts[2])


def repo_of(target):
    # longest name first so qubes-core-admin-client is not read as qubes-core-admin
    for r in sorted(REPOS, key=len, reverse=True):
        if re.search(r"(^|[/ ])" + re.escape(r) + r"([#\s(),:]|$)", target):
            return r
    return None


def patch_files(path):
    files = set()
    try:
        with open(path, errors="replace") as fh:
            for line in fh:
                m = re.match(r"^diff --git a/(\S+) b/(\S+)", line)
                if m:
                    files.add(m.group(2))
                m = re.match(r"^\+\+\+ b/(\S+)", line)
                if m:
                    files.add(m.group(1))
    except OSError:
        return None
    return files


rows = []
for f in sorted(glob.glob(os.path.join(items_dir, "*.json"))):
    try:
        d = json.load(open(f))
    except Exception as e:  # noqa: BLE001
        rows.append((os.path.basename(f), "ERR", str(e), "", "", ""))
        continue
    target = str(d.get("target", ""))
    repo = repo_of(target)
    if repo is None:
        continue
    planned = d.get("planned") or []
    if isinstance(planned, str):
        planned = re.findall(r"'([^']+)'", planned) or [planned]
    touched = set()
    missing = []
    patches = 0
    for p in planned:
        if not isinstance(p, str):
            continue
        if not os.path.exists(p):
            missing.append(os.path.basename(p))
            continue
        if p.endswith((".patch", ".diff")):
            patches += 1
            touched |= patch_files(p) or set()
    for k in ("files", "touched_files"):
        v = d.get(k)
        if isinstance(v, list):
            touched |= set(map(str, v))
    overlap = sorted(touched & delta.get(repo, set()))
    base = str(d.get("base_commit") or d.get("base") or "")
    m = re.search(r"\b([0-9a-f]{12,40})\b", target)
    if not re.match(r"^[0-9a-f]{7,40}$", base) and m:
        base = m.group(1)
    rows.append((
        os.path.basename(f)[:-5], d.get("kind", "?"), repo, target[:90],
        base[:12], str(d.get("not_before", "")),
        f"patches={patches} files={len(touched)} overlap={','.join(overlap) or '-'}"
        + (f" MISSING={';'.join(missing)}" if missing else ""),
    ))

print("item\tkind\trepo\ttarget\tbase\tnot_before\tcheck")
for r in rows:
    print("\t".join(str(x) for x in r))
print(f"# {len(rows)} items in the repositories that moved; tips: "
      + ", ".join(f"{k}={v[1][:12]}" for k, v in tips.items()))
