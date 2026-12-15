#!/usr/bin/python3
"""painject2.py <byte|tri> <seconds>: play s16le stereo 44100 Hz audio into dom0's default sink.
<byte> (for example 0x11) plays a constant byte; "tri" plays a triangle wave on both channels
(steps of 4 per frame between -30000 and 30000), so that lost or repeated audio shows as a jump."""
import ctypes
import struct
import sys
import time

mode, secs = sys.argv[1], float(sys.argv[2])
lib = ctypes.CDLL("libpulse-simple.so.0")


class SS(ctypes.Structure):
    _fields_ = [("format", ctypes.c_int), ("rate", ctypes.c_uint32), ("channels", ctypes.c_uint8)]


ss = SS(3, 44100, 2)  # PA_SAMPLE_S16LE
err = ctypes.c_int(0)
lib.pa_simple_new.restype = ctypes.c_void_p
s = lib.pa_simple_new(None, b"marker-inject", 1, None, b"inject", ctypes.byref(ss), None, None, ctypes.byref(err))
if not s:
    sys.exit("pa_simple_new failed %d" % err.value)
frames = 44100 // 10
if mode == "tri":
    half = 60000 // 4
    period = 2 * half
    vals = [(-30000 + 4 * (i % half)) if i < half else (30000 - 4 * (i % half)) for i in range(period)]
    table = b"".join(struct.pack("<hh", v, v) for v in vals)
else:
    chunk = bytes([int(mode, 0)]) * (frames * 4)
t = time.monotonic()
pos = 0
for _ in range(int(secs * 10)):
    if mode == "tri":
        need = frames * 4
        data = b""
        while len(data) < need:
            take = min(need - len(data), len(table) - pos)
            data += table[pos:pos + take]
            pos = (pos + take) % len(table)
    else:
        data = chunk
    lib.pa_simple_write(ctypes.c_void_p(s), data, len(data), ctypes.byref(err))
lib.pa_simple_drain(ctypes.c_void_p(s), ctypes.byref(err))
print("inject %s %.1f s done in %.2f s" % (mode, secs, time.monotonic() - t))
