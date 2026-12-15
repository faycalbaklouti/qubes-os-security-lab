#!/usr/bin/env python3
import fcntl, os, subprocess, sys

LOCK = "/tmp/opencode/completion-20261212/.tracker.lock"
AWS = ["ssh", "-o", "BatchMode=yes", "-o", "ControlMaster=no", "-o", "ControlPath=none", "aws"]
RUN = "/srv/qubes-lab/runs/completion-20261212/T4"
TRK = "/srv/qubes-lab/tracker"
MSG = ("index: link qubes-issues #11393-#11397 and #1962, move check_index to the 12 Dec issue snapshot")


def aws(cmd):
    p = subprocess.run(AWS + [cmd], capture_output=True, text=True, timeout=600)
    print(p.stdout + p.stderr)
    if p.returncode:
        sys.exit(f"failed: {cmd}")
    return p.stdout


lockf = open(LOCK, "w")
fcntl.flock(lockf, fcntl.LOCK_EX)
try:
    if aws(f"cd {TRK} && git status --short | head -5").strip():
        sys.exit("tracker dirty; stop")
    aws(f"cd {TRK} && git fetch -q origin && git merge -q --ff-only origin/main && git log --oneline -1")
    aws(f"cd {TRK} && python3 -B {RUN}/t4_edit.py && cp {RUN}/github-issues-2026-12-12.json verification/maintainer-triage/ "
        f"&& git add -A && python3 -B verification/maintainer-triage/check_index.py "
        f"&& cd verification/maintainer-triage && python3 -B -m pytest -q -p no:cacheprovider test_index.py | tail -2 && cd {TRK} && git diff --cached --stat")
    env = dict(os.environ, TRACKER_LOCK_HELD="1")
    p = subprocess.run(["python3", "/tmp/opencode/completion-20261212/gate_push.py", MSG], env=env,
                       capture_output=True, text=True, timeout=1200)
    print((p.stdout + p.stderr)[-3000:])
    aws(f"cd {TRK} && git status -sb | head -3 && git log --oneline -1 && git rev-parse HEAD origin/main")
finally:
    fcntl.flock(lockf, fcntl.LOCK_UN)
