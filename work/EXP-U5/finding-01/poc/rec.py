#!/usr/bin/python3
# Runs inside the qube: record N seconds from the default source and describe what was captured.
import array, subprocess, sys, time
secs = float(sys.argv[1]) if len(sys.argv) > 1 else 4
tag = sys.argv[2] if len(sys.argv) > 2 else ""
p = subprocess.Popen(["parec", "--raw", "--format=s16le", "--rate=44100", "--channels=2",
                      "--latency-msec=50"], stdout=subprocess.PIPE)
t0 = time.time(); data = b""
import os, select
fd = p.stdout.fileno()
while time.time() - t0 < secs:
    r, _, _ = select.select([fd], [], [], 0.2)
    if r:
        b = os.read(fd, 65536)
        if not b:
            break
        data += b
p.terminate(); p.wait()
a = array.array("h"); a.frombytes(data[:len(data) // 4 * 4])
left = a[0::2]
nz = sum(1 for x in left if x)
peak = max((abs(x) for x in left), default=0)
# dominant frequency from zero crossings of the non-silent part
zc = 0; prev = 0; first = None; last = None
for i, x in enumerate(left):
    if x == 0:
        continue
    if prev and (x > 0) != (prev > 0):
        zc += 1
        if first is None:
            first = i
        last = i
    prev = x
freq = 0.0
if zc > 2 and last > first:
    freq = (zc - 1) / 2 / ((last - first) / 44100.0)
print("REC %s bytes=%d frames=%d nonzero_frames=%d peak=%d est_freq_hz=%.0f" %
      (tag, len(data), len(left), nz, peak, freq))
