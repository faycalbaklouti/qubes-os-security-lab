#!/usr/bin/env python3
import subprocess
import sys
import time

lanes_file, marker, next_lane, model, think, brief = sys.argv[1:7]
lanes = open(lanes_file).read().split()
RUNS = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
probe = (f'R={RUNS}; for L in {" ".join(lanes)}; do echo "$L $(head -n1 $R/$L/STATUS 2>/dev/null | cut -c1-12)"; done; '
         + ('echo MARKER-OK' if marker == '-' else f'[ -e {marker} ] && echo MARKER-OK'))

last = None
while True:
    try:
        out = subprocess.run(SSH + [probe], capture_output=True, text=True, timeout=120).stdout
    except subprocess.TimeoutExpired:
        out = ''
    finished = [line.split()[0] for line in out.splitlines() if line.split()[1:2] and line.split()[1].startswith(('done', 'blocked'))]
    ready = len(finished) == len(lanes) and 'MARKER-OK' in out
    progress = f'{len(finished)}/{len(lanes)} finished, marker {"ok" if "MARKER-OK" in out else "missing"}'
    if progress != last:
        print(f'GATE {next_lane}: {progress}', flush=True)
        last = progress
    if ready:
        break
    time.sleep(300)

launch = subprocess.run(['bash', '/home/user/sec/ledger/remote_lane.sh', next_lane, model, think, brief], capture_output=True, text=True)
result = (launch.stdout.strip().splitlines() or [launch.stderr.strip()[:200]])[-1]
print(f'AUTO-LAUNCH {next_lane} after {progress}: rc={launch.returncode} {result}', flush=True)
