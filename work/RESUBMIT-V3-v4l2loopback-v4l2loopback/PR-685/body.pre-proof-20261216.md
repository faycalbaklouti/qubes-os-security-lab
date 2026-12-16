A v4l2loopback writer can queue a frame whose reported size far exceeds its buffer. The next reader hits a kernel BUG and is killed.

This affects variable-size formats such as MJPEG and the default format before the first S_FMT. Here `vidioc_qbuf()` stores `bytesused` unchanged. The other branch clamps it to `sizeimage`. `read()` then copies that many bytes out of the frame buffer. Clamp the stored `bytesused` to the buffer length, as `write()` does. QUERYBUF then reports the clamped size too.

<details><summary><strong>Testing and verification</strong></summary>

I tested on an Ubuntu 24.04 VM with kernel 6.8.0-147-generic and CONFIG_HARDENED_USERCOPY=y. I built main (1023148) and this branch with `make && make install` and used a fresh boot for each run. On main, queueing a 1228800-byte buffer with a `bytesused` of 64 MiB and then reading 64 MiB hit `kernel BUG at mm/usercopy.c:102` and killed the reader, with MJPEG and with the default format. With this branch, `read()` returned 1228800 bytes and dmesg stayed clean, and normal MJPEG and YUYV streaming with ffmpeg and v4l2-ctl still worked, as did tests/checkformat.sh, tests/producer and tests/consumer. I didn't test a kernel built without hardened usercopy. The reproducer and full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md).

</details>

<details><summary>Before (main): <code>./poc /dev/video0 bytes-mjpeg</code>, then on a fresh boot <code>./poc /dev/video0 bytes-default</code></summary>

```
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
[  127.739243] usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!
[  127.765045] kernel BUG at mm/usercopy.c:102!
[  127.974477]  v4l2_loopback_read+0x139/0x290 [v4l2loopback]

  writer: default-format REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
[   77.274067] kernel BUG at mm/usercopy.c:102!
```

</details>

<details><summary>After (this branch): <code>./poc /dev/video0 bytes-mjpeg</code></summary>

```
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
  reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
### kernel messages since test start:
   (none matching usercopy|BUG|Oops|WARNING|v4l2loopback)
```

</details>

<details><summary>Normal use (this branch): <code>ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -c:v mjpeg -pix_fmt yuvj422p -q:v 3 -frames:v 240 -f v4l2 /dev/video0</code>, read by <code>v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=45 --stream-to-hdr</code></summary>

```
v4l2-ctl --stream-mmap rc=0 bytes=27648000 expected=27648000
v4l2-ctl captured 45 MJPEG frames, bytesused min..max=15602..16121, valid SOI..EOI JPEG frames=45/45
(none matching usercopy|BUG|Oops|WARNING|v4l2loopback)
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the before and after tests in a throwaway Ubuntu VM, with no step checked by hand.
