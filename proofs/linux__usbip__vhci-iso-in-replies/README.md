# usbip vhci_hcd: ISO IN reply checks (Yongjin Lee's patch, and a correction to our RFC v2 2/4)

Yongjin Lee found that patch 2/4 of our anonymous usbip RFC v2 series breaks a valid isochronous IN request that uses a scatterlist and needs no padding. It reproduced here: with our patch the request fails with -EPROTO and 0 bytes, while mainline and his patch complete it with status 0 and all 64 bytes. Our 2/4 should not be applied. It was withdrawn on linux-usb on 14 Dec 2026 in the reply to his v3.

His own patch, `usbip: vhci: reject out-of-range ISO IN response frames` (linux-usb, 13 Dec 2026), stops the
out-of-range reads in uvcvideo that he reported, and normal UVC, USB audio and SG traffic keep working. One path stays open with it. A rejected reply still reaches the completion handler of the URB, with the frame descriptors from the server in place. snd-usb-audio capture then reads past its transfer buffer (KASAN, 3 of 3 runs).

Why this matters for Qubes OS: sys-usb exports USB devices to other qubes over USB/IP (qubes-usb-proxy), so a
compromised sys-usb writes the replies that a client qube's vhci_hcd parses. Every read shown here stays inside the kernel of the client qube: at worst a crash, or kernel bytes copied into its own video or audio buffers.
Nothing was read back to sys-usb and no other qube boundary was crossed, so this is a reliability bug, not a
demonstrated security issue.

Yongjin Lee sent v2 and v3 of his patch on 14 December 2026. Their tests are in [the v2 record](../linux__usbip__vhci-iso-in-replies-v2/README.md)
and [the v3 record](../linux__usbip__vhci-iso-in-replies-v3/README.md).

## Correction to our RFC v2 2/4

Our `[RFC PATCH v2 2/4] usbip: tighten ISO descriptor checks and pad_iso error handling` (linux-usb, 12 Dec 2026)
was tested only by compiling, checkpatch and a userspace harness, as its cover letter said. The harness had no scatterlist case. In its `usbip_pad_iso()` the `!urb->transfer_buffer` check comes before the "no padding needed"
return, so an SG URB (`transfer_buffer == NULL`, `num_sgs > 0`) that needs no padding now fails. Yongjin's
two-hunk fixup (move the check after that return and guard it with `urb->transfer_buffer || urb->num_sgs`) would
fix that, but his signed patch is the better base for the VHCI side.

## Results

Each case ran 3 times on each build (150 guest boots). "Decoder at +4097" means a kprobe saw
`uvc_video_decode_start()` get a pointer 4097 bytes into the 1024-byte URB buffer.

| Case | Mainline `09a36f3815fa` | + our RFC v2 1-4 | + his patch | his patch reverted | our v2 reverted |
|---|---|---|---|---|---|
| UVC reply, frame 0 at offset 4097 | decoder at +4097 (3/3), KASAN 2/3 | -EPROTO (3/3) | -EPROTO (3/3), fresh attach streams 5/5 frames | decoder at +4097 (3/3), KASAN 1/3 | decoder at +4097 (3/3) |
| UVC reply, frame 1 at offset 4097 | `pad_iso: bad dst`, decoder at +4097 (3/3) | -EPROTO (3/3) | -EPROTO (3/3), fresh attach streams 5/5 frames | decoder at +4097 (3/3), KASAN 2/3 | decoder at +4097 (3/3), KASAN 1/3 |
| SG ISO IN, no padding (Yongjin's request) | status 0, 64 bytes | -EPROTO, 0 bytes (3/3) | status 0, 64 bytes | status 0, 64 bytes | status 0, 64 bytes |
| SG ISO IN reply at offset 4097 | status 0 (not checked) | -EPROTO | -EPROTO | status 0 | status 0 |
| UAC1 capture reply, frame 0 at offset = buffer size, 4 bytes | KASAN read in `retire_capture_urb()` (3/3) | -EPROTO, no KASAN (3/3) | -EPROTO, KASAN read in `retire_capture_urb()` (3/3) | KASAN (3/3) | KASAN (3/3) |
| UVC streaming, full and short packets, 40 frames | 40/40 intact | 40/40 | 40/40 | 40/40 | 40/40 |
| UVC 4-byte packet in frame 0, then in frame 1 | accepted | accepted | accepted | accepted | accepted |
| UAC1 capture, normal | continuous, 0 gaps | same | same | same | same |

KASAN reports the UVC read only when the memory 4097 bytes past the buffer happens to be poisoned. uvcvideo uses whole pages for buffers, so the following memory varies between runs. The kprobe sees the read every time.
The UAC1 buffers are slab objects, so KASAN catches the 4-byte read every time.

Three arms: the UVC test fails on mainline, passes with his patch and fails again with it reverted. The SG test passes on mainline, fails with our v2 and passes again with v2 reverted. Both revert builds produce modules
byte-identical to mainline (`md5sum` in `kernel-build/build-variants.log`).

### Key lines

Mainline, UVC frame 0 at offset 4097 (`runs/base__uvc-bad-f0__r2/serial.log`):

```text
uvcdi: (uvc_video_decode_isoc+0x4/0x5c0 [uvcvideo]) urbbuf=0xffff888008aac000
uvcds: (uvc_video_decode_start+0x0/0x3f90 [uvcvideo]) data=0xffff888008aad001 len=4
BUG: KASAN: slab-out-of-bounds in uvc_video_decode_start+0x2a7a/0x3f90 [uvcvideo]
Read of size 1 at addr ffff888008aad001 by task vhci_rx/99
```

His patch, same reply (`runs/yl__uvc-bad-f0__r1/serial.log`). usbmon shows each frame as status:offset:length:

```text
usb 1-1: recv iso: frame 0 outside transfer buffer
C Zi:1:002:1 -71:1:0:0 2 0:4097:4 0:512:0 1024 = 0280aabb ...
REATTACH_UVCCAP frame seq=4 bytesused=1024 flags=0x12001 first=7c pattern_ok=1
```

Our RFC v2 against mainline and his patch, Yongjin's SG request (`runs/{v2,base,yl}__sg-ok__r1/serial.log`):

```text
v2:    ISOSG round status=-71 actual_length=0 frame0_status=0 frame0_actual=64 frame0_offset=0 sg0=000102..1f sg1=202122..3f
base:  ISOSG round status=0 actual_length=64 frame0_status=0 frame0_actual=64 frame0_offset=0 sg0=000102..1f sg1=202122..3f
yl:    ISOSG round status=0 actual_length=64 frame0_status=0 frame0_actual=64 frame0_offset=0 sg0=000102..1f sg1=202122..3f
```

His patch, UAC1 capture, frame 0 at offset 100 of a 100-byte buffer with 4 bytes (`runs/yl__uac-bad-end__r1/serial.log`).
The reply is rejected, but the URB reaches snd-usb-audio with the server's descriptor still in place:

```text
[    3.489497] usb 1-1: recv iso: frame 0 outside transfer buffer
[    3.489512] BUG: KASAN: slab-out-of-bounds in retire_capture_urb+0x54e/0xa60 [snd_usb_audio]
[    3.489605] Read of size 4 at addr ffff888009283564 by task vhci_rx/102
C Zi:1:002:1 -71:8:0:0 1 0:100:4 100 = e0e1e2e3 ...
```

Our RFC v2, same reply: the descriptor is untouched (`-18:0:0`), and nothing reads it. From `runs/v2__uac-bad-end__r1/serial.log`:

```text
[    3.866676] usb 1-1: recv iso: bad vhci desc 0 (off=100 len=100 act=4 prev=0 buf=100)
C Zi:1:002:1 -71:8:0:0 1 -18:0:0 100 = e0e1e2e3 ...
```

Why: `usbip_recv_iso()` writes each reply descriptor into `urb->iso_frame_desc[]` before anything checks it, and
the new check runs afterwards. `snd_complete_urb()` does not skip -EPROTO, and `retire_capture_urb()` copies
`actual_length` bytes from `transfer_buffer + offset`. Validating before writing, or keeping the submitted offset
and length on the VHCI side (taking only status and actual_length from the reply), would close it. Line-by-line notes are in [review.md](review.md). The other gaps and their verdicts are in [gaps.md](gaps.md).

## What must keep working, and how it was checked

| Behaviour | Check | Result |
|---|---|---|
| UVC streaming with full and short ISO packets, where `usbip_pad_iso()` moves data | 40 frames per run, each byte checked against the server's pattern | 40/40 on every build, 3/3 runs |
| Short UVC packets in frame 0 and in frame 1 (Yongjin's "normal controls") | 4-byte packet injected into the stream | accepted on every build (the injected packet makes that one video frame incomplete, the same on every build) |
| ISO IN with a scatterlist and no padding | test module, Yongjin's request shape | status 0 and 64 bytes on mainline, his patch and both reverts; fails only with our v2 |
| USB audio capture | 2 s of 48 kHz capture, byte continuity checked | no gaps on every build, 3/3 runs |
| Recovery after a rejected reply | connection reset, then a fresh attach of a normal device | 5/5 frames intact (his patch and our v2) |
| Real Qubes OS USB proxy path | `qvm-usb attach` of a USB disk to a qube, read the whole disk, detach; twice per module | stock and patched `vhci-hcd`: 4/4 rounds, disk checksum matches the backend image |

### Real Qubes OS USB proxy path

The host ran Qubes OS 4.3.2 on bare metal with Xen 4.19.6, the stock dom0 packages `qubes-core-dom0-4.3.53` and `qubes-usb-proxy-dom0-4.3.6`, and VM kernel `6.18.64-1.qubes.fc41`. KSM was off in dom0. Two throwaway qubes were created from the Fedora 44 template. The backend exposed an 8 MiB USB mass-storage gadget (dummy_hcd and configfs). The frontend received it with `qvm-usb attach`, so the device went through the real usb-export and usb-import path over qrexec. In the frontend, `vhci-hcd` was built twice from upstream v6.18.64 sources, once unchanged and once with his patch, and each was loaded in turn. The Qubes kernel carries no usbip patches, and these files are identical in v6.18.66. Taint 12288 shows that the rebuilt module was the one loaded.

| `vhci-hcd` in the frontend | attach, full read, detach | sha256 of the disk read in the frontend |
|---|---|---|
| rebuilt, unchanged | 2/2 rounds, `attach rc=0`, `detach rc=0` | `46a8120b1ba5...` (same as the backend image) |
| rebuilt, with his patch | 2/2 rounds, `attach rc=0`, `detach rc=0` | `46a8120b1ba5...` (same as the backend image) |

The frontend's dmesg shows no usbip errors. This covers control and bulk transfers only, because dummy_hcd
does not do isochronous transfers. The template uses gcc 16.2, and the VM kernel was built with gcc 14.3. Kbuild prints a warning, and the modules load and work. Log and scripts:
[`qubes-usb-proxy/`](qubes-usb-proxy/qubes-usb-proxy-check.log).

## Setup

- Kernel: torvalds/linux `09a36f3815fa`, the 7.4-rc6 merge that Yongjin tested, for x86_64 with generic inline KASAN, UBSAN, SLUB debug, usbmon and kprobe events. The config is [`kernel-build/kernel.config`](kernel-build/kernel.config).
- Five module sets for one kernel image: mainline, our RFC v2 1-4, his patch (applied with `git am` from the patchwork 15086770 mbox), his patch reverted, and our v2 reverted. Only `usbip-core.ko`, `usbip-host.ko` and `vhci-hcd.ko` differ between the sets. His patch changes only `vhci-hcd.ko`.
- Guest: QEMU 8.2.2 with KVM, 2 vCPUs, 2 GiB, a busybox initramfs ([`harness/guest-init.sh`](harness/guest-init.sh)).
  KSM is on at the host, which does not affect these functional tests.
- USB/IP server: [`harness/fake_usbip.py`](harness/fake_usbip.py) runs on the host and plays a server whose replies
  we choose. The guest connects to it and writes the socket to `/sys/devices/platform/vhci_hcd.0/attach`
  ([`harness/vattach.c`](harness/vattach.c)), the same step qubes-usb-proxy's `usb-import` performs. It emulates three devices. A UVC 1.0 camera sends 32x16 YUY2 video in two 512-byte ISO packets per 1024-byte URB. A UAC1 microphone sends 48 kHz mono S16 audio in 100-byte ISO packets, paced at real time. A vendor ISO IN device answers [`harness/isosg/isosg_test.c`](harness/isosg/isosg_test.c), which submits Yongjin's SG request.
- Readers: [`harness/uvccap.c`](harness/uvccap.c) reads the video through V4L2, and [`harness/uaccap.c`](harness/uaccap.c) reads the audio with raw ALSA ioctls.

## Reproduce

```sh
git -C linux checkout 09a36f3815fa && cp kernel-build/kernel.config linux/.config && make -C linux olddefconfig bzImage modules
harness/build_variants.sh                  # module sets, revert arms, test module, initramfs images
harness/run_matrix.py base,v2,yl,yl-revert,v2-revert all 5 3
harness/summarize.py                       # writes summary.md
```

The scripts use absolute paths under `/srv/e2e/usbip-yl`. Adjust `W=` at the top of each.

## Not covered

- Real USB hardware: the devices are emulated by the fake server, so device timing and HCD quirks are not tested.
- Isochronous traffic through the real Qubes OS proxy path: the Qubes test uses a dummy_hcd gadget, which does
  not do isochronous transfers.
- Sebastian Alba Vives's March 2026 patch, which Yongjin mentions: we could not read it (lore and spinics refused
  automated access), so we make no comparison.
- One normal audio run failed in the first pass (`matrix-pass1.out`). The fake microphone answered every 1 ms URB after a fixed 4 ms pause, slower than the 100 ms read timeout of ALSA allowed. The fake device now paces packets at real time, and the reader uses a larger buffer. All 150 runs in this folder are from the fixed harness.

## Files

- [`summary.md`](summary.md): every run, per case and build. [`results.json`](results.json): parsed results.
- `runs/<build>__<case>__r<N>/`: `serial.log` holds the guest console, usbmon, the kprobe trace and dmesg. `server.jsonl` holds every special reply and samples of the normal ones, and `result.json` the parsed result.
- [`kernel-build/`](kernel-build/): kernel config, build and variant logs, module comparison, checkpatch and W=1 output for his patch.
- [`harness/`](harness/): fake server, guest tools, test module, scripts.
- [`qubes-usb-proxy/`](qubes-usb-proxy/): the Qubes OS proxy-path check (log, dom0 script, frontend helper).
- [`patches/`](patches/): the patch under test, as downloaded from patchwork.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.
