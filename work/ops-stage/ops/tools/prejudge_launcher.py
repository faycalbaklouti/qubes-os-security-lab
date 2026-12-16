#!/usr/bin/env python3
import json
import os
import re
import subprocess
import sys
import time
import urllib.request

L = '/home/user/sec/ledger'
B = f'{L}/briefs'
R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
MAX_LANES = int(os.environ.get('PREJUDGE_MAX_LANES', '6'))
BATCH = int(os.environ.get('PREJUDGE_BATCH', '6'))
JUDGE_HOST = os.environ.get('PREJUDGE_HOST', 'aws2')  # lanes4 unreachable since 15 Dec ~19:59Z
RUNNER_HOSTS = ('aws2', 'lanes4')
FAMILIES = {
    'rework': {'kinds': ('pr-revision', 'pr-keep', 'pr-body-edit'), 'prefix': 'PREJUDGE',
               'template': f'{B}/RESUBMIT-PREJUDGE.template.md', 'needs_body': True, 'writer_only': False},
    'post': {'kinds': ('comment', 'reply', 'comment-edit', 'issue-edit', 'body-edit', 'new-issue', 'new-pr'), 'prefix': 'POSTJUDGE',
             'template': f'{B}/POST-PREJUDGE.template.md', 'needs_body': False, 'writer_only': True},
}

LIST_READY = r'''
import json, os, glob
Q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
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
    lane = item.get('lane') or ''
    if lane:
        try:
            if not open(f'{RUNS}/{lane}/STATUS').readline().strip().lower().startswith(('done', 'blocked')):
                continue
        except OSError:
            continue
    out.append([i, lane, tgt])
print(json.dumps(out))
'''


LIST_INFLIGHT = r'''
import json, os, glob
Q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
busy = []
for p in glob.glob(f'{Q}/items/*.json'):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(f'{Q}/{d}/{i}.md') for d in ('done', 'held')):
        continue
    if os.path.exists(f'{Q}/prejudge/{i}') or os.path.exists(f'{Q}/claimed/{i}') or os.path.exists(f'{Q}/verdicts/{i}.json'):
        try:
            busy.append(str(json.load(open(p)).get('target') or ''))
        except ValueError:
            pass
print(json.dumps(busy))
'''

# Rework of our open PRs (user, 15 Dec: "One open per repo"): at most one non-security PR per repository is reworked
# at a time, until a maintainer answers our last rework push there; security PRs are not paced.
ACTIONS = '/tmp/opencode/completion-20261212/ACTIONS.md'
PACING_STATE = f'{L}/pacing.json'
ME = 'faycalbaklouti'
MAINTAINER = ('OWNER', 'MEMBER', 'COLLABORATOR')
REWORK_PUSH = re.compile(r'^- (\d{4}-\d{2}-\d{2}) (\d{2}:\d{2}) UTC (?:https://github\.com/([\w.-]+/[\w.-]+)/pull/(\d+): '
                         r'(?:pushed|set the body)|set the body\S* (?:and title )?of https://github\.com/([\w.-]+/[\w.-]+)/pull/(\d+))')


def gh(path):
    req = urllib.request.Request('https://api.github.com' + path, headers={
        'Authorization': 'Bearer ' + open('/home/user/ghub').read().strip(), 'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


def split_target(target):
    m = re.fullmatch(r'([\w.-]+/[\w.-]+)#(\d+)', target.strip())
    return (m[1], int(m[2])) if m else (None, None)


def is_security(repo, num):
    return bool(re.search(r'\[sec:(?:low|mid|high)\]\s*$', gh(f'/repos/{repo}/issues/{num}').get('title') or ''))


def answered_since(repo, num, since):
    """A maintainer wrote on the PR after `since` (ISO time), or it is closed."""
    if gh(f'/repos/{repo}/issues/{num}').get('state') != 'open':
        return True
    events = gh(f'/repos/{repo}/issues/{num}/comments?since={since}&per_page=100')
    events += gh(f'/repos/{repo}/pulls/{num}/comments?since={since}&per_page=100')
    events += [r for r in gh(f'/repos/{repo}/pulls/{num}/reviews?per_page=100') if (r.get('submitted_at') or '') > since]
    return any((e.get('user') or {}).get('login') != ME and e.get('author_association') in MAINTAINER for e in events)


def last_rework_pushes():
    """{repo: (iso time, number)} of the newest rework push or body rewrite of one of our PRs in each repository."""
    last = {}
    for line in open(ACTIONS, encoding='utf-8', errors='replace'):
        m = REWORK_PUSH.match(line)
        if m:
            repo, num = (m[3], m[4]) if m[3] else (m[5], m[6])
            last[repo] = (f'{m[1]}T{m[2]}:00Z', int(num))
    return last


def pace(ready, targets):
    """Keep security items and one free item per repository; the rest stay in the queue."""
    busy = {split_target(t)[0] for t in json.loads(ssh('aws', 'python3 -', LIST_INFLIGHT).stdout or '[]')}
    pushes, keep, waiting, checked = last_rework_pushes(), [], {}, {}
    for i, lane in ready:
        repo, num = split_target(targets.get(i, ''))
        try:
            if repo is None or is_security(repo, num):
                keep.append([i, lane])
                continue
            if repo not in checked:
                prev = pushes.get(repo)
                checked[repo] = (repo not in busy and (prev is None or prev[1] == num
                                                       or answered_since(repo, prev[1], prev[0])))
        except Exception as err:
            waiting[i] = f'GitHub check failed: {type(err).__name__}'
            continue
        if checked[repo]:
            keep.append([i, lane])
            checked[repo] = False
        else:
            prev = pushes.get(repo)
            waiting[i] = (f'{repo}: another rework item is in flight' if repo in busy else
                          f'{repo}: waiting for a maintainer to answer our rework of #{prev[1]} ({prev[0]})' if prev else
                          f'{repo}: one rework per round')
    json.dump({'at': time.strftime('%Y-%m-%dT%H:%MZ', time.gmtime()), 'waiting': waiting}, open(PACING_STATE, 'w'), indent=1)
    return keep


def ssh(host, cmd, inp=None):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=180)


def writer_lanes(lanes):
    if not lanes:
        return set()
    found = set()
    for rhost in RUNNER_HOSTS:
        out = ssh(rhost, 'for L in ' + ' '.join(sorted(lanes)) + '; do [ -e /srv/lanes/$L/writer ] && echo $L; done').stdout
        found.update(out.split())
    return found


def launch(family, spec, header, stamp):
    listed = json.loads(ssh('aws', 'python3 -', LIST_READY % (spec['kinds'], spec['needs_body'])).stdout or '[]')
    ready = [[i, lane] for i, lane, _tgt in listed]
    if family == 'rework':
        ready = pace(ready, {i: tgt for i, _lane, tgt in listed})
    if spec['writer_only']:
        ok = writer_lanes({lane for _, lane in ready if lane})
        ready = [[i, lane] for i, lane in ready if lane in ok]
    ids = [i for i, _ in ready]
    if not ids:
        return
    running = []
    for rhost in RUNNER_HOSTS:
        running += ssh(rhost, f"for d in /srv/lanes/{spec['prefix']}-*/; do [ -e $d/started.at ] && [ ! -e $d/exit.code ] && echo x; done").stdout.split()
    template = open(spec['template']).read()
    for k in range(max(0, MAX_LANES - len(running))):
        batch = ids[k * BATCH:(k + 1) * BATCH]
        if not batch:
            break
        lane = f"{spec['prefix']}-{stamp}-{k + 1}"
        claimed = [i for i in batch if ssh('aws', f'mkdir -p {R}/JUDGE-QUEUE/prejudge && mkdir {R}/JUDGE-QUEUE/prejudge/{i}').returncode == 0]
        if not claimed:
            continue
        path = f'{B}/{lane}.remote.md'
        open(path, 'w').write(header + template.replace('{ITEMS}', ', '.join(claimed)).replace('{LANE}', lane))
        s = subprocess.run(['bash', f'{L}/remote_lane.sh', lane, 'anthropic/claude-opus-5-5', 'high', path],
                           capture_output=True, text=True, timeout=240, env=dict(os.environ, WRITER_LANE='1', LANE_HOST=JUDGE_HOST))
        last = (s.stdout.strip().splitlines() or [s.stderr.strip()[:200]])[-1]
        if 'REMOTE-LANE-STARTED' not in last:
            for i in claimed:
                ssh('aws', f'rmdir {R}/JUDGE-QUEUE/prejudge/{i}')
        else:
            watch_path = f'{L}/lane_status.watch'
            watched = set(open(watch_path).read().split()) if os.path.exists(watch_path) else set()
            if lane not in watched:
                with open(watch_path, 'a') as wf:
                    wf.write(f'{lane}\n')
        print(f'PREJUDGE-LAUNCH {family} {lane} {last} items={",".join(claimed)}', flush=True)


def main():
    header = open(f'{B}/REMOTE-LANE-HEADER.md').read()
    stamp = time.strftime('%Y%m%d-%H%M', time.gmtime())
    for family, spec in FAMILIES.items():
        launch(family, spec, header, stamp)


if __name__ == '__main__':
    try:
        main()
    except Exception as err:
        print(f'PREJUDGE-FAIL {type(err).__name__}: {err}', flush=True)
        sys.exit(0)
