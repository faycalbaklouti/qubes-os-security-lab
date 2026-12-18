# usbip vhci_hcd: Yongjin Lee's [PATCH v3] "validate ISO responses before updating URB frames", tested

Yongjin Lee's v3 (linux-usb, 14 Dec 2026, patchwork 15088961) rejects every malformed isochronous IN reply we
tried, including the case v3 adds: a reply that returns fewer packets than the driver submitted. A rejected URB
comes back with -EPROTO in the URB and in every frame, each frame at its submitted offset with length 0. Normal UVC
video, USB audio capture and his scatterlist (SG) request work as on mainline. The out-of-bounds reads that mainline
shows in uvcvideo and snd-usb-audio did not occur in any of the 33 runs with v3.

The new case is a UVC reply that carries 1 of the 2 packets the driver submitted. Mainline completes it with status
0, and uvcvideo then resubmits the same URB with 1 packet, so the packet count from the server sticks to the URB of the driver. v3
logs `recv ret_submit: 1 ISO packets returned, 2 submitted`, gives the URB back as -EPROTO with both frames at
length 0 and error_count 2, and closes the connection. A fresh attach then streams normally.

Why this matters for Qubes OS: sys-usb exports USB devices to other qubes over USB/IP (qubes-usb-proxy), so a
compromised sys-usb writes the replies that a client qube's vhci_hcd parses. The reads shown on mainline stay
inside the client qube's kernel, so this is a reliability fix, not a demonstrated security issue.

Our anonymous RFC v2 2/4 should not be applied: it breaks his SG request (see "Correction to our RFC v2 2/4" in the
[v1 proof](../linux__usbip__vhci-iso-in-replies/README.md#correction-to-our-rfc-v2-24)). His patch is the one to take
for the VHCI side.

These results went to linux-usb on 14 Dec 2026, in a reply to his v3.

## Results

Each case ran 3 times on each build (66 guest boots) under QEMU TCG, with the guests' wait limits doubled,
as in the TCG pass of the [v2 proof](../linux__usbip__vhci-iso-in-replies-v2/README.md).  usbmon prints each frame of a completed ISO URB as `status:offset:length`. "Decoder at
+4097" means a kprobe saw `uvc_video_decode_start()` get a pointer 4097 bytes into the 1024-byte URB buffer.
"KASAN" counts runs with a report from the reads under test. "Dequeue UAF" counts runs with an unrelated report (see below).

| Case | Mainline `09a36f3815fa` | With v3 |
|---|---|---|
| UVC reply, frame 0 at offset 4097 (1024-byte buffer) | decoder at +4097 3/3; KASAN 1/3 (uvc_video_copy_data_work, uvc_video_decode_end, uvc_video_decode_start) | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UVC reply, frame 1 at offset 4097 | decoder at +4097 3/3; `pad_iso: bad dst` 3/3; KASAN 0/3 | -EPROTO 3/3, frames `-71:0:0 -71:512:0`; decoder at +4097 0/3; fresh attach 5/5 frames 3/3; KASAN 0/3 |
| UAC1 capture reply, frame 0 at offset 100 of a 100-byte buffer, 4 bytes | capture breaks per run 5,5,5; KASAN 3/3 (retire_capture_urb); dequeue UAF 1/3 | -EPROTO 3/3, frame `-71:0:0`; KASAN 0/3 |
| SG ISO IN, no padding (Yongjin's request) | status 0, 64 bytes 3/3; KASAN 0/3 | status 0, 64 bytes 3/3; KASAN 0/3 |
| SG ISO IN reply at offset 4097 (64-byte buffer) | status 0, 64 bytes 3/3; KASAN 0/3 | status -71, 0 bytes 3/3; KASAN 0/3 |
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
- In the three malformed UVC cases, frame 0, frame 1 and the packet count, vhci_hcd with v3 drops the connection after the -EPROTO completion. The device disappears, as `GUEST: REATTACH first device removed after the error` shows. The guest then attaches a fresh normal device, which streams 5 of 5 frames. The table labels this "fresh attach". On mainline the device stays
  attached in the packet-count case (`REATTACH_SKIPPED`).
- "Frames intact 11/12" in the UVC control rows is the frame that carries the injected 4-byte packet, on both
  builds.
- "Dequeue UAF" is a KASAN slab-use-after-free in `vhci_urb_dequeue()` when capture stops. It appeared in 1 of
  the 33 mainline runs (`base__uac-bad-end__r2`) and in none with v3. It is a race in vhci_hcd that the v2 proof's
  TCG pass also showed on mainline, and v3 changes neither `vhci_urb_dequeue()` nor `pickup_urb_and_free_priv()`.

## How it was run

- Kernel: torvalds/linux `09a36f3815fa` with the configuration of the v1 and v2 runs (byte-identical after
  `olddefconfig`): generic inline KASAN, UBSAN, usbmon and kprobes. Mainline is the bzImage and module set of the v2 proof, and its guest initramfs has the same sha256 (`kernel-build/config-and-initramfs-sha256.txt`).
- v3: `git am` of the patchwork mbox applies cleanly. Its usbip modules were built with `make M=drivers/usb/usbip`
  against the same configured tree and replace the three usbip modules in the mainline set. The same out-of-tree build of unpatched mainline gives `.text`, `.init.text` and `.exit.text` byte-identical to the in-tree modules. Only the build ID, `.modinfo`, which lacks the `intree` flag, and `.rodata` and `.data`, which embed source paths, differ (`kernel-build/module-sections-mainline-M-vs-intree.txt`).
- `W=1` build of `usbip_common.o` and `vhci_rx.o`: clean. `checkpatch.pl --strict`: one warning, "Unknown commit
  id '04679b3489e0'", because the tree is a shallow clone.
- Harness: the v2 proof's fake USB/IP server and guest scripts, plus the `np-less` scenario and a per-URB packet
  count summary from usbmon (`harness.diff`). The server plays a UVC camera, a UAC1 microphone and his SG request device. Each guest attaches it through `/sys/devices/platform/vhci_hcd.0/attach`, as qubes-usb-proxy does.

## Not covered

- ISO OUT.
- SG replies that need relocation. v3 now fails only that URB.
- Replies with a larger, negative or zero packet count. Mainline already replaces those with 0.
- Real USB hardware, a KVM pass, and isochronous traffic through the Qubes proxy.

## Files

- [`results-table.md`](results-table.md): the table above.
- [`summary-tcg.md`](summary-tcg.md): per-run details. [`results-tcg.json`](results-tcg.json): parsed results.
- [`matrix-tcg.out`](matrix-tcg.out): the console of the run.
- `runs-tcg/<build>__<case>__r<n>/`: the guest serial log, the server log and the parsed result of each run.
- [`harness/`](harness/) and [`harness.diff`](harness.diff): the scripts used, and their changes from the harness of the v2 proof.
- [`kernel-build/`](kernel-build/): the build log, checkpatch and W=1 output, checksums and the module section comparison.
- [`patches/`](patches/): the v3 mbox.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.
