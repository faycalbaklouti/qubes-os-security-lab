# Responses, council MAIL-YONGJIN-FABLE round 2 (mail), author anthropic/claude-fable-5-2

Round result: blocking (3 valid critiques, 3 blocking points; Claude Opus 5.5: ready after the non-blocking
changes). Artifact judged: yongjin-reply.txt, sha256 284a9429c5877c01... Every point is answered below; the
revised text is yongjin-reply.txt, sha256 84822722ab409c2b... (round 3 judges it). A mail has no diff, so in
place of `git diff --shortstat`: the author's own words before the disclosure went from 357 to 388, in 21
sentences. The growth has three sources the critics asked for: the SG test driver in the setup sentence,
the "pad_iso: bad dst" line and the run count in cases 2 and 3, and the SG request's own result on both
kernels. Outcomes: accepted (with the change), out of scope (recorded as its own item), rejected (with the
reason and its evidence).

## GPT 6.3 Astra, BLOCKING

1. The disclosure fails the mechanical check because it is wrapped over two lines. Accepted. The disclosure
   is now one physical line, exempt from the 72-column wrap like the URL. The skill's checker
   (`tools/style-check --kind mail --repo linux-usb`, with the spaCy detectors, which are installed now)
   exits 0 on the new text: 0 failures, 0 warnings.

## GPT 6.3 Astra, NON-BLOCKING

1. The long subject in the first sentence delays the correction. Accepted: "Your report on my RFC v2 2/4
   was right."
2. "your patch is the one to take" reads as a decision for the maintainers. Accepted: "I withdraw 2/4 and
   recommend your patch for the VHCI side." The withdrawal covers the whole of 2/4; the recommendation is
   limited to VHCI. Nothing asks for the series to be reconsidered or signed off.
3. The setup sentence carries the comparison, the environment and the repetitions. Accepted, split in
   three: "They compare mainline 09a36f3815fa with the same tree plus v3. Each case ran three times per
   kernel in a QEMU (TCG) guest with KASAN, against a scripted USB/IP server. Each result held in all three
   runs unless its entry gives a count."
4. "same pointer" in case 2 suggests identical pointer values. Accepted: both UVC entries say "uvcvideo got
   a pointer at buffer + 4097"; v3 keeps "as in case 1".
5. Case 3 relies on the default for its run count. Accepted: "in all 3 runs".
6. The SG result that matters for the withdrawal is buried in a list. Accepted: "The SG request from your
   report completed with status 0 and 64 bytes on both kernels. Normal UVC streaming and UAC1 capture
   worked as on mainline." The fresh attach stays in its own sentence.
7. "These runs cover only the replies above" leaves out the controls. Accepted: "All runs used ISO IN in
   QEMU. Not tested: ISO OUT, SG replies that need relocation, real USB hardware."
8. Threading, format and attribution. Agreed, unchanged: reply-all recipients, subject, v3 as parent,
   References v1 then v3, plain text, no salutation, no tag, one disclosure.

## Gemini 4 Neon, BLOCKING

1. Paragraph 2 names only uvcvideo and snd-usb-audio as the ISO consumers, but case 4 and the normal SG
   check use neither. Accepted: "The tests below cover it with uvcvideo and snd-usb-audio as the ISO
   consumers, plus a test driver that submits the SG request from your report." Evidence: the harness's
   isosg_test.c submits an ISO IN URB with a NULL transfer_buffer, two 32-byte SG entries and one 64-byte
   frame at offset 0; the linked page lists "his SG request device" beside the UVC camera and the UAC1
   microphone.
2. The connection sentence implies v3 kept the connection after cases 3 and 4, attaches "with v3" to "the
   connection", and repeats "with v3" in three sentences. Accepted: "With v3, KASAN reported nothing in any
   run. The UVC tests (cases 1, 2 and 5) also check recovery: vhci_hcd dropped the connection after the
   rejected reply, and a newly attached device streamed 5 of 5 frames." The sentence now says which tests
   check recovery and claims nothing about cases 3 and 4, because the linked page documents the dropped
   connection only for the UVC cases. "With v3" stands once in the paragraph.

## Gemini 4 Neon, NON-BLOCKING

1. "error_count 2" stood next to the per-frame field. Accepted: "URB -EPROTO with error_count 2, both frames
   -EPROTO, each frame's actual_length 0".
2. Subjects of 11 and 12 words. Accepted: paragraph 1 is "Your report on my RFC v2 2/4 was right. In a QEMU
   test, that patch also failed an ISO IN request that uses a scatterlist (SG) and needs no padding.
   Mainline completed it."; the closing sentence of the results paragraph is split in two with short
   subjects.
3. "a pointer 4097 bytes into the buffer" for an offset past a 1024-byte buffer. Accepted: "a pointer at
   buffer + 4097".
4. Case 4 not parallel, comparison order reversed, "v3" three times in a row in paragraph 2. Accepted:
   "status 0, 64 bytes" and "status -EPROTO, 0 bytes"; mainline comes first ("mainline 09a36f3815fa with the
   same tree plus v3"); the second sentence refers to v3 with "it".
5. "the replies above" is narrower than what the paragraph before reports. Accepted: "All runs used ISO IN
   in QEMU."

## Claude Opus 5.5, BLOCKING

None.

## Claude Opus 5.5, NON-BLOCKING

1. "fails here too" can be read as "with v3", in the present tense for one run. Accepted: "In a QEMU test,
   that patch also failed ... Mainline completed it."
2. The ISO consumers clause goes past the evidence for case 4. Accepted, see Gemini blocking 1.
3. Misplaced "with v3" in the connection sentence. Accepted, see Gemini blocking 2.
4. "cover only the replies above" contradicts the normal runs just reported. Accepted: "All runs used ISO IN
   in QEMU."
5. "scatterlist" and "SG" are not linked. Accepted: "uses a scatterlist (SG)".
6. Case 2 dropped the "pad_iso: bad dst" line, the one observable that tells it from case 1 on mainline.
   Accepted: `mainline: "pad_iso: bad dst" logged, uvcvideo got a pointer at buffer + 4097, no KASAN report`.
7. The disclosure lists round-1 critics only, and the Astra model is called "GPT 6.2 Astra" in a category
   list. Accepted for the reviewers, rejected for the version. The same three models returned valid
   critiques in rounds 1 and 2; each critic session ran on its configured model with no refusal fallback
   (session transcripts, every assistant message: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon,
   anthropic/claude-opus-5-5). The version in the line is the one in those records and in the council tool's
   pool, `openai/gpt-6.3-astra`; "GPT 6.2 Astra" is the wording of another routing category, not of the
   model that reviewed this text. If another critic answers in a later round, the line changes and the text
   goes through one more round.
8. Length against completeness: keep the five entries, add no dequeue report, control rows or usbmon lines.
   Agreed, unchanged.

## Mechanical check of the revised text

`verify/check-yongjin.sh`: own lines at most 70 columns apart from the URL and the disclosure line, ASCII
body, headers as planned, `hsend.py --dry-run` builds the same body with the same threading headers; the
link answers 200 (curl, 14 Dec 15:46 UTC); `style-check --kind mail --repo linux-usb`: 0 failures, 0 warnings. One low-level prompt
remains and stays as it is: "were not repeated" (agentless passive) repeats the wording of his own notes
and avoids pointing at him.
