# USBIP-YL: Yongjin Lee's usbip mails (14 Dec 2026)

Status: done (14 Dec 2026, 07:42 UTC). Proof published at tracker `c1c13a3`; reply queued as `JUDGE-QUEUE/items/USBIP-YL-reply.json`.

Yongjin Lee's regression report against our anonymous `[RFC PATCH v2 2/4]` is correct and is reproduced. His
own signed patch `usbip: vhci: reject out-of-range ISO IN response frames` fixes the uvcvideo out-of-range reads
he reported and keeps normal UVC, USB audio and SG traffic working, but it leaves one path open: a rejected reply
still reaches the completion handler with the server's frame descriptors, and snd-usb-audio capture reads past
its buffer there (KASAN, 3 of 3 runs). One short reply is queued for the mail judge; nothing was posted or mailed.

All evidence paths below are relative to `proof/linux__usbip__vhci-iso-in-replies/` (published copy:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c1c13a36af684902feb11cc278d31f62ff0a1c72/proofs/linux__usbip__vhci-iso-in-replies/README.md).

## What was found

| # | Finding | Evidence |
|---|---|---|
| 1 | Our RFC v2 2/4 fails Yongjin's SG ISO IN request (NULL `transfer_buffer`, two 32-byte SG entries, one 64-byte frame): status -71, 0 bytes, 3 of 3 runs. Mainline, his patch and both revert builds: status 0, 64 bytes, both SG entries filled. The revert of our series brings it back to status 0 (third arm) | `runs/{v2,base,yl,v2-revert}__sg-ok__r{1,2,3}/serial.log` (`ISOSG round ...`), `summary.md` |
| 2 | His patch stops the reported reads: an out-of-range offset (4097 in a 1024-byte UVC buffer) in frame 0 or frame 1 now completes with -71; on mainline and with his patch reverted, a kprobe shows `uvc_video_decode_start()` reading at buffer+4097 in 9 of 9 runs per case (KASAN reports it only when the memory there happens to be poisoned: mainline frame 0 in 2/3 runs and frame 1 in 0/3, his patch reverted 1/3 and 2/3, our v2 reverted 0/3 and 1/3). After the rejected reply the device detaches and a fresh attach streams 5/5 frames | `runs/{base,yl,yl-revert,v2-revert}__uvc-bad-f{0,1}__r*/serial.log`, `results.json` (`decode_offsets`) |
| 3 | Normal traffic with his patch: 40/40 UVC frames intact (full and short packets, so `usbip_pad_iso()` moves data), short 4-byte packets accepted, SG request OK, its out-of-range variant rejected, UAC1 capture continuous; identical on all builds except the SG regression on our v2 | `summary.md` rows `uvc-normal`, `uvc-ctl-f*`, `sg-*`, `uac-normal`, `uac-ctl-end` |
| 4 | Open path in his patch: reply with frame 0 at offset 100 of a 100-byte UAC1 capture buffer, 4 bytes. His check rejects it (`recv iso: frame 0 outside transfer buffer`), but the URB is given back with the server's descriptor (usbmon `-71:8:0:0 1 0:100:4`) and `retire_capture_urb()` reads 4 bytes out of bounds (KASAN slab-out-of-bounds, 3/3). Our v2 leaves the descriptor untouched (`-18:0:0`) and has no report (3/3). This matches the second point of sashiko-bot's automated review of his patch (patchwork 15086770, 13 Dec 20:11 UTC) | `runs/{yl,v2,base}__uac-bad-end__r*/serial.log`, `review.md` "Error path" |
| 5 | Line-by-line review: correct and overflow-safe for what it checks; `checkpatch --strict` one warning (unknown commit id, a shallow-clone artifact; `04679b3489e0` exists upstream); `W=1 -Werror` build of `vhci_rx.o` clean | `review.md`, `kernel-build/checkpatch-yl.log`, `kernel-build/w1-yl.log` |
| 6 | Remaining gaps judged under the Qubes threat model: gap 1 (error path) needs a fix in his patch and is told to him in the reply; gaps 2-5 low or none; gap 6 (usbip-host passes client ISO offsets straight to the host controller, `xhci-ring.c:4195`) is the most important open item but is source-level only | `gaps.md` |
| 7 | Real Qubes OS proxy path with his patch | Passed on a bare-metal Qubes OS 4.3.2 host (stock dom0 packages, VM kernel 6.18.64-1): a throwaway frontend received an 8 MiB USB disk from a throwaway backend through `qvm-usb attach`; 2/2 rounds with the rebuilt unchanged `vhci-hcd` and 2/2 with his patch read back the backend image's sha256 `46a8120b1ba5...`, every attach and detach returned 0. Control and bulk only (dummy_hcd has no isochronous support). The nested lab on the AWS host was unusable for this (see Decisions) | `qubes-usb-proxy/qubes-usb-proxy-check.log` |

Nothing here is a demonstrated security issue under the Qubes threat model: every read stays inside the client
qube's kernel (crash, or its own audio or video buffer); nothing reached sys-usb or another qube.

## Decisions and why

- Reply in his patch thread (his uid 60 mail), keeping his To/Cc list, as briefed. It acknowledges the regression,
  asks that his patch rather than our 2/4 be used for the VHCI side, gives our results in prose with no tags, and
  reports the one open path with a fix shape. That point is not a repeat of the bot review: we confirmed it with a
  real driver and a KASAN trace, which gives him something to act on.
- No new series. The remaining gaps are written up in the tracker (`gaps.md`) with verdicts.
- Greg Kroah-Hartman's "Again, no, please stop." (13 Dec) concerned our anonymous RFC series. This reply sends no
  patch and nothing already on the list; it answers a report Yongjin addressed to us and helps his signed fix. The
  queue item states this so the judge can decide. My recommendation: send it once.
- The aws4 nested lab is unhealthy, which the orchestrator may want to fix: its sys-usb no longer answers qrexec
  (vchan timeout), its sys-firewall timed out adding a new qube's network interface (libxl `unable to add device ...
  backend/vif/128/0 - rc -9`, 06:55 UTC), a network-less qube then needed more than 600 s to boot under host load
  ~90, and `xdg-desktop-menu uninstall` spins for minutes on its 437 merged menu files. I restarted no shared system
  qube; the Qubes check ran on the bare-metal host perf2bm instead (lock free, stock packages; perf3bm was locked by
  REBASE-1006 with qubesd down). Lane-internal logs of the failed nested attempts are in `logs/nested-lab/`.
- No live test of gap 6 in this lane: it needs a different setup. `gaps.md` gives the recipe; worth a separate
  verification lane, since a client-to-sys-usb effect would matter more than everything above.

## Queue item

- `JUDGE-QUEUE/items/USBIP-YL-reply.json` (kind `mail-reply`), planned files in `planned/`:
  `reply-USBIP-YL.txt` (hsend.py format), `recipients.txt`, `hsend-command.txt`.

## Tracker

- Published: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c1c13a36af684902feb11cc278d31f62ff0a1c72/proofs/linux__usbip__vhci-iso-in-replies/README.md (README with a "Correction to our RFC v2 2/4" section, review, gaps, all 150 run
  logs, harness, build logs).
- Proposed edits for the orchestrator (lanes may not push other tracker files): `proposed-tracker-edits/`
  adds `patches/verified/linux-usbip-v2/README.md` (correction next to the RFC files) and a manifest row note
  (`manifest-row.diff`, which also drops the stale "not on lore yet").

## Test environment

- Kernel torvalds/linux `09a36f3815fa` (Yongjin's base), KASAN, UBSAN, usbmon, kprobe events; five module sets for
  one kernel image (vmlinux sha256 `5e0566c9...`); revert builds byte-identical to mainline. QEMU 8.2.2/KVM guests
  on a 32-vCPU AWS host (KSM on at the host; not relevant to these functional tests). 150 runs = 10 cases x 5 builds
  x 3. A first pass had one harness-caused failure (fake microphone slower than real time); fixed before the
  published pass (`matrix-pass1.out`, README "Not covered").
- Model: every step ran on anthropic/claude-opus-5-5; the refusal fallback never triggered (session file has one
  `model_change`, the initial one).

## Cleanup

- aws4: work dir `/srv/e2e/usbip-yl` removed (kernel tree, module sets, images, run logs); no QEMU guest or fake
  server left running. The published proof keeps all 150 second-pass runs.
- aws4 nested lab and perf2bm: throwaway qubes `e2e-usbipyl-be` and `e2e-usbipyl-fe` removed (`qvm-check`:
  non-existent), their leftover dom0 menu files deleted (0 left on both hosts), the dom0 lane dirs removed, menu
  watchers stopped. No system qube, dom0 package or global pref was changed.
- Accidental loss, reported here: the detailed logs of the superseded first matrix pass (6.2 MB) were deleted
  by mistake during cleanup. A `du` line went into the tar stream meant to copy them, the copy failed, and the
  same step removed the directory. Their one-line-per-run summary `matrix-pass1.out` survives (published). No
  claim rests on them; the first-pass audio failure they showed is explained in the README and did not recur
  in 15 normal-audio runs of the second pass.
- Lane-internal logs: `logs/nested-lab/` (failed nested-lab attempts).
