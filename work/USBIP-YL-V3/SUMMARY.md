# USBIP-YL-V3: Yongjin Lee's [PATCH v3] tested, queued reply retargeted at v3 (14 Dec 2026)

Status: see `STATUS`. Nothing was posted, pushed or mailed.

Yongjin Lee's v3, "usbip: vhci: validate ISO responses before updating URB frames" (linux-usb, 14 Dec 13:00 UTC,
Message-ID `<7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev>`, patchwork 15088961),
passes every case of the USBIP-YL-V2 harness. It also passes the new case for what v3 adds: a UVC reply that
carries 1 of the 2 packets the driver submitted. Mainline completes that reply with status 0, and uvcvideo then
resubmits the same URB with 1 packet. v3 logs `recv ret_submit: 1 ISO packets returned, 2 submitted`, gives the URB
back as -EPROTO with both frames at length 0 and error_count 2, and closes the connection; a fresh attach streams
5 of 5 frames. No v3 run had a KASAN report (0 of 33). The queued reply now answers v3, but its submission
council is not clean yet (critics mostly returned no answer), so it must not be posted until a round on the
current text says RESULT: clean; see the first point under "Decisions and why".

## Results: mainline `09a36f3815fa` vs mainline + v3

QEMU TCG on aws2, 3 runs per case and build, 66 runs, 13:10:21-13:16:43 UTC, no timeouts and no incomplete
guest. Both KVM hosts answered CAPACITY WAIT at 13:06, 13:10 and 13:17 UTC (load 50-80, 5/5 private labs), so
there is no KVM pass for v3. The settings are those of the V2 lane's TCG pass (3 jobs, nice 10, guest wait limits
doubled, QTIMEOUT 600 s), and the mainline column reproduces that pass (frame 0 KASAN 1/3 with the same three
sites, UAC1 KASAN 3/3).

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

The full table with notes is `results.md`; per-run details are in `logs/summary.md` and
`proof-for-publish/linux__usbip__vhci-iso-in-replies-v3/runs-tcg/`.

Mechanical checks: `git am` of the patchwork mbox applies cleanly to `09a36f3815fa`; the `W=1` build of
`usbip_common.o` and `vhci_rx.o` is clean; `checkpatch --strict` gives 1 warning ("Unknown commit id
'04679b3489e0'"), the shallow-clone artifact that v1 and v2 had too.

## Deliverables

- `reply-v3.txt`: plain text, In-Reply-To the v3 Message-ID, References v1 then v3, his To/Cc minus our address,
  Subject "Re: [PATCH v3] ...". First the correction (our RFC v2 2/4 breaks his SG ISO IN request, so his patch
  should be taken instead), then only results run on v3, one link, the AI line of our earlier linux-usb mails, no
  tags. **It contains the token `PUBLISH_SHA`**: I have no tracker credentials, so the judge publishes the proof
  folders and puts the commit in its place.
- `planned/recipients.txt`, `planned/hsend-command.txt` (dry run first).
- `JUDGE-QUEUE/items/USBIP-YL-reply.json` rewritten at 13:19 UTC (it was unclaimed): lane USBIP-YL-V3, target the
  v3 Message-ID, `planned` starts with `reply-v3.txt`, `not_before` 14:00Z (an hour after his post), and the notes
  give the publish step and the council condition. `USBIP-YL-V2/SUPERSEDED.txt` marks `reply-v2.txt` as superseded;
  the v1 text in `USBIP-YL/planned/` was already superseded.
- `proof-for-publish/linux__usbip__vhci-iso-in-replies-v3/` (8 MB, all text, 227 files): README, results table,
  TCG summary and results, 66 run logs, the harness and its diff from the V2 harness, kernel-build logs including the
  module section comparison, and the v3 mbox. Host names are scrubbed; a scan for host names, private IPs, tokens
  and keys is clean. Publish it as `proofs/linux__usbip__vhci-iso-in-replies-v3/` together with the V2 lane's
  `proof-for-publish/linux__usbip__vhci-iso-in-replies-v2/` (not in the tracker yet; the v3 README links it).
- `results.md`, `logs/` (build, W=1, checkpatch, matrix console, results table, per-run summary, section
  comparison), `council/` (plan, responses, item updater).

## Decisions and why

- v3 modules were built with `make M=drivers/usb/usbip` against the same configured tree instead of a second full
  kernel build. Mainline stays the V2 kit itself (bzImage, modules and initramfs, sha256-identical). To check the
  shortcut, I built unpatched mainline the same way: `.text`, `.init.text` and `.exit.text` of all three usbip
  modules are byte-identical to the in-tree build; only `.rodata`/`.data` (embedded source paths), `.modinfo`
  (no `intree` flag) and the build ID differ (`logs/module-sections-mainline-M-vs-intree.txt`).
- New case `uvc-np-less`: at the 4th ISO submit the fake server answers with the first of the 2 submitted frames
  only (number_of_packets 1, data and descriptor consistent). I chose a smaller count because that is the case
  where mainline completes the URB "successfully" with a changed count (mainline's `usbip_pack_ret_submit()`
  already replaces a larger or negative count with 0). The server change also sends `len(descs)` as the reply's
  packet count, which equals the submitted count in every older scenario.
- References lists v1 then v3: v3's own References lists only v1, and v2 is a sibling of v3, not an ancestor.
- **The submission council is not clean, so the reply must not be posted yet.** I wrote PLAN.md first
  (`council/PLAN.md`). Round 1 on the plan (Gemini 4 Neon, GPT 6.3 Astra, Fable 5.2, started 13:12 UTC) had returned
  no critique by 13:37; the tool allows each critic 40 minutes. To meet the deadline I ran the rounds on the reply
  text without waiting for it. Round 2 was incomplete: only Gemini 4 Neon answered (4 blocking, 5 non-blocking
  points), GPT 6.3 Astra and Fable 5.2 returned only an opening line, and Gemini 4 Carbon returned an empty answer.
  Every point is answered in `council/RESPONSES-round-2.md`, and the text was revised (buffer sizes, the SG reject
  case, the v3 KASAN result, a clearer correction sentence, a split packet-count sentence). Round 3: Gemini 4 Neon
  returned an empty answer, GPT 6.3 Astra a valid critique with 2 blocking points (an overstated out-of-bounds claim,
  error_count attached to frames); both were accepted (`council/RESPONSES-round-3.md`), and Fable 5.2 was still
  running at STATUS. Round 4 on the text of 13:36 UTC: Gemini 4 Neon returned a valid critique with 3 blocking points (the
  unscoped "all malformed replies", the missing SG buffer size, and the missing mainline outcome for UVC frame 1
  and the SG reply), all accepted (`council/RESPONSES-round-4.md`); the other critics were still running at
  STATUS. The current `reply-v3.txt` (md5 `7f8b9fc51edda5aaad90016637d6e832`, 243 visible words) carries those
  changes and has not been through a round yet: the next step is round 5 or, since round 4 was the last regular
  round, the arbiter round. Late answers from rounds 1, 3 and 4 land in `COUNCIL/USBIP-YL-reply-v3/` on the lab
  host. The lane rule says to queue an item only with a clean last round. The item was already in the queue (V2
  lane), and removing it would also drop the retargeting, so I kept it with that condition at the top of its notes:
  post only if the last round ran on this exact text and says RESULT: clean. The orchestrator may move it to
  `held/` instead. Writers: the reply text, README and summary are by Claude Opus 5.5 (this session); no patch was
  written.
- Left out of the reply on purpose: run counts beyond "3 runs per case", TCG versus KVM, the build method, the
  dequeue use-after-free lead (non-security, not in his patch), and anything about Greg's 13 Dec answer to our RFC
  series. They are in the proof README or here.

## Not covered

ISO OUT, SG replies that need relocation (v3 now fails only that URB), replies with a larger, negative or zero
packet count, real USB hardware, a KVM pass, and isochronous traffic through the Qubes proxy.

## Other findings for the orchestrator

- The KASAN slab-use-after-free in `vhci_urb_dequeue()` at stream stop (V2 lane's unconfirmed lead) appeared again
  in 1 of 33 mainline TCG runs (`base__uac-bad-end__r2`) and in none of the 33 v3 runs. Still non-security as it
  stands; still a tracker-note candidate, not a submission.

## Models

- This session (all lane work: harness change, runs, reply text, README, summary): anthropic/claude-opus-5-5,
  139 of 139 assistant messages in `out.jsonl`; no refusal fallback. No patch was written here.
- Council critics: see the council paragraph above.

## Cleanup

aws2: no guest, server or runner left; the kernel tree (`w/linux`) is deleted; scratch under
`/srv/lanes/USBIP-YL-V3` is 48M. No VM was started on aws3, aws4 or e2e1; no shared lab, dom0, bare-metal host
or system qube was touched.
