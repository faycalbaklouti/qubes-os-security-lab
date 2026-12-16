# Facts for v4l2loopback/v4l2loopback#685 (one commit, 2 insertions, 1 deletion in v4l2loopback.c)

Title (commit subject plus tag): Clamp bytesused of queued output buffers to buffer length [bug:mid]
Kind: bug, not security. No security-grounds paragraph.

## Symptom (visible). Sentence 1 of the body names no file, function or variable: say it in words (a program writing to the device queues a frame that claims to be larger than its buffer; the next reader crashes the kernel's copy check and is killed).
- A program writing to a v4l2loopback device can queue an output buffer whose bytesused is far larger than the buffer (for example 64 MiB for a 1228800-byte buffer). The next read() on the capture side then copies that many bytes from the frame buffer.
- On kernels with CONFIG_HARDENED_USERCOPY (enabled in the Ubuntu 24.04 kernel tested) this hits "kernel BUG at mm/usercopy.c:102" in v4l2_loopback_read and kills the reading process.
- Who hits it: any reader of a device whose writer sends a bad bytesused, when the format has no fixed sizeimage: compressed formats such as MJPEG, or the default format before the first S_FMT.

## Cause and change (visible)
- In vidioc_qbuf(), for output buffers, the branch for formats with a valid sizeimage already clamps bytesused to sizeimage. The other branch stores the writer's bytesused unchanged. read() copies b->bytesused bytes.
- The change clamps that branch to the buffer length: min(buf->bytesused, bufd->buffer.length). It's the same bound write() already uses (count is limited to dev->buffer_size, which is each buffer's length).
- Bounding the stored value, rather than the copy in read(), also makes QUERYBUF report the clamped value (seen in the run: bytesused=1228800 length=1228800).

## Verification (Testing and verification fold, 3 to 5 plain sentences)
- Where: a throwaway Ubuntu 24.04 VM, kernel 6.8.0-147-generic with CONFIG_HARDENED_USERCOPY=y. Each variant was built and installed with make && make install from main (1023148) and from this branch, one fresh boot per run.
- Reproducer: poc.c on the proof page. One process opens /dev/video0 twice. The writer does S_FMT MJPEG 640x480, REQBUFS(2) mmap, QBUF(index=0, bytesused=64 MiB). The reader then calls read(fd, buf, 64 MiB). The same run without S_FMT covers the default format.
- Before (main): kernel BUG at mm/usercopy.c:102, the reader is killed (rc=139), for both MJPEG and the default format.
- After (this branch): read() returns 1228800 (the buffer length), QUERYBUF reports bytesused=1228800, and dmesg shows nothing matching usercopy|BUG|Oops|WARNING|v4l2loopback.
- Normal use on the patched build: ffmpeg YUYV and MJPEG 640x480 writers read by v4l2-ctl --stream-mmap and ffmpeg (45 frames each, 45/45 valid JPEG frames), and tests/checkformat.sh plus tests/producer and tests/consumer all pass with a clean dmesg.
- Not tested: a kernel built without CONFIG_HARDENED_USERCOPY. With hardened_usercopy=off on the same kernel, main's read() fails with EFAULT and logs nothing, and this branch returns 1228800. Whether main copied any bytes past the buffer before that EFAULT wasn't checked.
- On 16 Dec I rebuilt main and this branch against 6.8.0-155-generic headers: both build without new warnings, and make clang-format leaves the tree unchanged (the CI lint step). The tree is the same as the one tested on 12 Dec; only the commit subject was shortened.
- Proof page with full serial and guest logs, poc.c, writer.c and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99d80af9ed6bee6c53392cba0166887ea087af4a/proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md

## Decisive lines (three plain folds: before, after, normal use; the command goes in each fold's summary line, the code block holds only these verbatim log lines)
Before, main 1023148. Commands: `./poc /dev/video0 bytes-mjpeg`, then on a fresh boot `./poc /dev/video0 bytes-default`:
```
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
[  127.739243] usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!
[  127.765045] kernel BUG at mm/usercopy.c:102!
[  127.974477]  v4l2_loopback_read+0x139/0x290 [v4l2loopback]

  writer: default-format REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
[   77.274067] kernel BUG at mm/usercopy.c:102!
```
After, this branch, same command:
```
  writer: MJPEG REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
  reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
### kernel messages since test start:
   (none matching usercopy|BUG|Oops|WARNING|v4l2loopback)
```
Normal use on the patched build. Writer: `ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -c:v mjpeg -pix_fmt yuvj422p -q:v 3 -frames:v 240 -f v4l2 /dev/video0`; reader: `v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=45 --stream-to-hdr` (and the same with a YUYV writer):
```
v4l2-ctl --stream-mmap rc=0 bytes=27648000 expected=27648000
v4l2-ctl captured 45 MJPEG frames, bytesused min..max=15602..16121, valid SOI..EOI JPEG frames=45/45
(none matching usercopy|BUG|Oops|WARNING|v4l2loopback)
```

## Limits
- GStreamer 1.24 v4l2sink failed to negotiate as a writer on main and on this branch alike, so it isn't in the regression set (proof page only, not visible).

## References
- No upstream issue, so there is no Fixes line.

## Disclosure (added by the lane after the writer, not by the writer)
No lab hostnames and no KSM notes anywhere in the body.
