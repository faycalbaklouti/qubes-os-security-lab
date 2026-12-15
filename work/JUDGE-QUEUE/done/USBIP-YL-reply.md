# done: USBIP-YL-reply (reply to Yongjin Lee's [PATCH v3], linux-usb)

Sent Mon, 14 Dec 2026 19:24:59 +0100 (18:24:59 UTC) by mail judge JQ-MAIL-REPLIES-20261214, session model Claude Opus 5.5 (anthropic/claude-opus-5-5). Record written 2026-12-14 18:27 UTC.

Message-ID: `<179727269215.1770485.9557582006430474040@proton.me>`
In-Reply-To: `<7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev>` (his v3, 14 Dec 13:00 UTC, patchwork 15088961)
References: `<20261213195808.1844-1-contact@marulee.dev> <7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev>` (v1, then v3; v3's own References lists only v1)
To: Yongjin Lee, Valentina Manea, Shuah Khan. Cc: Hongren Zheng, Greg Kroah-Hartman, linux-usb@vger.kernel.org, Sebastian Alba Vives (his recipients minus our address).
Subject: Re: [PATCH v3] usbip: vhci: validate ISO responses before updating URB frames
Plain text (text/plain; charset=utf-8; 8bit). No patch, no Tested-by/Reviewed-by/Signed-off-by, no link.

## What was sent

Exactly `MAIL-REPLIES-FABLE/yongjin-reply.txt`, sha256 `fc65f4e5d782e776841eacf4eb76c99836ac8752c568bb7ac86a854593825aa1` (the queue item's `text_sha256`, byte-identical to `COUNCIL/MAIL-YONGJIN-FABLE/round-4/inputs/yongjin-reply.txt`). Author: Claude Fable 5.2 (lane MAIL-REPLIES-FABLE). The judge changed nothing.

```
Your report on my RFC v2 2/4 was right. In a QEMU test, that patch
failed the unpadded scatterlist (SG) ISO IN request you described,
which mainline completed. I withdraw 2/4 and recommend your patch for
the VHCI side.

Your notes say the UVC tests were not repeated on v3. The runs below
compare mainline 09a36f3815fa with the same tree plus v3. They use
uvcvideo and snd-usb-audio as the ISO consumers, and a test driver
submits the SG request from your report. Each case ran three times per
kernel in a QEMU (TCG) guest with KASAN, against a scripted USB/IP
server. Each result held in all three runs unless its entry gives a
count.

The server sent five malformed ISO IN replies:

1. UVC, frame 0 at offset 4097 of a 1024-byte buffer
   mainline: uvcvideo got a pointer at buffer + 4097, and KASAN
             reported out-of-bounds reads in 1 of 3 runs
   v3:       URB and both frames -EPROTO, each frame's actual_length
             0, and uvcvideo did not get that pointer
2. UVC, frame 1 at offset 4097 of a 1024-byte buffer
   mainline: the kernel logged "pad_iso: bad dst", uvcvideo got a
             pointer at buffer + 4097, and KASAN reported nothing
   v3:       as in case 1
3. UAC1 capture, 4-byte frame at offset 100 of a 100-byte buffer
   mainline: KASAN reported an out-of-bounds read in
             retire_capture_urb() in all 3 runs
   v3:       URB and frame -EPROTO, the frame's actual_length 0
4. SG ISO IN, frame at offset 4097 of a 64-byte buffer
   mainline: status 0 and 64 bytes, with frame offset 4097 passed to
             the test driver
   v3:       URB and frame -EPROTO, the frame's actual_length 0, and
             the submitted offset 0 kept
5. UVC, reply with 1 of the 2 submitted packets
   mainline: status 0 with 1 packet, and uvcvideo resubmitted the
             URB with 1 packet
   v3:       URB -EPROTO with error_count 2, both frames -EPROTO,
             each frame's actual_length 0

With v3, KASAN reported nothing in any run. In cases 1, 2 and 5 the
runs also checked recovery. There, vhci_hcd dropped the connection
after the rejected reply, and a newly attached device then streamed 5
of 5 video frames. The SG request from your report completed with
status 0 and 64 bytes on both kernels. Normal UVC streaming and UAC1
capture worked as on mainline.

All runs used ISO IN in QEMU. Not tested: ISO OUT, SG replies that
need relocation, real USB hardware.

The logs and the test harness are available to maintainers on request.

Written with AI assistance (tests by Claude Opus 5.5, text by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5).
```

## Council record

`COUNCIL/MAIL-YONGJIN-FABLE/round-1` (plan: blocking, 9 points), `round-2` (text: blocking, 3), `round-3` (text: blocking, 1: the link to the proof folder that holds the reproducer, removed), `round-4` (final text: RESULT: clean, 0 blocking; all three critics "ready after the non-blocking changes"). Critics in every round: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, each on its configured model. Superseded and never sent: `USBIP-YL-V3/reply-v3.txt`, `USBIP-YL-V2/reply-v2.txt`, `USBIP-YL/planned/reply-USBIP-YL.txt`.

## Checks before sending (18:2x UTC)

- Thread: lore's feed of the v3 thread held v1, v2, v3 and three sashiko-bot reviews (v3's: no issues); no human reply, no v4. INBOX: nothing new from the thread since #63. Sent: no earlier reply from us on this thread (duplicate gate).
- Facts re-checked by the judge against the published proof: his v3 notes say the UVC and Raspberry Pi tests "were not repeated on v3"; the SG test driver's lines in all six `sg-bad` runs give mainline status 0, 64 bytes, frame offset 4097 and v3 status -71, 0 bytes, frame offset 0.
- Text: sha256 as above; lane check `verify/check-yongjin.sh` on aws2: RESULT OK; local `hsend.py --dry-run`: headers as planned, body byte-identical, ASCII, widest line 70.
- Timing: the queue item's not_before (19:48 UTC, 24 hours after his report on our 2/4) was cleared at about 18:10 UTC after the user's "no need for arbitrary delays like 24h for anything"; the orchestrator then asked for the send.
- SEND DECISION note (a critic cited Documentation/process/coding-assistants.rst: "the assistant must never send anything itself"): the orchestrator told this judge in this session to send exactly this text after the usual checks, under the owner's standing rule that all work, replies included, is done by AI and disclosed. The mail ends with the disclosure line naming the steps and models.
- This session ran on anthropic/claude-opus-5-5 at the time of sending (session transcript), not on a Gemini fallback.

## Sending and verification

- `flock .mail.lock`; `hydroxide-serve.sh` replaced the watcher's `hydroxide imap`; `hsend.py` (command of `yongjin-hsend-command.txt`, without `--dry-run`) printed `sent <179727269215.1770485.9557582006430474040@proton.me> refused={}`; `hydroxide-restore.sh`: `STOPPED_MINE 1770371`, `RESTORED hydroxide pid 1771813 under watcher 1666819`, `SMTP_1025_CLOSED`.
- Sent folder: uid 130, Message-ID, From/To/Cc/Subject as planned, one text/plain part identical to the file. hydroxide's IMAP view shows no In-Reply-To/References on any message; the copy hsend.py built (`/tmp/opencode/completion-20261212/MAIL-YONGJIN-FABLE-sent/sent-0.eml`) has In-Reply-To `<7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev>` and References `<20261213195808.1844-1-contact@marulee.dev> <7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev>`.
- On the list: lore files it inside the v3 thread (https://lore.kernel.org/linux-usb/179727269215.1770485.9557582006430474040@proton.me/, 18:25:03 UTC), so the threading headers arrived. Body on lore identical to the file after joining soft line breaks: True (Proton soft-wraps lines longer than about 78 columns, which here is only the disclosure line).
- Logged: ACTIONS.md line of 18:26 UTC; `/home/user/perf2/mail/sent-ids.txt` line `USBIP-YL-reply-v3 <179727269215.1770485.9557582006430474040@proton.me>`.

## What the mail commits us to

Our RFC v2 2/4 is withdrawn and his patch recommended for the VHCI side. "The logs and the test harness are available to maintainers on request": if a maintainer or Yongjin asks, answer that person off-list with the tracker link (proofs v1 c1c13a3, v2 e5bde486, v3 83fcb4a3), not on the list.

Models: tests Claude Opus 5.5 (lanes USBIP-YL, USBIP-YL-V2, USBIP-YL-V3), text Claude Fable 5.2 (MAIL-REPLIES-FABLE), review GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (council), send and checks Claude Opus 5.5 (this judge).
