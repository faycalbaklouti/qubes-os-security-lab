#!/usr/bin/python3
"""EXP-U28: flip one bit of a backup's private.img chunk ciphertext. The flip itself needs no
passphrase (AES-CTR is malleable); the passphrase is used here only to pick an offset that lands
inside the random file's bytes, so the effect is easy to see.  Usage: tamper.py ENC DEC RANDOM"""
import sys
enc, dec, rnd = sys.argv[1:4]
c = bytearray(open(enc, "rb").read())
p = open(dec, "rb").read()
r = open(rnd, "rb").read()
needle = r[3_000_000:3_000_064]
k = p.find(needle)
if k < 0:
    sys.exit("needle not found in decrypted chunk (not stored verbatim)")
target = k + 20
assert c[:6] == b"scrypt", c[:6]
before = c[96 + target]
c[96 + target] ^= 0x01
open(enc, "wb").write(bytes(c))
print("flipped bit 0 of ciphertext byte %d (plaintext offset %d in the chunk = random.bin offset 3000020): 0x%02x -> 0x%02x"
      % (96 + target, target, before, c[96 + target]))
