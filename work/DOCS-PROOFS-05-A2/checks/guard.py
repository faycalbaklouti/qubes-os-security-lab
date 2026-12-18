#!/usr/bin/env python3
import re, subprocess, sys, os
T = sys.argv[1]; files = sys.argv[2:]
FENCE = re.compile(r'^(\x60\x60\x60|~~~)([^\n]*)\n(.*?)^\1[ \t]*$', re.S | re.M)
MODELS = re.compile(r'<!-- models: [^>]+-->.*?<!-- /models: [^>]+-->', re.S)
CODE = re.compile(r'\x60([^\x60\n]+)\x60')
NUM = re.compile(r'(?<![\w.])\d[\d,]*(?:\.\d+)*(?![\w])')
URL = re.compile(r'https?://[^\s)>\]"]+')
LINK = re.compile(r'\]\(([^)\s]+)\)')
HEX = re.compile(r'\b[0-9a-f]{7,40}\b')
def base_text(f):
    return subprocess.run(['git','-C',T,'show','HEAD:'+f],capture_output=True,text=True).stdout
for f in files:
    old = base_text(f); new = open(os.path.join(T,f)).read()
    probs = []
    of = [m.group(3) for m in FENCE.finditer(old)]
    nf = [m.group(3) for m in FENCE.finditer(new)]
    for i, b in enumerate(of):
        if b not in nf and b not in new:
            probs.append('FENCE %d of base not found byte-identical (first line: %r)' % (i, b.split('\n')[0][:80]))
    om = MODELS.findall(old); nm = MODELS.findall(new)
    for b in om:
        if b not in nm: probs.append('MODELS section changed or missing: %r' % b[:60])
    newflat = re.sub(r'\s+', ' ', new)
    miss_code = sorted({c for c in CODE.findall(old) if c not in new})
    miss_num = sorted({n for n in NUM.findall(re.sub(r'\x60[^\x60]*\x60','',old)) if n not in new}, key=lambda x: (len(x), x))
    miss_url = sorted({u.rstrip('.,;:') for u in URL.findall(old) if u.rstrip('.,;:') not in new})
    miss_hex = sorted({h for h in HEX.findall(old) if h not in new})
    d = os.path.dirname(os.path.join(T, f))
    bad = []
    for l in LINK.findall(new):
        if l.startswith(('http://','https://','mailto:','#')): continue
        p = l.split('#')[0]
        if p and not os.path.exists(os.path.normpath(os.path.join(d, p))): bad.append(l)
    print('=== %s' % f)
    for p in probs: print('  ' + p)
    if miss_code: print('  code spans not on new page (%d): %s' % (len(miss_code), miss_code))
    if miss_num: print('  numbers not on new page (%d): %s' % (len(miss_num), miss_num))
    if miss_hex: print('  hashes not on new page: %s' % miss_hex)
    if miss_url: print('  URLs not on new page: %s' % miss_url)
    if bad: print('  BROKEN relative links: %s' % bad)
    if not (probs or miss_code or miss_num or miss_url or bad or miss_hex): print('  all base facts present')
