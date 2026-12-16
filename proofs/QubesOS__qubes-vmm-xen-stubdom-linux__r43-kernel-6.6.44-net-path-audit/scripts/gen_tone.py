#!/usr/bin/env python3
import math
import struct
import subprocess
import wave

WAV_PATH = "/tmp/lab_440hz.wav"
RATE = 44100
SECS = 2.5
FREQ = 440.0
AMP = 20000

frames = bytearray()
for i in range(int(RATE * SECS)):
    val = int(AMP * math.sin(2.0 * math.pi * FREQ * i / RATE))
    frames += struct.pack("<hh", val, val)

with wave.open(WAV_PATH, "wb") as wf:
    wf.setnchannels(2)
    wf.setsampwidth(2)
    wf.setframerate(RATE)
    wf.writeframes(bytes(frames))

subprocess.run("modprobe snd_hda_intel 2>/dev/null || true", shell=True)
print("=== Guest /proc/asound/cards ===")
subprocess.run("cat /proc/asound/cards", shell=True)
subprocess.run("amixer -c 0 sset Master 100% unmute >/dev/null 2>&1 || true", shell=True)
subprocess.run("amixer -c 0 sset PCM 100% unmute >/dev/null 2>&1 || true", shell=True)
subprocess.run("fuser -k /dev/snd/pcm* >/dev/null 2>&1 || true", shell=True)
rc = subprocess.call(["aplay", "-q", "-D", "plughw:0,0", WAV_PATH])
print(f"guest_aplay_rc={rc}")
raise SystemExit(rc)
