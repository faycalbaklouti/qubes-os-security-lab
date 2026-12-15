#!/usr/bin/env python3
"""Verify OpenBSD's signed syspatch SHA256.sig with the 8.0 syspatch key shipped in the template image,
check the syspatch 015 tarball hash, and list the 8.0 errata with their SECURITY/RELIABILITY labels."""
import base64
import hashlib
import html
import re
import sys

sp = sys.argv[1]
pub = base64.b64decode(open(f'{sp}/openbsd-80-syspatch.pub').read().splitlines()[1])
raw = open(f'{sp}/SHA256.sig', 'rb').read()
comment, b64sig, msg = raw.split(b'\n', 2)
sig = base64.b64decode(b64sig)
assert pub[:2] == b'Ed' and sig[:2] == b'Ed'
print('keynum match:', pub[2:10] == sig[2:10])
try:
    from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
    Ed25519PublicKey.from_public_bytes(pub[10:]).verify(sig[10:], msg)
    print('signify signature over SHA256.sig: OK (python cryptography)')
except ImportError:
    import nacl.signing
    nacl.signing.VerifyKey(pub[10:]).verify(msg, sig[10:])
    print('signify signature over SHA256.sig: OK (pynacl)')
for name in ('syspatch80-015_libcasr.tgz',):
    want = [l for l in msg.decode().splitlines() if name in l][0].split(' = ')[1]
    got = hashlib.sha256(open(f'{sp}/{name}', 'rb').read()).hexdigest()
    print(name, 'sha256', got, 'matches signed list:', want == got)
print('syspatches listed in signed SHA256.sig:', sum(1 for l in msg.decode().splitlines() if 'syspatch80-' in l))

t = open(f'{sp}/errata80.html', encoding='utf-8', errors='replace').read()
t = html.unescape(re.sub(r'<[^>]+>', '\n', t))
lines = [l.strip() for l in t.splitlines() if l.strip()]
for i, l in enumerate(lines):
    if re.match(r'^0\d\d: ', l):
        print(' '.join(lines[i:i + 2])[:160])
