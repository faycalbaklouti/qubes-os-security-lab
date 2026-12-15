#!/usr/bin/python3
# E4: mutate a validly signed RPM and run the exact dom0 acceptance pipeline
#   rpmcanon --allow-old-pkgs -- IN OUT ; rpmkeys -K --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' OUT
# Invariant: every accepted output is byte-identical to the canonical form of the original signed package.
import os, random, subprocess, sys, hashlib, collections
src, iters, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
random.seed(seed)
orig = open(src, 'rb').read()
W = '/var/tmp/fz'; os.makedirs(W, exist_ok=True)
def pipeline(data):
    i, o = f'{W}/in.rpm', f'{W}/out.rpm'
    open(i, 'wb').write(data)
    try: os.unlink(o)
    except FileNotFoundError: pass
    r = subprocess.run(['rpmcanon', '--allow-old-pkgs', '--', i, o], capture_output=True)
    if r.returncode != 0:
        return ('rpmcanon-reject' if r.returncode == 1 else f'rpmcanon-rc{r.returncode}'), None, r.stderr[-200:]
    k = subprocess.run(['rpmkeys', '-K', '--define=_pkgverify_level all', '--define=_pkgverify_flags 0x0', '--', o],
                       capture_output=True, env={'LC_ALL': 'C'})
    out = open(o, 'rb').read()
    if k.returncode != 0 or k.stdout != o.encode() + b': digests signatures OK\n':
        return 'rpmkeys-reject-after-rpmcanon-accept', out, k.stdout[-200:]
    return 'accepted', out, b''
st, canon, _ = pipeline(orig)
assert st == 'accepted', st
ch = hashlib.sha256(canon).hexdigest()
print(f'original {os.path.basename(src)} size {len(orig)}; canonical sha256 {ch[:16]}; original==canonical: {orig == canon}')
hdr_end = 96 + 16 + 16 * int.from_bytes(orig[104:108], 'big') + int.from_bytes(orig[108:112], 'big')
hdr_end = (hdr_end + 7) & ~7
main_end = hdr_end + 16 + 16 * int.from_bytes(orig[hdr_end+8:hdr_end+12], 'big') + int.from_bytes(orig[hdr_end+12:hdr_end+16], 'big')
print(f'lead 0-96, signature header 96-{hdr_end}, main header {hdr_end}-{main_end}, payload {main_end}-{len(orig)}')
regions = {'lead': (0, 96), 'sighdr': (96, hdr_end), 'mainhdr': (hdr_end, main_end), 'payload': (main_end, len(orig))}
stats = collections.Counter(); bad = []
for n in range(iters):
    d = bytearray(orig); reg = random.choice(list(regions)); lo, hi = regions[reg]
    op = random.choice(['flip', 'flip', 'set', 'insert', 'delete', 'append', 'truncate', 'dupregion', 'be32'])
    if op == 'flip':
        for _ in range(random.choice([1, 1, 2, 4])):
            p = random.randrange(lo, hi); d[p] ^= 1 << random.randrange(8)
    elif op == 'set':
        p = random.randrange(lo, hi); d[p] = random.choice([0, 0xff, 0x7f, 0x80, random.randrange(256)])
    elif op == 'be32':
        p = random.randrange(lo, max(lo + 1, hi - 4)) & ~3
        d[p:p+4] = random.choice([0, 1, 0x7fffffff, 0xffffffff, 0x80000000, random.randrange(1 << 16)]).to_bytes(4, 'big')
    elif op == 'insert':
        p = random.randrange(lo, hi); d[p:p] = os.urandom(random.choice([1, 8, 16, 64]))
    elif op == 'delete':
        p = random.randrange(lo, hi); del d[p:p + random.choice([1, 8, 16])]
    elif op == 'append':
        d += random.choice([b'\0' * 8, os.urandom(32), bytes(orig[main_end:main_end + 512]), bytes(orig[:hdr_end])])
    elif op == 'truncate':
        del d[random.randrange(lo, hi):]
    elif op == 'dupregion':
        d[hi:hi] = orig[lo:hi][:4096]
    if bytes(d) == orig: continue
    st, out, msg = pipeline(bytes(d))
    stats[(reg, op, st)] += 1
    if st == 'accepted' and hashlib.sha256(out).hexdigest() != ch:
        bad.append((n, reg, op)); open(f'/work/e4-DIFF-{seed}-{n}.rpm', 'wb').write(bytes(d))
    if st not in ('accepted', 'rpmcanon-reject'):
        print('NOTE', n, reg, op, st, msg)
acc = collections.Counter(); tot = collections.Counter()
for (reg, op, s), c in stats.items():
    tot[reg] += c; acc[reg] += c if s == 'accepted' else 0
for reg in regions:
    print(f'{reg:8} mutations {tot[reg]:5}  accepted {acc[reg]:5}  (every accepted output byte-identical to canonical original: {not any(b[1] == reg for b in bad)})')
print('other outcomes:', {f'{r}/{o}/{s}': c for (r, o, s), c in stats.items() if s not in ('accepted', 'rpmcanon-reject')})
print('ACCEPTED-BUT-DIFFERENT (invariant violations):', len(bad), bad[:10])
