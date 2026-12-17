#!/usr/bin/env python3
"""Mirror the lab's working data into the public tracker under work/ and push it through the gate.

The user asked that the tracker hold the working data as soon as it exists (15 Dec: "it should contain
everything asap"). Each run copies the text files the lanes wrote on the lab host into work/, scrubs lab
host addresses and names with ops_sync's rules, and pushes through gate_push.py under the tracker lock.

Left out: upstream clones and source trees, build and cache trees, copies of the ops/ and skills/ export
(ops_sync.py's staging folder and any folder named like it or holding its manifest; copies that work/ already
holds are kept as they are), the council's copies of its inputs, binaries, files over 1 MB or not in UTF-8, mail lanes (private correspondence), and files that match a
credential pattern or an exact secret value (listed by path, never by value).

Usage: python3 work_sync.py [--dry-run]
"""
import argparse
import fcntl
import json
import os
import shlex
import subprocess
import sys

ORCH = '/tmp/opencode/completion-20261212'
sys.path.insert(0, ORCH)
import gate_push  # noqa: E402  secret values, read here and passed over stdin as the gate does
import ops_sync  # noqa: E402  the scrub rules for everything else published from this machine

LOCK = f'{ORCH}/.tracker.lock'
GATE = f'{ORCH}/gate_push.py'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
TRK = '/srv/qubes-lab/tracker'
# The walk takes minutes, so it fills a staging copy outside the tracker without the lock; only the rsync into
# work/ and the gate push hold it.
STAGE = '/srv/qubes-lab/work-staging'
# Runs only after the checkout was found clean, so everything it removes was written by this run.
UNDO = f'cd {TRK} && git reset -q --hard HEAD && git clean -fdq -- work'

README = """# Working data

This folder mirrors the working files of the audit's lanes as they are on the lab host: notes, summaries,
verdicts, logs, planned texts and the multi-model review records under `COUNCIL/`. It is refreshed about
every 30 minutes.

These files are working material, not reviewed pages. A draft here can differ from what was posted, and a
finding here may still be refuted. The advisories and the proof pages carry the judged results, and
[`docs/submissions.md`](../docs/submissions.md) lists what was submitted upstream.

Left out: copies of upstream source trees and build output, copies of the `ops/` and `skills/` folders,
binary files, files over 1 MB, hidden files, files and folders named like credentials, the lab's
infrastructure setup notes, and private mail. Lab host
addresses, names and account numbers are replaced by placeholders such as `<host-ip>`, and password values
by `<redacted>`. A file that matches a credential pattern is skipped.
"""

MIRROR = r'''
import json, os, re, stat, sys
args = json.load(sys.stdin)
ROOT = '/srv/qubes-lab/runs/completion-20261212'
DEST, PUBLISHED = args['dest'], args['published']
# ops_sync.py stages the export in OPS_STAGE; a folder named like it, or one holding the export's manifest, is a copy.
OPS_STAGE, STAGE_MARK = args['ops_stage'], args['stage_mark']
TEXT = {'.md', '.txt', '.log', '.json', '.jsonl', '.patch', '.diff', '.cast', '.csv', '.tsv', '.yaml', '.yml', '.sh',
        '.py', '.conf', '.nft', '.out', '.err', '.sls', '.toml', '.spec', '.cfg', '.ini', '.html', '.xml', ''}
PRUNE = {'.git', 'node_modules', '__pycache__', '.venv', 'venv', '.cache', 'cache', 'rpmbuild', 'chroot', 'inputs',
         'secrets', 'secret', 'keys', 'credentials', 'creds'}
# A directory holding one of these is an upstream or build tree, not something a lane wrote.
TREE_MARKS = {'.git', 'Makefile', 'Makefile.in', 'configure', 'configure.ac', 'meson.build', 'CMakeLists.txt',
              'Cargo.toml', 'setup.py', 'pyproject.toml', 'Kconfig', '.gitignore', '.github', 'debian', 'COPYING'}
CAP = 1_000_000
# The tracker's own secret_scan.py patterns, so the gate never sees a match.
PATTERNS = {
    "aws-access-key": r"(?:AKIA|ASIA)[0-9A-Z]{16}",
    "github-pat": r"(?:github_pat_|gh[pousr]_)[A-Za-z0-9_]{20,}",
    "private-key-pem": r"-----BEGIN (?:OPENSSH|RSA|EC|DSA|[A-Z0-9 ]+) PRIVATE KEY-----",
    "authorization-header": r"(?i)Authorization:\s*(?:Bearer|Basic)\s+[A-Za-z0-9_+./=-]{20,}",
    "aws-secret-key": r"(?i)aws_secret_access_key\s*[:=]\s*[\"']?[A-Za-z0-9/+]{35,}",
    "vm-machine-id": r"systemd\.machine_id=[0-9a-f]{32}",
    "aws-ec2-resource-id": r"\b(?:i|sg|vol|eni|snap)-0[0-9a-f]{8,17}\b",
    "aws-vpc-subnet-id": r"\b(?:vpc|subnet)-[0-9a-f]{8,17}\b",
    "aws-internal-hostname": r"\bip-172-(?:1[6-9]|2[0-9]|3[0-1])-[0-9-]+\b",
    "aws-ec2-public-dns": r"ec2-[0-9-]+\.[a-z0-9-]+\.compute\.amazonaws\.com",
}
PATTERNS = {k: re.compile(v) for k, v in PATTERNS.items()}
scrub = [(re.compile(p), r) for p, r in args['scrub']]
scrub.append((re.compile(r'(arn:aws[a-z-]*:[a-z0-9-]*:[a-z0-9-]*:)\d{12}'), r'\1<aws-account>'))
scrub.append((re.compile(r'("OwnerId"\s*:\s*")\d{12}'), r'\1<aws-account>'))
scrub.append((re.compile(r'(?i)(\b(?:password|passwd|passphrase|rootpw|luks\w*)"?\s*[=:]\s*"?)[^\s"\'`,;)]{4,}'), r'\1<redacted>'))
scrub.append((re.compile(r'(?i)(\brootpw\s+(?:--plaintext\s+)?)\S+'), r'\1<redacted>'))
scrub.append((re.compile(r'(?i)(echo\s+[\'"]?[\w.-]+:)[^\'"\s|]+(?=[\'"]?\s*\|\s*(?:sudo\s+)?chpasswd)'), r'\1<redacted>'))
# Our exact addresses go first, before another rule can rewrite part of one. They come over stdin with the
# secrets, never from a file here.
scrub.insert(0, (re.compile(args['own']), '<host-ip>'))
SECRET_NAME = re.compile(r'(?i)secret|token|passw|credential|key$|\.pem$|^id_|authorized_keys|known_hosts|\.pass$|shadow$')
secrets = [s for s in args['secrets'] if s]
keep, skipped, stages = set(), [], []
size = written = removed = 0


def unreadable(err):
    sys.exit(f'cannot read {err.filename} ({err.strerror}); stopped so that no copy of the export is mirrored or lost')


def is_stage(dp):
    """Whether dp holds a copy of the export. A marker that is there but can't be read stops the run."""
    if os.path.basename(dp) == os.path.basename(OPS_STAGE):
        return True
    try:
        with open(os.path.join(dp, 'ops', 'FILES.md'), encoding='utf-8', errors='replace') as fh:
            return fh.readline().rstrip('\n') == STAGE_MARK
    except (FileNotFoundError, NotADirectoryError):
        return False
    except OSError as err:
        unreadable(err)


for dp, dns, fns in os.walk(ROOT):
    top = os.path.relpath(dp, ROOT).split(os.sep)[0]
    if TREE_MARKS & (set(dns) | set(fns)) or 'MAIL' in top or top.startswith('INFRA'):
        dns[:] = []
        continue
    if dp != ROOT and is_stage(dp):
        stages.append(os.path.relpath(dp, ROOT))
        dns[:] = []
        continue
    dns[:] = [d for d in dns if d not in PRUNE and not d.startswith(('work-', '.'))]
    for f in fns:
        if f.startswith('.') or SECRET_NAME.search(f):
            continue
        p = os.path.join(dp, f)
        if os.path.splitext(f)[1].lower() not in TEXT:
            continue
        try:
            st = os.lstat(p)
            if not stat.S_ISREG(st.st_mode) or st.st_size > CAP:
                continue
            data = open(p, 'rb').read()
        except OSError:
            continue
        if b'\0' in data:
            continue
        try:
            text = data.decode('utf-8')
        except UnicodeDecodeError:
            continue
        for rx, rep in scrub:
            text = rx.sub(rep, text)
        rel = os.path.relpath(p, ROOT)
        hit = next((name for name, rx in PATTERNS.items() if rx.search(text)), None)
        if hit is None and any(s in text for s in secrets):
            hit = 'exact secret value'
        if hit:
            skipped.append([rel, hit])
            continue
        out = text.encode()
        keep.add(rel)
        size += len(out)
        if args['dry']:
            continue
        dest = os.path.join(DEST, rel)
        try:
            if open(dest, 'rb').read() == out:
                continue
        except OSError:
            pass
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, 'wb') as fh:
            fh.write(out)
        written += 1
# Copies of the export that work/ already holds, found there whatever ROOT holds now: work_sync.py keeps them.
published = []
if os.path.isdir(PUBLISHED):
    for dp, dns, fns in os.walk(PUBLISHED, onerror=unreadable):
        if dp != PUBLISHED and is_stage(dp):
            published.append(os.path.relpath(dp, PUBLISHED))
            dns[:] = []
if not args['dry']:
    for dp, dns, fns in os.walk(DEST):
        for f in fns:
            rel = os.path.relpath(os.path.join(dp, f), DEST)
            if rel != 'README.md' and rel not in keep:
                os.unlink(os.path.join(dp, f))
                removed += 1
    with open(os.path.join(DEST, 'README.md'), 'w') as fh:
        fh.write(args['readme'])
print(json.dumps({'files': len(keep), 'bytes': size, 'written': written, 'removed': removed,
                  'skipped': skipped[:100], 'skipped_count': len(skipped), 'stages': stages,
                  'published_stages': published}))
'''


def aws(cmd, inp=None, timeout=300):
    return subprocess.run(SSH + [cmd], input=inp, capture_output=True, text=True, timeout=timeout)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--dry-run', action='store_true', help='report what would be mirrored; change nothing')
    dry = ap.parse_args().dry_run
    payload = json.dumps({'scrub': [[rx.pattern, rep] for rx, rep in ops_sync.SCRUB_RE],
                          'own': ops_sync.own_pattern().pattern, 'ops_stage': ops_sync.STAGE,
                          'stage_mark': ops_sync.MANIFEST_TITLE, 'published': f'{TRK}/work',
                          'secrets': gate_push.secret_tokens(), 'dry': dry, 'readme': README, 'dest': STAGE})
    m = aws('nice -n 10 python3 -c ' + shlex.quote(MIRROR), inp=payload, timeout=3600)
    if m.returncode:
        print('WORK-SYNC-FAIL mirror: ' + (m.stderr or m.stdout).strip()[-600:].replace('\n', ' | '), flush=True)
        return 1
    stats = json.loads(m.stdout.strip().splitlines()[-1])
    print(f"WORK-SYNC-STATS files={stats['files']} MB={stats['bytes'] / 1e6:.0f} skipped={stats['skipped_count']} "
          f"stage-copies={len(stats['stages'])} kept-published={len(stats['published_stages'])}", flush=True)
    for rel, why in stats['skipped']:
        print(f'WORK-SYNC-SKIPPED {rel}: {why}', flush=True)
    if dry:
        return 0
    with open(LOCK, 'w') as lockf:
        fcntl.flock(lockf, fcntl.LOCK_EX)
        state = aws(f'cd {TRK} && git status --porcelain')
        if state.returncode or state.stdout.strip():
            print('WORK-SYNC-SKIP: the tracker checkout has changes this run did not make; nothing touched', flush=True)
            return 1
        if aws(f'cd {TRK} && git fetch -q origin && git merge -q --ff-only origin/main').returncode:
            print('WORK-SYNC-FAIL: could not fast-forward the tracker checkout', flush=True)
            return 1
        # Copies of the export that work/ already holds stay as they are, whether or not ops_sync.py's staging folder
        # exists during this run: rsync neither sends nor deletes what a filter excludes.
        frozen = [f'{os.path.basename(ops_sync.STAGE)}/'] + [f'/{rel}/' for rel in stats['published_stages']]
        rules = ''.join(' ' + shlex.quote(f'--filter=- {rule}') for rule in frozen)
        if aws(f'rsync -a --delete{rules} {STAGE}/ {TRK}/work/', timeout=1800).returncode:
            aws(UNDO)
            print('WORK-SYNC-FAIL: rsync from the staging copy failed; work/ restored', flush=True)
            return 1
        changed = len(aws(f'cd {TRK} && git status --porcelain -- work').stdout.splitlines())
        if not changed:
            print('WORK-SYNC-NOCHANGE', flush=True)
            return 0
        msg = f'work: mirror lab working data ({changed} paths changed)'
        g = subprocess.run(['python3', GATE, msg], capture_output=True, text=True, timeout=3600,
                           env=dict(os.environ, TRACKER_LOCK_HELD='1'))
        out = g.stdout + g.stderr
        commit = next((ln.split()[1] for ln in out.splitlines() if ln.startswith('PUSHED_COMMIT:')), '')
        if g.returncode or not commit:
            aws(UNDO)
            print('WORK-SYNC-FAIL gate: ' + out.strip()[-800:].replace('\n', ' | '), flush=True)
            return 1
        print(f'WORK-SYNC-PUSHED {commit}', flush=True)
        return 0


if __name__ == '__main__':
    sys.exit(main())
