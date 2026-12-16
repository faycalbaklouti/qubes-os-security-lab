# v4l2loopback: unclamped `bytesused` on queued output buffers, end-to-end test

On `main` (`1023148`), a writer that queues an output buffer with `bytesused` = 64 MiB on a format without a fixed `sizeimage` (such as MJPEG, or the default format before `S_FMT`) causes a subsequent `read()` on the capture side to hit `kernel BUG at mm/usercopy.c:102!` (`v4l2_loopback_read`) on a `CONFIG_HARDENED_USERCOPY=y` kernel. With the patch (`min(buf->bytesused, bufd->buffer.length)`), `read()` returns the buffer length (`1228800`), `QUERYBUF` reports `bytesused=1228800`, and `dmesg` stays clean. Normal raw (`YUYV` 640x480) and `MJPEG` 640x480 streaming with `ffmpeg` writers/readers, `v4l2-ctl --stream-mmap`, `read()`, and the repository's `tests/` programs (`checkformat.sh`, `producer` + `consumer`) all pass with zero kernel warnings.

## Environment

| Component | Version / Details |
|---|---|
| KVM VM | Throwaway Ubuntu 24.04.5 LTS cloud guest on AWS (`-smp 4 -m 3072`), QEMU `8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.18)` (host KSM: on; guest KSM: off; functional test only, no timing/side-channel claims) |
| Guest kernel | `6.8.0-147-generic #147-Ubuntu SMP PREEMPT_DYNAMIC` (`CONFIG_HARDENED_USERCOPY=y`) |
| Userspace tools | `gcc` 13, `ffmpeg` `6.1.1-3ubuntu5`, `v4l2-ctl` `1.26.1` |
| Upstream base | `https://github.com/v4l2loopback/v4l2loopback` `main` `10231486c47a264f850f148051bc23325034bcb7` |
| Patch | `patch/0001-Clamp-bytesused-of-queued-output-buffers-to-the-buff.patch` |
| Installed `v4l2loopback.ko` SHA-256 | Stock (`1023148`): `27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c` |
| | Patched (`1023148` + patch): `4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b` |

## Commands and Test Matrix

Each module variant was built and installed in the guest via `make && make install && depmod -a` and loaded with `modprobe v4l2loopback devices=1 video_nr=0 exclusive_caps=0`, using a fresh VM boot per test job:

- **Boots A & B (stock `1023148`, `CONFIG_HARDENED_USERCOPY=y`)**: `./poc /dev/video0 bytes-mjpeg` (`logs/guest-A-stock.log`, `logs/serial-A-stock.log`) and `./poc /dev/video0 bytes-default` (`logs/guest-B-stock.log`, `logs/serial-B-stock.log`), plus mmap streaming baseline.
- **Boot C (patched, `CONFIG_HARDENED_USERCOPY=y`)**: `./poc /dev/video0 bytes-mjpeg`, `./poc /dev/video0 bytes-default`, and 60-JPEG-frame / YUYV mmap writer + reader checks (`logs/guest-C-patched.log`, `logs/serial-C-patched.log`).
- **Boots D & E (`hardened_usercopy=off` kernel command line)**: stock and patched `./poc` runs (`logs/guest-D-stock-nohardened.log`, `logs/serial-D-stock-nohardened.log`, `logs/guest-E-patched-nohardened.log`, `logs/serial-E-patched-nohardened.log`).
- **Boot F (patched one-line build, `ffmpeg` raw + MJPEG userspace writers & upstream `tests/`)**:
  - `ffmpeg` raw YUYV 640x480 writer (`ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -pix_fmt yuyv422 -frames:v 240 -f v4l2 /dev/video0`) read by `v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=45` and `ffmpeg -f v4l2 -input_format yuyv422 -video_size 640x480 -i /dev/video0 -frames:v 45`.
  - `ffmpeg` MJPEG 640x480 writer (`ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -c:v mjpeg -pix_fmt yuvj422p -q:v 3 -frames:v 240 -f v4l2 /dev/video0`) read by `v4l2-ctl --stream-mmap --stream-count=45 --stream-to-hdr` (verifying SOI..EOI JPEG markers) and `ffmpeg -f v4l2 -input_format mjpeg -i /dev/video0 -frames:v 45 -c copy`.
  - Upstream `make -C tests all`: `tests/checkformat.sh /dev/video0` and `tests/producer -d /dev/video0 -m -c 150` paired with `tests/consumer -d /dev/video0 -m -c 45` (`logs/guest-F-patched-userspace-stream.log`, `logs/serial-F-patched-userspace-stream.log`).

## Before / After and Regression Results

| Boot | Test | Stock `main` (`1023148`) | Patched |
|---|---|---|---|
| A / C | `poc.c` MJPEG (`QBUF` `bytesused=67108864`, `read(67108864)`) | `usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!`, `kernel BUG at mm/usercopy.c:102!`, Oops in `v4l2_loopback_read` (`rc=139`) | `read()` returns `1228800`, `QUERYBUF` `bytesused=1228800`, clean `dmesg` (`rc=0`) |
| B / C | `poc.c` default format (no `S_FMT`) | same `kernel BUG at mm/usercopy.c:102!` (`rc=139`) | `read()` returns `1228800`, `QUERYBUF` `bytesused=1228800`, clean `dmesg` (`rc=0`) |
| D / E | `poc.c` MJPEG with `hardened_usercopy=off` | `read()` returns `-1` (`EFAULT`), `QUERYBUF` still reports `bytesused=67108864` | `read()` returns `1228800`, `QUERYBUF` `bytesused=1228800` |
| F | `ffmpeg` raw `YUYV` 640x480 writer -> `v4l2-ctl --stream-mmap` (45 frames) & `ffmpeg` reader (45 frames) | n/a | `v4l2-ctl`: `27648000` bytes (`45 * 614400`, `rc=0`); `ffmpeg`: 45 frames of `614400` bytes (`rc=0`); clean `dmesg` |
| F | `ffmpeg` `MJPEG` 640x480 writer -> `v4l2-ctl --stream-mmap` (45 frames) & `ffmpeg -c copy` reader (45 frames) | n/a | `v4l2-ctl`: 45/45 valid SOI..EOI JPEG frames (`bytesused` 15602..16121, `rc=0`); `ffmpeg`: 45 frames (`rc=0`); clean `dmesg` |
| A / C | 60-JPEG-frame mmap writer -> `ffmpeg` (120 frames), `v4l2-ctl` (60 frames), `read()` (30 frames) | 120/120, 60/60, 30/30 byte-identical to source JPEGs | 120/120, 60/60, 30/30 byte-identical to source JPEGs |
| F | Upstream `tests/checkformat.sh` and `tests/producer` + `tests/consumer` (45 frames MMAP) | n/a | `checkformat.sh` passes; `consumer` `rc=0` (`CAPTURE:640x480:YUYV sizeimage=614400`); clean `dmesg` |

## What was not covered

- A kernel compiled with `CONFIG_HARDENED_USERCOPY=n` (only runtime `hardened_usercopy=off` on Ubuntu's `6.8.0-147-generic` kernel was tested, and whether partial bytes past the frame buffer were copied into userspace before `EFAULT` on stock `main` was not checked).
- Note on GStreamer 1.24.2 `v4l2sink`: `gst-launch-1.0 ... ! v4l2sink` rejected buffer negotiation against both stock `main` and the patched build alike (`ffmpeg -f v4l2` raw YUYV and MJPEG writers, `writer.c`, and upstream `tests/producer` all streamed cleanly).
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
