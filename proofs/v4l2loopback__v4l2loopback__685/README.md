# v4l2loopback: reading a frame whose bytesused exceeds its buffer (PR #685)

A v4l2loopback writer can queue a 1228800-byte buffer and claim it holds 64 MiB. The next reader then gets 64 MiB copied out of that buffer. With hardened usercopy, the kernel stops this copy with a BUG and kills the reader:

```
kernel BUG at mm/usercopy.c:102!
 v4l2_loopback_read+0x139/0x290 [v4l2loopback]
```

On `main` (10231486), this affected MJPEG and the default format before the first format change. Neither has a fixed image size.

[The patch](patch/0001-Clamp-bytesused-of-queued-output-buffers-to-the-buff.patch) is the one-hunk change of PR #685. With it, the same read returns 1228800 bytes, and the buffer's reported size is 1228800 too. Normal YUYV and MJPEG streaming and the repository's `tests/` programs still work.

## Results

Each run started with a fresh VM boot on 12 Dec 2026.

| Run | Module | Test | Result | Log |
|---|---|---|---|---|
| A | main | `./poc /dev/video0 bytes-mjpeg` | `usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!`, `kernel BUG at mm/usercopy.c:102!`, reader killed (`poc rc=139`) | [guest](logs/guest-A-stock.log), [serial excerpt](logs/serial-A-stock-excerpt.log), [serial](logs/serial-A-stock.log) |
| B | main | `./poc /dev/video0 bytes-default` | same `kernel BUG at mm/usercopy.c:102!`, `poc rc=139` | [guest](logs/guest-B-stock.log), [serial](logs/serial-B-stock.log) |
| C | patched | `bytes-mjpeg` and `bytes-default` | `read(67108864) -> 1228800 (ok)`, `QUERYBUF ... bytesused=1228800`, `poc rc=0` | [guest](logs/guest-C-patched.log), [serial](logs/serial-C-patched.log) |
| D | main, `hardened_usercopy=off` | `bytes-mjpeg` | `read(67108864) -> -1 (Bad address)`, `QUERYBUF` still reports `bytesused=67108864` | [guest](logs/guest-D-stock-nohardened.log), [serial](logs/serial-D-stock-nohardened.log) |
| E | patched, `hardened_usercopy=off` | `bytes-mjpeg` and `bytes-default` | `read(67108864) -> 1228800 (ok)`, `bytesused=1228800` | [guest](logs/guest-E-patched-nohardened.log), [serial](logs/serial-E-patched-nohardened.log) |
| A, C | main and patched | MMAP writer ([writer.c](writer.c)) with YUYV, then 60 real JPEG frames as MJPEG; read by `ffmpeg`, `v4l2-ctl --stream-mmap` and `read()` | same on both: MJPEG frames byte-identical to a source JPEG, 120 of 120 (`ffmpeg`), 60 of 60 (`v4l2-ctl`), 30 of 30 (`read()`); YUYV byte counts as expected | [A](logs/guest-A-stock.log), [C](logs/guest-C-patched.log) |
| F | patched | `ffmpeg` YUYV and MJPEG writers read by `v4l2-ctl --stream-mmap` and `ffmpeg`; `tests/checkformat.sh`, `tests/producer` with `tests/consumer` | YUYV: `bytes=27648000 expected=27648000`, `ffmpeg` 45 frames; MJPEG: `valid SOI..EOI JPEG frames=45/45`, `ffmpeg` 45 frames; `consumer rc=0` | [guest](logs/guest-F-patched-userspace-stream.log), [serial](logs/serial-F-patched-userspace-stream.log) |

After every patched run and after the regression part of run A, the kernel log had no line matching `usercopy|BUG|Oops|WARNING|v4l2loopback`.

## Environment

- Guest: Ubuntu 24.04.5 LTS cloud image under QEMU 8.2.2 with KVM, 4 vCPUs and 3 GiB of RAM. Host KSM setting unknown. No result depends on timing or memory use.
- Kernel: `6.8.0-147-generic #147-Ubuntu`, with `CONFIG_HARDENED_USERCOPY=y`. Runs D and E booted with `hardened_usercopy=off`. Each log shows the kernel command line.
- Tools: `ffmpeg` 6.1.1-3ubuntu5 and `v4l2-ctl` 1.26.1 (printed in the run F log).
- Source: `main` at 10231486c47a264f850f148051bc23325034bcb7, and the same tree with only the `vidioc_qbuf()` hunk applied.
- Module SHA-256 (each log shows both built and installed files): main `27c1e2a385035a785c05e1f7c09b90fce00f3b042a6a9f780463207a4398de8c`, patched `4985e868f33db94bd668645c0fd679a48814366b4e79832a03985e8f65cf364b`.

## How to rerun

The script expects everything in `/home/t/w`. Put the module source of `main` in `stock/` and the patched source in `patched/`, and build both. Build [poc.c](poc.c) and [writer.c](writer.c) there with gcc. Then run as root in a throwaway VM:

```
./v4l-guest.sh stock poc-mjpeg      # or poc-default, or regress
./v4l-guest.sh patched poc-mjpeg
```

[v4l-guest.sh](v4l-guest.sh) installs the module with `make install`, loads it with `modprobe v4l2loopback devices=1 video_nr=0 exclusive_caps=0`, runs the test and prints the matching kernel log lines. Run the stock `poc` tests only in a VM you can throw away: they trigger a kernel BUG.

Run F's log survives, but its script doesn't. Commands from the 12 Dec test notes:

```
# writers
ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -pix_fmt yuyv422 -frames:v 240 -f v4l2 /dev/video0
ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -c:v mjpeg -pix_fmt yuvj422p -q:v 3 -frames:v 240 -f v4l2 /dev/video0
# readers
v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=45 --stream-to-hdr
ffmpeg -f v4l2 ... -frames:v 45
# repository tests
tests/checkformat.sh /dev/video0
tests/producer -d /dev/video0 -m -c 150   # with:
tests/consumer -d /dev/video0 -m -c 45
```

## Not tested

- A kernel built with `CONFIG_HARDENED_USERCOPY=n`. Runs D and E only turned the check off at boot. On `main` the read then failed with `EFAULT`. I didn't check whether part of the oversized copy reached userspace first.
- Kernels other than 6.8.0-147-generic, and other distributions.

## About these files

The 12 Dec logs and scripts have these changes: In the logs, the test VM's hostname now reads `test-vm`. The three script headers omit the internal test job's name. The reproducer's comment no longer calls the non-KASAN guest a KASAN guest.

The omitted host scripts only booted a fresh VM per run and changed the GRUB command line for runs D and E. The VM disk images were deleted after the tests.

Written with AI assistance: AI models wrote the reproducer and test scripts, ran the VM tests and wrote this page, and no step was checked by hand.

<!-- models: v4l2loopback/v4l2loopback#685 -->
## Models used for each step of v4l2loopback/v4l2loopback#685

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: no lane or judge-queue record names the finder) |
| verification | Claude Fable 5.2 (12 Dec, tracker advisory 39 review field, DEEP-ATTRIB document evidence); the model that ran the 12 Dec end-to-end VM runs is not named in attribution.json; 16 Dec rebuild of main and the branch against 6.8.0-155 headers and the CI clang-format check: Claude Opus 5.5 (this lane) |
| code | Claude Opus 5.5 (patch, 12 Dec, session ses_d96e78124ffepBXtHHkopN4abk 'L3b: kits community misc repos', OpenCode store, DEEP-ATTRIB transcript evidence, share 1.0); commit subject shortened 61 -> 57 characters on 16 Dec by Claude Opus 5.5 (this lane), tree unchanged |
| review | 12 Dec pre-posting review: unknown (attribution.json), 16 Dec plan round 1: Gemini 4 Neon (ai-gateway); GPT 6.3 Astra returned no critique, 16 Dec shape round 2 on tree 5337f421: Gemini 4 Neon (ai-gateway), ship; GPT 6.3 Astra failed, 16 Dec body prose round 1 (cut and reader): GPT 6.3 Astra, 16 Dec proof README plan round 1 and prose round 2 (cut and reader): GPT 6.3 Astra |
| text | Claude Opus 5.5 (16 Dec body by /srv/lanes/prose_writer.py, model=claude-opus-5-5; disclosure sentence and one restored fact by this lane, Claude Opus 5.5); replaces the 12 Dec body written by Gemini 4 Carbon; proof README (16 Dec, replaces the 12 Dec Gemini 4 Carbon README): Claude Opus 5.5 (this lane), plan round 1 and prose round 2 critic GPT 6.3 Astra |
| kind judgement | 12 Dec tag [bug:mid]: unknown model; kept on 16 Dec by this lane (Claude Opus 5.5) per the orchestrator note: a kernel BUG that kills the reading process, no memory disclosure shown |
<!-- /models: v4l2loopback/v4l2loopback#685 -->
