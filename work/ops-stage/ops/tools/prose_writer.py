#!/usr/bin/env python3
"""Write one public text in a clean context (user, 15 Dec: "Writer card only"): the session sees the one-page writer card, the
fact sheet, the final diff or commit message and example texts from the target repository, and none of our rule files."""
import argparse
import json
import os
import shutil
import subprocess
import sys
import time

OMO = '/root/.omo/binary-runtime/5.1.107/omo'
AGENT_DIR = '/srv/lanes/writer-agent'  # symlinks to the credentials and settings, without AGENTS.md or our skills
CARD = '/srv/lanes/WRITER-CARD.md'
WORK = '/srv/prose-writer'  # outside /srv/lanes, so no project AGENTS.md is found above the working folder
CHAIN = 'anthropic/claude-opus-5-5:max,ai-gateway-anthropic/claude-opus-5-5:max'
KIND_TEXT = {'pr-body': 'the description of a pull request', 'issue': 'an issue', 'reply': 'a reply or comment in a thread',
             'mail': 'a mailing-list mail', 'commit-msg': 'a commit message'}


def writer_model():
    try:
        state, stamp, model = open('/srv/lanes/.fable.state').read().split()[:3]
        if state == 'up' and time.time() - float(stamp) < 1800:
            return model
    except (OSError, ValueError):
        pass
    return 'anthropic/claude-opus-5-5'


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
    proc = subprocess.run([OMO, '--mode', 'json', '-p', '--model', model, '--thinking', args.thinking,
                           f'Read {prompt_path} and follow it.'], cwd=work, env=env, stdin=subprocess.DEVNULL,
                          capture_output=True, text=True, timeout=1800)
    text, models = '', []
    for line in proc.stdout.splitlines():
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        msg = ev.get('message') or {}
        if ev.get('type') == 'message_end' and msg.get('role') == 'assistant' and msg.get('stopReason') != 'error':
            if msg.get('model') and msg['model'] not in models:
                models.append(msg['model'])
            parts = [c.get('text', '') for c in msg.get('content') or [] if isinstance(c, dict) and c.get('type') == 'text']
            if any(p.strip() for p in parts):
                text = '\n'.join(parts).strip()
    if not text or any('claude' not in m for m in models):
        print(f'WRITER-FAILED {args.item}: no text, or a model outside Claude wrote ({", ".join(models) or "none"})', flush=True)
        sys.exit(3)
    open(args.out, 'w').write(text + '\n')
    open(os.path.join(work, 'MODEL.txt'), 'w').write(', '.join(models) + '\n')
    print(f'WRITER-OUT {args.out} model={", ".join(models)}', flush=True)


if __name__ == '__main__':
    main()
