import glob, os
d = '/srv/e2e/u65/lock-frames'
def load(p):
    data = open(p, 'rb').read()
    parts = data.split(b'\n', 3)
    w, h = map(int, parts[1].split())
    return w, h, parts[3]
fs = sorted(glob.glob(d + '/f*.ppm'))
w, h, ref = load(fs[10])
out = []
for p in fs:
    _, _, px = load(p)
    changed = 0
    for y in range(230, h, 4):
        a = px[y * w * 3:(y + 1) * w * 3:12]
        b = ref[y * w * 3:(y + 1) * w * 3:12]
        changed += sum(1 for i in range(len(a)) if abs(a[i] - b[i]) > 40)
    out.append((os.path.basename(p), changed))
big = [(n, c) for n, c in out if c > 50]
print('frames', len(out), 'reference', os.path.basename(fs[10]), 'frames differing below the clock (>50 sampled px):', big[:20])
