#!/usr/bin/python3
# E4 follow-up: for each mutated input that was accepted with a non-canonical output, show which
# bytes of the OUTPUT differ from the canonical output of the unmodified signed package.
import subprocess, sys, os, hashlib

def canon(src, dst):
    try:
        os.unlink(dst)
    except FileNotFoundError:
        pass
    r = subprocess.run(['rpmcanon', '--allow-old-pkgs', '--', src, dst], capture_output=True)
    return r.returncode, r.stderr.decode(errors='replace').strip()

def regions(d):
    il, dl = int.from_bytes(d[104:108], 'big'), int.from_bytes(d[108:112], 'big')
    sig_end = (96 + 16 + 16 * il + dl + 7) & ~7
    il2, dl2 = int.from_bytes(d[sig_end + 8:sig_end + 12], 'big'), int.from_bytes(d[sig_end + 12:sig_end + 16], 'big')
    main_end = sig_end + 16 + 16 * il2 + dl2
    return sig_end, main_end

def sig_entries(d):
    il = int.from_bytes(d[104:108], 'big')
    out = []
    for i in range(il):
        e = d[112 + 16 * i:128 + 16 * i]
        out.append(tuple(int.from_bytes(e[j:j + 4], 'big') for j in (0, 4, 8, 12)))
    return out, 112 + 16 * il

W = '/var/tmp/dc'
os.makedirs(W, exist_ok=True)
for orig_path, mut_path in zip(sys.argv[1::2], sys.argv[2::2]):
    print(f'=== {os.path.basename(mut_path)} (mutation of {os.path.basename(orig_path)}) ===')
    rc, err = canon(orig_path, W + '/c.rpm')
    rc2, err2 = canon(mut_path, W + '/m.rpm')
    print(f'rpmcanon original rc={rc}; rpmcanon mutated rc={rc2} {err2}')
    k = subprocess.run(['rpmkeys', '-K', '--define=_pkgverify_level all', '--define=_pkgverify_flags 0x0', '--', W + '/m.rpm'],
                       capture_output=True, env={'LC_ALL': 'C'})
    print('rpmkeys on mutated output:', k.stdout.decode().strip(), 'rc', k.returncode)
    c, m = open(W + '/c.rpm', 'rb').read(), open(W + '/m.rpm', 'rb').read()
    o, mi = open(orig_path, 'rb').read(), open(mut_path, 'rb').read()
    print('input bytes that differ (offset: original -> mutated):',
          [(i, hex(o[i]), hex(mi[i])) for i in range(min(len(o), len(mi))) if o[i] != mi[i]][:8], 'len', len(o), len(mi))
    cs, cm = regions(c)
    ms, mm = regions(m)
    print(f'canonical output: sig header ends {cs}, main header ends {cm}, total {len(c)}')
    print(f'mutated output:   sig header ends {ms}, main header ends {mm}, total {len(m)}')
    print('main header identical:', c[cs:cm] == m[ms:mm], ' payload identical:', c[cm:] == m[mm:],
          ' lead identical:', c[:96] == m[:96])
    diffs = [i for i in range(min(len(c), len(m))) if c[i] != m[i]]
    print('output offsets that differ:', diffs[:16], 'count', len(diffs))
    ents, data0 = sig_entries(m)
    for tag, ty, off, cnt in ents:
        lo, hi = data0 + off, data0 + off + (cnt if ty == 7 else 0)
        hit = [d for d in diffs if lo <= d < hi]
        if hit:
            blob = m[lo:hi]
            print(f'  differing bytes are inside signature-header tag {tag} (type {ty}, {cnt} bytes) at blob offsets {[d - lo for d in hit]}')
            p = subprocess.run(['gpg', '--list-packets', '--verbose'], input=blob, capture_output=True)
            print('  gpg --list-packets of the mutated signature blob:')
            for line in p.stdout.decode(errors='replace').splitlines()[:14]:
                print('    ' + line)
            pc = subprocess.run(['gpg', '--list-packets', '--verbose'], input=c[lo:hi], capture_output=True)
            print('  ... and of the canonical one:')
            for line in pc.stdout.decode(errors='replace').splitlines()[:14]:
                print('    ' + line)
    print('installed-content identity: sha256(main header + payload) canonical',
          hashlib.sha256(c[cs:]).hexdigest()[:16], 'mutated', hashlib.sha256(m[ms:]).hexdigest()[:16])
