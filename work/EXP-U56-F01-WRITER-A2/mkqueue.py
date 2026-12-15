#!/usr/bin/env python3
import datetime
import glob
import hashlib
import json
import os
import re
import sys

LANE = '/srv/lanes/EXP-U56-F01-WRITER'
R = '/srv/qubes-lab/runs/completion-20261212'
RL = R + '/EXP-U56-F01-WRITER'
MAIL = LANE + '/planned/xen-fred-eretu-mail.txt'
COUNCIL = '/srv/lanes/council'


def rounds(item):
    out = []
    for d in sorted(glob.glob(f'{COUNCIL}/{item}/round-*'), key=lambda p: int(p.rsplit('-', 1)[1])):
        s = open(d + '/SUMMARY.md').read()
        m = re.search(r'RESULT: (\w+) \((\d+) valid critiques, (\d+) blocking points\)', s)
        kind = re.search(r'round \d+ \((\w+),', s).group(1)
        actual = re.findall(r'^\| (\S+) \(actual: ([^)]*)\) \| (ok|failed[^|]*) \|', s, re.M)
        out.append({
            'round': int(d.rsplit('-', 1)[1]),
            'kind': kind,
            'result': m.group(1),
            'valid': int(m.group(2)),
            'blocking': int(m.group(3)),
            'critics': [{'model': a, 'actual': b, 'state': c.strip()} for a, b, c in actual],
            'responses': os.path.exists(d + '/RESPONSES.md'),
        })
    return out


text = open(MAIL, encoding='utf-8').read()
head, body = text.split('\n\n', 1)
headers = {}
cur = None
for ln in head.split('\n'):
    if ln.startswith(' ') and cur:
        headers[cur] += ' ' + ln.strip()
    else:
        cur, val = ln.split(':', 1)
        headers[cur] = val.strip()
hdr = {
    'From': headers['From'],
    'To': [x.strip() for x in headers['To'].split(',') if x.strip()],
    'Cc': [x.strip() for x in headers['Cc'].split(',') if x.strip()],
    'Subject': headers['Subject'],
}
mail_rounds = rounds('EXP-U56-F01-WRITER')
readme_rounds = rounds('EXP-U56-F01-WRITER-README')
models_line = next(ln for ln in text.split('\n') if ln.startswith('Models used:'))
item = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else {}
item.update({
    'id': 'EXP-U56-F01-WRITER',
    'lane': 'EXP-U56-F01-WRITER',
    'kind': 'mail',
    'target': 'xen-devel@lists.xenproject.org',
    'planned': [RL + '/planned/xen-fred-eretu-mail.txt'],
    'proof': RL + '/proof-for-publish/xen__x86-fred-eretu-event-leak',
    'headers': hdr,
    'text_sha256': hashlib.sha256(text.encode('utf-8')).hexdigest(),
    'council': {
        'mail': {'path': R + '/COUNCIL/EXP-U56-F01-WRITER/', 'rounds': mail_rounds},
        'proof_readme': {'path': R + '/COUNCIL/EXP-U56-F01-WRITER-README/', 'rounds': readme_rounds},
    },
    'council_last_round': mail_rounds[-1]['round'],
    'council_last_result': mail_rounds[-1]['result'],
    'readme_council_last_round': readme_rounds[-1]['round'] if readme_rounds else None,
    'readme_council_last_result': readme_rounds[-1]['result'] if readme_rounds else None,
    'author_model': 'Claude Opus 5.5 (ai-gateway-anthropic/claude-opus-5-5; passed to council.py as anthropic/claude-opus-5-5)',
    'models_used_line': models_line,
    'updated': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
})
json.dump(item, sys.stdout, indent=1, ensure_ascii=False)
print()
