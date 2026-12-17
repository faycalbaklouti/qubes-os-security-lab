#!/usr/bin/env python3
import json
import re
import secrets
import subprocess
import sys

RUNS = '/srv/qubes-lab/runs/completion-20261212'
BASE = f'{RUNS}/PROSE-AB-20261214'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
KEY = '/home/user/sec/ledger/prose-ab-key.json'
ARMS = ('PROSE-AB-FABLE', 'PROSE-AB-OPUS')

excluded = set(sys.argv[1:])
brief = open('/home/user/sec/ledger/briefs/PROSE-AB-GEN.prompt.md').read()
items = {}
for m in re.finditer(r'^\d+\. id `([^`]+)`: (.+)$', brief, re.M):
    inputs = m.group(2).split('Inputs:', 1)[1].strip() if 'Inputs:' in m.group(2) else m.group(2)
    inputs = inputs.replace('R/', f'{RUNS}/').replace('IN/', f'{BASE}/inputs/')
    items[m.group(1)] = (m.group(2).split('.', 1)[0], inputs)
if len(items) != 8:
    sys.exit(f'expected 8 items in the brief, found {len(items)}')

key = {}
script = ['set -e', f'rm -rf {BASE}/blind', f'mkdir -p {BASE}/blind']
for item, (what, inputs) in items.items():
    if item in excluded:
        continue
    first = secrets.choice(ARMS)
    second = ARMS[1] if first == ARMS[0] else ARMS[0]
    key[item] = {'A': first, 'B': second}
    d = f'{BASE}/blind/{item}'
    facts = f'# Facts for {item}\n\nThe writers were asked for: {what}.\n\nFact files (read them before judging): {inputs}\n'
    script += [f'mkdir -p {d}',
               f'cp {RUNS}/{first}/items/{item}.md {d}/A.md',
               f'cp {RUNS}/{second}/items/{item}.md {d}/B.md',
               f"cat > {d}/FACTS.md <<'FACTS_EOF'\n{facts}FACTS_EOF"]
script.append(f'ls {BASE}/blind | wc -l')
out = subprocess.run(SSH + ['bash -s'], input='\n'.join(script) + '\n', capture_output=True, text=True, timeout=120, check=True).stdout.strip()
json.dump({'key': key, 'excluded': sorted(excluded)}, open(KEY, 'w'), indent=1)
print(f'PROSE-AB-BLINDED {out} items (excluded: {sorted(excluded) or "none"}); key kept only in {KEY}')
