Title: Clamp bytesused of queued output buffers to the buffer length

A writer can queue an output buffer with a `bytesused` far larger than the buffer, and a later `read()` on the capture side copies that many bytes. On kernels with `CONFIG_HARDENED_USERCOPY` (most distro kernels) this hits `kernel BUG at mm/usercopy.c:102` and kills the reader.

This happens when the format has no fixed `sizeimage`: compressed formats such as MJPEG, or the default format before the first `S_FMT`. In that case `vidioc_qbuf()` stores the user's `bytesused` unchanged. The fixed-size path already clamps it to `sizeimage`. This PR clamps the other path to `buffer.length`.

Reproducer ([`poc.c`](<PROOF_URL>/poc.c)), from one process with two fds on `/dev/video0`:

1. Writer: `S_FMT` MJPEG 640x480, `REQBUFS(2)` mmap, `QBUF(index=0, bytesused=64 MiB)`.
2. Reader: `read(fd, buf, 64 MiB)`.

Tested with `make && make install` of main (`1023148`) and of this branch in an Ubuntu 24.04 VM (kernel 6.8.0-147-generic, `CONFIG_HARDENED_USERCOPY=y`, ffmpeg 6.1.1, v4l2-ctl 1.26.1), one fresh boot per run:

```
# main, poc.c MJPEG
[  127.739243] usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!
[  127.765045] kernel BUG at mm/usercopy.c:102!
[  127.974477]  v4l2_loopback_read+0x139/0x290 [v4l2loopback]
# this PR, same test
  reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
   (none matching usercopy|BUG|Oops|WARNING|v4l2loopback)
```

| | main | this PR |
|---|---|---|
| `poc.c`, MJPEG | kernel BUG, reader killed | `read()` returns 1228800, dmesg clean |
| `poc.c`, default format, no `S_FMT` | same kernel BUG | `read()` returns 1228800, dmesg clean |
| 60 real JPEG frames (19876-20675 bytes) queued by a small mmap writer (`writer.c` in the proof), read with ffmpeg, `v4l2-ctl --stream-mmap` and `read()` | all frames byte-identical | all frames byte-identical |
| ffmpeg MJPEG 640x480 writer, read by `v4l2-ctl --stream-mmap` and ffmpeg (45 frames each) | not run | 45/45 valid JPEG frames, dmesg clean |
| ffmpeg YUYV 640x480 writer, same readers | not run | 45 full frames, dmesg clean |
| `tests/checkformat.sh`, `tests/producer` + `tests/consumer` | not run | pass, dmesg clean |

I also booted the same kernel with `hardened_usercopy=off`: main's `read()` then fails with `EFAULT` and logs nothing, and this PR returns 1228800. I didn't check whether main copied any bytes past the frame buffer before that `EFAULT`, and I didn't test a kernel built without `CONFIG_HARDENED_USERCOPY`. GStreamer 1.24's `v4l2sink` failed to negotiate as a writer on main and on this branch alike, so it isn't in the regression set.

`SECURITY.md` asks for confidential reports, but this bug and a fix have been public since 4 December (in a [larger patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ba340c4589c72d35fb968de9751e7d0cc021bf8c/patches/verified/saturation/s3-linux-kernel/v4l2loopback.patch) in my audit repo; this PR is only the `bytesused` part), so I'm sending it as a normal PR.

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

<details><summary>After run (patched <code>v4l2loopback.ko</code>: MJPEG and default-format <code>poc.c</code>)</summary>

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

Serial logs, guest logs and test scripts: <PROOF_URL>

Written with AI assistance.
