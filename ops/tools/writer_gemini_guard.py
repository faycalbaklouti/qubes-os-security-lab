#!/usr/bin/env python3
import glob
import json
import os
import re
import time


def allowed(model: str, prose: bool) -> bool:
    if re.fullmatch(r'(?:(?:ai-gateway-)?anthropic/|ai-gateway-bedrock/bedrock/(?:global\.)?anthropic\.|'
                    r'(?:ai-gateway/)?openrouter/anthropic/)?'
                    r'claude-(?:sonnet-5\.6|sonnet-5\.5|opus-5-5|fable-5-2)', model):
        return True
    return prose and re.fullmatch(r'(?:(?:ai-gateway-responses/)?openai/)?gpt-(?:6\.3-astra|6\.2-sol)', model) is not None


def assistant_messages(path, tail_bytes):
    with open(path, 'rb') as fh:
        if tail_bytes:
            fh.seek(max(0, os.path.getsize(path) - tail_bytes))
        for line in fh:
            if b'message_end' not in line or b'"assistant"' not in line:
                continue
            try:
                m = json.loads(line).get('message') or {}
            except ValueError:
                continue
            if m.get('role') == 'assistant' and m.get('stopReason') != 'error':
                model = m.get('model') or ''
                provider = m.get('provider')
                if provider and not model.startswith(provider + '/'):
                    m['model'] = f'{provider}/{model}'
                yield m


for d in sorted(glob.glob('/srv/lanes/*/')):
    out = d + 'out.jsonl'
    prose = os.path.exists(d + 'prose-writer')
    if not (prose or os.path.exists(d + 'writer')):
        continue
    if not (os.path.exists(d + 'started.at') and os.path.exists(out)):
        continue
    if os.path.exists(d + 'exit.code'):
        continue
    last = None
    for m in assistant_messages(out, 400_000):
        last = m.get('model') or ''
    if last is None or allowed(last, prose):
        continue
    span_start = None
    for m in assistant_messages(out, 0):
        if not allowed(m.get('model') or '', prose):
            span_start = span_start or (m.get('timestamp') or 0) / 1000
        else:
            span_start = None
    print('ON-GEMINI', d.rstrip('/').split('/')[-1], time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime(span_start or time.time())))
