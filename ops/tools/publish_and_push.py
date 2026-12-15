#!/usr/bin/env python3
"""Publish one proof folder to the public tracker and push it, safely from any lane.

Usage:
  python3 publish_and_push.py --src <dir on AWS> --name <owner__repo__topic> \
      --row "| <PR or issue> | <what was run> | <result> | [README.md](<name>/README.md) |" \
      --msg "proofs: add the end-to-end record for <thing>" [--exclude GLOB ...]

Runs under the tracker lock shared with gate_push.py, so lanes never mix their files:
fast-forwards the AWS tracker checkout, copies the folder with publish_proof.py (scrubs lab names),
adds the row to proofs/README.md, refuses if git would ignore any copied file, runs the secret scans
and pushes through gate_push.py. Prints TRACKER_SHA=<full sha> and the README permalink.
"""
import argparse
import fcntl
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TRACKER_LOCK = os.path.join(HERE, '.tracker.lock')
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
RUNS = '/srv/qubes-lab/runs/completion-20261212'
TRK = '/srv/qubes-lab/tracker'


def aws(cmd, inp=None, timeout=600):
    p = subprocess.run(AWS + [cmd], input=inp, capture_output=True, text=True, timeout=timeout)
    if p.returncode != 0:
        raise SystemExit(f'AWS command failed ({p.returncode}): {cmd}\n{p.stdout[-2000:]}\n{p.stderr[-2000:]}')
    return p.stdout


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', required=True)
    ap.add_argument('--name', required=True)
    ap.add_argument('--row', required=True)
    ap.add_argument('--msg', required=True)
    ap.add_argument('--exclude', action='append', default=[])
    a = ap.parse_args()
    # Undo a copy: remove it, then bring back whatever HEAD already had there (a folder published earlier).
    restore = f'rm -rf proofs/{a.name}; git checkout -q HEAD -- proofs/{a.name} 2>/dev/null || true'
    lockf = open(TRACKER_LOCK, 'w')
    fcntl.flock(lockf, fcntl.LOCK_EX)
    try:
        dirty = aws(f'cd {TRK} && git status --short | head -5')
        if dirty.strip():
            raise SystemExit(f'tracker checkout has uncommitted changes; not publishing:\n{dirty}')
        aws(f'cd {TRK} && git fetch -q origin && git merge -q --ff-only origin/main')
        excl = ' '.join(f"--exclude='{e}'" for e in a.exclude)
        out = aws(f'cd {TRK} && python3 -B {RUNS}/publish_proof.py {a.src} {a.name} {excl}')
        print(out.strip())
        if 'WARNING: git ignores' in out:
            aws(f'cd {TRK} && git checkout -- proofs/README.md 2>/dev/null; {restore}')
            raise SystemExit('some files would be ignored by git; fix .gitignore or rename them, then retry')
        script = (
            'import sys\n'
            f'p = "{TRK}/proofs/README.md"\n'
            'row = sys.stdin.read().strip()\n'
            's = open(p).read()\n'
            f'if "{a.name}/" not in s:\n'
            '    s = s.rstrip("\\n") + "\\n" + row + "\\n"\n'
            '    open(p, "w").write(s)\n')
        aws(f"python3 -c '{script}'", inp=a.row)
        if not aws(f'cd {TRK} && git status --porcelain -- proofs/{a.name} proofs/README.md').strip():
            # Same bytes as an earlier publication (an issue and its PR often share a folder): report that commit.
            # Pushing would stage nothing, and the secret scan refuses an empty set.
            sha = aws(f'cd {TRK} && git log -1 --format=%H origin/main -- proofs/{a.name}').strip()
            print(f'TRACKER_SHA={sha}')
            print(f'README=https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{sha}/proofs/{a.name}/README.md')
            return
        env = dict(os.environ, TRACKER_LOCK_HELD='1')
        p = subprocess.run(['python3', os.path.join(HERE, 'gate_push.py'), a.msg], env=env,
                           capture_output=True, text=True, timeout=1200)
        tail = (p.stdout + p.stderr)[-1500:]
        print(tail)
        if 'PUSHED_COMMIT' not in tail:
            if 'COMMITTED_HEAD' not in tail:
                aws(f'cd {TRK} && git reset -q HEAD -- proofs/{a.name} proofs/README.md 2>/dev/null || true; '
                    f'git checkout -q -- proofs/README.md 2>/dev/null || true; {restore}')
            raise SystemExit('push failed; uncommitted proof staging rolled back (or tell the orchestrator if a local commit exists)')
        sha = subprocess.run(['git', 'ls-remote', 'https://github.com/faycalbaklouti/qubes-os-security-lab.git',
                              'refs/heads/main'], capture_output=True, text=True, timeout=60).stdout.split()[0]
        print(f'TRACKER_SHA={sha}')
        print(f'README=https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{sha}/proofs/{a.name}/README.md')
    finally:
        fcntl.flock(lockf, fcntl.LOCK_UN)


if __name__ == '__main__':
    main()
