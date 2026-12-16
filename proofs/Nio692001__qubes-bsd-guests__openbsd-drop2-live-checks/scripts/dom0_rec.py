#!/usr/bin/python3
import ctypes, math, struct, sys

class PaSampleSpec(ctypes.Structure):
    _fields_ = [("format", ctypes.c_int), ("rate", ctypes.c_uint32), ("channels", ctypes.c_uint8)]

pa = ctypes.CDLL("libpulse-simple.so.0")
pa.pa_simple_new.argtypes = [
    ctypes.c_char_p, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p,
    ctypes.c_char_p, ctypes.POINTER(PaSampleSpec), ctypes.c_void_p,
    ctypes.c_void_p, ctypes.POINTER(ctypes.c_int)
]
pa.pa_simple_new.restype = ctypes.c_void_p
pa.pa_simple_read.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_int)]
pa.pa_simple_read.restype = ctypes.c_int
pa.pa_simple_free.argtypes = [ctypes.c_void_p]

dur = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
dev = sys.argv[2].encode() if len(sys.argv) > 2 else b"auto_null.monitor"
rate = 44100
ss = PaSampleSpec(3, rate, 2) # PA_SAMPLE_S16LE, 44100, stereo
err = ctypes.c_int(0)
s = pa.pa_simple_new(None, b"test-01-rec", 2, dev, b"monitor", ctypes.byref(ss), None, None, ctypes.byref(err))
if not s:
    print(f"FAIL pa_simple_new err={err.value}", file=sys.stderr)
    sys.exit(1)
nframes = int(rate * dur)
nbytes = nframes * 4
buf = ctypes.create_string_buffer(nbytes)
rc = pa.pa_simple_read(s, buf, nbytes, ctypes.byref(err))
pa.pa_simple_free(s)
if rc < 0:
    print(f"FAIL pa_simple_read err={err.value}", file=sys.stderr)
    sys.exit(1)
raw = buf.raw
samples = struct.unpack(f"<{nframes*2}h", raw)
left = samples[0::2]
peak = max(abs(x) for x in left)
rms = math.sqrt(sum(x*x for x in left) / len(left))
# Goertzel energy at 440 Hz and 1000 Hz over a 4096-sample active slice (or whole buffer)
def goertzel(sig, freq, fs):
    k = int(0.5 + len(sig) * freq / fs)
    w = 2.0 * math.pi * k / len(sig)
    coeff = 2.0 * math.cos(w)
    s1 = s2 = 0.0
    for x in sig:
        s0 = x + coeff * s1 - s2
        s2, s1 = s1, s0
    return math.sqrt(max(0.0, s1*s1 + s2*s2 - coeff*s1*s2)) / len(sig)
# Find 4096-sample window with highest energy
best_i = 0; best_e = -1
step = 2048
for i in range(0, max(1, len(left) - 4096), step):
    sl = left[i:i+4096]
    e = sum(x*x for x in sl)
    if e > best_e: best_e = e; best_i = i
win = left[best_i:best_i+4096]
g440 = goertzel(win, 440.0, rate)
g1000 = goertzel(win, 1000.0, rate)
g880 = goertzel(win, 880.0, rate)
print(f"RECORDED frames={nframes} peak={peak} rms={rms:.1f} mag440={g440:.1f} mag880={g880:.1f} mag1000={g1000:.1f}")
