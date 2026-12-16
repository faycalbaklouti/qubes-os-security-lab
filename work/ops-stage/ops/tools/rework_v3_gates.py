#!/usr/bin/env python3
"""Checks C3 (pause, no duplicate posts), C4 (gates and rule files) and C5 (plain status-room posts) of the 16 Dec rework."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.request
from collections import Counter, namedtuple
from datetime import datetime, timezone

SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
LEDGER = '/home/user/sec/ledger'
ORCH = '/tmp/opencode/completion-20261212'
ACTIONS = f'{ORCH}/ACTIONS.md'
SINCE = '2026-12-15T23:50:00Z'
ROOM_SINCE_MS = int(datetime(2026, 12, 16, 0, 40, tzinfo=timezone.utc).timestamp() * 1000)
TEST_REPOS = 'faycalbaklouti/github-work-'
RuleFile = namedtuple('RuleFile', 'path aws2_copy governs')
RULE_FILES = [RuleFile(*f) for f in [
    (f'{LEDGER}/briefs/POST-PREJUDGE.template.md', None, 'dt'),
    (f'{LEDGER}/briefs/RESUBMIT-CODE.template.md', None, 'dct'),
    (f'{LEDGER}/briefs/RESUBMIT-PREJUDGE.template.md', None, 'dct'),
    (f'{LEDGER}/briefs/RESUBMIT-V3-ISSUES.template.md', None, 'dt'),
    (f'{LEDGER}/briefs/SEC-WRITER.template.md', None, 'dct'),
    (f'{ORCH}/CLARITY-RULES.md', f'{ORCH}/CLARITY-RULES.md', 'd'),
    (f'{ORCH}/REVIEW-RULES.md', f'{ORCH}/REVIEW-RULES.md', ''),
    (f'{ORCH}/ISSUE-FIX-RULES.md', f'{ORCH}/ISSUE-FIX-RULES.md', 'dct'),
    ('/home/user/AGENTS.md', '/srv/lanes/AGENTS.md', 'dct'),
    ('/home/user/.omo/agent/AGENTS.md', '/root/.omo/agent/AGENTS.md', 'dct'),
    ('/home/user/.omo/agent/skills/clear-human-communication/SKILL.md', '/root/.omo/agent/skills/clear-human-communication/SKILL.md', 'dct'),
    ('/home/user/.omo/agent/skills/qubes-maintainer-review/SKILL.md', '/root/.omo/agent/skills/qubes-maintainer-review/SKILL.md', 'dct'),
]]
RULE_NAMES = {'d': 'one-sentence disclosure', 'c': 'tests in their own commits', 't': 'decisive trace lines'}
PRESENT = {'d': re.compile(r'Written with AI assistance: <'), 'c': re.compile(r'own commit|fix commit'), 't': re.compile(r'decisive')}
OLD = re.compile(r'Models used:|Written with AI assistance\.`|full (?:verbatim |test )?traces|commit 1|commit 2')
ACCEPTED = re.compile(r'older|before 15 Dec|replac|instead of|written before|still accepted', re.I)


def gh_graphql(query, variables):
    req = urllib.request.Request('https://api.github.com/graphql', data=json.dumps({'query': query, 'variables': variables}).encode(),
                                 headers={'Authorization': 'Bearer ' + open('/home/user/ghub').read().strip(), 'Content-Type': 'application/json'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def c3():
    q = ('query($q:String!,$after:String){search(query:$q,type:ISSUE,first:100,after:$after){pageInfo{hasNextPage endCursor} '
         'nodes{... on Issue{url repository{nameWithOwner}} ... on PullRequest{url repository{nameWithOwner}}}}}')
    created, after = [], None
    while True:
        s = gh_graphql(q, {'q': f'author:faycalbaklouti created:>={SINCE}', 'after': after})['data']['search']
        created += [n for n in s['nodes'] if n]
        if not s['pageInfo']['hasNextPage']:
            break
        after = s['pageInfo']['endCursor']
    log = open(ACTIONS, encoding='utf-8', errors='replace').read().splitlines()
    manual = {u for line in log if 'posted manually by the user' in line for u in re.findall(r'https://github\.com/\S+', line)}
    unmarked = [n['url'] for n in created if not n['repository']['nameWithOwner'].startswith(TEST_REPOS) and n['url'] not in manual]
    recent = [line for line in log if re.match(r'- (2026-12-15 23:5\d|2026-12-1[6-9]|2026-12-[23]\d)', line)]
    urls = [u for line in recent for u in re.findall(r'https://github\.com/\S+?#(?:issuecomment-\d+|discussion_r\d+|pullrequestreview-\d+)', line)]
    dups = sorted(u for u, n in Counter(urls).items() if n > 1)
    print(f'C3: created since {SINCE}: {len(created)}, not marked manual outside test repos: {len(unmarked)} {unmarked}; '
          f'comment URLs logged since then: {len(urls)}, logged twice: {len(dups)} {dups}')
    return not unmarked and not dups


def c4():
    ok = True
    test = subprocess.run(['/home/user/sec/.venv-aws/bin/python', '-m', 'pytest', '-q', '-p', 'no:cacheprovider',
                           '--basetemp', os.environ.get('RUN_TMP', '/tmp/tmp.chwu1XlGHd') + '/pytest',
                           'test_docs_publish.py', 'test_resubmit_apply.py', 'test_post_apply.py'],
                          cwd=LEDGER, capture_output=True, text=True, timeout=900)
    tail = (test.stdout.strip().splitlines() or [''])[-1]
    print(f'C4 tests: rc {test.returncode}: {tail}')
    ok &= test.returncode == 0
    pacing = len(re.findall(r'pace\(|PACING|pacing', open(f'{LEDGER}/prejudge_launcher.py').read()))
    print(f'C4 pacing mentions in prejudge_launcher.py: {pacing}')
    ok &= pacing == 0
    readme = subprocess.run(SSH + ['aws', f'cat {ORCH.replace("/tmp/opencode/completion-20261212", "/srv/qubes-lab/runs/completion-20261212")}/JUDGE-QUEUE/README.md'],
                            capture_output=True, text=True, timeout=60).stdout
    entries = [('aws:JUDGE-QUEUE/README.md', readme, None, 'dct')] + [(f.path, open(f.path).read(), f.aws2_copy, f.governs) for f in RULE_FILES]
    for name, text, remote, governs in entries:
        missing = [RULE_NAMES[k] for k in governs if not PRESENT[k].search(text)]
        old = [ln.strip()[:120] for ln in text.splitlines() if OLD.search(ln) and not ACCEPTED.search(ln)]
        same = None
        if remote:
            rh = subprocess.run(SSH + ['aws2', f'sha256sum {remote}'], capture_output=True, text=True, timeout=60).stdout.split()[:1]
            same = rh == [hashlib.sha256(text.encode()).hexdigest()]
        good = not missing and not old and same in (None, True)
        ok &= good
        print(f"C4 {'OK ' if good else 'BAD'} {name}: missing {missing or '-'}; old forms {old or '-'}; aws2 copy {'n/a' if same is None else 'equal' if same else 'DIFFERENT'}")
    return ok


def c5():
    script = r'''
import sys, json, time, urllib.parse
sys.path.insert(0, "/tmp/opencode/completion-20261212/matrix")
import matrix_bot as mb
room = mb.load()["room"]; flt = urllib.parse.quote(json.dumps({"types": ["m.room.message"]}))
d = mb.api("GET", f"/_matrix/client/v3/rooms/{urllib.parse.quote(room)}/messages?dir=b&limit=200&filter={flt}")
print(json.dumps([{"id": e["event_id"], "ts": e["origin_server_ts"], "body": (e.get("content") or {}).get("body") or ""}
                  for e in d.get("chunk", []) if e.get("sender") == mb.ME]))
'''
    posts = json.loads(subprocess.run(['python3', '-'], input=script, capture_output=True, text=True, timeout=120, cwd=f'{ORCH}/matrix').stdout)
    agent = [p for p in posts if p['ts'] >= ROOM_SINCE_MS and p['body'].startswith('[agent]')]
    bad = [(p['id'][:12], m.group(0)) for p in agent
           for m in [re.search(r'\b[0-9a-f]{12,40}\b|post_apply|resubmit_apply|verdict|\.json\b|posted manually by the user', p['body'])] if m]
    print(f'C5: agent posts since 00:40Z: {len(agent)}, with hashes, tool or verdict names or manual items: {len(bad)} {bad}')
    return not bad


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    for c in ('c3', 'c4', 'c5'):
        ap.add_argument('--' + c, action='store_true')
    args = ap.parse_args()
    results = {c: globals()[c]() for c in ('c3', 'c4', 'c5') if getattr(args, c)}
    print('RESULT ' + ' '.join(f"{c.upper()} {'PASS' if v else 'FAIL'}" for c, v in results.items()))
    return 0 if all(results.values()) else 1


if __name__ == '__main__':
    sys.exit(main())
