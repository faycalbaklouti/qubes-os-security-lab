# v4l2loopback#685, first record (12 Dec): a queued buffer that claims 64 MiB crashes the reader

A v4l2loopback writer can queue a buffer claiming 64 MiB and crash the reader on its next read. The writer sets `bytesused` = 64 MiB on an output buffer of a format without a fixed `sizeimage`, such as MJPEG or the default format before `S_FMT`. On `main` (`1023148`), the next `read()` on the capture side then hits `kernel BUG at mm/usercopy.c:102!` in `v4l2_loopback_read` on a `CONFIG_HARDENED_USERCOPY=y` kernel, and the reading process is killed. With the patch (`min(buf->bytesused, bufd->buffer.length)`), `read()` returns the buffer length (`1228800`), `QUERYBUF` reports `bytesused=1228800`, and `dmesg` stays clean.

Normal raw (`YUYV` 640x480) and `MJPEG` 640x480 streaming with `ffmpeg` writers and readers, `v4l2-ctl --stream-mmap`, `read()`, and the repository's `tests/` programs (`checkformat.sh`, `producer` + `consumer`) all pass on the patched build with zero kernel warnings.

[v4l2loopback/v4l2loopback#685](https://github.com/v4l2loopback/v4l2loopback/pull/685) is open on 18 December 2026. On 16 Dec its commit was replaced by the signed `d2c9dec4`, with a shorter subject and the same tree, and its description now links [a later record](../v4l2loopback__v4l2loopback__685/README.md). That record holds the patch tested here (SHA-256 `f93f952d...`).

## Result

| `poc.c` test (boots) | Stock `main` | Patched |
|---|---|---|
| MJPEG (A, C) | kernel BUG, `rc=139` | `1228800` bytes, `rc=0` |
| default format, no `S_FMT` (B, C) | kernel BUG, `rc=139` | `1228800` bytes, `rc=0` |
| MJPEG, hardening off (D, E) | `read()` returns `-1` (`EFAULT`) | `1228800` bytes |

Boots D and E ran with `hardened_usercopy=off`. With the patch, `read()` returns `1228800` in every boot. The test queues the buffer with `QBUF` `bytesused=67108864` and then calls `read(67108864)`. On stock, boots A and B print `usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!` and `kernel BUG at mm/usercopy.c:102!`, followed by an Oops in `v4l2_loopback_read`. In boot D, stock `QUERYBUF` still reports `bytesused=67108864`. With the patch, `QUERYBUF` reports `bytesused=1228800` in every boot, and `dmesg` stays clean.

Normal use, all with clean `dmesg` on the patched build:

- Boots A and C: a 60-JPEG-frame mmap writer read by `ffmpeg` (120 frames), `v4l2-ctl` (60 frames) and `read()` (30 frames). Stock and patched both gave 120/120, 60/60 and 30/30 frames byte-identical to the source JPEGs.
- Boot F: an `ffmpeg` raw `YUYV` 640x480 writer, read by `v4l2-ctl --stream-mmap` (45 frames) and by an `ffmpeg` reader (45 frames). `v4l2-ctl` got `27648000` bytes (`45 * 614400`, `rc=0`), and `ffmpeg` got 45 frames of `614400` bytes (`rc=0`).
- Boot F: an `ffmpeg` `MJPEG` 640x480 writer, read by `v4l2-ctl --stream-mmap` (45 frames) and by `ffmpeg -c copy` (45 frames). `v4l2-ctl` got 45/45 valid SOI..EOI JPEG frames (`bytesused` 15602..16121, `rc=0`), and `ffmpeg` got 45 frames (`rc=0`).
- Boot F: the upstream `tests/checkformat.sh` and `tests/producer` + `tests/consumer` (45 frames MMAP). `checkformat.sh` passes, and `consumer` exits with `rc=0` (`CAPTURE:640x480:YUYV sizeimage=614400`).

Boot F ran only the patched build.

## How it was run

Each module was built and installed in the guest with `make && make install && depmod -a` and loaded with `modprobe v4l2loopback devices=1 video_nr=0 exclusive_caps=0`. Each test job used a fresh VM boot.

- Boots A and B, stock `1023148`, `CONFIG_HARDENED_USERCOPY=y`: `./poc /dev/video0 bytes-mjpeg` (`logs/guest-A-stock.log`, `logs/serial-A-stock.log`) and `./poc /dev/video0 bytes-default` (`logs/guest-B-stock.log`, `logs/serial-B-stock.log`), plus an mmap streaming baseline.
- Boot C, patched, `CONFIG_HARDENED_USERCOPY=y`: `./poc /dev/video0 bytes-mjpeg`, `./poc /dev/video0 bytes-default`, and 60-JPEG-frame / YUYV mmap writer + reader checks (`logs/guest-C-patched.log`, `logs/serial-C-patched.log`).
- Boots D and E, with `hardened_usercopy=off` on the kernel command line: stock and patched `./poc` runs (`logs/guest-D-stock-nohardened.log`, `logs/serial-D-stock-nohardened.log`, `logs/guest-E-patched-nohardened.log`, `logs/serial-E-patched-nohardened.log`).
- Boot F, the patched one-line build with `ffmpeg` raw and MJPEG userspace writers and the upstream `tests/` (`logs/guest-F-patched-userspace-stream.log`, `logs/serial-F-patched-userspace-stream.log`):
  - the raw YUYV 640x480 writer `ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -pix_fmt yuyv422 -frames:v 240 -f v4l2 /dev/video0`, read by `v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=45` and `ffmpeg -f v4l2 -input_format yuyv422 -video_size 640x480 -i /dev/video0 -frames:v 45`;
  - the MJPEG 640x480 writer `ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -c:v mjpeg -pix_fmt yuvj422p -q:v 3 -frames:v 240 -f v4l2 /dev/video0`, read by `v4l2-ctl --stream-mmap --stream-count=45 --stream-to-hdr` (which checks the SOI..EOI JPEG markers) and `ffmpeg -f v4l2 -input_format mjpeg -i /dev/video0 -frames:v 45 -c copy`;
  - upstream `make -C tests all`, then `tests/checkformat.sh /dev/video0`, and `tests/producer -d /dev/video0 -m -c 150` paired with `tests/consumer -d /dev/video0 -m -c 45`.

## Environment

- VM: a throwaway Ubuntu 24.04.5 LTS cloud guest on a cloud KVM host (`-smp 4 -m 3072`), QEMU `8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.18)`. KSM was on in the host and off in the guest; this is a functional test, and no result depends on timing, memory or side channels.
- Guest kernel: `6.8.0-147-generic #147-Ubuntu SMP PREEMPT_DYNAMIC` (`CONFIG_HARDENED_USERCOPY=y`).
- Userspace tools: `gcc` 13, `ffmpeg` `6.1.1-3ubuntu5`, `v4l2-ctl` `1.26.1`.
- Upstream base: `https://github.com/v4l2loopback/v4l2loopback` `main` `10231486c47a264f850f148051bc23325034bcb7`.
- Patch: [`patch/0001-Clamp-bytesused-of-queued-output-buffers-to-the-buff.patch`](../v4l2loopback__v4l2loopback__685/patch/0001-Clamp-bytesused-of-queued-output-buffers-to-the-buff.patch), kept in the later record's folder.

SHA-256 of the installed `v4l2loopback.ko`:

- stock (`1023148`): `27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c`
- patched (`1023148` + patch): `4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b`

## What was not covered

- A kernel compiled with `CONFIG_HARDENED_USERCOPY=n`. Only the runtime `hardened_usercopy=off` on Ubuntu's `6.8.0-147-generic` kernel was tested. Whether stock `main` copied partial bytes past the frame buffer into userspace before `EFAULT` was not checked.
- GStreamer 1.24.2 `v4l2sink`: `gst-launch-1.0 ... ! v4l2sink` rejected buffer negotiation against both stock `main` and the patched build alike. The `ffmpeg -f v4l2` raw YUYV and MJPEG writers, `writer.c`, and upstream `tests/producer` all streamed cleanly.
- All temporary VM disk images were deleted after the tests.

<!-- models: v4l2loopback/v4l2loopback#685 -->
## Models used for each step of v4l2loopback/v4l2loopback#685

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: no lane or judge-queue record names the finder) |
| verification | Claude Fable 5.2 (12 Dec, tracker advisory 39 review field, DEEP-ATTRIB document evidence); the model that ran the 12 Dec end-to-end VM runs is not named in attribution.json; 16 Dec rebuild of main and the branch against 6.8.0-155 headers and the CI clang-format check: Claude Opus 5.5 (this lane) |
| code | Claude Opus 5.5 (patch, 12 Dec, session ses_d96e78124ffepBXtHHkopN4abk 'L3b: kits community misc repos', OpenCode store, DEEP-ATTRIB transcript evidence, share 1.0); commit subject shortened 61 -> 57 characters on 16 Dec by Claude Opus 5.5 (this lane), tree unchanged |
| review | 12 Dec pre-posting review: unknown (attribution.json), 16 Dec plan round 1: Gemini 4 Neon (ai-gateway); GPT 6.3 Astra returned no critique, 16 Dec shape round 2 on tree 5337f421: Gemini 4 Neon (ai-gateway), ship; GPT 6.3 Astra failed, 16 Dec body prose round 1 (cut and reader): GPT 6.3 Astra |
| text | Claude Opus 5.5 (16 Dec body by /srv/lanes/prose_writer.py, model=claude-opus-5-5; disclosure sentence and one restored fact by this lane, Claude Opus 5.5); replaces the 12 Dec body written by Gemini 4 Carbon |
| kind judgement | 12 Dec tag [bug:mid]: unknown model; kept on 16 Dec by this lane (Claude Opus 5.5) per the orchestrator note: a kernel BUG that kills the reading process, no memory disclosure shown |
<!-- /models: v4l2loopback/v4l2loopback#685 -->

Models used: the table above gives the model of each step of the PR, and this page's text was rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
