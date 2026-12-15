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
# Responses, council USBIP-YL-reply-v3 round 2 (mail, reply-v3.txt draft of 13:18 UTC)

Round result: incomplete. Only ai-gateway/gemini/gemini-4-neon returned a critique. openai/gpt-6.3-astra and
anthropic/claude-fable-5-2 returned only an opening line with no sections (no points to answer), and
ai-gateway/gemini/gemini-4-carbon returned an empty answer after 14 s. Round 3 re-runs the council on the revised text.

## Gemini 4 Neon, BLOCKING

1. PUBLISH_SHA placeholder and D6 9a. Rejected as a text change, accepted as a send condition. I have no tracker
   credentials, so the judge publishes the proof folders and replaces PUBLISH_SHA before sending (queue item
   `proof` and `notes`; the brief allows the placeholder). Every figure in the revised text is on the linked
   README: the base 09a36f3815fa ("How it was run"), 3 runs per case ("Results"), each UVC/UAC1/SG outcome (table
   rows), the 1-of-2 packet case (paragraph 2 and the table row), and the vhci disconnect with fresh attach (a new
   note added to the README for all three malformed UVC cases).
2. Incomplete test descriptions, missing SG reject case, no KASAN result. Accepted: the text now gives the buffer
   sizes ("offset 4097 of a 1024-byte buffer", "a 4-byte UAC1 frame at offset 100 of a 100-byte buffer"), adds the
   SG ISO IN reply at offset 4097 (table: mainline status 0, 64 bytes; v3 status -71, 0 bytes; usbmon `-71:0:0`),
   and states "v3 had no KASAN report" (0 of 33 v3 runs). The out-of-bounds statement is limited to the UVC and
   UAC1 replies, because mainline shows no out-of-bounds read for the SG reply.
3. Ambiguous "on v1" and passive "should be taken". Accepted in part: the sentence is now "Our RFC v2 2/4 breaks
   your SG ISO IN request, as you reported, so we withdraw our 2/4 in favour of your patch." I did not adopt "as you
   pointed out in your v1": his v1 commit message mentions our RFC v2 2/4 but not the SG breakage; the V1 lane
   records the report as a mail he addressed to us. I kept "your SG ISO IN request" instead of "unpadded SG ISO IN
   requests" because we tested exactly his request, not the class.
4. Centre-embedded clause, "comes back", "every frame". Accepted: split into "When a UVC reply returns 1 of the 2
   submitted packets, mainline completes the URB with status 0 and uvcvideo resubmits it with 1 packet." and "With
   v3 the URB and both frames fail with -EPROTO and error_count 2." I wrote "uvcvideo resubmits it" rather than
   "mainline ... resubmits it", because the driver resubmits the URB, not vhci_hcd.

## Gemini 4 Neon, NON-BLOCKING

1. Disconnect scope. Accepted: "In all three bad UVC cases, vhci drops the connection and a fresh attach streams
   normally." (table: fresh attach 5/5 frames 3/3 in the frame 0, frame 1 and packet-count rows; serial logs show
   "first device removed after the error"). README note added.
2. Opening of the test sentence. Accepted: "We tested v3 against mainline 09a36f3815fa in a KASAN guest with a fake
   USB/IP server, 3 runs per case."
3. Lexical drift in the last result sentence. Accepted: "Normal UVC streaming, UAC1 capture and your SG request
   still work."
4. Bare URL. Accepted: "Logs and harness:" on the line above.
5. Repeated To:/Cc: lines and a long References: line. Rejected for the text: `recipients.txt` and the header block
   are the plan for the judge, as in the V1 and V2 items; the send goes through `planned/hsend-command.txt`, which
   passes each address as an option and the References IDs as separate arguments, and hsend.py builds the headers.
# Responses, council USBIP-YL-reply-v3 round 3 (mail, reply-v3.txt revision of 13:28 UTC)

State when answered (13:37 UTC): ai-gateway/gemini/gemini-4-neon returned an empty answer; openai/gpt-6.3-astra
returned a valid critique (2 blocking, 6 non-blocking); anthropic/claude-fable-5-2 and any spare critic were still
running. Points that land after this file are open for the judge (see SUMMARY.md).

## GPT 6.3 Astra, BLOCKING

1. "Mainline reads out of bounds on the UVC and UAC1 replies" overstates what was observed. Accepted. The text now
   says what KASAN reported: "On mainline, KASAN reported out-of-bounds reads for UVC frame 0 (1 of 3 runs) and
   UAC1 (3 of 3). No v3 run produced a KASAN report." (README table: frame 0 KASAN 1/3, UAC1 KASAN 3/3, every v3
   row KASAN 0/3.) Frame 1 is not named, since mainline gave it no KASAN report.
2. "the URB and both frames fail with -EPROTO and error_count 2" gives frames an error_count. Accepted: "With v3
   the URB completes with -EPROTO and error_count 2, and both frames report -EPROTO with length 0." (usbmon
   `-71:1:0:2 2 -71:0:0 -71:512:0`.)

## GPT 6.3 Astra, NON-BLOCKING

1. Replace "Hi Yongjin," with a quotation. Rejected: the reply answers the whole patch, not one hunk, so a quote
   adds nothing; a plain salutation is normal on linux-usb and the reply does not top-post over quoted text.
2. Lead with the withdrawal in two sentences. Rejected: the brief makes the correction one sentence, and both critics
   accepted its content; the sentence already ends on the decision ("so we withdraw our 2/4 in favour of your
   patch").
3. The case list sits before the verb (S2). Accepted in part: the verb now comes first ("On v3, all malformed
   replies fail with -EPROTO and zero-length frames:") and the list follows. I kept the offsets and buffer sizes,
   which round 2's critic asked for, because a reader can't judge "malformed" without them.
4. Recovery and SG wording. Accepted: "vhci drops the connection, and a reattached device streams normally" and
   "your unpadded SG request". uvcvideo stays the resubmitting driver.
5. PUBLISH_SHA. Agreed: a send step for the judge (publish, substitute, then check D6 9a against the README).
6. Keep the disclosure line, no trailers. Agreed, unchanged.

CHOICE (GPT): withdraw our 2/4 in favour of his v3. Same as the plan.

## Gemini 4 Neon

Empty answer (1 byte); no points.
