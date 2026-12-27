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
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none',
       os.environ.get('TRACKER_HOST', 'ovhvm1')]
RUNS = '/srv/qubes-lab/runs/completion-20261212'
TRK = '/srv/qubes-lab/tracker'


def aws(cmd, inp=None, timeout=600):
    p = subprocess.run(AWS + [cmd], input=inp, capture_output=True, text=True, timeout=timeout)
    if p.returncode != 0:
        raise SystemExit(f'AWS command failed ({p.returncode}): {cmd}\n{p.stdout[-2000:]}\n{p.stderr[-2000:]}')
    return p.stdout


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', action='append', required=True)
    ap.add_argument('--name', action='append', required=True)
    ap.add_argument('--row', action='append', required=True)
    ap.add_argument('--msg', required=True)
    ap.add_argument('--exclude', action='append', default=[])
    a = ap.parse_args()
    if not len(a.src) == len(a.name) == len(a.row):
        raise SystemExit('give one --name and one --row for each --src')
    # Folders that link each other are published in one push, so the tracker's index check sees them together.
    folders = list(zip(a.src, a.name, a.row))
    paths = ' '.join(f'proofs/{name}' for _, name, _ in folders)
    # Undo the copies: remove them, then bring back whatever HEAD already had there (folders published earlier).
    restore = '; '.join(f'rm -rf proofs/{name}; git checkout -q HEAD -- proofs/{name} 2>/dev/null || true' for _, name, _ in folders)
    lockf = open(TRACKER_LOCK, 'w')
    fcntl.flock(lockf, fcntl.LOCK_EX)
    try:
        dirty = aws(f'cd {TRK} && git status --short | head -5')
        if dirty.strip():
            raise SystemExit(f'tracker checkout has uncommitted changes; not publishing:\n{dirty}')
        aws(f'cd {TRK} && git fetch -q origin && git merge -q --ff-only origin/main')
        excl = ' '.join(f"--exclude='{e}'" for e in a.exclude)
        for src, name, row in folders:
            out = aws(f'cd {TRK} && python3 -B {RUNS}/publish_proof.py {src} {name} {excl}')
            print(out.strip())
            if 'WARNING: git ignores' in out:
                aws(f'cd {TRK} && git checkout -- proofs/README.md 2>/dev/null; {restore}')
                raise SystemExit('some files would be ignored by git; fix .gitignore or rename them, then retry')
            script = (
                'import sys\n'
                f'p = "{TRK}/proofs/README.md"\n'
                'row = sys.stdin.read().strip()\n'
                's = open(p).read()\n'
                f'if "{name}/" not in s:\n'
                '    s = s.rstrip("\\n") + "\\n" + row + "\\n"\n'
                '    open(p, "w").write(s)\n')
            aws(f"python3 -c '{script}'", inp=row)
        if not aws(f'cd {TRK} && git status --porcelain -- {paths} proofs/README.md').strip():
            # Same bytes as an earlier publication (an issue and its PR often share a folder): report that commit.
            # Pushing would stage nothing, and the secret scan refuses an empty set.
            # Point at the remote's head, not at the folder's last commit: the head has these same files and also every
            # sibling folder published since, which a README may link (16 Dec, the two xenvbd pages). The folder must be
            # identical there, or an earlier push of it hasn't reached the remote (16 Dec, #488 pinned without final.patch).
            aws(f'cd {TRK} && git fetch -q origin main')
            head = aws(f'cd {TRK} && git rev-parse origin/main').strip()
            for _, name, _ in folders:
                same = aws(f'cd {TRK} && test "$(git rev-parse HEAD:proofs/{name})" = "$(git rev-parse origin/main:proofs/{name} 2>/dev/null)" && echo same').strip()
                if same != 'same':
                    raise SystemExit(f'proofs/{name} differs between this checkout and the remote; retry after the next gate push')
                print(f'TRACKER_SHA={head}')
                print(f'README=https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{head}/proofs/{name}/README.md')
            return
        env = dict(os.environ, TRACKER_LOCK_HELD='1')
        p = subprocess.run(['python3', os.path.join(HERE, 'gate_push.py'), a.msg], env=env,
                           capture_output=True, text=True, timeout=1200)
        tail = (p.stdout + p.stderr)[-1500:]
        print(tail)
        if 'PUSHED_COMMIT' not in tail:
            if 'COMMITTED_HEAD' not in tail:
                aws(f'cd {TRK} && git reset -q HEAD -- {paths} proofs/README.md 2>/dev/null || true; '
                    f'git checkout -q -- proofs/README.md 2>/dev/null || true; {restore}')
            raise SystemExit('push failed; uncommitted proof staging rolled back (or tell the orchestrator if a local commit exists)')
        sha = subprocess.run(['git', 'ls-remote', 'https://github.com/faycalbaklouti/qubes-os-security-lab.git',
                              'refs/heads/main'], capture_output=True, text=True, timeout=60).stdout.split()[0]
        print(f'TRACKER_SHA={sha}')
        for _, name, _ in folders:
            print(f'README=https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{sha}/proofs/{name}/README.md')
    finally:
        fcntl.flock(lockf, fcntl.LOCK_UN)


if __name__ == '__main__':
    main()
