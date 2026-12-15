#!/usr/bin/env python3
import fcntl
import inspect
import os
import re
import subprocess
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
LOCK = '/tmp/opencode/completion-20261212/.tracker.lock'
GATE = '/tmp/opencode/completion-20261212/gate_push.py'
TRACKER = '/srv/qubes-lab/tracker'
# The gate stages with `git add -A`, so whatever a failed run leaves behind (tracked or new untracked files)
# would go out with the next push or poison the checkout for every other publisher.
UNDO = f'cd {TRACKER} && git reset -q --hard HEAD && git clean -q -fd'
# gate_push.py's secret scan refuses VM machine IDs, which verbatim kernel command lines in logs carry; redact them in
# the text files the patch changed instead of failing the publish (FINDINGS-EXP-U40, 15 Dec).
MACHINE_ID = r'systemd\.machine_id=[0-9a-f]{32}'
SCRUB = (f'cd {TRACKER} && {{ git diff --name-only HEAD; git ls-files --others --exclude-standard; }} | sort -u | '
         'while IFS= read -r f; do case "$f" in *.md|*.log|*.txt|*.json|*.cast|*.yml|*.yaml|*.sh|*.py|*.patch|*.diff|*.csv) ;; '
         f'*) continue ;; esac; [ -f "$f" ] && grep -q -E \'{MACHINE_ID}\' -- "$f" && '
         f'sed -i -E \'s/{MACHINE_ID}/systemd.machine_id=<redacted>/g\' -- "$f" && echo "scrubbed $f"; done; true')
STYLE_CHECK = os.path.expanduser('~/.omo/agent/skills/qubes-description-quality/tools/style-check')
GEMINI_TEXT_CHECK = open('/home/user/sec/ledger/gemini_text_check.py').read()


def round_order(path):
    """A rerun keeps the plain name: round-6 sorts after round-5-incomplete-2, and round-5 after its tries."""
    m = re.match(r'round-(\d+)(?:-incomplete-(\d+))?$', os.path.basename(path))
    if not m:
        return (-1, 0, 0)
    return (int(m[1]), 0 if m[2] else 1, int(m[2] or 0))


COUNCIL_RECORD = 'import glob, os, re\n' + inspect.getsource(round_order) + r'''
rounds = []
for base in ("/srv/lanes/council/%(lane)s", "/srv/qubes-lab/runs/completion-20261212/COUNCIL/%(lane)s"):
    rounds += [d for d in glob.glob(base + "/round-*") if os.path.isfile(d + "/SUMMARY.md")]
if not rounds:
    print("none")
else:
    print(open(max(rounds, key=round_order) + "/SUMMARY.md").read())
'''
WRITERS = {
    'claude-fable-5-1': 'Claude Fable 5.1',
    'claude-fable-5-2': 'Claude Fable 5.2',
    'claude-opus-5-5': 'Claude Opus 5.5',
}


def commit_message(lane: str, summary: str) -> str | None:
    """Credit the approved draft, not the model requested when the job started."""
    header = re.match(rf'# Council {re.escape(lane)}, round \d+ \(prose, [^)\n]+\), author (.+)', summary)
    if not header or re.findall(r'^RESULT: (\S+)', summary, re.MULTILINE) != ['clean']:
        return None
    writers = []
    for entry in header.group(1).split(', '):
        # A draft can credit different writers for different pages.
        model = re.fullmatch(r'(?:(?:ai-gateway-)?anthropic/)?([\w-]+)(?: \([^()]*\))?', entry)
        if not model or model[1] not in WRITERS:
            return None
        name = WRITERS[model[1]]
        if name not in writers:
            writers.append(name)
    if lane.startswith('FINDINGS-'):
        subject = f"findings: write up {lane.removeprefix('FINDINGS-').lower()}"
    else:
        subject = f"docs: rewrite {lane.removeprefix('DOCS-').lower()} for clarity"
    return f'{subject}\n\nModels used: reviewed draft by {" and ".join(writers)}.'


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
        council = ssh(host, 'python3 -', COUNCIL_RECORD % {'lane': lane}).stdout.strip()
        if council != 'none':
            break
    msg = commit_message(lane, council)
    if not msg:
        return fail(lane, 'missing clean prose review or unrecognized draft author')
    check = subprocess.run([STYLE_CHECK, '--kind', 'commit-msg', '--repo',
                            'faycalbaklouti/qubes-os-security-lab', '-'],
                           input=msg, capture_output=True, text=True)
    if check.returncode:
        return fail(lane, 'commit message: ' + (check.stdout or check.stderr).strip().replace('\n', ' | '))
    with open(LOCK, 'w') as lockf:
        fcntl.flock(lockf, fcntl.LOCK_EX)
        dirty = ssh('aws', f'cd {TRACKER} && git status --porcelain')
        if dirty.returncode != 0 or dirty.stdout.strip():
            # Someone else's changes: never reset them.
            return fail(lane, 'tracker checkout has uncommitted changes; nothing applied')
        a = ssh('aws', f'cd {TRACKER} && git fetch -q origin && git merge -q --ff-only origin/main && '
                       f'git apply --3way --whitespace=nowarn {d}/docs.patch', timeout=600)
        if a.returncode != 0:
            ssh('aws', UNDO)
            return fail(lane, 'apply failed: ' + (a.stderr or a.stdout).strip()[-300:])
        for line in ssh('aws', SCRUB).stdout.splitlines():
            if line.startswith('scrubbed '):
                print(f'DOCS-SCRUBBED {lane}: VM machine ID redacted in {line[9:]}', flush=True)
        g = subprocess.run(['python3', GATE, msg], capture_output=True, text=True, timeout=1200,
                           env=dict(os.environ, TRACKER_LOCK_HELD='1'))
        out = g.stdout + g.stderr
        commit = next((ln.split()[1] for ln in out.splitlines() if ln.startswith('PUSHED_COMMIT:')), '')
        if g.returncode != 0 or not commit:
            ssh('aws', UNDO)
            return fail(lane, 'gate push failed: ' + out.strip()[-400:].replace('\n', ' | '))
    note = f'# {lane}: published\n\n- commit: {commit}\n- by: docs_publish.py (gate_push.py, secret scan passed)\n'
    ssh('aws', f'cat > {d}/PUBLISHED.md', inp=note)
    print(f'DOCS-PUBLISHED {lane} {commit}', flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
