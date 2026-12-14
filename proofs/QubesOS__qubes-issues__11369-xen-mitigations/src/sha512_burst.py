import sys, time, hashlib
t0 = float(sys.argv[1])
slot = float(sys.argv[2]) / 1000.0
bits = sys.argv[3]
buf = b"Q" * (512 * 1024)
while time.time() < t0:
    time.sleep(0.001)
for i, b in enumerate(bits):
    end = t0 + (i + 1) * slot
    if b == '1':
        while time.time() < end:
            hashlib.sha512(buf).digest()
    else:
        rem = end - time.time()
        if rem > 0:
            time.sleep(rem)
print("SHA512_BURST_DONE")
