#!/usr/bin/python3
# Follow the WAV file that HMP wavcapture writes (S16_LE, 2 channels, 48 kHz)
# and print one line per window: UTC time, bytes the codec delivered, RMS of
# the left channel in dBFS, peak as a fraction of full scale, and SOUND,
# silent (samples arrived but quiet) or nodata (the codec's output stream
# delivered nothing, because the guest stopped it).
# Usage: wavmeter.py WAVFILE [WINDOW_S]
import math
import os
import struct
import sys
import time

PATH = sys.argv[1]
WINDOW = float(sys.argv[2]) if len(sys.argv) > 2 else 0.25
HEADER = 44
FRAME = 4

f = open(PATH, 'rb')
f.seek(max(HEADER, os.path.getsize(PATH)))
pending = b''


def stamp(now):
    return '%s.%03d' % (time.strftime('%H:%M:%S', time.gmtime(now)),
                        int(now * 1000) % 1000)


next_t = time.time() + WINDOW
while True:
    time.sleep(max(0.0, next_t - time.time()))
    now = next_t
    next_t += WINDOW
    data = pending + f.read()
    whole = len(data) // FRAME * FRAME
    pending = data[whole:]
    if whole == 0:
        print('%s bytes=0 nodata' % stamp(now), flush=True)
        continue
    left = struct.unpack('<%dh' % (whole // 2), data[:whole])[::2]
    peak = max(abs(s) for s in left) / 32768.0
    rms = math.sqrt(sum(float(s) * s for s in left) / len(left)) / 32768.0
    db = 20 * math.log10(rms) if rms > 0 else -120.0
    print('%s bytes=%d rms=%7.1fdB peak=%.4f %s' % (
        stamp(now), whole, db, peak, 'SOUND' if peak > 0.001 else 'silent'),
        flush=True)
