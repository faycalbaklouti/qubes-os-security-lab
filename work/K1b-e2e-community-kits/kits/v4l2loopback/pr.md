Title: Clamp bytesused of queued output buffers to the buffer length

A writer can queue an output buffer with `bytesused` larger than the buffer, and a subsequent `read()` on the capture side tries to copy that many bytes. On kernels with `CONFIG_HARDENED_USERCOPY` (standard distro kernels) this hits `kernel BUG at mm/usercopy.c:102` in `v4l2_loopback_read()` and kills the reader.

This affects formats without a fixed `sizeimage`, such as compressed formats (MJPEG) and the default format before the first `S_FMT`. In that branch `vidioc_qbuf()` stores `buf->bytesused` unchanged, whereas the fixed-size branch already clamps to `sizeimage`. This PR clamps the variable-size branch to `bufd->buffer.length`.

`SECURITY.md` asks for confidential reports, but this bug and fix have already been described publicly since 4 December ([public advisory](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md)), so I'm submitting the fix as a normal PR.

Reproducer ([`poc.c`](<PROOF_URL>/logs/poc.c)), using two fds on `/dev/video0`:

1. Writer: `S_FMT` MJPEG 640x480, `REQBUFS(2)` mmap, `QBUF(index=0, bytesused=64 MiB)`.
2. Reader: `read(fd, buf, 64 MiB)`.

Tested by building `main` (`1023148`) and this branch via `make && make install` in an Ubuntu 24.04 KVM guest (kernel `6.8.0-147-generic`, `CONFIG_HARDENED_USERCOPY=y`, `ffmpeg` 6.1.1, `v4l2-ctl` 1.26.1), one fresh boot per run:

| Test | `main` (`1023148`) | this PR |
|---|---|---|
| `poc.c`, MJPEG (`QBUF` `bytesused=64 MiB`, `read()`) | `usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!`, `kernel BUG at mm/usercopy.c:102!` | `read()` returns `1228800`, `QUERYBUF` `bytesused=1228800`, clean `dmesg` |
| `poc.c`, default format (no `S_FMT`) | same `kernel BUG at mm/usercopy.c:102!` | `read()` returns `1228800`, clean `dmesg` |
| `ffmpeg` raw YUYV 640x480 writer -> `v4l2-ctl --stream-mmap` & `ffmpeg` readers (45 frames each) | not re-run (fixed-size path unchanged) | 45 frames (`27648000` bytes / `614400` B per frame), clean `dmesg` |
| `ffmpeg` MJPEG 640x480 writer -> `v4l2-ctl --stream-mmap` & `ffmpeg -c copy` readers (45 frames each) | n/a | 45/45 valid JPEG frames (`bytesused` 15602..16121), clean `dmesg` |
| 60-JPEG-frame mmap writer -> `ffmpeg`, `v4l2-ctl --stream-mmap`, `read()` | 120/120, 60/60, 30/30 frames byte-identical | 120/120, 60/60, 30/30 frames byte-identical |
| `tests/checkformat.sh` and `tests/producer` + `tests/consumer` (45 frames) | n/a | exit 0, clean `dmesg` |

Booting the same kernel with `hardened_usercopy=off` made `read()` on `main` fail with `EFAULT` (`QUERYBUF` still reporting `bytesused=67108864`) while this PR returned `1228800`; a kernel compiled without `CONFIG_HARDENED_USERCOPY` was not tested. Proof directory, `poc.c`, full-screen streaming video ([MP4](<PROOF_URL>/v4l2loopback-streaming.mp4), [PNG](<PROOF_URL>/v4l2loopback-streaming.png)), and serial/guest logs: <PROOF_URL>

![Full-screen guest display showing ffplay reading YUYV 640x480 (/dev/video0) and MJPEG 640x480 (/dev/video1) on the patched v4l2loopback module](<PROOF_URL>/v4l2loopback-streaming.gif)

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

Written with AI assistance.
