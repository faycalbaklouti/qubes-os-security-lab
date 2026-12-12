#!/usr/bin/python3
# Writes one SSH_AGENTC_ADD_IDENTITY (fresh ed25519 key) whose message
# length is exactly <len>, then SSH_AGENTC_REQUEST_IDENTITIES, then keeps stdout
# open for 3 s.  usage: addkey.py <message length>
import struct, sys, time
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives import serialization as ser
n = int(sys.argv[1])
def s(b): return struct.pack('!I', len(b)) + b
k = Ed25519PrivateKey.generate()
seed = k.private_bytes(ser.Encoding.Raw, ser.PrivateFormat.Raw, ser.NoEncryption())
pub = k.public_key().public_bytes(ser.Encoding.Raw, ser.PublicFormat.Raw)
fixed = 1 + len(s(b'ssh-ed25519')) + len(s(pub)) + len(s(seed + pub)) + 4
comment = b'c' * (n - fixed)
body = bytes([17]) + s(b'ssh-ed25519') + s(pub) + s(seed + pub) + s(comment)
assert len(body) == n
out = sys.stdout.buffer
try:
    out.write(struct.pack('!I', n) + body); out.write(struct.pack('!IB', 1, 11)); out.flush()
    time.sleep(3)
except BrokenPipeError:
    pass
