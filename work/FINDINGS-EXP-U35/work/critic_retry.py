#!/usr/bin/env python3
"""Run one council critic on an existing round prompt, retrying while omo fails at startup.

council.py starts each critic once. On a host at its inotify instance limit, omo exits at
startup with "EMFILE: too many open files, watch ...", or a turn ends on an error before the
critique, and the critique is lost. This runs the same command as council.py's critique() and
starts it again after such a failure. Each start's events go to EVENTS_DIR for the record.
Usage: critic_retry.py PROMPT.md OUT.md MODEL THINKING [MAX_STARTS] [EVENTS_DIR]
"""
import json
import os
import shutil
import subprocess
import sys
import time

OMO = '/root/.omo/binary-runtime/5.1.107/omo'
TIMEOUT = 2400

prompt_path, out_path, model, think = sys.argv[1:5]
max_starts = int(sys.argv[5]) if len(sys.argv) > 5 else 40
events_dir = sys.argv[6] if len(sys.argv) > 6 else None
if events_dir:
    os.makedirs(events_dir, exist_ok=True)
ask = f'Read {prompt_path} and follow it exactly. Your final message must contain only the sections it asks for.'
if 'gemini' in model:
    ask += ' You review only: describe each change in words and do not write replacement text or code.'
work = out_path[:-3] + '-work'
log = []
for start in range(1, max_starts + 1):
    shutil.rmtree(work, ignore_errors=True)
    os.makedirs(os.path.join(work, 'tmp'))
    env = {**os.environ, 'TMPDIR': os.path.join(work, 'tmp')}
    began = time.time()
    proc = subprocess.Popen([OMO, '--mode', 'json', '-p', '--model', model, '--thinking', think, ask],
                            cwd=work, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, start_new_session=True)
    text, code, startup_failure, models, errors = '', None, False, [], []
    events = open(os.path.join(events_dir, f'start-{start}.jsonl'), 'w') if events_dir else None
    for line in proc.stdout:
        if events:
            events.write(line)
        if time.time() - began > TIMEOUT:
            break
        try:
            ev = json.loads(line)
        except ValueError:
            if 'EMFILE' in line:
                startup_failure = True
                break
            continue
        if ev.get('type') == 'message_end':
            msg = ev.get('message') or {}
            if msg.get('role') == 'assistant' and msg.get('stopReason') == 'error':
                errors.append(str(msg.get('errorMessage') or '')[:300])
            if msg.get('role') == 'assistant' and msg.get('stopReason') != 'error':
                if msg.get('model') and msg.get('model') not in models:
                    models.append(msg.get('model'))
                parts = [c.get('text', '') for c in msg.get('content') or [] if isinstance(c, dict) and c.get('type') == 'text']
                if any(p.strip() for p in parts):
                    text = '\n'.join(parts).strip()
        elif ev.get('type') == 'agent_end' and not ev.get('willRetry'):
            code = 0
            break
    try:
        os.killpg(proc.pid, 15)
    except ProcessLookupError:
        pass
    proc.wait()
    if events:
        events.close()
    seconds = int(time.time() - began)
    log.append({'start': start, 'utc': time.strftime('%H:%M:%SZ', time.gmtime(began)), 'startup_emfile': startup_failure,
                'errors': errors, 'verdict': 'VERDICT:' in text, 'seconds': seconds})
    if startup_failure or (errors and 'VERDICT:' not in text):
        time.sleep(30)
        continue
    break
shutil.rmtree(work, ignore_errors=True)
open(out_path, 'w').write(text + '\n')
ok = code == 0 and bool(text) and 'VERDICT:' in text
print(json.dumps({'model': model, 'actual_models': models, 'ok': ok, 'code': code, 'starts': log}))
