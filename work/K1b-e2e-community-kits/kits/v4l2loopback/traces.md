<details><summary>Before run (stock <code>main</code> <code>1023148</code>: MJPEG and default-format <code>poc.c</code>)</summary>

```text
# boot A-stock, Sat Dec 12 09:11:25 UTC 2026
Linux e2e-k1b-v4l 6.8.0-147-generic #147-Ubuntu SMP PREEMPT_DYNAMIC Thu Sep 24 11:33:16 UTC 2026 x86_64 x86_64 x86_64 GNU/Linux
CONFIG_HARDENED_USERCOPY=y
### variant=stock test=poc-mjpeg kernel=6.8.0-147-generic
module sha256: 27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c  built: 27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
poc rc=139
### kernel messages since test start:
./v4l-guest.sh: line 11:  1391 Segmentation fault      ./poc /dev/video0 bytes-mjpeg
[  127.739243] usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!
[  127.765045] kernel BUG at mm/usercopy.c:102!
[  127.825185] RIP: 0010:usercopy_abort+0x6c/0x80
[  127.939322] Call Trace:
[  127.974477]  v4l2_loopback_read+0x139/0x290 [v4l2loopback]

# boot B-stock, Sat Dec 12 09:14:05 UTC 2026
### variant=stock test=poc-default kernel=6.8.0-147-generic
module sha256: 27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c  built: 27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c
  writer: default-format REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
poc rc=139
### kernel messages since test start:
./v4l-guest.sh: line 11:  1184 Segmentation fault      ./poc /dev/video0 bytes-default
[   77.256563] usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!
[   77.274067] kernel BUG at mm/usercopy.c:102!
[   77.332021] RIP: 0010:usercopy_abort+0x6c/0x80
[   77.413817] Call Trace:
[   77.421984]  v4l2_loopback_read+0x139/0x290 [v4l2loopback]
```
</details>

<details><summary>After run (patched <code>v4l2loopback.ko</code>: MJPEG and default-format <code>poc.c</code>, plus <code>hardened_usercopy=off</code>)</summary>

```text
# boot C-patched, Sat Dec 12 09:15:49 UTC 2026
Linux e2e-k1b-v4l 6.8.0-147-generic #147-Ubuntu SMP PREEMPT_DYNAMIC Thu Sep 24 11:33:16 UTC 2026 x86_64 x86_64 x86_64 GNU/Linux
CONFIG_HARDENED_USERCOPY=y

### variant=patched test=poc-mjpeg kernel=6.8.0-147-generic
module sha256: 4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b  built: 4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
  reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
  writer QUERYBUF(0) -> 0 bytesused=1228800 length=1228800
  reader QUERYBUF(0) -> 0 bytesused=1228800 length=1228800
  writer QUERYBUF(1) -> 0 bytesused=1228800 length=1228800
  reader QUERYBUF(1) -> 0 bytesused=1228800 length=1228800
POC bytes-mjpeg: no out-of-bounds index/length accepted
poc rc=0
### kernel messages since test start:
   (none matching usercopy|BUG|Oops|WARNING|v4l2loopback)

### variant=patched test=poc-default kernel=6.8.0-147-generic
module sha256: 4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b  built: 4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b
  writer: default-format REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
  reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
  writer QUERYBUF(0) -> 0 bytesused=1228800 length=1228800
  reader QUERYBUF(0) -> 0 bytesused=1228800 length=1228800
  writer QUERYBUF(1) -> 0 bytesused=1228800 length=1228800
  reader QUERYBUF(1) -> 0 bytesused=1228800 length=1228800
POC bytes-default: no out-of-bounds index/length accepted
poc rc=0
### kernel messages since test start:
   (none matching usercopy|BUG|Oops|WARNING|v4l2loopback)

# boot D-stock-nohardened (hardened_usercopy=off)
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
  reader: read(67108864) -> -1 (Bad address); buffer.length=1228800
  writer QUERYBUF(0) -> 0 bytesused=67108864 length=1228800

# boot E-patched-nohardened (hardened_usercopy=off)
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
  reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
  writer QUERYBUF(0) -> 0 bytesused=1228800 length=1228800
```
</details>

<details><summary>Normal-streaming &amp; upstream <code>tests/</code> regression on patched build</summary>

```text
# boot F-patched-ffmpeg-stream, Sat Dec 12 09:48:02 UTC 2026
Linux e2e-k1b-v4l 6.8.0-147-generic #147-Ubuntu SMP PREEMPT_DYNAMIC Thu Sep 24 11:33:16 UTC 2026 x86_64 x86_64 x86_64 GNU/Linux
BOOT_IMAGE=/vmlinuz-6.8.0-147-generic root=UUID=59134bd0-a76f-4ea0-8e4a-770b2e1eafc2 ro console=tty1 console=ttyS0
CONFIG_HARDENED_USERCOPY=y
ffmpeg version 6.1.1-3ubuntu5 Copyright (c) 2000-2023 the FFmpeg developers
v4l2-ctl 1.26.1
patched module sha256: 4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b
built tree sha256:     4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b

=== 1. ffmpeg raw writer (YUYV 640x480 -> /dev/video0) + v4l2-ctl --stream-mmap & ffmpeg readers ===
v4l2-ctl --stream-mmap rc=0 bytes=27648000 expected=27648000
ffmpeg reader rc=0 frames=45 unique_sizes=614400 

=== 2. ffmpeg MJPEG writer (mjpeg 640x480 -> /dev/video0) + v4l2-ctl --stream-mmap & ffmpeg readers ===
v4l2-ctl --stream-mmap rc=0
v4l2-ctl captured 45 MJPEG frames, bytesused min..max=15602..16121, valid SOI..EOI JPEG frames=45/45
ffmpeg MJPEG reader rc=0 frames=45

=== 3. Upstream tests/ programs (checkformat.sh, producer + consumer) ===
|  ioctl  |  capture   |  output    |
|  -----  |  -------   |  ------    |
|  GET    |  640/480   |  640/480   |
|  TRY0   |  640/480   |  640/480   |
|  TRY1   |  640/4800  |  640/4800  |
|  SET0   |  640/480   |  640/480   |
|  SET1   |  640/4800  |  640/4800  |
consumer rc=0 out=got format: CAPTURE:640x480:YUYV bytes/line=1280 sizeimage=614400 field=none set format: CAPTURE:640x480:YUYV bytes/line

=== 4. Kernel messages during streaming & upstream tests ===
(none matching usercopy|BUG|Oops|WARNING|v4l2loopback)
ALL_STREAM_TESTS_DONE
```
</details>
