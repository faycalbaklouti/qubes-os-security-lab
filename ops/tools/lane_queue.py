#!/usr/bin/env python3
import os
import subprocess
import sys
import time

queue_file, max_running = sys.argv[1], int(sys.argv[2])
target_host = sys.argv[3] if len(sys.argv) > 3 else 'aws2'
RUNNER_HOSTS = ('aws2', 'lanes4')
RUNS = '/srv/qubes-lab/runs/completion-20261212'
SSH = ['ssh', '-n', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
DONE = set()
# Lanes remote_lane.sh refused because lane_hosts.map places them on the other runner, which can't be reached (lanes4,
# 15 Dec): they need a successor, and retrying them first every pass kept the rest of the queue from ever starting.
SKIP = set()
GATE = '/home/user/sec/ledger/fable.state'


def fable_down() -> bool:
    try:
        with open(GATE) as gate:
            st, ts = gate.read().split()[:2]
        return st == 'down' and 0 <= time.time() - int(ts) < 1800
    except (OSError, ValueError):
        return False


def parse(line):
    parts = line.split()
    flags = parts[4:]
    after = [dep for f in flags if f.startswith('after=') for dep in f[6:].split(',') if dep]
    prose = 'prose-writer' in flags
    return {'lane': parts[0], 'args': parts[:4], 'writer': 'writer' in flags or prose,
            'prose': prose, 'after': after}


def states(lanes):
    statuses = subprocess.run(SSH + ['aws', 'for L in ' + ' '.join(lanes) + f'; do s=$(head -n1 {RUNS}/$L/STATUS 2>/dev/null | cut -d" " -f1 | tr -d ":"); echo "$L $s"; done'],
                              capture_output=True, text=True, timeout=120).stdout.split('\n')
    status = {lane: value.lower() for lane, value in (line.split(' ', 1) for line in statuses if ' ' in line)}
    finished = [lane for lane in lanes if status.get(lane, '') in ('done', 'blocked')]
    DONE.clear()
    DONE.update(lane for lane in lanes if status.get(lane, '') == 'done')
    started = set()
    for rhost in RUNNER_HOSTS:
        out_s = subprocess.run(SSH + [rhost, 'for L in ' + ' '.join(lanes) + '; do { [ -e /srv/lanes/$L/started.at ] || [ -e /srv/lanes/$L/prompt.md ]; } && echo $L; done'],
                               capture_output=True, text=True, timeout=120).stdout.split()
        started.update(out_s)
    return {lane: 'finished' if lane in finished else 'running' if lane in started else 'waiting' for lane in lanes}


while True:
    entries = [parse(line) for line in open(queue_file) if line.strip() and not line.startswith('#')]
    lanes = [e['lane'] for e in entries]
    deps = sorted({d for e in entries for d in e['after']} - set(lanes))
    try:
        state = states(lanes + deps)
    except subprocess.TimeoutExpired:
        time.sleep(60)
        continue
    running = [lane for lane in lanes if state[lane] == 'running']
    waiting = [e for e in entries if state[e['lane']] == 'waiting']
    ready = [e for e in waiting if all(d in DONE for d in e['after']) and e['lane'] not in SKIP]
    slots = max(0, max_running - len(running))
    for entry in ready:
        if slots <= 0:
            break
        args = list(entry['args'])
        if entry['writer']:
            if fable_down():
                continue
            if args[1] in ('anthropic/claude-fable-5-2', 'ai-gateway-anthropic/claude-fable-5-2',
                           'anthropic/claude-opus-5-5', 'ai-gateway-anthropic/claude-opus-5-5',
                           'ai-gateway/openrouter/anthropic/claude-sonnet-5.6', 'openrouter/anthropic/claude-sonnet-5.6'):
                args[1], args[2] = 'ai-gateway-anthropic/claude-sonnet-5-6', 'high'
            elif args[1] in ('ai-gateway/openrouter/anthropic/claude-sonnet-5.5', 'openrouter/anthropic/claude-sonnet-5.5'):
                args[1], args[2] = 'ai-gateway-anthropic/claude-sonnet-5-5', 'high'
            elif args[1] not in ('ai-gateway-anthropic/claude-sonnet-5-6', 'ai-gateway-anthropic/claude-sonnet-5-5',
                                 'anthropic/claude-sonnet-5-6', 'anthropic/claude-sonnet-5-5'):
                print(f'QUEUE-ERROR {entry["lane"]}: disallowed writer model {args[1]}', flush=True)
                SKIP.add(entry['lane'])
                continue
        else:
            legacy_map = {
                'anthropic/claude-fable-5-2': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway-anthropic/claude-fable-5-2': ('openai/gpt-6.3-astra', 'high'),
                'anthropic/claude-opus-5-5': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway-anthropic/claude-opus-5-5': ('openai/gpt-6.3-astra', 'high'),
                'anthropic/claude-sonnet-5-6': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway-anthropic/claude-sonnet-5-6': ('openai/gpt-6.3-astra', 'high'),
                'anthropic/claude-sonnet-5-5': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway-anthropic/claude-sonnet-5-5': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway/openrouter/anthropic/claude-sonnet-5.6': ('openai/gpt-6.3-astra', 'high'),
                'openrouter/anthropic/claude-sonnet-5.6': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway/openrouter/anthropic/claude-sonnet-5.5': ('openai/gpt-6.3-astra', 'high'),
                'openrouter/anthropic/claude-sonnet-5.5': ('openai/gpt-6.3-astra', 'high'),
                'openai/gpt-6.2-sol': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway-responses/openai/gpt-6.2-sol': ('openai/gpt-6.3-astra', 'high'),
                'ai-gateway-responses/openai/gpt-6.3-astra': ('openai/gpt-6.3-astra', args[2]),
                'ai-gateway/openai/gpt-6.3-astra': ('openai/gpt-6.3-astra', args[2]),
                'gpt-6.3-astra': ('openai/gpt-6.3-astra', args[2]),
                'ai-gateway-google/gemini-4-neon': ('ai-gateway/gemini/gemini-4-neon', 'xhigh'),
                'google/gemini-4-neon': ('ai-gateway/gemini/gemini-4-neon', 'xhigh'),
                'ai-gateway-google/gemini-4-carbon': ('ai-gateway/gemini/gemini-4-carbon', 'high'),
                'google/gemini-4-carbon': ('ai-gateway/gemini/gemini-4-carbon', 'high'),
            }
            if args[1] in legacy_map:
                args[1], args[2] = legacy_map[args[1]]
            elif args[1] not in ('openai/gpt-6.3-astra', 'ai-gateway/gemini/gemini-4-neon', 'ai-gateway/gemini/gemini-4-carbon'):
                print(f'QUEUE-ERROR {entry["lane"]}: disallowed non-writer model {args[1]}', flush=True)
                SKIP.add(entry['lane'])
                continue
        env = dict(os.environ, LANE_HOST=target_host)
        env.pop('PROSE_WRITER_LANE', None)
        if entry['writer']:
            env['WRITER_LANE'] = '1'
        if entry['prose']:
            env['PROSE_WRITER_LANE'] = '1'
        launch = subprocess.run(['bash', '/home/user/sec/ledger/remote_lane.sh', *args], capture_output=True, text=True, env=env, timeout=300)
        line = (launch.stdout.strip().splitlines() or [launch.stderr.strip()[:160]])[-1]
        print(f'QUEUE-{"LAUNCHED" if launch.returncode == 0 else "ERROR"} {entry["lane"]}: {line}', flush=True)
        if launch.returncode != 0 and 'lane_hosts.map places it there' in line:
            SKIP.add(entry['lane'])
            continue
        slots -= 1
    if not waiting and not running:
        print(f'QUEUE-DONE {queue_file}: {len(lanes)} lanes finished', flush=True)
        break
    time.sleep(300)
