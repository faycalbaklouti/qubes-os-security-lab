#!/usr/bin/env python3
"""Run the tracker's gate-commit-push.py on AWS with local secrets passed over stdin (never stored remotely).

Usage: python3 gate_push.py [commit message]
"""
import fcntl
import json
import os
import re
import subprocess
import sys

TRACKER_LOCK = "/tmp/opencode/completion-20261212/.tracker.lock"

SECRET_FILES = [
    "/home/user/aws", "/home/user/aws2", "/home/user/aws5", "/home/user/aws6", "/home/user/aws7", "/home/user/ghub", "/home/user/hetzner", "/home/user/ovh",
    "/home/user/ovh2", "/home/user/ovh3", "/home/user/ovh4", "/home/user/ovh5", "/home/user/ovh6", "/home/user/.proton",
    "/home/user/matrix-org-tok",
    "/home/user/.config/hydroxide/bridge.pass", "/home/user/.config/hydroxide/auth.json",
    "/tmp/opencode/completion-20261212/RESUME-PASSPHRASE.txt", "/tmp/opencode/completion-20261212/RAD-PASSPHRASE.txt",
]


PUBLIC_VALUES = {"uugzozefng@proton.me"}


def looks_secret(tok):
    """Keep high-entropy values; drop labels like secret_access_key and public e-mail addresses."""
    if len(tok) < 12 or tok.lower() in PUBLIC_VALUES:
        return False
    if re.fullmatch(r"[^@\s]+@[^@\s]+\.[A-Za-z]+", tok):
        return False
    if re.fullmatch(r"[a-z_.-]+", tok):
        return False
    return bool(re.search(r"\d", tok)) or bool(re.search(r"[A-Z]", tok) and re.search(r"[a-z]", tok))


def secret_tokens():
    out = set()
    for path in SECRET_FILES:
        try:
            text = open(path, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        for line in text.splitlines():
            line = line.strip()
            for tok in [line] + re.split(r"[\s=:,;\"']+", line):
                if looks_secret(tok):
                    out.add(tok)
    return sorted(out)


def main():
    lockf = open(TRACKER_LOCK, "w")
    if os.environ.get("TRACKER_LOCK_HELD") != "1":
        fcntl.flock(lockf, fcntl.LOCK_EX)
    msg = sys.argv[1] if len(sys.argv) > 1 else ""
    payload = {"secrets": secret_tokens(),
               "gh_pat": open("/home/user/ghub", encoding="utf-8").read().strip(),
               "message": msg}
    cmd = ["ssh", "-o", "BatchMode=yes", "-o", "ControlMaster=no", "-o", "ControlPath=none",
           os.environ.get("TRACKER_HOST", "ovhvm1"),
           "python3 -B /srv/qubes-lab/scripts/gate-commit-push.py"]
    p = subprocess.run(cmd, input=json.dumps(payload).encode(), capture_output=True, timeout=900)
    out = (p.stdout + p.stderr).decode(errors="replace")
    for s in payload["secrets"] + [payload["gh_pat"]]:
        if s:
            out = out.replace(s, "[REDACTED]")
    print(out[-6000:])
    print("rc", p.returncode)
    return p.returncode


if __name__ == "__main__":
    raise SystemExit(main())
