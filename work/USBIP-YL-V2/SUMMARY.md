# USBIP-YL-V2: Yongjin Lee's [PATCH v2] tested, queued reply rewritten for v2 (14 Dec 2026)

Status: done (12:25 UTC). Nothing was posted, pushed or mailed.

Yongjin Lee's v2, "usbip: vhci: validate ISO responses before updating URB frames" (linux-usb, 14 Dec 11:32 UTC,
Message-ID `<e333df0b57457e02c7f10eeebba789d8f6556117.1797247263.git.contact@marulee.dev>`, patchwork 15088834),
passes every case of the USBIP-YL harness. It also closes the one path that USBIP-YL found open in v1. A UAC1 capture
reply with frame 0 at offset 100 of a 100-byte buffer, 4 bytes, used to be rejected but given back with the server's
descriptor, so snd-usb-audio read past the buffer. v2 rejects that reply before it touches the URB and gives every
frame back as -EPROTO at its submitted offset with length 0. There was no KASAN report in 6 of 6 runs (3 KVM, 3 TCG).
The queued reply now answers v2, and its proof folder is ready for publishing.

## Results: mainline `09a36f3815fa` vs mainline + v2

KVM pass on aws4: the same host and settings as the v1 run, 3 runs per case and build, 60 runs.

| Case | Mainline | With v2 |
|---|---|---|
| UVC reply, frame 0 at offset 4097 (1024-byte buffer) | decoder at +4097 3/3, KASAN 2/3 | -EPROTO 3/3, frames `-71:0:0 -71:512:0`, fresh attach 5/5 frames 3/3, KASAN 0/3 |
| UVC reply, frame 1 at offset 4097 | decoder at +4097 3/3, `pad_iso: bad dst` 3/3 | same as frame 0 |
| UAC1 reply, frame 0 at offset 100 of a 100-byte buffer (v1's open path) | KASAN in `retire_capture_urb()` 3/3 | -EPROTO 3/3, frame `-71:0:0`, KASAN 0/3 |
| SG ISO IN, no padding (Yongjin's request) | status 0, 64 bytes 3/3 | status 0, 64 bytes 3/3 |
| SG ISO IN reply at offset 4097 | status 0, 64 bytes (not checked) | status -71, 0 bytes 3/3 |
| UVC streaming, 40 frames, full and short packets | 40/40 intact | 40/40 intact |
| UVC 4-byte packet in frame 0 / frame 1 (controls) | accepted, 11/12 frames (the injected frame) | same |
| UAC1 capture, normal / 4-byte packet control | continuous | continuous |

The TCG pass on aws2 (80 runs: 60 plus a repeated slot plus 20 extra audio runs) gives the same result for every
malformed reply and every normal case. Full tables are in `results.md`; the proof README is
`proof-for-publish/linux__usbip__vhci-iso-in-replies-v2/README.md`.

Mechanical checks: `git am` applies cleanly to `09a36f3815fa`, and the `W=1` build of `usbip_common.o` and `vhci_rx.o`
is clean. `checkpatch --strict` gives 1 warning ("Unknown commit id '04679b3489e0'"), a shallow-clone artifact
that v1 had too.

## Deliverables

- `reply-v2.txt`: plain text, In-Reply-To the v2 Message-ID, References v1 then v2, his To/Cc kept minus our
  address. It says our RFC v2 2/4 has the regression he found and that his patch should replace it, then gives
  only results run on v2. It is 80 visible words by the description skill's D6 counter, has one link and no
  tags, and keeps lines under 72 columns. **It contains the token `PUBLISH_SHA`**, which the judge replaces with
  the tracker commit after publishing the proof folder.
- `planned/recipients.txt`, `planned/hsend-command.txt` (dry run first).
- `JUDGE-QUEUE/items/USBIP-YL-reply.json` rewritten: target is the v2 Message-ID, `planned` starts with
  `reply-v2.txt`, `not_before` is 12:32Z (an hour after his post), and the notes give the publish step. The v1
  text in `USBIP-YL/planned/` is superseded and must not be sent. At 11:50 UTC I set a temporary hold on the
  item (`not_before` 14:30Z), so the stale v1 text couldn't go out while I worked; the rewritten item replaces
  that hold.
- `proof-for-publish/linux__usbip__vhci-iso-in-replies-v2/` (20 MB, all text). It holds the README, the KVM and
  TCG summaries and results, 140 run logs plus 1 failed run, the harness and its diff from the v1 proof, the
  kernel-build logs and the v2 mbox. Host names are scrubbed, and a scan for host names, private IPs and tokens is
  clean. Publish it as `proofs/linux__usbip__vhci-iso-in-replies-v2/`: its README links
  `../linux__usbip__vhci-iso-in-replies/`.
- `results.md` (both tables and notes), `logs/` (build, W=1, checkpatch, matrix outputs, summaries, the
  sashiko-bot review of v2).

## Decisions and why

- Hosts. At 11:43-11:55 UTC aws3, aws4 and e2e1 all answered CAPACITY WAIT, so the first pass ran on aws2 under
  QEMU TCG (no KVM there), with the guest's wait limits doubled. When aws4 answered CAPACITY OK at 12:09, I
  re-checked inside the run script and ran the KVM pass there with the v1 settings. That pass is the main table,
  directly comparable with the v1 proof, whose mainline numbers it reproduces (frame 0 KASAN 2/3, UAC1 KASAN 3/3).
- The reply stays within D5.1 (decision first, at most 80 words, one reference). Tables, caveats and the
  untested items live in the linked README.
- These are left out of the reply on purpose. Points v2 already fixes: our v1 error-path finding, which was never
  sent. The four sashiko-bot points on v2, which are already on the list; our harness covers none of them, and the
  reply contradicts none. The unrelated use-after-free below, which is non-security and not in his patch, and
  non-security submissions are stopped.
- AI disclosure is one line in the same form as our earlier linux-usb mails ("... prepared with an AI coding
  assistant.").
- Greg Kroah-Hartman's "Again, no, please stop." (13 Dec) was about our anonymous RFC series. This reply sends no
  patch and nothing already on the list, and answers a report Yongjin addressed to us (we're Cc'd on v2). My
  recommendation: send it once.
- I didn't re-run the real Qubes OS proxy path (optional in the brief). v2 changes only isochronous handling (its
  new code returns early for other transfer types), and the v1 lane's proxy-path check carries only control and
  bulk transfers (dummy_hcd), so it wouldn't exercise v2.

## Not covered

ISO OUT, multi-frame SG replies (the bot's [Medium] point), replies that shrink `number_of_packets` (the bot's
[High] point, whose example consumer is usx2y), real USB hardware, and isochronous traffic through the Qubes proxy.

## Unrelated findings for the orchestrator

- **Unconfirmed lead, non-security as it stands.** KASAN reports a slab-use-after-free in `vhci_urb_dequeue()`
  when uvcvideo or snd-usb-audio stops streaming (`usb_poison_urb()` calling `usb_hcd_unlink_urb()`). The object
  is a 64-byte allocation from `vhci_urb_enqueue()` that the vhci_rx thread freed. It appeared in 4 of 40 mainline
  and 2 of 40 v2 runs under TCG, and 0 of 60 under KVM. It looks like the race between `vhci_urb_dequeue()`, which
  reads `urb->hcpriv` under `vhci->lock`, and `pickup_urb_and_free_priv()`, which frees it under
  `vdev->priv_lock`. Our 12 Dec RFC 0/4 proof doesn't mention it. In Qubes terms the effect stays in the client
  qube's kernel at stream stop; whether a compromised sys-usb could time replies to widen the window wasn't
  tested. It's a candidate for a tracker note, not a submission. Traces are in `proof-for-publish/.../runs-tcg/`:
  base `uvc-ctl-f0` r2, base `uac-bad-end` r2 and r3, base `uac-normal` r5, yl-v2 `uvc-normal` r1, yl-v2
  `uac-normal` r4.
- Yongjin also posted "[PATCH v2] usbip: stub: reject ISO frames outside the transfer buffer" (13 Dec 19:40 UTC,
  patchwork). That is the server-side counterpart of v2 and covers the v1 lane's gap 6 (usbip-host). Anyone
  verifying gap 6 should test his patch rather than write our own.

## Test environment

- Kernel torvalds/linux `09a36f3815fa`, built on aws2 with the v1 run's `.config` (byte-identical after
  `olddefconfig`): generic inline KASAN, UBSAN, usbmon, kprobes. The mainline usbip modules are byte-identical to
  the v1 run's (md5 `1c0871b8` usbip-core, `6545cade` usbip-host, `8d7ea2d9` vhci-hcd). With v2: usbip-core
  `07ef708d`, vhci-hcd `b8c16674`.
- KVM pass: aws4, QEMU 8.2.2, 2 vCPUs and 2 GiB per guest, 3 guests at a time, 12:10-12:17 UTC. KSM is on at
  the host, which doesn't matter for these functional tests.
- TCG pass: aws2, QEMU 8.2.2 TCG, the same guests, nice 10, 11:58-12:12 UTC, KSM on. One guest panicked at boot
  (int3 trap in the scheduler, no module loaded yet, a TCG problem). It is kept in `failed-tcg/`, and its slot
  was re-run clean. One v2 run of the UAC1 control counted 97 audio breaks. That didn't recur in 7 more TCG or
  3 KVM runs per build, and v2 accepts that reply exactly as mainline does.
- Session model: anthropic/claude-opus-5-5 (PI_MODEL); no refusal fallback was seen.

## Cleanup

aws4: `/srv/e2e/usbip-yl-v2` removed, no guest left. aws2: no guest, server or runner left; the kernel tree
(3.3 GB) and the transfer kit are deleted, and 122 MB of scratch remain under `/srv/lanes/USBIP-YL-V2`. Watchers
stopped. No shared lab, dom0, bare-metal host or system qube was touched.
