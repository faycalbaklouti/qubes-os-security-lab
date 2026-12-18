# usbip vhci_hcd: Yongjin Lee's [PATCH v2] "validate ISO responses before updating URB frames", tested

Yongjin Lee's v2 (linux-usb, 14 Dec 2026, patchwork 15088834) rejects every malformed isochronous IN reply we
tried. It gives the URB back with each frame's status set to -EPROTO and its length set to 0, at the offset the
driver submitted, so no completion handler reads the offsets the server sent. Normal UVC video, USB audio capture
and his scatterlist (SG) request work as on mainline. The out-of-bounds reads that mainline shows in uvcvideo and
snd-usb-audio did not occur in any of the 70 runs with v2.

We ran the same tests on his first version ([v1 proof](../linux__usbip__vhci-iso-in-replies/README.md)). There one
path stayed open: a rejected reply reached snd-usb-audio with the server's frame descriptor still in place, and
capture read 4 bytes past its buffer (KASAN, 3 of 3 runs). With v2 the same reply leaves the frame at its submitted
offset with length 0, and there is no report.

Why this matters for Qubes OS: sys-usb exports USB devices to other qubes over USB/IP (qubes-usb-proxy), so a
compromised sys-usb writes the replies that a client qube's vhci_hcd parses. The reads shown on mainline stay
inside the client qube's kernel, so this is a reliability fix, not a demonstrated security issue.

Our anonymous RFC v2 2/4 should not be applied: it breaks his SG request (see "Correction to our RFC v2 2/4" in the
[v1 proof](../linux__usbip__vhci-iso-in-replies/README.md#correction-to-our-rfc-v2-24)). His patch is the one to take
for the VHCI side.

His v3 followed the same day. The [v3 proof](../linux__usbip__vhci-iso-in-replies-v3/README.md) records its tests, and
those results went to linux-usb in a reply to v3 on 14 Dec 2026.

## Results

Each case ran 3 times on each build under QEMU with KVM, on the host and with the settings of the v1 proof
(60 guest boots). usbmon prints each frame of a completed ISO URB as `status:offset:length`. "Decoder at +4097"
means a kprobe saw `uvc_video_decode_start()` get a pointer 4097 bytes into the 1024-byte URB buffer. "KASAN" counts runs with a report from the reads under test. "Dequeue UAF" counts runs with an unrelated report (see below).

| Case | Mainline `09a36f3815fa` | With v2 |
|---|---|---|
| UVC reply, frame 0 at offset 4097 (1024-byte buffer) | decoder at +4097 3/3; KASAN 2/3 (uvc_video_decode_start) | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UVC reply, frame 1 at offset 4097 | decoder at +4097 3/3; `pad_iso: bad dst` 3/3; KASAN 0/3 | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UAC1 capture reply, frame 0 at offset 100 of a 100-byte buffer, 4 bytes | capture breaks per run 5,5,5; KASAN 3/3 (retire_capture_urb) | -EPROTO 3/3, frame `-71:0:0`; KASAN 0/3 |
| SG ISO IN, no padding (Yongjin's request) | status 0, 64 bytes 3/3; KASAN 0/3 | status 0, 64 bytes 3/3; KASAN 0/3 |
| SG ISO IN reply at offset 4097 | status 0, 64 bytes 3/3; KASAN 0/3 | status -71, 0 bytes 3/3; KASAN 0/3 |
| UVC streaming, full and short packets, 40 frames | frames intact 40/40; KASAN 0/3 | frames intact 40/40; KASAN 0/3 |
| UVC 4-byte packet in frame 0 (control) | frames intact 11/12; KASAN 0/3 | frames intact 11/12; KASAN 0/3 |
| UVC 4-byte packet in frame 1 (control) | frames intact 11/12; KASAN 0/3 | frames intact 11/12; KASAN 0/3 |
| UAC1 capture, normal | capture continuous; KASAN 0/3 | capture continuous; KASAN 0/3 |
| UAC1 4-byte packet at its submitted offset (control) | capture continuous; KASAN 0/3 | capture continuous; KASAN 0/3 |

On mainline, KASAN reports the UVC read only when the memory 4097 bytes past the buffer happens to be poisoned. The kprobe sees the read every time. The UAC1 buffers are slab objects, so KASAN catches that read every time.

<details><summary>Second pass under TCG on another host (80 runs): same results for every malformed reply and every normal case</summary>

Same kernel, modules and cases, run with QEMU's TCG on a host without KVM, 3 runs per case and build, plus
5 more runs each of the two normal audio cases per build (those are in [`summary-tcg.md`](summary-tcg.md)). Every
malformed-reply row matches the KVM pass. The "dequeue UAF" counts and the one run with 97 audio breaks are
explained under "Unrelated findings" below.

| Case | Mainline `09a36f3815fa` | With v2 |
|---|---|---|
| UVC reply, frame 0 at offset 4097 (1024-byte buffer) | decoder at +4097 3/3; KASAN 1/3 (uvc_video_copy_data_work, uvc_video_decode_end, uvc_video_decode_start) | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UVC reply, frame 1 at offset 4097 | decoder at +4097 3/3; `pad_iso: bad dst` 3/3; KASAN 0/3 | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UAC1 capture reply, frame 0 at offset 100 of a 100-byte buffer, 4 bytes | capture breaks per run 5,5,5; KASAN 3/3 (retire_capture_urb); dequeue UAF 2/3 | -EPROTO 3/3, frame `-71:0:0`; KASAN 0/3 |
| SG ISO IN, no padding (Yongjin's request) | status 0, 64 bytes 3/3; KASAN 0/3 | status 0, 64 bytes 3/3; KASAN 0/3 |
| SG ISO IN reply at offset 4097 | status 0, 64 bytes 3/3; KASAN 0/3 | status -71, 0 bytes 3/3; KASAN 0/3 |
| UVC streaming, full and short packets, 40 frames | frames intact 40/40; KASAN 0/3 | frames intact 40/40; KASAN 0/3; dequeue UAF 1/3 |
| UVC 4-byte packet in frame 0 (control) | frames intact 11/12; KASAN 0/3; dequeue UAF 1/3 | frames intact 11/12; KASAN 0/3 |
| UVC 4-byte packet in frame 1 (control) | frames intact 11/12; KASAN 0/3 | frames intact 11/12; KASAN 0/3 |
| UAC1 capture, normal | capture continuous; KASAN 0/3 | capture continuous; KASAN 0/3 |
| UAC1 4-byte packet at its submitted offset (control) | capture continuous; KASAN 0/3 | capture breaks per run 97,0,0; KASAN 0/3 |

</details>

### Key lines

Mainline, UAC1 reply with frame 0 at offset 100 of a 100-byte buffer: snd-usb-audio reads past the buffer (`runs-kvm/base__uac-bad-end__r1/serial.log`):

```text
[   10.821655] BUG: KASAN: slab-out-of-bounds in retire_capture_urb+0x54e/0xa60 [snd_usb_audio]
[   10.824377] Read of size 4 at addr ffff888007991164 by task vhci_rx/100
C Zi:1:002:1 0:8:0:0 1 0:100:4 100 = e0e1e2e3 ...
```

v2, same reply: rejected, frame given back at its submitted offset with length 0, no report (`runs-kvm/yl-v2__uac-bad-end__r1/serial.log`):

```text
[   13.970072] usb 1-1: recv iso: frame 0 outside submitted range
C Zi:1:002:1 -71:8:0:0 1 -71:0:0 100 = e0e1e2e3 ...
```

v2, UVC reply with frame 0 at offset 4097: rejected, both frames zeroed, a fresh attach streams normally (`runs-kvm/yl-v2__uvc-bad-f0__r1/serial.log`):

```text
[    5.006347] usb 1-1: recv iso: frame 0 outside submitted range
C Zi:1:002:1 -71:1:0:0 2 -71:0:0 -71:512:0 1024 = 0280aabb ...
REATTACH_UVCCAP_DONE got=5 good=5 bad=0
```

v2, Yongjin's SG ISO IN request (`runs-kvm/yl-v2__sg-ok__r1/serial.log`):

```text
[    7.683683] ISOSG round status=0 actual_length=64 frame0_status=0 frame0_actual=64 frame0_offset=0 sg0=000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f sg1=202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f
```


### Unrelated findings in these runs

- In the TCG pass only, KASAN reported a slab-use-after-free in `vhci_urb_dequeue()` when uvcvideo or snd-usb-audio stopped streaming. There `usb_poison_urb()` calls `usb_hcd_unlink_urb()` on a 64-byte object that `vhci_urb_enqueue()` allocated and the receive thread freed. It happened in 4 of 40 mainline runs and 2 of 40 v2 runs, and in none of the 30 mainline and 30 v2 runs of the KVM pass. Mainline hits it
  as well, so it is an existing race between unlink and the reply path, not something v2 adds. We did not look
  into it further here.
- One TCG guest panicked 2 s into boot (int3 trap in the scheduler, before any usbip module was loaded), a TCG
  problem. That run was repeated, and its log is in [`failed-tcg/`](failed-tcg/).
- One TCG run of the UAC1 control with v2 counted 97 byte discontinuities. The case did not recur in the other
  two TCG runs, 5 extra TCG runs or 3 KVM runs per build, and v2 accepts that reply unchanged, as mainline does.

## Mechanical checks

`git am` applies the patchwork mbox to `09a36f3815fa` cleanly. `make W=1 drivers/usb/usbip/usbip_common.o
drivers/usb/usbip/vhci_rx.o` builds without warnings. `checkpatch.pl --strict` gives one warning, "Unknown commit id
'04679b3489e0'", which comes from our shallow clone (the commit is upstream). Logs: [`kernel-build/`](kernel-build/).

## Setup

- Kernel: torvalds/linux `09a36f3815fa`, x86_64, generic inline KASAN, UBSAN, usbmon, kprobe events. The config is byte-identical to [the v1 config](../linux__usbip__vhci-iso-in-replies/kernel-build/kernel.config), and the
  mainline usbip modules are byte-identical to the v1 run's (md5 in `kernel-build/build.log`).
- Two module sets for one kernel image: mainline, and mainline plus v2 (`git am` of the patchwork mbox in
  [`patches/`](patches/)). v2 changes `usbip-core.ko` and `vhci-hcd.ko`.
- Guests: QEMU 8.2.2, 2 vCPUs, 2 GiB, a busybox initramfs. KVM pass on a 32-vCPU host, TCG pass on a 16-vCPU host
  without KVM. KSM is on at both hosts, which does not affect these functional tests.
- USB/IP server and guest tools: the harness of the v1 proof, changed only as [`harness.diff`](harness.diff) shows. It changes the paths and adds a switch for TCG and guest wait limits. The accept timeout of the server can be scaled, 2x in the TCG pass and 1x in the KVM pass. It also has an explicit run-list driver and table scripts for two builds. The server's
  replies are unchanged.

## Not covered

- ISO OUT, multi-frame SG replies, and replies that change `number_of_packets`: the harness has no device or case
  for them.
- Real USB hardware, and the real Qubes OS proxy path. v2 changes only isochronous handling, and the v1 proof's
  proxy-path check can carry only control and bulk transfers (dummy_hcd), so it would not exercise v2.

## Files

- [`summary-kvm.md`](summary-kvm.md), [`summary-tcg.md`](summary-tcg.md): every run, per case and build.
  `results-*.json`: parsed results. `matrix-*.out`: one line per run as it finished.
- `runs-kvm/` and `runs-tcg/`, one folder per `<build>__<case>__r<N>`: `serial.log` (guest console, usbmon, kprobe
  trace, dmesg), `server.jsonl`, `result.json`. The builds are `base`, which is mainline, and `yl-v2`, his v2.
- [`kernel-build/`](kernel-build/): build log with module checksums, W=1 and checkpatch output.
- [`harness/`](harness/) and [`harness.diff`](harness.diff): the scripts used, and their changes from the v1 proof.
- [`patches/`](patches/): v2 as downloaded from patchwork.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.
