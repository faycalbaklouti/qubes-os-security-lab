# PLAN: reply to Yongjin Lee's [PATCH v3] "usbip: vhci: validate ISO responses before updating URB frames"

Item: JUDGE-QUEUE USBIP-YL-reply, retargeted from v2 to v3. Text author: Claude Opus 5.5 (this lane's session model).

## Problem

Our queued reply answers v2, but Yongjin posted v3 on linux-usb at 13:00 UTC (Message-ID
<7ccbd919dc5e0d24a80668d021598fe6ba091c56.1797253098.git.contact@marulee.dev>). v3 also rejects an ISO reply
whose packet count differs from the submitted count. The reply must answer v3, keep its first point (our
anonymous [RFC PATCH v2 2/4] breaks his SG ISO IN request, so his patch should be taken instead of our 2/4),
and report only results that were run on v3.

## Facts and where they go (V visible, P proof folder only, X dropped)

- V: our RFC v2 2/4 breaks his SG ISO IN request; his patch should replace it (the correction we owe).
- V: v3 on mainline 09a36f3815fa, KASAN guest, fake USB/IP server, 3 runs per case: a UVC frame 0 or 1 at
  offset 4097 and a UAC1 frame at the end of its buffer fail with -EPROTO and zero-length frames, and the
  out-of-bounds reads that mainline shows under KASAN are gone.
- V: new case for v3: a UVC reply that carries 1 of the 2 submitted packets. Mainline completes it with
  status 0 and the URB is resubmitted with 1 packet. v3 gives it back as -EPROTO on both frames with
  error_count 2 and closes the connection, and a fresh attach streams normally.
- V: normal UVC and UAC1 capture and his SG request still work on v3.
- V: one link, the proof README (tables, logs, harness).
- P: QEMU TCG instead of KVM (both KVM hosts were full), v3 modules built out of tree against the same tree
  (code sections identical to the in-tree mainline build), run counts per case, controls, the harness diff.
- X: Sashiko's points on v2 (v3 answers them on the list), the unrelated dequeue use-after-free lead
  (non-security, not in his patch), anything about Greg's 13 Dec answer to our RFC series.

## Options

A. One short plain-text reply to v3: the correction, two or three result sentences, the link, the AI line.
   About 90 words.
B. A test report with a results table in the body. Rejected: replies on linux-usb are short plain text;
   the table lives behind the link.
C. Two mails, the correction on the v2 thread and the results on v3. Rejected: twice the mail for the same
   readers, and v3 supersedes v2.
D. Add a Tested-by. Rejected: our pseudonym must not go into tags, and the brief forbids it.

Maintainers' preference: Documentation/process/submitting-patches.rst and the list's practice favour short,
plain-text, on-topic replies without tags from anonymous senders. Greg asked us on 13 Dec to stop sending
anonymous patches; this mail sends no patch and answers a thread where Yongjin Cc'd us on v2 and v3.
Choice: A.

## Header decisions

- To: Yongjin Lee, Valentina Manea, Shuah Khan. Cc: Hongren Zheng, Greg Kroah-Hartman, linux-usb,
  Sebastian Alba Vives. That is his v3 To and Cc minus our own address, in the same layout as the v2 reply.
- In-Reply-To: the v3 Message-ID. References: <v1> <v3>. v3's own References lists only v1; v2 is a sibling
  of v3, not an ancestor, so listing it would suggest a wrong parent.
- Subject: Re: [PATCH v3] usbip: vhci: validate ISO responses before updating URB frames
- Last line as in our earlier linux-usb mails: "Reply and tests prepared with an AI coding assistant."
  No Tested-by, no Signed-off-by.
- The link carries the PUBLISH_SHA placeholder until the judge publishes the proof folder.
- not_before 14:00 UTC, an hour after his post.

## Open question for the critics

v3's notes say the UVC tests were not repeated on v3. Should the reply say that ours cover UVC on v3, or let
the results speak? Plan: let the results speak.
