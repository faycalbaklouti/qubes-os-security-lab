import re, glob, os
base = '/srv/lanes/xenwave/trees/r43/tools/libs/light'
def funcs(path):
    lines = open(path, errors='replace').read().split('\n')
    out, start = [], None
    for i, l in enumerate(lines, 1):
        if l.startswith('{'): start = i
        elif l.startswith('}') and start:
            out.append((start, lines[start-1:i])); start = None
    return out
print('== XBT_NULL used between transaction_start(gc, &t) and commit/abort of t')
for f in sorted(glob.glob(base + '/*.c')):
    for s, body in funcs(f):
        inside = False
        for k, l in enumerate(body):
            if re.search(r'transaction_start\(gc, &t\)', l): inside = True
            elif re.search(r'transaction_(commit|abort)\(gc, &t\)', l): inside = False
            elif inside and 'XBT_NULL' in l:
                print(os.path.basename(f), s + k, l.strip()[:100])
print('== libxl_X_init(&v) after the first goto, with libxl_X_dispose(&v) only after the init')
for f in sorted(glob.glob(base + '/*.c')):
    for s, body in funcs(f):
        gotos = [k for k, l in enumerate(body) if re.search(r'\bgoto [a-z_]+;', l)]
        if not gotos: continue
        for k, l in enumerate(body):
            m = re.search(r'(libxl_[a-z0-9_]+)_init\(&([a-z_]+)\);', l)
            if m and gotos[0] < k:
                disp = '%s_dispose(&%s)' % (m.group(1), m.group(2))
                if any(disp in x for x in body[k+1:]):
                    print(os.path.basename(f), 'body@%d' % s, 'init@%d' % (s + k), 'first goto@%d' % (s + gotos[0]), m.group(0))
