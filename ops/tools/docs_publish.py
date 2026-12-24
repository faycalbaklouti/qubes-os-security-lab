#!/usr/bin/env python3
import fcntl
import inspect
import json
import os
import re
import subprocess
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
LOCK = '/tmp/opencode/completion-20261212/.tracker.lock'
GATE = '/tmp/opencode/completion-20261212/gate_push.py'
PUBLISH = '/tmp/opencode/completion-20261212/publish_and_push.py'
PROOF_LINK = re.compile(r'\.\./proofs/([\w.-]+)/')
SIBLING_LINK = re.compile(r'\.\./([\w.-]+__[\w.-]+)/')
TRACKER = '/srv/qubes-lab/tracker'
# The gate stages with `git add -A`, so whatever a failed run leaves behind (tracked or new untracked files)
# would go out with the next push or poison the checkout for every other publisher.
UNDO = f'cd {TRACKER} && git reset -q --hard HEAD && git clean -q -fd'
# gate_push.py's secret scan refuses VM machine IDs, which verbatim kernel command lines in logs carry; redact them in
# the text files the patch changed instead of failing the publish (FINDINGS-EXP-U40, 15 Dec).
MACHINE_ID = r'systemd\.machine_id=[0-9a-f]{32}'
SCRUB = (f'cd {TRACKER} && {{ git diff --name-only HEAD; git ls-files --others --exclude-standard; }} | sort -u | '
         'while IFS= read -r f; do case "$f" in *.md|*.log|*.txt|*.json|*.cast|*.yml|*.yaml|*.sh|*.py|*.patch|*.diff|*.csv|*.xml|*.conf|*.cfg) ;; '
         f'*) continue ;; esac; [ -f "$f" ] && grep -q -E \'{MACHINE_ID}\' -- "$f" && '
         f'sed -i -E \'s/{MACHINE_ID}/systemd.machine_id=<redacted>/g\' -- "$f" && echo "scrubbed $f"; done; true')
STYLE_CHECK = '/home/user/sec/ledger/style_check_remote.sh'
GEMINI_TEXT_CHECK = open('/home/user/sec/ledger/gemini_text_check.py').read()


def round_order(path):
    """A rerun keeps the plain name: round-6 sorts after round-5-incomplete-2, and round-5 after its tries."""
    m = re.match(r'round-(\d+)(?:-incomplete-(\d+))?$', os.path.basename(path))
    if not m:
        return (-1, 0, 0)
    return (int(m[1]), 0 if m[2] else 1, int(m[2] or 0))


# The newest review record of the lane's own council and of each part council (<lane>-A, <lane>-B, ... or <lane>-1,
# <lane>-2, ... with one or two digits), as JSON. A council whose newest round has no SUMMARY.md (a round still running
# or one that crashed) gets an empty record, which approves nothing; a council folder with no round yet is left out.
COUNCIL_RECORD = 'import glob, json, os, re\n' + inspect.getsource(round_order) + r'''
rounds = {}
for base in ("/srv/lanes/council", "/srv/qubes-lab/runs/completion-20261212/COUNCIL"):
    for d in (glob.glob(base + "/%(lane)s") + glob.glob(base + "/%(lane)s-[A-Z]")
              + glob.glob(base + "/%(lane)s-[0-9]") + glob.glob(base + "/%(lane)s-[0-9][0-9]")):
        rounds.setdefault(os.path.basename(d), []).extend(glob.glob(d + "/round-*"))
latest = {n: max(rs, key=round_order) + "/SUMMARY.md" for n, rs in rounds.items() if rs}
print(json.dumps({n: open(s).read() if os.path.isfile(s) else "" for n, s in latest.items()}))
'''
PART = r'[A-Z]|[0-9]{1,2}'
# STATUS names the parts docs.patch holds as "holds part(s) <items>", the items joined by ", ", " and " or ", and ",
# each a part or a range "<first> to <last>" or "<first>-<last>", and then (after any spaces) the end of the line, ";"
# or "(". Any other text after a part ("1 to 100", "part A2", "1 to 4 plus 6", "1, 2 & 3", "1 to 3-5") leaves
# group 1 None: that STATUS, like a range whose first part comes after its last, approves nothing.
ITEM = rf'(?:{PART})(?:(?: to |-)(?:{PART}))?'
PARTS = re.compile(rf'holds parts? (?:({ITEM}(?:(?:, and |, | and ){ITEM})*)\s*(?:[;(]|$))?')


def queue_lanes(path: str) -> set[str]:
    """The lanes of a job queue, skipping blank and # lines as lane_queue.py does. A missing queue has none, since
    docs_loop.sh runs without findings.queue; a queue that exists but can't be read stops the run."""
    try:
        with open(path) as queue:
            return {line.split()[0] for line in queue if line.strip() and not line.startswith('#')}
    except FileNotFoundError:
        return set()


# A council named after a queued lane is that lane's own review, even when the name looks like another lane's part
# (DOCS-ADV-02-1 beside a lane DOCS-ADV-02).
QUEUE_LANES = queue_lanes('/home/user/sec/ledger/docs.queue') | queue_lanes('/home/user/sec/ledger/findings.queue')


class PartsRefused(Exception):
    """Part councils that can't approve docs.patch; the message names them for the docs loop's log."""


def clean_prose_header(council: str, summary: str) -> re.Match | None:
    """The header of the council's record when its round is a clean prose review, else None: a plan, patch or shape
    round approves no page text."""
    header = re.match(rf'# Council {re.escape(council)}, round \d+ \(prose, [^)\n]+\), author (.+)', summary)
    return header if header and re.findall(r'^RESULT: (\S+)', summary, re.MULTILINE) == ['clean'] else None


def reviewed_parts(lane: str, status: str, records: dict) -> dict | None:
    """The records that approve docs.patch: the lane's own council when its newest round is a clean prose review, else
    the part councils its STATUS says the patch holds ("done: docs.patch holds part E ...", "... holds parts 1 to 8"), or
    every part council when STATUS names none; a part list PARTS can't read approves nothing. A clean plan, patch or
    shape round under the lane's own name counts as if it weren't there. Raises PartsRefused when the parts include a
    queued lane's council or mix letters and numbers."""
    if clean_prose_header(lane, records.get(lane, '')):
        return {lane: records[lane]}
    parts = {n[len(lane) + 1:] for n in records if n.startswith(lane + '-') and re.fullmatch(PART, n[len(lane) + 1:])}
    named = PARTS.search(status)
    wanted = set(parts)
    if named:
        if not named[1]:
            return None
        wanted = set(re.findall(PART, named[1]))
        for first, last in re.findall(rf'({PART})(?: to |-)({PART})', named[1]):
            if first.isdigit() and last.isdigit():
                span = {str(n) for n in range(int(first), int(last) + 1)}
            elif not first.isdigit() and not last.isdigit():
                span = {chr(c) for c in range(ord(first), ord(last) + 1)}
            else:
                continue  # a letter and a number: refused below as a mix
            if not span:
                return None  # a reversed range
            wanted |= span
    if not wanted or not wanted <= parts:
        return None
    names = [f'{lane}-{p}' for p in sorted(wanted, key=lambda p: (p.isdigit(), int(p) if p.isdigit() else p))]
    # The parts of one split are all letters or all numbers. A queued lane's council among them, or a mix, means another
    # lane's review or an older split is there, so neither approves.
    queued = [n for n in names if n in QUEUE_LANES]
    if queued:
        raise PartsRefused(f'councils of queued lanes among the parts ({", ".join(queued)})')
    if len({p.isdigit() for p in wanted}) > 1:
        raise PartsRefused(f'lettered and numbered parts mixed ({", ".join(names)})')
    return {n: records[n] for n in names}

WRITERS = {
    'claude-fable-5-2': 'Claude Fable 5.2',
    'claude-opus-5-5': 'Claude Opus 5.5',
    'claude-sonnet-5-6': 'Claude Sonnet 5.6',
    'claude-sonnet-5-5': 'Claude Sonnet 5.5',
    'claude-sonnet-5.6': 'Claude Sonnet 5.6',
    'claude-sonnet-5.5': 'Claude Sonnet 5.5',
    'gpt-6.3-astra': 'GPT 6.3 Astra',
    'gpt-6.2-sol': 'GPT 6.2 Sol',
}


def commit_message(lane: str, summaries: dict | None) -> str | None:
    """Credit the approved drafts, not the model requested when the job started; every record must be clean."""
    writers = []
    for council, summary in (summaries or {}).items():
        header = clean_prose_header(council, summary)
        if not header:
            return None
        for entry in header.group(1).split(', '):
            # A draft can credit different writers for different pages.
            model = re.fullmatch(r'(?:(?:ai-gateway-)?anthropic/(?=claude-)|'
                                 r'ai-gateway-bedrock/bedrock/(?:global\.)?anthropic\.(?=claude-)|'
                                 r'(?:ai-gateway/)?openrouter/anthropic/(?=claude-)|'
                                 r'(?:ai-gateway-responses/)?openai/(?=gpt-))?'
                                 r'([\w.-]+)(?: \([^()]*\))?', entry)
            if not model or model[1] not in WRITERS:
                return None
            name = WRITERS[model[1]]
            if name not in writers:
                writers.append(name)
    if not writers:
        return None
    if lane.startswith('FINDINGS-'):
        subject = f"findings: write up {lane.removeprefix('FINDINGS-').lower()}"
    else:
        subject = f"docs: rewrite {lane.removeprefix('DOCS-').lower()} for clarity"
    return f'{subject}\n\nModels used: reviewed draft by {" and ".join(writers)}.'


def ssh(host, cmd, inp=None, timeout=300):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=timeout)


def publish_linked_proofs(lane, rhost):
    """Publish the lane's own proof folders that docs.patch links to, and the sibling folders they link (they may link each
    other, so they go out in one push), before the patch: the tracker's index check refuses links to missing folders
    (DOCS-WORKAROUNDS and FINDINGS-EXP-U32, 16 Dec). Returns an error, or None."""
    d = f'{R}/{lane}'
    local = set(ssh('aws', f'cd {d}/proof-for-publish 2>/dev/null && ls -d */README.md 2>/dev/null | cut -d/ -f1').stdout.split())
    todo = [n for n in sorted(set(PROOF_LINK.findall(ssh('aws', f'cat {d}/docs.patch').stdout))) if n in local]
    names = []
    while todo:
        name = todo.pop()
        if name not in names:
            names.append(name)
            text = ssh('aws', f'cat {d}/proof-for-publish/{name}/*.md 2>/dev/null').stdout
            todo += [n for n in SIBLING_LINK.findall(text) if n in local and n not in names]
    if not names:
        return None
    published = set(ssh('aws', f'cd {TRACKER}/proofs && for n in {" ".join(names)}; do [ -e $n/README.md ] && echo $n; done').stdout.split())
    args = []
    for name in [n for n in sorted(names) if n not in published]:
        folder = f'{d}/proof-for-publish/{name}'
        gchk = ssh(rhost, f'python3 - {lane} {folder}/README.md', GEMINI_TEXT_CHECK).stdout.strip()
        if gchk != 'OK':
            return f'proof {name} on {rhost}: {gchk or "authorship check failed"}'
        title = next((ln.lstrip('# ').strip() for ln in ssh('aws', f'head -n 5 {folder}/README.md').stdout.splitlines()
                      if ln.startswith('#')), name)
        args += ['--src', folder, '--name', name, '--row', f'| {lane} | {title.replace("|", "/")} | see README | [README.md]({name}/README.md) |']
    if not args:
        return None
    p = subprocess.run(['python3', PUBLISH, *args, '--msg', f'proofs: add the proofs linked from {lane.lower()}'],
                       capture_output=True, text=True, timeout=1800)
    if p.returncode != 0:
        return 'linked proofs: publish_and_push.py failed: ' + (p.stdout + p.stderr).strip()[-300:].replace('\n', ' | ')
    print(f'DOCS-PROOF-PUBLISHED {lane} {" ".join(args[3::6])}', flush=True)
    return None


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
        return fail(lane, f'on {rhost}: {gchk or "authorship check failed"}; needs an approved prose writer')
    records = {}
    for host in (rhost, 'aws2', 'aws'):
        out = ssh(host, 'python3 -', COUNCIL_RECORD % {'lane': lane}).stdout.strip()
        records = json.loads(out) if out.startswith('{') else {}
        if records:
            break
    try:
        msg = commit_message(lane, reviewed_parts(lane, head[0], records))
    except PartsRefused as refused:
        return fail(lane, f'{refused}; STATUS can name the parts docs.patch holds')
    if not msg:
        return fail(lane, 'missing clean prose review or unrecognized draft author')
    check = subprocess.run([STYLE_CHECK, '--kind', 'commit-msg', '--repo',
                            'faycalbaklouti/qubes-os-security-lab', '-'],
                           input=msg, capture_output=True, text=True)
    if check.returncode:
        return fail(lane, 'commit message: ' + (check.stdout or check.stderr).strip().replace('\n', ' | '))
    err = publish_linked_proofs(lane, rhost)
    if err:
        return fail(lane, err)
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
