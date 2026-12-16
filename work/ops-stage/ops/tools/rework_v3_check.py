#!/usr/bin/env python3
"""Where each submitted PR or issue stands in the 16 Dec rework (user: "we want all already submitted brought to the same
standard, no pacing on that"): DELIVERED, HELD, ITEM_INCOMPLETE, IN_FLIGHT or MISSING, checked against the judge queue,
the lanes and the live text on GitHub."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.request

L = '/home/user/sec/ledger'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
SETS = {
    'prs': {'inventory': f'{L}/open-prs-20261216.json', 'queue': f'{L}/rework-v3.queue', 'extra_lanes': ('REV-193-MARMAREK-A2', 'RESUBMIT-V3-core-admin-1029'),
            'kinds': ('pr-revision', 'pr-keep', 'pr-body-edit', 'pr-withdraw', 'close-with-comment'), 'out': f'{L}/rework-v3-check-prs.json'},
    'issues': {'inventory': f'{L}/open-issues-20261216.json', 'queue': f'{L}/rework-v3-issues.queue', 'extra_lanes': (),
               'kinds': ('issue-edit', 'body-edit', 'close-with-comment'), 'out': f'{L}/rework-v3-check-issues.json'},
}
# A withdrawal closes the target with a comment instead of replacing its text, so it is delivered once the target is closed.
CLOSING = ('pr-withdraw', 'close-with-comment')
REF = re.compile(r'([\w.-]+/[\w.-]+)#(\d+)')
DISCLOSURE = re.compile(r'Written with AI assistance: \S.*\.\s*$')
EXCEPTIONS = f'{L}/rework-v3-exceptions.json'
QUEUE_STATE = r'''
import glob, json, os, sys
R = "/srv/qubes-lab/runs/completion-20261212"; Q = R + "/JUDGE-QUEUE"
lanes = json.loads(sys.argv[1]); kinds = json.loads(sys.argv[2])
out = {"status": {}, "items": []}
for lane in lanes:
    try:
        out["status"][lane] = open(f"{R}/{lane}/STATUS").readline().strip()
    except OSError:
        out["status"][lane] = ""
for p in glob.glob(Q + "/items/*.json"):
    i = os.path.basename(p)[:-5]
    try:
        it = json.load(open(p))
    except ValueError:
        continue
    if it.get("lane") not in lanes or it.get("kind") not in kinds:
        continue
    v = {}
    if os.path.exists(f"{Q}/verdicts/{i}.json"):
        try:
            v = json.load(open(f"{Q}/verdicts/{i}.json"))
        except ValueError:
            v = {"decision": "unreadable"}
    held = open(f"{Q}/held/{i}.md").read() if os.path.exists(f"{Q}/held/{i}.md") else None
    out["items"].append({"id": i, "lane": it.get("lane"), "kind": it.get("kind"), "target": it.get("target"),
        "fields": sorted(k for k in it if it.get(k)), "bundles": sum(str(x).endswith(".bundle") for x in it.get("planned") or []),
        "done": os.path.exists(f"{Q}/done/{i}.md"), "held": held,
        "pending": os.path.exists(f"{Q}/prejudge/{i}") or os.path.exists(f"{Q}/claimed/{i}"),
        "verdict": {k: v.get(k) for k in ("decision", "body_sha256", "tree_hash", "reason")}, "mtime": os.path.getmtime(p)})
print(json.dumps(out))
'''


def gh(path):
    req = urllib.request.Request('https://api.github.com' + path, headers={
        'Authorization': 'Bearer ' + open('/home/user/ghub').read().strip(), 'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def prs_by_lane(path):
    out = {}
    for line in open(path):
        if not line.strip() or line.startswith('#'):
            continue
        lane, brief = line.split()[0], line.split()[3]
        task = open(brief).read().split('TASK:', 1)[1].split('\n', 1)[0]
        refs = re.findall(r'([\w.-]+/[\w.-]+)#(\d+)', task)
        if refs:
            out[lane] = [(repo, int(n)) for repo, n in refs]
            continue
        m = re.search(r'(#\d+(?:, #\d+)*) in ([\w.-]+/[\w.-]+)', task)
        out[lane] = [(m[2], int(n)) for n in re.findall(r'\d+', m[1])] if m else []
    return out


def missing_fields(item):
    need = {'target'} if item['kind'] in CLOSING else {'body_file', 'target'}
    if item['kind'] == 'pr-revision':
        need |= {'branch', 'base', 'tree_hash'}
    gaps = sorted(need - set(item['fields']))
    if item['kind'] == 'pr-revision' and item['bundles'] != 1:
        gaps.append(f"{item['bundles']} bundles in planned")
    return gaps


MODELS_SENTENCE = (json.load(open('/home/user/sec/ledger/rework-v3-models-sentence.json'))
                   if os.path.exists('/home/user/sec/ledger/rework-v3-models-sentence.json') else {})


def delivery_problems(item, repo, num, is_pr):
    live = gh(f'/repos/{repo}/{"pulls" if is_pr else "issues"}/{num}')
    if item['kind'] in CLOSING:
        return [] if live['state'] == 'closed' and not live.get('merged') else [f"target is {'merged' if live.get('merged') else live['state']}, not closed"]
    body = (live.get('body') or '').replace('\r\n', '\n')
    problems = []
    live_sha = hashlib.sha256(body.encode()).hexdigest()
    # The judged body with only its disclosure sentence extended to name the models (user, 16 Dec), per models_sentence.py.
    named = MODELS_SENTENCE.get(f'{repo}#{num}', {})
    if live_sha != item['verdict'].get('body_sha256') and not (
            named.get('old_norm_sha') == item['verdict'].get('body_sha256') and named.get('new_norm_sha') == live_sha):
        problems.append('live body differs from the judged one')
    if not DISCLOSURE.search(body.rstrip().splitlines()[-1] if body.strip() else ''):
        problems.append('last line is not the one-sentence disclosure')
    if is_pr and item['kind'] == 'pr-revision':
        head = gh(f'/repos/{live["head"]["repo"]["full_name"]}/commits/{live["head"]["sha"]}')['commit']
        if head['tree']['sha'] != item['verdict'].get('tree_hash'):
            problems.append(f'head tree {head["tree"]["sha"][:12]} is not the judged tree')
        if not head['verification']['verified']:
            problems.append(f'head commit is not signed ({head["verification"]["reason"]})')
    return problems


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--prs', action='store_true')
    ap.add_argument('--issues', action='store_true')
    args = ap.parse_args()
    for name in [n for n in ('prs', 'issues') if getattr(args, n)]:
        cfg = SETS[name]
        inventory = json.load(open(cfg['inventory']))
        lanes = prs_by_lane(cfg['queue'])
        lanes.update({x: [] for x in cfg['extra_lanes']})
        # A PR lane may close one of our issues with its withdrawal, so items come from the lanes of both queues.
        item_lanes = set(lanes) | {ln for other in SETS.values() for ln in prs_by_lane(other['queue'])} | set(cfg['extra_lanes'])
        state = json.loads(subprocess.run(SSH + ['aws', 'python3 - ' + "'" + json.dumps(sorted(item_lanes)) + "' '" + json.dumps(cfg['kinds']) + "'"],
                                          input=QUEUE_STATE, capture_output=True, text=True, timeout=300).stdout)
        by_target = {}
        # Per target, a closing item replaces any text edit of what it closes; then a delivered item counts over one in
        # flight, and one in flight over a held one (a revision held as superseded by a body-only edit); then the newest.
        def rank(x):
            return (x['kind'] in CLOSING, 2 if x['done'] else 0 if x['held'] is not None else 1, x['mtime'])
        for it in sorted(state['items'], key=rank):
            for repo, n in REF.findall(str(it['target'])) if it['kind'] in CLOSING else [(None, None)]:
                by_target[f'{repo}#{n}' if repo else it['target']] = it
        exceptions = json.load(open(EXCEPTIONS)) if os.path.exists(EXCEPTIONS) else {}
        rows = []
        for x in inventory:
            key = f"{x['repo']}#{x['number']}"
            lane = next((ln for ln, prs in lanes.items() if (x['repo'], x['number']) in prs), None)
            if (x['repo'], x['number']) == ('QubesOS/qubes-gui-daemon', 193):
                lane = 'REV-193-MARMAREK-A2'
            it = by_target.get(key)
            if it is None:
                status = state['status'].get(lane, '') if lane else ''
                finished = status.lower().startswith(('done', 'blocked', 'held'))
                st = ('MISSING', 'no v3 lane covers it') if not lane else \
                     ('HELD', f'{exceptions[key]} (lane {lane})') if finished and key in exceptions else \
                     ('NO_ITEM', f'lane {lane} finished without an item or a recorded reason: {status}') if finished else ('IN_FLIGHT', f'lane {lane}')
            elif missing_fields(it):
                st = ('ITEM_INCOMPLETE', f"{it['id']}: missing {', '.join(missing_fields(it))}")
            elif it['done']:
                problems = delivery_problems(it, x['repo'], x['number'], name == 'prs')
                # Queue files restored on the new lab host share one mtime, so the item ranked newest may not be the one the
                # target shows (anaconda-addon#30, 16 Dec): any other delivered item whose judged state is live counts.
                alt = next((a for a in state['items'] if problems and a is not it and a['done'] and a['target'] == key
                            and a['kind'] not in CLOSING and not missing_fields(a)
                            and not delivery_problems(a, x['repo'], x['number'], name == 'prs')), None)
                st = ('DELIVERED', (alt or it)['id']) if not problems or alt else ('HELD', f"{it['id']} done but {'; '.join(problems)}")
            elif it['held'] is not None:
                reason = next((ln.strip('- ').strip() for ln in it['held'].splitlines() if ln.strip() and not ln.startswith('#')), 'no reason written')
                st = ('HELD', f"{it['id']}: {reason[:300]}")
            else:
                st = ('IN_FLIGHT', f"{it['id']}: {'judging' if it['pending'] else 'verdict ' + str(it['verdict'].get('decision')) if it['verdict'].get('decision') else 'queued'}")
            rows.append({'target': key, 'state': st[0], 'detail': st[1], 'lane': lane})
        json.dump(rows, open(cfg['out'], 'w'), indent=1)
        counts = {s: sum(r['state'] == s for r in rows) for s in ('DELIVERED', 'HELD', 'ITEM_INCOMPLETE', 'NO_ITEM', 'IN_FLIGHT', 'MISSING')}
        print(f"{name}: " + ' '.join(f'{k} {v}' for k, v in counts.items()) + f" (of {len(rows)}; {cfg['out']})")
        for r in rows:
            if r['state'] in ('MISSING', 'ITEM_INCOMPLETE', 'NO_ITEM'):
                print(f"  {r['state']} {r['target']}: {r['detail']}")
    return 0


if __name__ == '__main__':
    sys.exit(main())
