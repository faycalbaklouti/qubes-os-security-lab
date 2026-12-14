#!/usr/bin/env python3
import json
import os
import subprocess
import sys
import time

L = '/home/user/sec/ledger'
B = f'{L}/briefs'
R = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
MAX_LANES = int(os.environ.get('PREJUDGE_MAX_LANES', '3'))
BATCH = int(os.environ.get('PREJUDGE_BATCH', '6'))
KINDS = ('pr-revision', 'pr-keep', 'pr-body-edit')

LIST_READY = r'''
import json, os, glob
Q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE'
out = []
for p in sorted(glob.glob(f'{Q}/items/*.json')):
    i = os.path.basename(p)[:-5]
    if any(os.path.exists(f'{Q}/{d}/{i}{s}') for d, s in (('verdicts', '.json'), ('held', '.md'), ('done', '.md'), ('prejudge', ''))):
        continue
    try:
        item = json.load(open(p))
    except ValueError:
        continue
    if item.get('kind') in %r and item.get('body_file'):
        out.append(i)
print(json.dumps(out))
''' % (KINDS,)


def ssh(host, cmd, inp=None):
    return subprocess.run(SSH + [host, cmd], input=inp, capture_output=True, text=True, timeout=180)


def main():
    ready = json.loads(ssh('aws', 'python3 -', LIST_READY).stdout or '[]')
    if not ready:
        return
    running = ssh('aws2', 'for d in /srv/lanes/PREJUDGE-*/; do [ -e $d/started.at ] && [ ! -e $d/exit.code ] && echo x; done').stdout.split()
    slots = MAX_LANES - len(running)
    template = open(f'{B}/RESUBMIT-PREJUDGE.template.md').read()
    header = open(f'{B}/REMOTE-LANE-HEADER.md').read()
    stamp = time.strftime('%Y%m%d-%H%M', time.gmtime())
    for k in range(max(0, slots)):
        batch = ready[k * BATCH:(k + 1) * BATCH]
        if not batch:
            break
        lane = f'PREJUDGE-{stamp}-{k + 1}'
        claimed = []
        for i in batch:
            if ssh('aws', f'mkdir -p {R}/JUDGE-QUEUE/prejudge && mkdir {R}/JUDGE-QUEUE/prejudge/{i}').returncode == 0:
                claimed.append(i)
        if not claimed:
            continue
        brief = template.replace('{ITEMS}', ', '.join(claimed)).replace('{LANE}', lane)
        path = f'{B}/{lane}.remote.md'
        open(path, 'w').write(header + brief)
        s = subprocess.run(['bash', f'{L}/remote_lane.sh', lane, 'anthropic/claude-opus-5-5', 'high', path],
                           capture_output=True, text=True, timeout=240, env=dict(os.environ, WRITER_LANE='1'))
        last = (s.stdout.strip().splitlines() or [s.stderr.strip()[:200]])[-1]
        if 'REMOTE-LANE-STARTED' not in last:
            for i in claimed:
                ssh('aws', f'rmdir {R}/JUDGE-QUEUE/prejudge/{i}')
        print(f'PREJUDGE-LAUNCH {lane} {last} items={",".join(claimed)}', flush=True)


if __name__ == '__main__':
    try:
        main()
    except Exception as err:
        print(f'PREJUDGE-FAIL {type(err).__name__}: {err}', flush=True)
        sys.exit(0)
