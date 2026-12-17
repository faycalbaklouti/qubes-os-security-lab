#!/usr/bin/env python3
"""Commit and push /srv/qubes-lab/tracker after index, test, pattern and exact-secret checks.

Reads {"secrets": [...], "gh_pat": "...", "message": "..."} on stdin (sent by gate_push.py; nothing is stored here).
Pushes whenever HEAD is ahead of origin/main, so a commit made by the caller, or left by an earlier failed push,
goes out too. The token reaches git and git-lfs only through a one-shot credential helper reading the environment.
"""
import json
import os
import subprocess
import sys

TRK = "/srv/qubes-lab/tracker"
URL = "https://github.com/faycalbaklouti/qubes-os-security-lab.git"
HELPER = '!f() { echo username=faycalbaklouti; echo "password=$GH_PUSH_PAT"; }; f'


def run(cmd, check=True, env=None, capture=False):
    return subprocess.run(cmd, cwd=TRK, check=check, env=env, capture_output=capture, text=True)


def main():
    payload = json.load(sys.stdin)
    secrets = [s for s in payload.get("secrets") or [] if s]
    pat = (payload.get("gh_pat") or "").strip()
    msg = (payload.get("message") or "").strip() or "tracker: update"
    triage = f"{TRK}/verification/maintainer-triage"

    run(["python3", "-B", f"{triage}/check_index.py"])
    run(["python3", "-B", "-m", "pytest", "-q", "-p", "no:cacheprovider", f"{triage}/test_index.py"])

    if run(["git", "status", "--porcelain"], capture=True).stdout.strip():
        run(["git", "add", "-A"])
        run(["python3", "-B", f"{triage}/secret_scan.py"])
        run(["git", "commit", "-q", "-m", msg])
        print("COMMITTED_HEAD:", run(["git", "rev-parse", "--short", "HEAD"], capture=True).stdout.strip(), msg, flush=True)

    run(["git", "fetch", "-q", "origin", "main"])
    ahead = int(run(["git", "rev-list", "--count", "origin/main..HEAD"], capture=True).stdout.strip() or 0)
    if ahead == 0:
        print("NOTHING_TO_COMMIT")
        return 0

    files = run(["git", "ls-files", "-z"], capture=True).stdout.split("\0")
    needles = [s.encode("utf-8", "ignore") for s in secrets]
    hits, scanned = [], 0
    for f in files:
        p = os.path.join(TRK, f) if f else None
        if not p or not os.path.isfile(p) or os.path.getsize(p) > 5_000_000:
            continue
        scanned += 1
        data = open(p, "rb").read()
        if any(n in data for n in needles):
            hits.append(f)
    if hits:
        print(f"EXACT_SECRET_SCAN_FAIL: {len(hits)} tracked files hold a secret value: {hits[:10]}", file=sys.stderr)
        return 1
    print(f"EXACT_SECRET_SCAN_PASS: 0 hits across {scanned} tracked files", flush=True)

    env = dict(os.environ, GIT_TERMINAL_PROMPT="0", GH_PUSH_PAT=pat)
    run(["git", "-c", "credential.helper=", "-c", "credential.helper=" + HELPER, "push", "-q", URL, "HEAD:main"], env=env)
    run(["git", "fetch", "-q", "origin", "main"])
    head = run(["git", "rev-parse", "--short", "HEAD"], capture=True).stdout.strip()
    subject = run(["git", "log", "-1", "--format=%s"], capture=True).stdout.strip()
    print(f"PUSHED_COMMIT: {head} {subject} ({ahead} commit{'s' if ahead != 1 else ''})", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
