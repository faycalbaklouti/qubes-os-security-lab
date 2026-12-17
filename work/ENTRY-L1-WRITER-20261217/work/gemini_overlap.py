import json, sys
lane = sys.argv[1]
files = sys.argv[2:]
written = []
with open(f'/srv/lanes/{lane}/out.jsonl', 'rb') as fh:
    for line in fh:
        if b'message_end' not in line or b'gemini' not in line:
            continue
        try:
            msg = json.loads(line).get('message') or {}
        except ValueError:
            continue
        if msg.get('role') != 'assistant' or 'gemini' not in (msg.get('model') or ''):
            continue
        def strings(v):
            if isinstance(v, str):
                yield v
            elif isinstance(v, dict):
                for x in v.values():
                    yield from strings(x)
            elif isinstance(v, list):
                for x in v:
                    yield from strings(x)
        for part in msg.get('content') or []:
            if part.get('type') == 'toolCall':
                written.append('\n'.join(strings(part.get('arguments'))))
blob = '\n'.join(written)
for f in files:
    text = open(f).read()
    fence = False
    prose_hits, fence_hits, total = [], [], 0
    for ln in text.splitlines():
        s = ln.strip()
        if s.startswith('```'):
            fence = not fence
            continue
        if len(s) <= 25:
            continue
        total += 1
        if s[:80] in blob:
            (fence_hits if fence else prose_hits).append(s[:100])
    print(f'{f}: {total} lines over 25 chars; in Gemini tool calls: {len(prose_hits)} prose lines, {len(fence_hits)} lines inside code fences')
    for h in prose_hits:
        print('  PROSE:', h)
