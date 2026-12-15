#!/usr/bin/env python3
import fcntl
import os
import subprocess
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
LOCK = '/tmp/opencode/completion-20261212/.tracker.lock'
GATE = '/tmp/opencode/completion-20261212/gate_push.py'
GEMINI_TEXT_CHECK = open('/home/user/sec/ledger/gemini_text_check.py').read()
COUNCIL_CLEAN = r'''
import glob, os, re
rounds = []
for base in ("/srv/lanes/council/%(lane)s", "/srv/qubes-lab/runs/completion-20261212/COUNCIL/%(lane)s"):
    rounds += [d for d in glob.glob(base + "/round-*") if os.path.isfile(d + "/SUMMARY.md")]
if not rounds:
    print("none")
else:
    last = max(rounds, key=lambda d: int(re.sub(r"\D", "", os.path.basename(d)) or 0))
    print("clean" if re.search(r"RESULT:\s*clean", open(last + "/SUMMARY.md").read(), re.I) else "not-clean " + last)
'''


def ssh(host, cmd, inp=None, timeout=300):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=timeout)


def fail(lane, why):
    print(f'DOCS-PUBLISH-FAIL {lane}: {why}', flush=True)
    return 1


def lane_host(lane):
    return subprocess.run(['bash', '/home/user/sec/ledger/lane_host.sh', lane], capture_output=True, text=True).stdout.strip() or 'aws2'


def main(lane):
    d = f'{R}/{lane}'
    rhost = lane_host(lane)
    head = ssh('aws', f'head -n1 {d}/STATUS; test -f {d}/PUBLISHED.md && echo PUBLISHED; test -s {d}/docs.patch && echo HASPATCH').stdout.splitlines()
    if not head or not head[0].lower().startswith('done'):
        return fail(lane, f'STATUS is {head[:1]}')
    if 'PUBLISHED' in head:
        return 0
    if 'HASPATCH' not in head:
        return fail(lane, 'no docs.patch')
    gchk = ssh(rhost, f'python3 - {lane} {d}/docs.patch patch', GEMINI_TEXT_CHECK).stdout.strip()
    if gchk != 'OK':
        return fail(lane, f'on {rhost}: {gchk or "authorship check failed"}; needs a Claude rewrite first')
    council = ''
    for host in (rhost, 'aws2', 'aws'):
        council = ssh(host, 'python3 -', COUNCIL_CLEAN % {'lane': lane}).stdout.strip()
        if council != 'none':
            break
    if council != 'clean':
        return fail(lane, f'council record: {council}')
    with open(LOCK, 'w') as lockf:
        fcntl.flock(lockf, fcntl.LOCK_EX)
        apply_cmd = (f'cd /srv/qubes-lab/tracker && test -z "$(git status --porcelain)" && git pull -q --ff-only && '
                     f'git apply --3way --whitespace=nowarn {d}/docs.patch && git status --porcelain | wc -l')
        a = ssh('aws', apply_cmd, timeout=600)
        if a.returncode != 0:
            ssh('aws', 'cd /srv/qubes-lab/tracker && git reset -q --hard HEAD')
            return fail(lane, 'apply failed: ' + (a.stderr or a.stdout).strip()[-300:])
        msg = f'docs: rewrite {lane[5:].lower()} for clearer prose and layout (text by Claude Fable 5.2)'
        g = subprocess.run(['python3', GATE, msg], capture_output=True, text=True, timeout=1200,
                           env=dict(os.environ, TRACKER_LOCK_HELD='1'))
        out = g.stdout + g.stderr
        commit = next((ln.split()[1] for ln in out.splitlines() if ln.startswith('PUSHED_COMMIT:')), '')
        if g.returncode != 0 or not commit:
            ssh('aws', 'cd /srv/qubes-lab/tracker && git reset -q --hard HEAD')
            return fail(lane, 'gate push failed: ' + out.strip()[-400:].replace('\n', ' | '))
    note = f'# {lane}: published\n\n- commit: {commit}\n- by: docs_publish.py (gate_push.py, secret scan passed)\n'
    ssh('aws', f'cat > {d}/PUBLISHED.md', inp=note)
    print(f'DOCS-PUBLISHED {lane} {commit}', flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
