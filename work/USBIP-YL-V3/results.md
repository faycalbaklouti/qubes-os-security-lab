# USBIP-YL-V3 results: Yongjin Lee's [PATCH v3] on torvalds/linux 09a36f3815fa

Builds: `base` = mainline 09a36f3815fa (the v2 proof's bzImage, modules and initramfs, sha256-identical),
`yl-v3` = mainline + v3 (patchwork 15088961, `git am` clean; usbip modules built with M= against the same tree).
QEMU TCG on aws2 (aws3 and aws4 answered CAPACITY WAIT at 13:06, 13:10 and 13:17 UTC), guest wait limits x2,
3 jobs, nice 10, KSM on at the host (functional tests; KSM doesn't matter here). 66 runs, 13:10:21-13:16:43 UTC,
no timeouts, no incomplete guest. Full logs: `proof-for-publish/linux__usbip__vhci-iso-in-replies-v3/`.

| Case | Mainline `09a36f3815fa` | With v3 |
|---|---|---|
| UVC reply, frame 0 at offset 4097 (1024-byte buffer) | decoder at +4097 3/3; KASAN 1/3 (uvc_video_copy_data_work, uvc_video_decode_end, uvc_video_decode_start) | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UVC reply, frame 1 at offset 4097 | decoder at +4097 3/3; `pad_iso: bad dst` 3/3; KASAN 0/3 | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UAC1 capture reply, frame 0 at offset 100 of a 100-byte buffer, 4 bytes | capture breaks per run 5,5,5; KASAN 3/3 (retire_capture_urb); dequeue UAF 1/3 | -EPROTO 3/3, frame `-71:0:0`; KASAN 0/3 |
| SG ISO IN, no padding (Yongjin's request) | status 0, 64 bytes 3/3; KASAN 0/3 | status 0, 64 bytes 3/3; KASAN 0/3 |
| SG ISO IN reply at offset 4097 | status 0, 64 bytes 3/3; KASAN 0/3 | status -71, 0 bytes 3/3; KASAN 0/3 |
| UVC reply carrying 1 of the 2 submitted packets (new for v3) | status 0 with 1 packet 3/3, URB resubmitted with 1 packet 3/3, connection kept 3/3, frames intact 12/12; KASAN 0/3 | -EPROTO 3/3, frames `-71:0:0 -71:512:0`, error_count 2, fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UVC streaming, full and short packets, 40 frames | frames intact 40/40; KASAN 0/3 | frames intact 40/40; KASAN 0/3 |
| UVC 4-byte packet in frame 0 (control) | frames intact 11/12; KASAN 0/3 | frames intact 11/12; KASAN 0/3 |
| UVC 4-byte packet in frame 1 (control) | frames intact 11/12; KASAN 0/3 | frames intact 11/12; KASAN 0/3 |
| UAC1 capture, normal | capture continuous; KASAN 0/3 | capture continuous; KASAN 0/3 |
| UAC1 4-byte packet at its submitted offset (control) | capture continuous; KASAN 0/3 | capture continuous; KASAN 0/3 |

Notes:

- The new case in usbmon and dmesg, run 1 of each build (`runs-tcg/*__uvc-np-less__r1/serial.log`). Mainline
  completes the URB with status 0, error_count 0 and 1 frame, and the next submissions of that URB carry 1 frame:
  `C Zi:1:002:1 0:1:0:0 1 0:0:512`. v3 logs `usb 1-1: recv ret_submit: 1 ISO packets returned, 2 submitted` and
  completes it as `C Zi:1:002:1 -71:1:0:2 2 -71:0:0 -71:512:0` (status -71, error_count 2, 2 frames at length 0).
- "Frames intact 11/12" in the UVC control rows is the frame that carries the injected 4-byte packet, on both
  builds.
- "Dequeue UAF" is a KASAN slab-use-after-free in `vhci_urb_dequeue()` when capture stops. It appeared in 1 of
  the 33 mainline runs (`base__uac-bad-end__r2`) and in none with v3. It is a race in vhci_hcd that the v2 proof's
  TCG pass also showed on mainline, and v3 doesn't touch that code.
