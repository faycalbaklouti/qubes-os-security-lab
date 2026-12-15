#!/usr/bin/env python3
# usage: final-check.py   (run on the lab host) checks this lane's four queue items against the files they name
import hashlib, json, os, subprocess
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
L = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin"
C = "/srv/qubes-lab/runs/completion-20261212/COUNCIL"
REPO = "/srv/qubes-lab/repos/qubes-core-admin"
bad = 0
for n in (1000, 1029, 1032, 1036):
    iid = f"RESUBMIT-CODE-core-admin-{n}"
    where = [d for d in ("items", "claimed", "held", "done") if os.path.exists(f"{Q}/{d}/{iid}.json")]
    item = json.load(open(f"{Q}/{where[0]}/{iid}.json"))
    same = open(f"{Q}/{where[0]}/{iid}.json").read() == open(f"{L}/PR-{n}/{iid}.json").read()
    missing = [p for p in item["planned"] if not os.path.exists(p)]
    bundle = f"{L}/PR-{n}/qubes-core-admin-{n}.bundle"
    sha = hashlib.sha256(open(bundle, "rb").read()).hexdigest()
    heads = subprocess.run(["git", "-C", REPO, "bundle", "list-heads", bundle], capture_output=True, text=True).stdout.split()
    verify = subprocess.run(["git", "-C", REPO, "bundle", "verify", bundle], capture_output=True, text=True)
    tree_rec = open(f"{C}/{iid}/round-{max(int(d.split('-')[1]) for d in os.listdir(f'{C}/{iid}') if d.startswith('round-'))}/TREE_HASH").read().strip()
    last = sorted(d for d in os.listdir(f"{C}/{iid}") if d.startswith("round-"))[-1]
    result = [l for l in open(f"{C}/{iid}/{last}/SUMMARY.md") if l.startswith("RESULT")][0].strip()
    kind = open(f"{C}/{iid}/{last}/SUMMARY.md").readline().split("(")[1].split(",")[0]
    ok = (not missing and sha == item["bundle_sha256"] and heads and heads[0] == item["head_commit"] and verify.returncode == 0
          and tree_rec == item["tree_hash"] and "clean" in result and kind == "shape" and same and item["notes"].startswith("Security grounds:"))
    bad += 0 if ok else 1
    print(n, "OK" if ok else "PROBLEM", "| in", where, "| item = lane copy:", same, "| missing:", missing, "| bundle sha ok:", sha == item["bundle_sha256"],
          "| bundle head ok:", bool(heads) and heads[0] == item["head_commit"], "| verify rc:", verify.returncode,
          "| TREE_HASH = item tree:", tree_rec == item["tree_hash"], "|", last, kind, result)
for f in ("SUMMARY.md", "NOTES.md", "PR-1033/DECISION.md", "TRACKER-NOTE-firewall-timer-removed-qube.md", "TRACKER-NOTE-client-restore-backup-restore-tags.md"):
    print(f, os.path.getsize(f"{L}/{f}"), "bytes")
print("problems:", bad)
