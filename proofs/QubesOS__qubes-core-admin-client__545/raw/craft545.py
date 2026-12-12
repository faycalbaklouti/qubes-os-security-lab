#!/usr/bin/python3
"""Build tampered copies of an honest qvm-backup (format 4) for the #545 test.
usage: craft545.py BACKUP PASSPHRASE_FILE OUTDIR
writes OUTDIR/{missing-private,scrypt-work,tar-error,big-xml}.bk"""
import gzip, hashlib, io, os, subprocess, sys, tarfile, tempfile
src, pwfile, out = sys.argv[1:4]
pw = open(pwfile).read().rstrip('\n')
os.makedirs(out, exist_ok=True)
outer = tarfile.open(src, ignore_zeros=True)
members = []
for m in outer.getmembers():
    members.append((m, outer.extractfile(m).read() if m.isfile() else None))
names = [m.name for m, _ in members]
print("outer members:", names)
hdr = dict(l.split('=', 1) for l in dict((m.name, d) for m, d in members)['backup-header'].decode().splitlines() if '=' in l)
bid = hdr['backup-id']; comp = hdr.get('compression-filter') == 'gzip' and hdr.get('compressed', 'True') == 'True'; print("backup-id", bid, "compression", hdr.get('compression-filter'))
tmp = tempfile.mkdtemp(dir=out)

def scrypt(action, data, name):
    pf = os.path.join(tmp, 'pw'); i = os.path.join(tmp, 'in'); o = os.path.join(tmp, 'out')
    with open(pf, 'w') as f: f.write(f'{bid}!{name}!{pw}' if name != 'backup-header' else f'{name}!{pw}')
    with open(i, 'wb') as f: f.write(data)
    args = ['scrypt', action] + (['-t', '0.5'] if action == 'enc' else ['-f']) + ['--passphrase', 'file:' + pf, i, o]
    subprocess.run(args, check=True)
    r = open(o, 'rb').read()
    for p in (pf, i, o): os.unlink(p)
    return r

def write(fname, mem):
    path = os.path.join(out, fname)
    with tarfile.open(path, 'w', format=tarfile.GNU_FORMAT) as t:
        for m, d in mem:
            if d is None:
                t.addfile(m)
            else:
                m.size = len(d)
                t.addfile(m, io.BytesIO(d))
    print("wrote", path, os.path.getsize(path))

def replace(mem, name, data):
    return [(m, data if m.name == name else d) for m, d in mem]

vmdir = [n for n in names if n.endswith('/private.img.000.enc')][0].split('/')[0]
# 1. private volume missing
write('missing-private.bk', [(m, d) for m, d in members if not m.name.startswith(vmdir + '/private.img')])
# 2. scrypt header of backup-header.hmac: N=2**14, r=8, p=2**14 (16 MiB, 2**33 work), checksum fixed
h = bytearray(dict((m.name, d) for m, d in members)['backup-header.hmac'])
print("original scrypt params: logN=%d r=%d p=%d" % (h[7], int.from_bytes(h[8:12], 'big'), int.from_bytes(h[12:16], 'big')))
h[7] = 14; h[8:12] = (8).to_bytes(4, 'big'); h[12:16] = (2 ** 14).to_bytes(4, 'big')
h[48:64] = hashlib.sha256(bytes(h[:48])).digest()[:16]
write('scrypt-work.bk', replace(members, 'backup-header.hmac', bytes(h)))
# 3. inner archive that is not a tar (authentic, correctly encrypted)
fw = [n for n in names if n.startswith(vmdir + '/firewall.xml.000.enc')][0]
write('tar-error.bk', replace(members, fw, scrypt('enc', (gzip.compress if comp else bytes)(b'not a tar archive\n' * 64), fw[:-4])))
# 4. qubes.xml of 40 MiB (valid XML, a long comment appended)
x = (gzip.decompress if comp else bytes)(scrypt('dec', dict((m.name, d) for m, d in members)['qubes.xml.000.enc'], 'qubes.xml.000'))
it = tarfile.open(fileobj=io.BytesIO(x)); im = it.getmembers()[0]; xml = it.extractfile(im).read()
print("inner qubes.xml member:", im.name, len(xml))
xml = xml + b'<!--' + b'x' * (40 * 1024 * 1024) + b'-->\n'
bio = io.BytesIO()
with tarfile.open(fileobj=bio, mode='w', format=tarfile.GNU_FORMAT) as t:
    im.size = len(xml); t.addfile(im, io.BytesIO(xml))
write('big-xml.bk', replace(members, 'qubes.xml.000.enc', scrypt('enc', (gzip.compress if comp else bytes)(bio.getvalue()), 'qubes.xml.000')))
os.rmdir(tmp)
write("repacked-honest.bk", members)
