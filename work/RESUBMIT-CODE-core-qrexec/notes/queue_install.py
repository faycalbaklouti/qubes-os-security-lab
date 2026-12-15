#!/usr/bin/env python3
import hashlib
import json
import os
import pathlib
import subprocess
import sys

q = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE")
staged = pathlib.Path(sys.argv[2])
mode = sys.argv[1]
item = json.loads(staged.read_text())
ident = item["id"]
problems = []
for key in ("id", "lane", "kind", "target", "planned", "proof", "not_before", "notes"):
    if key not in item:
        problems.append(f"missing key {key}")
for path in item["planned"]:
    p = pathlib.Path(path)
    if not p.is_file() or p.stat().st_size == 0:
        problems.append(f"planned path missing or empty: {path}")
proof_dir = pathlib.Path(item["proof"].split(" ")[0])
if not (proof_dir / "README.md").is_file():
    problems.append(f"proof folder has no README.md: {proof_dir}")
for sub in ("items", "claimed", "done", "held"):
    for p in (q / sub).iterdir():
        if p.name in (ident, ident + ".json", ident + ".md"):
            problems.append(f"already in the queue: {sub}/{p.name}")
bundle = [p for p in item["planned"] if p.endswith(".bundle")][0]
repo = "/srv/qubes-lab/repos/qubes-core-qrexec"
heads = subprocess.run(["git", "-C", repo, "bundle", "list-heads", bundle], capture_output=True, text=True)
print("bundle heads:", heads.stdout.strip() or heads.stderr.strip())
if item["head_commit"] not in heads.stdout:
    problems.append("bundle does not list head_commit")
print("bundle sha256:", hashlib.sha256(pathlib.Path(bundle).read_bytes()).hexdigest())
tree_file = [p for p in item["planned"] if p.endswith("/TREE")][0]
if pathlib.Path(tree_file).read_text().strip() != item["tree_hash"]:
    problems.append("round-4/TREE differs from tree_hash")
print(f"{len(item['planned'])} planned paths checked; notes {len(item['notes'])} characters; problems: {problems or 'none'}")
if problems:
    sys.exit(1)
if mode == "install":
    tmp = q / "items" / f".{ident}.json.tmp"
    tmp.write_text(staged.read_text())
    os.replace(tmp, q / "items" / f"{ident}.json")
    final = q / "items" / f"{ident}.json"
    print("installed", final, final.stat().st_size, "bytes, sha256",
          hashlib.sha256(final.read_bytes()).hexdigest())
    json.loads(final.read_text())
