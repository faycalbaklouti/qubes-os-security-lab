#!/usr/bin/env python3
"""Write one public text in a clean context (user, 15 Dec: "Writer card only"): the session sees the one-page writer card, the
fact sheet, the final diff or commit message and example texts from the target repository, and none of our rule files."""
import argparse
import json
import os
import re
import select
import shutil
import signal
import subprocess
import sys
import time

OMO = '/root/.omo/binary-runtime/5.1.160/omo'
AGENT_DIR = '/srv/lanes/writer-agent'  # symlinks to the credentials and settings, without AGENTS.md or our skills
CARD = '/srv/lanes/WRITER-CARD.md'
WORK = '/srv/prose-writer'  # outside /srv/lanes, so no project AGENTS.md is found above the working folder
CHAIN = 'ai-gateway-anthropic/claude-sonnet-5-6:high,ai-gateway-anthropic/claude-sonnet-5-5:high,anthropic/claude-opus-5-5:max'
KIND_TEXT = {'pr-body': 'the description of a pull request', 'issue': 'an issue', 'reply': 'a reply or comment in a thread',
             'mail': 'a mailing-list mail', 'commit-msg': 'a commit message'}
DIRECT_CLAUDE_RE = re.compile(
    r'^(?:(?:ai-gateway-)?anthropic/|ai-gateway-bedrock/bedrock/(?:global\.)?anthropic\.)?'
    r'claude-(?:sonnet-5-6|sonnet-5-5|opus-5-5|fable-5-2)$'
)


def writer_model():
    try:
        state, stamp, model = open('/srv/lanes/.fable.state').read().split()[:3]
        if state == 'up' and time.time() - float(stamp) < 1800 and DIRECT_CLAUDE_RE.fullmatch(model):
            return model
    except (OSError, ValueError):
        pass
    return 'ai-gateway-anthropic/claude-sonnet-5-6'


def run_writer(route, thinking, prompt_path, work, env):
    """(text, models that wrote, last provider error) of one clean-context run. `omo -p` can stay alive after its last turn while a
    kernel the writer started runs (qi-5, 16 Dec: five 1800 s timeouts), so the run ends at the agent's idle event and its whole
    process group is stopped."""
    proc = subprocess.Popen([OMO, '--mode', 'json', '-p', '--model', route, '--thinking', thinking, f'Read {prompt_path} and follow it.'],
                            cwd=work, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                            text=True, start_new_session=True)
    text, models, error = '', [], ''
    deadline = time.time() + 1800
    try:
        while time.time() < deadline:
            if not select.select([proc.stdout], [], [], max(0.0, deadline - time.time()))[0]:
                break
            line = proc.stdout.readline()
            if not line:
                break
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            if ev.get('type') == 'agent_idle':
                break
            msg = ev.get('message') or {}
            if ev.get('type') != 'message_end' or msg.get('role') != 'assistant':
                continue
            if msg.get('stopReason') == 'error':
                error = msg.get('errorMessage') or 'provider error'
                continue
            m_id = (msg.get('model') or '').strip()
            prov = (msg.get('provider') or '').strip()
            if prov and (not m_id or not m_id.startswith(prov + '/')):
                m_id = f'{prov}/{m_id}' if m_id else f'{prov}/<missing>'
            if not m_id:
                m_id = '<missing>'
            if m_id not in models:
                models.append(m_id)
            parts = [c.get('text', '') for c in msg.get('content') or [] if isinstance(c, dict) and c.get('type') == 'text']
            if any(p.strip() for p in parts):
                text = '\n'.join(parts).strip()
    finally:
        for sig in (signal.SIGTERM, signal.SIGKILL):
            try:
                os.killpg(proc.pid, sig)
                proc.wait(timeout=20)
                break
            except ProcessLookupError:
                break
            except subprocess.TimeoutExpired:
                continue
    return text, models, error


def main():
    ap = argparse.ArgumentParser(description='Write one public text from the writer card, the facts and examples only.')
    ap.add_argument('--item', required=True)
    ap.add_argument('--kind', choices=sorted(KIND_TEXT), required=True)
    ap.add_argument('--repo', required=True)
    ap.add_argument('--facts', required=True, help='fact sheet: what breaks, for whom, what the change does, how it was tested, proof link')
    ap.add_argument('--diff', help='the final diff or commit message')
    ap.add_argument('--example', action='append', default=[], help='a text of the same kind from the target repository (give three)')
    ap.add_argument('--task', default='', help='one or two sentences: what this text is for')
    ap.add_argument('--out', required=True)
    ap.add_argument('--thinking', default='high')
    args = ap.parse_args()
    work = os.path.join(WORK, args.item)
    os.makedirs(os.path.join(work, 'tmp'), exist_ok=True)
    files = []
    for label, path in [('facts', args.facts), ('diff', args.diff)] + [(f'example-{i}', p) for i, p in enumerate(args.example, 1)]:
        if path:
            dst = os.path.join(work, label + (os.path.splitext(path)[1] or '.txt'))
            shutil.copyfile(path, dst)
            files.append(f'- {label.replace("-", " ")}: {dst}')
    prompt = [open(CARD).read().strip(), '', f'The task. Write {KIND_TEXT[args.kind]} for {args.repo}. {args.task}'.strip(), '',
              'Read these files first:', *files, '',
              'Put only the text, exactly as it would be posted, in your final message: no preamble, no notes, no code fence around it.']
    prompt_path = os.path.join(work, 'PROMPT.md')
    open(prompt_path, 'w').write('\n'.join(prompt) + '\n')
    model = writer_model()
    env = {**os.environ, 'OMO_CODING_AGENT_DIR': AGENT_DIR, 'REFUSAL_FALLBACK_CHAIN': CHAIN, 'TMPDIR': os.path.join(work, 'tmp')}
    # A one-shot run ends at its first provider error. The gateway sometimes routes Claude to a cloud project without the model
    # ("404 Publisher model ... not found", 16 Dec: issues 11325 and 11351 failed 19 times each), so retry on the other route.
    alt = ('ai-gateway-anthropic/claude-sonnet-5-5'
           if '5-6' in model or '5.6' in model else 'ai-gateway-anthropic/claude-sonnet-5-6')
    for attempt, route in enumerate([model, alt, model, alt]):
        text, models, error = run_writer(route, args.thinking, prompt_path, work, env)
        if text or 'Cyber safeguards' in error:
            break
        print(f'WRITER-RETRY {args.item}: attempt {attempt + 1} on {route} gave no text ({error[:120] or "no error"})', flush=True)
    if not text or not models or any(not DIRECT_CLAUDE_RE.fullmatch(m) for m in models):
        reason = 'refused by the model\'s cyber safeguards' if 'Cyber safeguards' in error else f'no text ({error[:160] or "no error"})'
        print(f'WRITER-FAILED {args.item}: {reason}; models {", ".join(models) or "none"}', flush=True)
        sys.exit(4 if 'Cyber safeguards' in error else 3)
    open(args.out, 'w').write(text + '\n')
    open(os.path.join(work, 'MODEL.txt'), 'w').write(', '.join(models) + '\n')
    print(f'WRITER-OUT {args.out} model={", ".join(models)}', flush=True)


if __name__ == '__main__':
    main()
