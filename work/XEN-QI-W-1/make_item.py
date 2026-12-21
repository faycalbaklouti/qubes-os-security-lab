#!/usr/bin/env python3
import hashlib
import json
import os
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
LANE = 'XEN-QI-W-1'
ITEM = 'XEN-QI-1-edit'
lane_dir = os.path.join(R, LANE)
council_dir = os.path.join(R, 'COUNCIL', ITEM, 'round-1')


def sha256(path):
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


body = os.path.join(lane_dir, 'planned', 'body.md')
title = open(os.path.join(lane_dir, 'title.txt'), encoding='utf-8').read().strip()
for path in (body, os.path.join(council_dir, 'SUMMARY.md'), os.path.join(council_dir, 'RESPONSES.md'), os.path.join(lane_dir, 'PLAN.md')):
    if not os.path.isfile(path):
        sys.exit('missing ' + path)
if 'RESULT: clean' not in open(os.path.join(council_dir, 'SUMMARY.md'), encoding='utf-8').read():
    sys.exit('council round 1 is not clean')

item = {
    'id': ITEM,
    'lane': LANE,
    'kind': 'issue-edit',
    'target': 'QubesOS/qubes-issues#11325',
    'title': title,
    'planned': [body],
    'planned_sha256': {body: sha256(body)},
    'body_file': body,
    'body_sha256': sha256(body),
    'proof': 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/'
             'advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md',
    'not_before': '',
    'priority': 'security',
    'council': {
        'plan': os.path.join(lane_dir, 'PLAN.md'),
        'author': 'anthropic/claude-opus-5-5',
        'rounds': [{
            'round': 1,
            'kind': 'issue',
            'critic': 'openai/gpt-6.3-astra',
            'result': 'clean (0 open reader points)',
            'dir': council_dir,
            'dir_aws2': '/srv/lanes/council/%s/round-1' % ITEM,
            'summary': os.path.join(council_dir, 'SUMMARY.md'),
            'responses': os.path.join(council_dir, 'RESPONSES.md'),
            'cut_body_sha256': sha256(os.path.join(council_dir, 'cut-body.md')),
            'cut_title_sha256': sha256(os.path.join(council_dir, 'cut-title.txt')),
        }],
        'final_from_last_round': 'cut-body.md with the one sentence the reader quoted in answer 6 deleted '
                                 '("This breaks Qubes OS stub-domain containment for HVM qubes."); title = cut-title.txt',
    },
    'facts': os.path.join(lane_dir, 'FACTS.md'),
    'notes': open(os.path.join(lane_dir, 'item-notes.txt'), encoding='utf-8').read().strip(),
}
dst = os.path.join(R, 'JUDGE-QUEUE', 'items', ITEM + '.json')
if os.path.exists(dst):
    sys.exit('refusing to overwrite ' + dst)
tmp = dst + '.tmp'
with open(tmp, 'w', encoding='utf-8') as f:
    json.dump(item, f, indent=1, ensure_ascii=False)
    f.write('\n')
json.load(open(tmp, encoding='utf-8'))
os.rename(tmp, dst)
print('QUEUED', dst, item['body_sha256'])
