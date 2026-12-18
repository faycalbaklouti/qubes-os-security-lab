#!/usr/bin/env python3
"""Mirror the lab's working data into the public tracker under work/ and push it through the gate.

The user asked that the tracker hold the working data as soon as it exists (15 Dec: "it should contain
everything asap"). Each run copies the text files the lanes wrote on the lab host into work/, scrubs lab
host addresses and names with ops_sync's rules and every other public address by kind, has public_scan.py
read what the push adds or changes (any hit stops it), and pushes through gate_push.py under the tracker lock.

Left out: upstream clones and source trees, build and cache trees, copies of the ops/ and skills/ export
(ops_sync.py's staging folder and any folder named like it or holding its manifest; copies that work/ already
holds are kept, and each run applies the current scrub rules to their text files in place, to Python sources only
those for addresses and cloud host names, and removes from them what is left out as mail), the paths on the exclusion list
work_sync.exclude (also removed from work/), the council's copies of its inputs, binaries, files over
1 MB or not in UTF-8, private mail (every folder and file with "mail" in its name, and every file that names someone
we wrote to by private mail within two lines of wording about private mail), and files that match a credential
pattern or an exact secret value (listed by path, never by value or name).

Usage: python3 work_sync.py [--dry-run]
"""
import argparse
import fcntl
import json
import os
import pathlib
import re
import shlex
import subprocess
import sys

ORCH = '/tmp/opencode/completion-20261212'
sys.path.insert(0, ORCH)
import gate_push  # noqa: E402  secret values, read here and passed over stdin as the gate does
import ops_sync  # noqa: E402  the scrub rules for everything else published from this machine
import public_scan  # noqa: E402  the address shapes and accepted values that the work/ scrub shares with the scan

LOCK = f'{ORCH}/.tracker.lock'
GATE = f'{ORCH}/gate_push.py'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
TRK = '/srv/qubes-lab/tracker'
# The walk takes minutes, so it fills a staging copy outside the tracker without the lock; only the rsync into
# work/ and the gate push hold it.
STAGE = '/srv/qubes-lab/work-staging'
# The commit the checkout is at right after the fast-forward, which main() records in a file in its git folder (never
# pushed) under the tracker lock.
START = 'work-sync-start'
# Runs only after the checkout was found clean, fast-forwarded, its commit recorded and no commit found ahead of
# origin/main, so everything it removes was written by this run: the commit of a run that only removes paths (see
# main()) and every change in work/. A record that is missing or names no commit stops the reset, and the failure line
# says that work/ was not restored.
UNDO = (f'cd {TRK} && start=$(cat "$(git rev-parse --git-path {START})") && git reset -q --hard "$start"'
        f' && git clean -fdq -- work')

README = """# Working data

This folder mirrors the working files of the audit's lanes as they are on the lab host: notes, summaries,
verdicts, logs, planned texts and the multi-model review records under `COUNCIL/`. It is refreshed about
every 30 minutes.

These files are working material, not reviewed pages. A draft here can differ from what was posted, and a
finding here may still be refuted. The advisories and the proof pages carry the judged results, and
[`docs/submissions.md`](../docs/submissions.md) lists what was submitted upstream.

Left out: copies of upstream source trees and build output, copies of the `ops/` and `skills/` folders,
binary files, files over 1 MB, hidden files, files and folders named like credentials, the lab's
infrastructure setup notes, files on the tool's exclusion list, and private mail. Lab host
addresses, names and account numbers are replaced by placeholders such as `<host-ip>`, other public
addresses by `<public-ip>` (well-known DNS resolvers stay), and password values
by `<redacted>`. A file that matches a credential pattern is skipped.
"""

# The script that runs on the lab host, sent over ssh with its input on stdin.
MIRROR = pathlib.Path(__file__).with_name('work_mirror.py').read_text(encoding='utf-8')
# Started the same way for the mirror and, under the lock, for the copies of the export that work/ already holds.
RUN_MIRROR = 'nice -n 10 python3 -c ' + shlex.quote(MIRROR)
# Wording about private mail: a lab file that names a correspondent within two lines of it stays out of work/. The
# mirror gets this one list in its input, as it gets the scrub rules. ops_sync.py's _PRIVATE_SOURCE is narrower on
# purpose: it drops export entries with no name nearby, so it must not match a rule that only mentions private mail.
MAIL_WORDS = (r'(?i)\bprivately\b|\bin\s+private\b|\boff[-\s]?list\b'
              r'|\bprivate\s+(?:(?:e-?)?mails?|repl(?:y|ies)|answers?|messages?|notes?|responses?|correspondence)\b'
              r'|\b(?:answered|replied|responded|wrote|sent)\s+(?:(?:to\s+)?(?:us|me)\s+|back\s+|it\s+)?'
              r'(?:by|via)\s+(?:e-?)?mail\b')
# ops_sync.py's rules that the mirror applies its own way, by their placeholders: the regex ones that turn address-shaped
# text into <public-ip>, as the mirror decides that by kind with the scan's shapes and the values it accepts, and the
# version rule, which the mirror applies only where the scan would report the number.
PUBLIC_IP, VERSION = '<public-ip>', r'\1<version>'
# Lane paths or globs that are never mirrored, and that each run removes from work/: see read_exclusions().
EXCLUDE = pathlib.Path(__file__).with_name('work_sync.exclude')
# public_scan.py, run on the lab host from this machine's copy as the mirror is, with our own addresses on stdin.
SCAN = 'python3 -B -c ' + shlex.quote(pathlib.Path(public_scan.__file__).read_text(encoding='utf-8'))
# Before a push it reads the files that the push would add or change in work/, in the tree a scratch index writes, so
# that the checkout's own index stays as it was.
GATE_SCAN = (f'cd {TRK} && i=$(git rev-parse --git-path work-sync-index) && T=$(GIT_INDEX_FILE=$i git read-tree HEAD'
             f' && GIT_INDEX_FILE=$i git add -A work && GIT_INDEX_FILE=$i git write-tree); s=$?; rm -f "$i"; [ $s = 0 ]'
             f' && {SCAN} --repo {TRK} --ref "$T" --path work/ --base HEAD --own-pattern-stdin')
# A dry run has it read all of work/ as the tracker publishes it.
DRY_SCAN = f'{SCAN} --repo {TRK} --ref origin/main --path work/ --own-pattern-stdin'


def name_patterns(names):
    """Two patterns for the correspondents' names, longest name first, with any run of spaces, dots, underscores or
    hyphens between the words of a name: one finds a name standing apart from letters and digits, to detect it; the
    other finds every occurrence, to hide it in what is printed."""
    alt = '|'.join(r'[\s._-]+'.join(map(re.escape, re.findall(r'[^\s._-]+', name)))
                   for name in sorted(names, key=len, reverse=True))
    return rf'(?i)(?<![^\W_])(?:{alt})(?![^\W_])', rf'(?i)(?:{alt})'


def read_exclusions():
    """The paths and globs on the exclusion list, relative to the lane folders. A missing list is an empty one; a list
    that is there but can't be read (a dangling symlink too), or a line without its reason after # or not a plain
    relative path, stops the run."""
    if not os.path.lexists(EXCLUDE):
        return []
    try:
        lines = EXCLUDE.read_text(encoding='utf-8').splitlines()
    except (OSError, UnicodeDecodeError) as err:
        raise SystemExit(f'{EXCLUDE} could not be read ({type(err).__name__}), so a path on it could be mirrored') from None
    patterns = []
    for n, line in enumerate(lines, 1):
        entry, _, reason = line.partition('#')
        entry = entry.strip()
        if not entry:
            continue
        parts = entry.rstrip('/').split('/')
        if not reason.strip() or any(part in ('', '.', '..') for part in parts):
            raise SystemExit(f'{EXCLUDE} line {n} needs a path relative to the lane folders and its reason after #')
        patterns.append('/'.join(parts))
    return patterns


def aws(cmd, inp=None, timeout=300):
    return subprocess.run(SSH + [cmd], input=inp, capture_output=True, text=True, timeout=timeout)


def failed(step, detail, mask):
    """Put work/ back as the fast-forward left it, report the step that failed with every correspondent's name in the
    detail hidden, and return the exit code."""
    try:
        restored = aws(UNDO).returncode == 0
    except subprocess.TimeoutExpired:
        restored = False
    state = 'work/ restored' if restored else 'work/ NOT restored, reset the tracker checkout by hand'
    print(f'WORK-SYNC-FAIL {step} ({state}): ' + mask.sub('<name>', detail).strip()[-800:].replace('\n', ' | '),
          flush=True)
    return 1


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--dry-run', action='store_true',
                    help='report what would be mirrored and scan work/ as published; change nothing')
    dry = ap.parse_args().dry_run
    # The people we wrote to by private mail, read here and sent over stdin with the secrets as patterns: never stored
    # or printed. A missing, empty or comments-only list more likely means something went wrong than that we wrote to
    # no one, and a line without a letter or digit names no one.
    names = [name for name in ops_sync.private_names() or [] if re.search(r'[^\s._-]', name)]
    if not names:
        raise SystemExit(f'{ops_sync.PRIVATE_NAMES_FILE} is missing or names no one, so files about private mail '
                         'could be mirrored')
    exclude = read_exclusions()
    name_rx, name_mask = name_patterns(names)
    mask = re.compile(name_mask)
    own = ops_sync.own_pattern().pattern
    payload = {'scrub': [[rx.pattern, rep] for rx, rep in ops_sync.SCRUB_RE if rep not in (PUBLIC_IP, VERSION)],
               'version_rule': next(rx.pattern for rx, rep in ops_sync.SCRUB_RE if rep == VERSION),
               'address_shapes': {'ipv4': public_scan.IPV4.pattern, 'ipv6': public_scan.IPV6.pattern},
               'host_rules': [public_scan.IDENTIFIERS[kind] for kind in ('aws-internal-hostname', 'cloud-hostname')],
               'address_allowed': sorted(public_scan.ALLOWED_VALUES) + sorted(map(str, public_scan.RESOLVERS)),
               'own': own, 'exclude': exclude, 'ops_stage': ops_sync.STAGE,
               'stage_mark': ops_sync.MANIFEST_TITLE, 'published': f'{TRK}/work', 'name_rx': name_rx,
               'name_mask': name_mask, 'mail_words': MAIL_WORDS, 'secrets': gate_push.secret_tokens(), 'dry': dry,
               'readme': README, 'dest': STAGE}
    m = aws(RUN_MIRROR, inp=json.dumps(payload), timeout=3600)
    if m.returncode:
        print('WORK-SYNC-FAIL mirror: ' + mask.sub('<name>', m.stderr or m.stdout).strip()[-600:].replace('\n', ' | '),
              flush=True)
        return 1
    stats = json.loads(m.stdout.strip().splitlines()[-1])
    print(f"WORK-SYNC-STATS files={stats['files']} MB={stats['bytes'] / 1e6:.0f} skipped={stats['skipped_count']} "
          f"stage-copies={len(stats['stages'])} kept-published={len(stats['published_stages'])} "
          f"excluded={stats['excluded']} excluded-published={len(stats['published_excluded'])} "
          f"host-ips={stats['host_ips']} public-ips={stats['public_ips']}", flush=True)
    for rel, why in stats['skipped']:
        print(f'WORK-SYNC-SKIPPED {rel}: {why}', flush=True)
    if dry:
        try:
            s = aws(DRY_SCAN, inp=own, timeout=1800)
        except subprocess.TimeoutExpired as err:
            print(f'WORK-SYNC-SCAN timed out after {err.timeout} s', flush=True)
            return 1
        for line in mask.sub('<name>', s.stdout + s.stderr).splitlines():
            print(f'WORK-SYNC-SCAN {line}', flush=True)
        return 1 if s.returncode else 0
    with open(LOCK, 'w') as lockf:
        fcntl.flock(lockf, fcntl.LOCK_EX)
        state = aws(f'cd {TRK} && git status --porcelain')
        if state.returncode or state.stdout.strip():
            print('WORK-SYNC-SKIP: the tracker checkout has changes this run did not make; nothing touched', flush=True)
            return 1
        if aws(f'cd {TRK} && git fetch -q origin && git merge -q --ff-only origin/main'
               f' && git rev-parse --verify HEAD > "$(git rev-parse --git-path {START})"').returncode:
            print('WORK-SYNC-FAIL: could not fast-forward the tracker checkout or record its commit', flush=True)
            return 1
        # A commit that another tool left unpushed would go out with this run's push, and the scan reads only what the
        # run changes, so the run stops before it changes anything.
        if aws(f'cd {TRK} && [ "$(git rev-list --count origin/main..HEAD)" = 0 ]').returncode:
            print('WORK-SYNC-SKIP: the tracker checkout has unpushed commits this run did not make; nothing touched',
                  flush=True)
            return 1
        # From here on every failure puts work/ back as the fast-forward left it, a timeout or cut-short output too.
        step = 'rsync'
        try:
            # Copies of the export that work/ already holds are never updated from the lab host or deleted, whether or
            # not ops_sync.py's staging folder exists during this run: rsync neither sends nor deletes what a filter
            # excludes.
            frozen = [f'{os.path.basename(ops_sync.STAGE)}/'] + [f'/{rel}/' for rel in stats['published_stages']]
            rules = ''.join(' ' + shlex.quote(f'--filter=- {rule}') for rule in frozen)
            r = aws(f'rsync -a --delete{rules} {STAGE}/ {TRK}/work/', timeout=1800)
            if r.returncode:
                return failed(step, r.stderr or r.stdout, mask)
            if stats['published_stages'] or stats['published_excluded']:
                # The paths on the exclusion list then go from work/, also from inside the copies of the export that the
                # rsync filters keep, and those copies' text files get the current scrub rules in place (Python sources
                # the rules for addresses and cloud host names only).
                step = 'frozen copies' if stats['published_stages'] else 'excluded paths'
                r = aws(RUN_MIRROR, inp=json.dumps(dict(payload, frozen=stats['published_stages'],
                                                        excluded=stats['published_excluded'])))
                if r.returncode:
                    return failed(step, r.stderr or r.stdout, mask)
                for rel, why in json.loads(r.stdout.strip().splitlines()[-1])['skipped']:
                    print(f'WORK-SYNC-SKIPPED work/{rel}: {why}', flush=True)
            step = 'git status'
            r = aws(f'cd {TRK} && git status --porcelain -- work')
            if r.returncode:
                return failed(step, r.stderr or r.stdout, mask)
            changed = len(r.stdout.splitlines())
            if not changed:
                print('WORK-SYNC-NOCHANGE', flush=True)
                return 0
            # The scan runs before this run commits anything, so no commit can carry an added or changed file past it;
            # for a run that only removes paths it reads no file.
            step = 'scan'
            s = aws(GATE_SCAN, inp=own, timeout=1800)
            if s.returncode:
                return failed(step, s.stdout + s.stderr, mask)
            print('WORK-SYNC-SCAN ' + mask.sub('<name>', s.stderr).strip(), flush=True)
            msg = f'work: mirror lab working data ({changed} paths changed)'
            if all(line.startswith(' D ') for line in r.stdout.splitlines()):
                # The gate refuses to stage deletions alone, so a run that only removes paths commits them here; a
                # failed push then takes the commit back (UNDO).
                step = 'commit'
                r = aws(f'cd {TRK} && git add -u -- work && git commit -qm {shlex.quote(msg)}')
                if r.returncode:
                    return failed(step, r.stderr or r.stdout, mask)
            step = 'gate'
            g = subprocess.run(['python3', GATE, msg], capture_output=True, text=True, timeout=3600,
                               env=dict(os.environ, TRACKER_LOCK_HELD='1'))
            out = g.stdout + g.stderr
            commit = next((ln.split()[1] for ln in out.splitlines() if ln.startswith('PUSHED_COMMIT:')), '')
            if g.returncode or not commit:
                return failed(step, out, mask)
            print(f'WORK-SYNC-PUSHED {commit}', flush=True)
            return 0
        except subprocess.TimeoutExpired as err:
            return failed(step, f'timed out after {err.timeout} s', mask)
        except (IndexError, KeyError, ValueError) as err:  # output cut short, or not the line the step prints
            return failed(step, f'{type(err).__name__}: {err}', mask)


if __name__ == '__main__':
    sys.exit(main())
