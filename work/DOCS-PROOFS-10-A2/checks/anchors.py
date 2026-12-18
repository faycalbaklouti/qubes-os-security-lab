import re, subprocess, sys, json
T = sys.argv[1]; files = sys.argv[2:]
def slugs(text):
    out, seen, fence = [], {}, False
    for line in text.splitlines():
        if line.startswith('```'): fence = not fence; continue
        if fence: continue
        m = re.match(r'^(#{1,6})\s+(.*?)\s*#*\s*$', line)
        if not m: continue
        h = re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', m.group(2)).replace('`', '')
        s = re.sub(r'[^\w\- ]', '', h.lower()).replace(' ', '-')
        n = seen.get(s, 0); seen[s] = n + 1
        out.append(s if n == 0 else f'{s}-{n}')
    return out
res = {}
for f in files:
    base = subprocess.run(['git', '-C', T, 'show', 'c0a633427556545c632c1a8999a2c9b04116a8a0:' + f], capture_output=True, text=True).stdout
    now = open(f'{T}/{f}').read()
    gone = [s for s in slugs(base) if s not in slugs(now)]
    res[f.split('/')[1]] = gone
print(json.dumps(res))
