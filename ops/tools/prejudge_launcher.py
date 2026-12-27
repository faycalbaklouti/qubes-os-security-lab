#!/usr/bin/env python3
import json
import os
import subprocess
import sys
import time
from typing import Final

L = '/home/user/sec/ledger'
B = f'{L}/briefs'
R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
MAX_LANES = int(os.environ.get('PREJUDGE_MAX_LANES', '8'))
BATCH = int(os.environ.get('PREJUDGE_BATCH', '6'))
# Judges of answers to a maintainer's review may start past MAX_LANES by this many (user, 16 Dec: maintainer reviews first).
MAINTAINER_EXTRA = int(os.environ.get('PREJUDGE_MAINTAINER_EXTRA', '3'))
JUDGE_HOST = os.environ.get('PREJUDGE_HOST', 'aws2')
# No permitted reviewer satisfies the Claude-only posting check.
RELEASE_JUDGE_MODEL: Final[str | None] = None
# lanes4 is gone with the old AWS account (15 Dec); every ssh to it cost a 15 s timeout per call and pass.
RUNNER_HOSTS = tuple(os.environ.get('PREJUDGE_RUNNERS', 'aws2').split(','))
FAMILIES = {
    'rework': {'kinds': ('pr-revision', 'pr-keep', 'pr-body-edit'), 'prefix': 'PREJUDGE',
               'template': f'{B}/RESUBMIT-PREJUDGE.template.md', 'needs_body': True, 'writer_only': False},
    'post': {'kinds': ('comment', 'reply', 'comment-edit', 'issue-edit', 'body-edit', 'new-issue', 'new-pr',
                       'close-with-comment', 'pr-withdraw'), 'prefix': 'POSTJUDGE',
             'template': f'{B}/POST-PREJUDGE.template.md', 'needs_body': False, 'writer_only': True},
}

LIST_READY = r'''
import json, os, glob, re
Q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
TRACKER_PROOF = re.compile(r'https://github\.com/faycalbaklouti/qubes-os-security-lab/(?:blob|tree|raw)/[0-9a-f]{7,40}/proofs/')
RUNS = '/srv/qubes-lab/runs/completion-20261212'
kinds, needs_body = %r, %r
out = []
for p in sorted(glob.glob(f'{Q}/items/*.json')):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(f'{Q}/{d}/{i}{s}') for d, s in (('verdicts', '.json'), ('held', '.md'), ('done', '.md'), ('prejudge', ''), ('claimed', ''))):
        continue
    try:
        item = json.load(open(p))
    except ValueError:
        continue
    if item.get('kind') not in kinds or (needs_body and not item.get('body_file')):
        continue
    tgt = str(item.get('target') or '')
    if '@' in tgt or tgt.startswith('<') or '/' not in tgt:
        continue
    if '/proof-for-publish/' in str(item.get('proof') or '') and not str(item.get('proof')).startswith('http'):
        continue
    # A permalink that still has its placeholder names a folder proof_step hasn't published yet.
    if re.search(r'TRACKER_SHA|PROOF_URL|PROOF_BASE', str(item.get('proof') or '')):
        continue
    # A rework item's proof page gets its per-step model table from models_step.py, which marks the item's notes; judged
    # before that, the judge holds it for a missing table that no lane can add.
    if i.startswith('RESUBMIT-V3-') and isinstance(item.get('models'), dict) and TRACKER_PROOF.search(str(item.get('proof') or '')) \
            and 'models_step.py' not in str(item.get('notes') or ''):
        continue
    # An item that must follow another queue item (depends_on, after) is judged once that one is posted: judged earlier,
    # it is held for the order and its automatic rounds run out. An item id that isn't queued yet waits too; free text
    # (with spaces) names no item and is left to the judge.
    deps = []
    for key in ('depends_on', 'after'):
        v = item.get(key)
        deps += v if isinstance(v, list) else [v] if v else []
    if any(isinstance(d, str) and re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._-]*', d) and not os.path.exists(f'{Q}/done/{d}.md') for d in deps):
        continue
    # Links to items not posted yet (links_step.py fills them first): judged earlier, the item is held for its placeholders.
    if item.get('fill_links'):
        continue
    lane = item.get('lane') or ''
    if lane:
        try:
            if not open(f'{RUNS}/{lane}/STATUS').readline().strip().lower().startswith(('done', 'blocked')):
                continue
        except OSError:
            continue
    out.append([i, lane, item.get('priority') == 'maintainer' or item.get('kind') == 'reply' or bool(item.get('in_reply_to'))])
print(json.dumps(out))
'''


REQUEUE_AFTER_HOLD = r'''
import json, os, glob, sys, time
Q = sys.argv[1] if len(sys.argv) > 1 else '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
RUNS = os.path.dirname(Q)
stamp = time.strftime('%Y%m%dT%H%M%SZ', time.gmtime())
for p in sorted(glob.glob(f'{Q}/verdicts/*.json')):
    i = os.path.basename(p)[:-5]
    item = f'{Q}/items/{i}.json'
    if not os.path.exists(item) or os.path.exists(f'{Q}/claimed/{i}') or any(os.path.exists(f'{Q}/{d}/{i}.md') for d in ('held', 'done')):
        continue
    try:
        decision = json.load(open(p)).get('decision')
        lane = json.load(open(item)).get('lane') or ''
        status = open(f'{RUNS}/{lane}/STATUS').readline().strip().lower() if lane else ''
    except (ValueError, OSError):
        continue
    if decision != 'hold' or os.path.getmtime(item) <= os.path.getmtime(p) or not status.startswith(('done', 'blocked')):
        continue
    os.rename(p, f'{p}.prev-{stamp}')
    claim = f'{Q}/prejudge/{i}'
    if os.path.isdir(claim) and not os.listdir(claim):
        os.rmdir(claim)
    print(i)
# A claim whose judge never wrote a verdict (a launcher killed between the claim and the lane start, a lane that died)
# would wait forever; judges finish within an hour, so a claim older than three hours is released.
for d in sorted(glob.glob(f'{Q}/prejudge/*')):
    i = os.path.basename(d)
    if os.path.exists(f'{Q}/verdicts/{i}.json') or not os.path.isdir(d) or os.listdir(d):
        continue
    if time.time() - os.path.getmtime(d) > 3 * 3600:
        os.rmdir(d)
        print('STALE:' + i)
'''


def ssh(host, cmd, inp=None):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=180)


def requeue_after_hold():
    for i in ssh('aws', 'python3 -', REQUEUE_AFTER_HOLD).stdout.split():
        if i.startswith('STALE:'):
            print(f'PREJUDGE-REQUEUE {i[6:]}: its judge claim had no verdict for 3 h; released for a new judge', flush=True)
        else:
            print(f'PREJUDGE-REQUEUE {i}: its lane updated the item after the hold', flush=True)


def writer_lanes(lanes):
    if not lanes:
        return set()
    found = set()
    for rhost in RUNNER_HOSTS:
        out = ssh(rhost, 'for L in ' + ' '.join(sorted(lanes)) + '; do [ -e /srv/lanes/$L/writer ] && echo $L; done').stdout
        found.update(out.split())
    return found


def launch(family, spec, header, stamp):
    model = RELEASE_JUDGE_MODEL
    if model is None:
        print(f'PREJUDGE-HOLD {family}: no permitted reviewer meets the Claude-only posting requirement', flush=True)
        return
    ready = json.loads(ssh('aws', 'python3 -', LIST_READY % (spec['kinds'], spec['needs_body'])).stdout or '[]')
    if spec['writer_only']:
        ok = writer_lanes({lane for _, lane, _ in ready if lane})
        ready = [r for r in ready if r[1] in ok]
    if not ready:
        return
    # Answers to a maintainer's review go first, each in a judge of its own, and may pass the lane cap by MAINTAINER_EXTRA
    # (user, 16 Dec: "minimize latency on replies to maintainers when they review code ... but don't compromise on the
    # quality of anything"); the judge and its checks are the same for every item.
    first = [i for i, _, urgent in ready if urgent]
    rest = [i for i, _, urgent in ready if not urgent]
    batches = [[i] for i in first] + [rest[k:k + BATCH] for k in range(0, len(rest), BATCH)]
    running = []
    for rhost in RUNNER_HOSTS:
        running += ssh(rhost, f"for d in /srv/lanes/{spec['prefix']}-*/; do [ -e $d/started.at ] && [ ! -e $d/exit.code ] && echo x; done").stdout.split()
    if header is None:
        with open(f'{B}/REMOTE-LANE-HEADER.md') as source:
            header = source.read()
    template = open(spec['template']).read()
    env = dict(os.environ, LANE_HOST=JUDGE_HOST)
    env.pop('WRITER_LANE', None)
    env.pop('PROSE_WRITER_LANE', None)
    started = 0
    for k, batch in enumerate(batches):
        if len(running) + started >= MAX_LANES + (MAINTAINER_EXTRA if batch[0] in first else 0):
            break
        lane = f"{spec['prefix']}-{stamp}-{k + 1}"
        claimed = [i for i in batch if ssh('aws', f'mkdir -p {R}/JUDGE-QUEUE/prejudge && mkdir {R}/JUDGE-QUEUE/prejudge/{i}').returncode == 0]
        if not claimed:
            continue
        path = f'{B}/{lane}.remote.md'
        open(path, 'w').write(header + template.replace('{ITEMS}', ', '.join(claimed)).replace('{LANE}', lane))
        s = subprocess.run(['bash', f'{L}/remote_lane.sh', lane, model, 'high', path],
                           capture_output=True, text=True, timeout=240, env=env)
        last = (s.stdout.strip().splitlines() or [s.stderr.strip()[:200]])[-1]
        if 'REMOTE-LANE-STARTED' not in last:
            for i in claimed:
                ssh('aws', f'rmdir {R}/JUDGE-QUEUE/prejudge/{i}')
        else:
            started += 1
            watch_path = f'{L}/lane_status.watch'
            watched = set(open(watch_path).read().split()) if os.path.exists(watch_path) else set()
            if lane not in watched:
                with open(watch_path, 'a') as wf:
                    wf.write(f'{lane}\n')
        print(f'PREJUDGE-LAUNCH {family} {lane} {last} items={",".join(claimed)}', flush=True)


def main():
    stamp = time.strftime('%Y%m%d-%H%M', time.gmtime())
    for family, spec in FAMILIES.items():
        launch(family, spec, None, stamp)


if __name__ == '__main__':
    try:
        requeue_after_hold() if sys.argv[1:] == ['--requeue'] else main()
    except Exception as err:
        print(f'PREJUDGE-FAIL {type(err).__name__}: {err}', flush=True)
        sys.exit(0)
