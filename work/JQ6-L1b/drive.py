#!/usr/bin/env python3
import fcntl
import os
import subprocess

SSH = ["ssh", "-o", "BatchMode=yes", "-o", "ControlMaster=no", "-o", "ControlPath=none", "aws"]
lock = open("/tmp/opencode/completion-20261212/.tracker.lock", "w")
fcntl.flock(lock, fcntl.LOCK_EX)
subprocess.run(["scp", "-q", "-o", "BatchMode=yes", "-o", "ControlMaster=no", "-o", "ControlPath=none",
                "/tmp/opencode/jq6l1b/edit_tracker.py",
                "aws:/srv/qubes-lab/runs/completion-20261212/JQ6-L1b/edit_tracker.py"], check=True)
st = subprocess.run(SSH + ["cd /srv/qubes-lab/tracker && git pull -q --ff-only && git status --short | head"],
                    capture_output=True, text=True)
print("pre-status:", st.stdout, st.stderr)
if st.stdout.strip():
    raise SystemExit("tracker not clean, stopping")
r = subprocess.run(SSH + ["python3 -B /srv/qubes-lab/runs/completion-20261212/JQ6-L1b/edit_tracker.py && "
                          "cd /srv/qubes-lab/tracker && git status --short && git diff --stat"],
                   capture_output=True, text=True)
print(r.stdout, r.stderr)
if r.returncode:
    raise SystemExit("edit failed")
env = dict(os.environ, TRACKER_LOCK_HELD="1")
g = subprocess.run(["python3", "/tmp/opencode/completion-20261212/gate_push.py",
                    "advisories 23, 53, README chain 5: corrected 12 Dec (builderv2 host-git retest, "
                    "gui-daemon MapNotify live proof and per-finding status)"], env=env)
raise SystemExit(g.returncode)
