import re, glob, os
base = '/srv/lanes/xenwave/trees/r43/tools/libs/light'
for f in sorted(glob.glob(base + '/*.c')):
    lines = open(f, errors='replace').read().split('\n')
    start = None
    for i, l in enumerate(lines, 1):
        if l.startswith('{'): start = i; locals_ = set()
        elif l.startswith('}'): start = None
        elif start:
            m = re.match(r'\s+(libxl__[a-z_]+|struct [a-z_]+)\s+([a-z_]+);', l)
            if m: locals_.add(m.group(2))
            m2 = re.search(r'libxl__ev_xswatch_register\(gc, &([a-z_]+)\.', l)
            if m2 and m2.group(1) in locals_:
                print('stack-held watch:', os.path.basename(f), i, l.strip()[:100])
