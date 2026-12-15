#!/usr/bin/python3
"""Play <seconds> of constant-byte PCM (s16le, 2 ch, 44100 Hz) into dom0's default sink.
With the Dummy Output sink, this appears on its monitor, which is what pacat-simple-vchan records."""
import ctypes, sys, time
byte, secs = int(sys.argv[1], 0), float(sys.argv[2])
lib = ctypes.CDLL("libpulse-simple.so.0")
class SS(ctypes.Structure):
    _fields_ = [("format", ctypes.c_int), ("rate", ctypes.c_uint32), ("channels", ctypes.c_uint8)]
ss = SS(3, 44100, 2)  # PA_SAMPLE_S16LE = 3
err = ctypes.c_int(0)
lib.pa_simple_new.restype = ctypes.c_void_p
s = lib.pa_simple_new(None, b"l2e-inject", 1, None, b"inject", ctypes.byref(ss), None, None, ctypes.byref(err))
if not s:
    sys.exit("pa_simple_new failed %d" % err.value)
chunk = bytes([byte]) * 17640  # 0.1 s
t = time.monotonic()
for _ in range(int(secs * 10)):
    lib.pa_simple_write(ctypes.c_void_p(s), chunk, len(chunk), ctypes.byref(err))
lib.pa_simple_drain(ctypes.c_void_p(s), ctypes.byref(err))
print("inject 0x%02x %.1f s done in %.2f s" % (byte, secs, time.monotonic() - t))
