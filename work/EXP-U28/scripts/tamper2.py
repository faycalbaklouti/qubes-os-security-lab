#!/usr/bin/python3
"""EXP-U28: copy a Qubes backup file and flip one bit of one member's ciphertext in place.
The flip needs no passphrase (AES-CTR is malleable). The decrypted chunk is used only to pick
an offset inside the random test file, so the effect is easy to see.
Usage: tamper2.py BACKUP MEMBER DECRYPTED_CHUNK RANDOM_FILE OUT"""
import sys, tarfile, shutil
backup, member, dec, rnd, out = sys.argv[1:6]
off = None
with tarfile.open(backup, ignore_zeros=True) as tf:
    for m in tf:
        if m.name == member:
            off = m.offset_data
            break
assert off is not None, "member not found"
p = open(dec, "rb").read(); r = open(rnd, "rb").read()
k = p.find(r[3_000_000:3_000_064])
if k < 0:
    sys.exit("test bytes not stored verbatim in the decrypted chunk")
shutil.copyfile(backup, out)
with open(out, "r+b") as f:
    f.seek(off); assert f.read(6) == b"scrypt"
    pos = off + 96 + k + 20
    f.seek(pos); b = f.read(1)[0]
    f.seek(pos); f.write(bytes([b ^ 1]))
print("member %s data at byte %d of the backup file; flipped bit 0 of byte %d (chunk plaintext offset %d = random.bin offset 3000020): 0x%02x -> 0x%02x"
      % (member, off, pos, k + 20, b, b ^ 1))
