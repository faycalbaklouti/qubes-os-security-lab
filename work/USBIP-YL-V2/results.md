# USBIP-YL-V2 results: Yongjin Lee's [PATCH v2] on torvalds/linux 09a36f3815fa

Builds: `base` = mainline 09a36f3815fa, `yl-v2` = mainline + v2 (patchwork 15088834, `git am` clean).
Same kernel config as the USBIP-YL v1 run (byte-identical); mainline usbip modules byte-identical to that run's.
Full logs: `proof-for-publish/linux__usbip__vhci-iso-in-replies-v2/` (runs-kvm/, runs-tcg/, failed-tcg/).

## Pass 1: QEMU/KVM on aws4 (same host and settings as the v1 run), 3 runs per case and build, 60 runs, 12:10-12:17 UTC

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

## Pass 2: QEMU/TCG on aws2 (no KVM; guest wait limits x2), 3 runs per case and build, 11:58-12:12 UTC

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

Extra TCG runs r4-r8 of the two normal audio cases (12:09-12:11 UTC):

| Case | Mainline `09a36f3815fa` | With v2 |
| UAC1 capture, normal | capture continuous; KASAN 0/5; dequeue UAF 1/5 | capture continuous; KASAN 0/5; dequeue UAF 1/5 |
| UAC1 4-byte packet at its submitted offset (control) | capture continuous; KASAN 0/5 | capture continuous; KASAN 0/5 |

## Notes

- "KASAN" = runs with a report from the reads under test (uvcvideo decode, snd-usb-audio retire_capture_urb).
  "dequeue UAF" = runs with a KASAN slab-use-after-free in vhci_urb_dequeue() at stream stop: TCG only
  (mainline 4/40, v2 2/40), never under KVM (0/60). Pre-existing race, not caused by v2.
- TCG yl-v2 uac-normal r1 panicked 2 s into boot (int3 trap in set_next_task_fair, no module loaded yet):
  TCG problem, kept in failed-tcg/, slot re-run (12:12 UTC, clean).
- TCG yl-v2 uac-ctl-end r1: 97 byte breaks; not seen in r2-r8 (TCG) or the 3 KVM runs, on either build.
- usbmon frame notation is status:offset:length. v2 gives every frame of a rejected URB back as -71 at its
  submitted offset with length 0. For the UAC1 end-of-buffer reply, mainline completes the URB with the server's
  descriptor 0:100:4 (status 0), and v1 gave it back as -71 still carrying 0:100:4 (USBIP-YL proof).
