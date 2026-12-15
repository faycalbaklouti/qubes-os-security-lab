#!/usr/bin/env python3
"""Hold newly queued judge items aimed at one repository until the orchestrator applies a user decision.

Usage on the lab host (script on ssh stdin): python3 - OWNER/REPO "<reason>"
Prints HELD <id> for each item it holds; items already held, done, claimed or being judged are left alone.
"""
import glob
import json
import os
import sys

Q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
repo, reason = sys.argv[1], sys.argv[2]
for path in sorted(glob.glob(f'{Q}/items/*.json')):
    i = os.path.basename(path)[:-5]
    if any(os.path.exists(p) for p in (f'{Q}/held/{i}.md', f'{Q}/done/{i}.md', f'{Q}/claimed/{i}', f'{Q}/prejudge/{i}',
                                       f'{Q}/verdicts/{i}.json')):
        continue
    try:
        target = str(json.load(open(path)).get('target') or '')
    except ValueError:
        continue
    if repo in target:
        with open(f'{Q}/held/{i}.md', 'w') as fh:
            fh.write(f'# {i}: held\n\n- Reason (orchestrator): {reason}\n')
        print(f'HELD {i}', flush=True)
