#!/usr/bin/env python3
"""The GitHub token reaches the lab host only over stdin, never on disk or in argv there.
Prints exactly one SUBMISSIONS-REFRESH line (ok, unchanged or fail): the monitor filter matches it.
"""
import fcntl
import os
import subprocess
import sys

LOCK = "/tmp/opencode/completion-20261212/.tracker.lock"
GATE = "/tmp/opencode/completion-20261212/gate_push.py"
TRACKER = "/srv/qubes-lab/tracker"
PAGE = "docs/submissions.md"
IDENTITY = ["-c", "user.name=faycalbaklouti", "-c", "user.email=133955468+faycalbaklouti@users.noreply.github.com"]
TRACKER_HOST = os.environ.get("TRACKER_HOST", "ovhvm1")
SSH = ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=20", "-o", "ControlMaster=no", "-o", "ControlPath=none", TRACKER_HOST]


def remote(cmd, stdin=None, timeout=600):
    return subprocess.run(SSH + [cmd], input=stdin, capture_output=True, text=True, timeout=timeout)


def fail(step, proc):
    tail = (proc.stdout + proc.stderr).strip().splitlines()[-3:]
    print(f"SUBMISSIONS-REFRESH fail at {step}: {' | '.join(tail)[:400]}")
    return 1


def main():
    token = open("/home/user/ghub", encoding="utf-8").read().split()[-1]
    with open(LOCK, "w") as lockf:
        fcntl.flock(lockf, fcntl.LOCK_EX)
        dirty = remote(f"git -C {TRACKER} status --porcelain")
        if dirty.returncode != 0:
            return fail("status", dirty)
        if dirty.stdout.strip():
            print(f"SUBMISSIONS-REFRESH fail at status: the shared checkout has uncommitted changes: {dirty.stdout.split()[:6]}")
            return 1
        sync = remote(f"git -C {TRACKER} fetch -q origin && git -C {TRACKER} merge -q --ff-only origin/main")
        if sync.returncode != 0:
            return fail("sync", sync)
        gen = remote(f"read -r GITHUB_TOKEN; export GITHUB_TOKEN; cd {TRACKER} && python3 -B tools/refresh_submissions.py", stdin=token + "\n")
        if gen.returncode != 0:
            return fail("generate", gen)
        changed = remote(f"git -C {TRACKER} status --porcelain")
        paths = {line[3:] for line in changed.stdout.splitlines()}
        if not paths:
            print(f"SUBMISSIONS-REFRESH unchanged: {gen.stdout.strip()[-120:]}")
            return 0
        if paths != {PAGE}:
            remote(f"git -C {TRACKER} checkout -- . && git -C {TRACKER} clean -fdq -- docs")
            print(f"SUBMISSIONS-REFRESH fail at generate: unexpected paths changed {sorted(paths)[:6]} (reverted)")
            return 1
        commit = remote(f"git -C {TRACKER} {' '.join(IDENTITY)} commit -q -m 'docs: refresh the list of submissions' -- {PAGE}")
        if commit.returncode != 0:
            return fail("commit", commit)
        push = subprocess.run([sys.executable, GATE], env={**os.environ, "TRACKER_LOCK_HELD": "1"}, capture_output=True, text=True, timeout=1200)
        if push.returncode != 0 or "PUSHED_COMMIT" not in push.stdout:
            return fail("push", push)
        pushed = [line for line in push.stdout.splitlines() if line.startswith("PUSHED_COMMIT")][-1]
        print(f"SUBMISSIONS-REFRESH ok: {gen.stdout.strip()[-80:]}; {pushed}")
        return 0


if __name__ == "__main__":
    sys.exit(main())
