#!/usr/bin/env python3
import datetime
import glob
import hashlib
import json
import os
import re
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
A2 = R + '/EXP-U56-F01-WRITER-A2'
MAIL = A2 + '/planned/xen-fred-eretu-mail.txt'
PROOF = A2 + '/proof-for-publish/xen__x86-fred-eretu-event-leak'
COUNCIL = R + '/COUNCIL'


def sha256(path):
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


def rounds(item, artifact):
    out = []
    dirs = [d for d in glob.glob(f'{COUNCIL}/{item}/round-*') if re.fullmatch(r'round-\d+', os.path.basename(d))]
    for d in sorted(dirs, key=lambda p: int(p.rsplit('-', 1)[1])):
        s = open(d + '/SUMMARY.md').read()
        m = re.search(r'RESULT: (\w+) \((\d+) valid critiques, (\d+) blocking points\)', s)
        kind = re.search(r'round \d+ \((\w+),', s).group(1)
        actual = re.findall(r'^\| (\S+) \(actual: ([^)]*)\) \| (ok|failed[^|]*) \|', s, re.M)
        judged = d + '/inputs/' + artifact
        out.append({
            'round': int(d.rsplit('-', 1)[1]),
            'path': d,
            'kind': kind,
            'result': m.group(1),
            'valid': int(m.group(2)),
            'blocking': int(m.group(3)),
            'critics': [{'model': a, 'actual': b, 'state': c.strip()} for a, b, c in actual],
            'responses': os.path.exists(d + '/RESPONSES.md'),
            'artifact_sha256': sha256(judged) if os.path.exists(judged) else None,
        })
    return out


text = open(MAIL, encoding='utf-8').read()
head = text.split('\n\n', 1)[0]
headers = {}
cur = None
for ln in head.split('\n'):
    if ln.startswith(' ') and cur:
        headers[cur] += ' ' + ln.strip()
    else:
        cur, val = ln.split(':', 1)
        headers[cur] = val.strip()

mail_history = rounds('EXP-U56-F01-WRITER', 'xen-fred-eretu-mail.txt')
mail_a2 = rounds('EXP-U56-F01-WRITER-A2', 'xen-fred-eretu-mail.txt')
readme_history = rounds('EXP-U56-F01-WRITER-README', 'README.md')
readme_a2 = rounds('EXP-U56-F01-WRITER-A2-README', 'README.md')
text_sha = hashlib.sha256(text.encode('utf-8')).hexdigest()
readme_sha = sha256(PROOF + '/README.md')

item = json.load(open(sys.argv[1], encoding='utf-8'))
item.update({
    'id': 'EXP-U56-F01-WRITER-A2',
    'lane': 'EXP-U56-F01-WRITER-A2',
    'continues': 'EXP-U56-F01-WRITER (stranded on an unreachable host since about 19:59Z on 15 Dec; its STATUS says it moved here)',
    'kind': 'mail',
    'target': 'xen-devel@lists.xenproject.org',
    'planned': [MAIL],
    'proof': PROOF,
    'not_before': '',
    'headers': {
        'From': headers['From'],
        'To': [x.strip() for x in headers['To'].split(',') if x.strip()],
        'Cc': [x.strip() for x in headers['Cc'].split(',') if x.strip()],
        'Subject': headers['Subject'],
    },
    'text_sha256': text_sha,
    'proof_readme_sha256': readme_sha,
    'council': {
        'plan': {'path': COUNCIL + '/EXP-U56-F01-WRITER/round-1', 'plan_file': A2 + '/PLAN.md'},
        'mail': {'history': mail_history, 'final': mail_a2},
        'proof_readme': {'history': readme_history, 'final': readme_a2},
    },
    'council_last_round': f"EXP-U56-F01-WRITER-A2 round {mail_a2[-1]['round']}",
    'council_last_result': mail_a2[-1]['result'],
    'council_last_artifact_matches_text': mail_a2[-1]['artifact_sha256'] == text_sha,
    'readme_council_last_round': f"EXP-U56-F01-WRITER-A2-README round {readme_a2[-1]['round']}",
    'readme_council_last_result': readme_a2[-1]['result'],
    'readme_council_last_artifact_matches_readme': readme_a2[-1]['artifact_sha256'] == readme_sha,
    'author_model': 'Claude Opus 5.5 (anthropic/claude-opus-5-5) wrote the mail and the proof README in both writer lanes; council.py --author anthropic/claude-opus-5-5',
    'models_used_line': next(ln for ln in text.split('\n') if ln.startswith('Models used:')),
    'updated': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
})
json.dump(item, sys.stdout, indent=1, ensure_ascii=False)
print()
