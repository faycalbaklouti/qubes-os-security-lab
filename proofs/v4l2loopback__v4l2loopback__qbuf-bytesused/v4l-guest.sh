#!/bin/bash
# K1b v4l2loopback guest test. usage: sudo ./v4l-guest.sh stock|patched  regress|poc-mjpeg|poc-default
V=$1; T=$2; cd /home/t/w
say() { echo "### $*"; echo "### $*" > /dev/kmsg; }
say "variant=$V test=$T kernel=$(uname -r) cmdline=$(cat /proc/cmdline)"
modprobe -r v4l2loopback 2>/dev/null
make -s -C $V install >/dev/null 2>&1 && depmod -a
modprobe v4l2loopback devices=1 video_nr=0 exclusive_caps=0
echo "module sha256: $(sha256sum /lib/modules/$(uname -r)/updates/v4l2loopback.ko* 2>/dev/null | cut -c1-64)  built: $(sha256sum $V/v4l2loopback.ko | cut -c1-64)"
dmesg -C
case $T in
poc-mjpeg)   ./poc /dev/video0 bytes-mjpeg; echo "poc rc=$?";;
poc-default) ./poc /dev/video0 bytes-default; echo "poc rc=$?";;
regress)
  cd /tmp; rm -rf r.* jpg; mkdir jpg
  # 60 distinct real JPEG frames (sizes differ per frame) and a v4l2-ctl --stream-from-hdr file carrying each frame's size
  ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc=size=640x480:rate=30 -fps_mode passthrough -frames:v 60 -q:v 3 jpg/f%03d.jpg
  python3 - <<'PY2'
import glob, struct, hashlib
hid = ord('V') | ord('h') << 8 | ord('d') << 16 | ord('r') << 24
with open("/tmp/r.src.hdr", "wb") as o, open("/tmp/r.src.md5", "w") as m:
    for f in sorted(glob.glob("/tmp/jpg/*.jpg")):
        d = open(f, "rb").read()
        o.write(struct.pack(">II", hid, len(d)) + d)
        m.write(hashlib.md5(d).hexdigest() + "\n")
PY2
  echo "   source: $(wc -l < r.src.md5) JPEG frames, sizes $(stat -c %s jpg/*.jpg | sort -n | sed -n '1p;$p' | tr '\n' ' ')bytes"
  say "1. YUYV 640x480 (fixed sizeimage, unchanged path): MMAP QBUF writer (writer.c), v4l2-ctl --stream-mmap reader, 60 frames"
  /home/t/w/writer /dev/video0 YUYV - 25 2>r.w1.err & W=$!; sleep 2
  timeout -k 5 30 v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=60 --stream-to=r.yuv >/dev/null 2>&1; echo "   v4l2-ctl rc=$? bytes=$(stat -c %s r.yuv) expected=$((60*640*480*2))"
  timeout -k 5 30 ffmpeg -hide_banner -loglevel error -f v4l2 -i /dev/video0 -fps_mode passthrough -frames:v 30 -f framemd5 r.raw.md5; echo "   ffmpeg reader rc=$? frames=$(grep -vc '^#' r.raw.md5) frame sizes=$(grep -v '^#' r.raw.md5 | awk -F, '{print $5}' | sort -u | tr -d ' ' | tr '\n' ' ')"
  timeout -k 5 30 dd if=/dev/video0 of=r.dd bs=614400 count=30 iflag=fullblock 2>/dev/null; echo "   read() reader (dd): bytes=$(stat -c %s r.dd) expected=$((30*614400))"
  wait $W; echo "   $(tr '\n' ' ' < r.w1.err)"
  say "2. MJPEG 640x480 (no fixed sizeimage, the changed path): MMAP QBUF writer (writer.c) playing 60 real JPEG frames, bytesused = JPEG size"
  /home/t/w/writer /dev/video0 MJPG r.src.hdr 25 2>r.w.err & W=$!; sleep 2
  timeout -k 5 30 ffmpeg -hide_banner -loglevel error -f v4l2 -input_format mjpeg -i /dev/video0 -fps_mode passthrough -frames:v 120 -c copy -f framemd5 r.mjpeg.md5; echo "   ffmpeg reader rc=$? frames=$(grep -vc '^#' r.mjpeg.md5)"
  grep -v '^#' r.mjpeg.md5 | awk -F, '{gsub(/ /,"",$6); print $6}' > r.got.md5
  echo "   received frames byte-identical to a source JPEG: $(grep -cxFf r.src.md5 r.got.md5) of $(wc -l < r.got.md5); distinct source frames seen: $(sort -u r.got.md5 | grep -cxFf r.src.md5)"
  timeout -k 5 30 v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=60 --stream-to-hdr=r.cap.hdr >/dev/null 2>&1; echo "   v4l2-ctl --stream-mmap reader rc=$?"
  python3 - <<'PY2'
import struct, hashlib
src = set(open("/tmp/r.src.md5").read().split())
d = open("/tmp/r.cap.hdr", "rb").read(); i = 0; n = ok = 0; sizes = []
while i + 8 <= len(d):
    _, ln = struct.unpack(">II", d[i:i+8]); f = d[i+8:i+8+ln]; i += 8 + ln
    n += 1; sizes.append(ln); ok += hashlib.md5(f).hexdigest() in src
print(f"   v4l2-ctl captured {n} frames, bytesused {min(sizes)}..{max(sizes)}, byte-identical to a source JPEG: {ok} of {n}")
PY2
  python3 - <<'PY2'
import os, hashlib
src = set(open("/tmp/r.src.md5").read().split())
fd = os.open("/dev/video0", os.O_RDONLY); sizes = []; ok = 0
for i in range(30):
    b = os.read(fd, 1228800); sizes.append(len(b)); ok += hashlib.md5(b).hexdigest() in src
os.close(fd)
print(f"   read() reader: 30 reads, sizes {min(sizes)}..{max(sizes)}, byte-identical to a source JPEG: {ok} of 30")
PY2
  wait $W; echo "   $(tr '\n' ' ' < r.w.err)"
  ;;
esac
say "kernel messages since test start:"
dmesg | grep -v '^\[.*\] ###' | grep -E 'usercopy|BUG|Oops|WARNING|v4l2loopback|Call Trace' || echo "   (none matching usercopy|BUG|Oops|WARNING|v4l2loopback)"
echo "DONE variant=$V test=$T"
