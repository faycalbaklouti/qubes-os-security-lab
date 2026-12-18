#!/usr/bin/python3
# Capture the snd-aloop loopback outside PipeWire and print one line per
# window: UTC time, RMS in dBFS and peak of the left channel (as a fraction of
# full scale), so a log shows when sound reaches the device.
# snd-aloop stops a capture whose format, rate, channels or interleaving differ
# from the playback side, and PipeWire plays S32_LE, 48 kHz, 2 channels,
# non-interleaved, so capture exactly that and reopen if the capture is stopped.
# DEVICE '-' reads interleaved S32_LE stereo from stdin instead (pw-record).
# Usage: meter.py DEVICE WINDOW_S
import ctypes
import math
import struct
import sys
import time

DEVICE = sys.argv[1].encode() if len(sys.argv) > 1 else b'hw:Loopback,1,0'
WINDOW = float(sys.argv[2]) if len(sys.argv) > 2 else 0.25
RATE, CHANNELS = 48000, 2
SND_PCM_STREAM_CAPTURE = 1
SND_PCM_FORMAT_S32_LE = 10
SND_PCM_ACCESS_RW_NONINTERLEAVED = 4
FULL = float(1 << 31)

asound = ctypes.CDLL('libasound.so.2')
asound.snd_pcm_readn.restype = ctypes.c_long
asound.snd_pcm_readn.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ulong]
asound.snd_strerror.restype = ctypes.c_char_p

frames = int(RATE * WINDOW)
chans = [(ctypes.c_int32 * frames)() for _ in range(CHANNELS)]
bufs = (ctypes.c_void_p * CHANNELS)(*[ctypes.addressof(c) for c in chans])


def stamp():
    now = time.time()
    return '%s.%03d' % (time.strftime('%H:%M:%S', time.gmtime(now)),
                        int(now * 1000) % 1000)


def open_pcm():
    pcm = ctypes.c_void_p()
    rc = asound.snd_pcm_open(ctypes.byref(pcm), DEVICE, SND_PCM_STREAM_CAPTURE, 0)
    if rc == 0:
        rc = asound.snd_pcm_set_params(pcm, SND_PCM_FORMAT_S32_LE,
                                       SND_PCM_ACCESS_RW_NONINTERLEAVED,
                                       CHANNELS, RATE, 0, 200000)
    if rc < 0:
        print('=== %s meter open failed: %s' % (
            stamp(), asound.snd_strerror(rc).decode()), flush=True)
        if pcm:
            asound.snd_pcm_close(pcm)
        return None
    return pcm


def report(left):
    peak = max((abs(s) for s in left), default=0) / FULL
    rms = math.sqrt(sum(float(s) * s for s in left) / len(left)) / FULL if left else 0.0
    db = 20 * math.log10(rms) if rms > 0 else -120.0
    print('%s rms=%7.1fdB peak=%.4f %s' % (
        stamp(), db, peak, 'SOUND' if peak > 0.001 else 'silent'), flush=True)


if DEVICE == b'-':
    while True:
        data = sys.stdin.buffer.read(frames * CHANNELS * 4)
        if len(data) < CHANNELS * 4:
            break
        n = len(data) // (CHANNELS * 4)
        report(struct.unpack('<%di' % (n * CHANNELS), data[:n * CHANNELS * 4])[::CHANNELS])
    sys.exit(0)

pcm = None
while True:
    if pcm is None:
        pcm = open_pcm()
        if pcm is None:
            time.sleep(0.5)
            continue
    got = asound.snd_pcm_readn(pcm, bufs, frames)
    if got < 0:
        print('=== %s meter reopen after: %s' % (
            stamp(), asound.snd_strerror(int(got)).decode()), flush=True)
        asound.snd_pcm_close(pcm)
        pcm = None
        continue
    report(chans[0][:got])
