
import os, re, sys, glob
pf = sys.argv[1]
readme = open(os.path.join(pf, 'README.md')).read()
roles = dict(re.findall(r'^\| `([a-z0-9-]+)` \| `([a-z0-9]+)` \|$', readme, re.M))
print('role names:', len(roles))
corpus = {}
for p in glob.glob(os.path.join(pf, '**', '*'), recursive=True):
    if os.path.isfile(p) and not p.endswith(('.png', '.jsonl')) and os.path.basename(p) != 'README.md':
        try: corpus[p] = open(p, errors='replace').read()
        except Exception: pass
alltext = '\n'.join(corpus.values())
def raw(line):
    out = line
    for role, suf in sorted(roles.items(), key=lambda kv: -len(kv[0])):
        out = re.sub(r'(?<![A-Za-z0-9-])' + re.escape(role) + r'(?![A-Za-z0-9-])', 'e2e-u36v-' + suf, out)
    return out
bad = 0
blocks = re.findall(r'```text\n(.*?)```', readme, re.S)
nlines = 0
for b in blocks:
    for line in b.splitlines():
        if not line.strip(): continue
        nlines += 1
        r = raw(line)
        if r not in alltext:
            bad += 1; print('EXCERPT NOT FOUND:', line, '| raw form:', r)
print(f'excerpt lines checked: {nlines} in {len(blocks)} blocks, not found: {bad}')
links = re.findall(r'\]\(([^)#][^)]*)\)', readme)
lbad = 0
for l in links:
    if l.startswith('http'): continue
    if not os.path.exists(os.path.join(pf, l)):
        lbad += 1; print('LINK MISSING:', l)
anchors = re.findall(r'\]\(#([^)]+)\)', readme)
heads = {re.sub(r'[^a-z0-9 -]', '', h.lower()).replace(' ', '-') for h in re.findall(r'^#+ (.+)$', readme, re.M)}
for a in anchors:
    if a not in heads: lbad += 1; print('ANCHOR MISSING:', a)
print(f'links checked: {len(links)} files, {len(anchors)} anchors, missing: {lbad}')
spans = [s for s in re.findall(r'`([^`\n]+)`', readme) if len(s) >= 12]
sbad = 0
for s in spans:
    if raw(s) not in alltext and s not in alltext:
        sbad += 1; print('INLINE CODE NOT FOUND:', s)
print(f'inline code spans checked: {len(spans)}, not found: {sbad}')
sys.exit(1 if bad or lbad else 0)
