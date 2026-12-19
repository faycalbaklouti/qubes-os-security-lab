#!/usr/bin/env python3
"""Map every in-scope file to the XSAs whose fixes touched it.

usage: xsa_history.py LANE_DIR

Sources: commit messages naming XSA-NNN anywhere in upstream xen.git (all
branches), the patch files of xsa.git, and the xsaNNN patches of the
qubes-vmm-xen queues. Paths of old commits are carried forward through the
renames recorded on the staging branch. Writes xsa-history.tsv
(path, XSA ids, fix commits) for the in-scope files of both trees.
"""
import collections
import csv
import os
import re
import subprocess
import sys

XSA_RE = re.compile(r"\bXSA[- ]?(\d{1,4})\b", re.I)


def git(repo, *args):
    return subprocess.run(["git", "-C", repo] + list(args), capture_output=True, text=True,
                          errors="replace", check=True).stdout


def rename_map(repo):
    out = git(repo, "log", "--reverse", "--diff-filter=R", "-M", "--name-status", "--format=%x01%H", "staging")
    renames = {}
    for line in out.splitlines():
        parts = line.split("\t")
        if len(parts) == 3 and parts[0].startswith("R"):
            renames[parts[1]] = parts[2]

    def forward(path):
        seen = set()
        while path in renames and path not in seen:
            seen.add(path)
            path = renames[path]
        return path
    return forward


def upstream_fixes(repo, forward):
    out = git(repo, "log", "--all", "-M", "-E", "-i", r"--grep=XSA[- ]?[0-9]+", "--name-status",
              "--format=%x01%H %ct%x02%B%x03")
    staging = set(git(repo, "rev-list", "staging").split())
    fixes = collections.defaultdict(lambda: collections.defaultdict(list))
    for block in out.split("\x01")[1:]:
        head, _, rest = block.partition("\x02")
        body, _, files = rest.partition("\x03")
        sha, ts = head.split()
        ids = sorted({int(m) for m in XSA_RE.findall(body)})
        for line in files.strip().splitlines():
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            path = forward(parts[-1])
            for x in ids:
                fixes[path][x].append((sha in staging, int(ts), sha))
    return fixes


def xsa_repo_fixes(repo, forward):
    fixes = collections.defaultdict(lambda: collections.defaultdict(list))
    names = git(repo, "ls-tree", "-r", "--name-only", "HEAD").split("\n")
    for name in names:
        m = re.match(r"(?:.*/)?xsa(\d+)", os.path.basename(name)) or re.match(r"xsa(\d+)", name)
        if not m or not name.endswith((".patch", ".diff")):
            continue
        text = git(repo, "show", f"HEAD:{name}")
        for path in set(re.findall(r"^\+\+\+ b/(\S+)", text, re.M)):
            fixes[forward(path)][int(m.group(1))].append((False, 0, f"xsa.git:{name}"))
    return fixes


def qubes_patch_fixes():
    fixes = collections.defaultdict(lambda: collections.defaultdict(list))
    for tree in ("r43", "r44"):
        for r in csv.DictReader(open(f"meta/{tree}/patches.tsv"), delimiter="\t"):
            m = re.search(r"xsa(\d+)", r["name"], re.I)
            if m:
                for path in r["files"].split(","):
                    fixes[path][int(m.group(1))].append((False, 0, f"qubes-vmm-xen:{r['name']}"))
    return fixes


def main():
    os.chdir(sys.argv[1])
    repo = "work/xen.git"
    forward = rename_map(repo)
    sources = [upstream_fixes(repo, forward), qubes_patch_fixes()]
    if os.path.isdir("work/xsa.git"):
        sources.append(xsa_repo_fixes("work/xsa.git", forward))
    paths = sorted({r["path"] for r in csv.DictReader(open("scope.tsv"), delimiter="\t")
                    if r["class"] in ("G", "D0", "BOOT")})
    rows, with_any = [], 0
    for path in paths:
        per_xsa = collections.defaultdict(list)
        for src in sources:
            for x, refs in src.get(path, {}).items():
                per_xsa[x].extend(refs)
        if per_xsa:
            with_any += 1
        ids = sorted(per_xsa)
        commits = []
        for x in ids:
            refs = sorted(per_xsa[x], key=lambda r: (not r[0], r[2].startswith(("xsa.git", "qubes")), r[1]))
            first = refs[0][2]
            ref = first[:12] if re.fullmatch(r"[0-9a-f]{40}", first) else first
            more = len({r[2] for r in refs}) - 1
            commits.append(f"XSA-{x}:{ref}" + (f"(+{more})" if more else ""))
        rows.append((path, ",".join(f"XSA-{x}" for x in ids) or "-", " ".join(commits) or "-"))
    with open("xsa-history.tsv", "w") as f:
        f.write("path\tXSA ids\tfix commits\n")
        for row in rows:
            f.write("\t".join(row) + "\n")
    print(f"paths={len(paths)} with_xsa={with_any} sources={len(sources)}")


if __name__ == "__main__":
    main()
