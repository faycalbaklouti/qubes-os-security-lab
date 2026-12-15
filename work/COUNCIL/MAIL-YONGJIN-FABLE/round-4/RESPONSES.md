# Responses, council MAIL-YONGJIN-FABLE round 4 (mail), author anthropic/claude-fable-5-2

Round result: clean (3 valid critiques, 0 blocking points). All three critics say "ready after the
non-blocking changes". Artifact judged: yongjin-reply.txt, sha256
fc65f4e5d782e776841eacf4eb76c99836ac8752c568bb7ac86a854593825aa1.

This is the fourth and last regular round ("Stop when RESULT: clean, at most four rounds in all"), and it
is clean. The text is final: the queue item points at exactly the file this round judged. None of the
non-blocking points changes a fact in the mail. They are answered below and not applied, because any change
would need one more round, which the process doesn't have after a clean fourth round. If the judge edits the
text for its own reasons, the text then needs one more round; the last section lists the changes worth
taking along in that case. Outcomes: agreed (no change asked), not applied (with the reason and its
evidence).

## GPT 6.3 Astra, NON-BLOCKING

1. Threading and recipients: keep. Agreed, unchanged.
2. Opening and withdrawal: keep the concession first, the regression against mainline, the withdrawal of
   all of 2/4 and the recommendation limited to VHCI. Agreed, unchanged.
3. "the unpadded scatterlist (SG) ISO IN request you described" stacks modifiers; use a relative clause and
   a separate "Mainline completed it." Not applied. Round 3 asked for the opposite direction (Gemini and
   Opus: name it as the request from his report, and fold "Mainline completed it." into the sentence). The
   stack is close to his own term: his v1 message says "A no-padding ISO IN request using two SG entries and
   a NULL transfer_buffer". The fact is the same either way.
4. Keep the reference to his notes without the Raspberry Pi clause, "were not repeated", the base commit,
   QEMU TCG, KASAN, the scripted server, both consumers and the SG driver. Agreed, unchanged.
5. "Each result held in all three runs unless its entry gives a count" makes the reader tell run counts from
   packet and byte counts; and "five malformed ISO IN replies" should be "five kinds of". Not applied. The
   two entries that differ give their count as "in 1 of 3 runs" and "in all 3 runs", which is what "gives a
   count" points to, and the numbered list right below shows that "five" counts the cases. No result
   changes.
6. Keep the five numbered comparisons, mainline first, with the SG driver's observed offset. Agreed,
   unchanged.
7. "and the submitted offset 0 kept" is an awkward fragment; use "and the frame offset stayed at 0". Not
   applied. Same fact; "submitted" says whose value it is, and that is the property v3's message states
   ("preserved the submitted offset and length in the completion callback").
8. Keep the resubmission result, error_count with the URB, ISO frames apart from video frames, and recovery
   in cases 1, 2 and 5 only; don't imply that the original connection recovered. Agreed: the text says the
   connection was dropped and that "a newly attached device then streamed 5 of 5 video frames".
9. Keep the normal SG completion apart from streaming and capture, and the limits. Agreed, unchanged.
10. Keep plain text, no fold, no salutation, no patch, no tag, no public harness link, one disclosure.
    Agreed, unchanged.

## Gemini 4 Neon, NON-BLOCKING

1. "unpadded" before "request" can be misread, because padding concerns the reply data; and the noun stack.
   Not applied, see GPT 3: "no-padding ISO IN request" is the wording of his own v1 message, so he will
   read it as meant.
2. Present tense in "The runs below compare ...", "They use ...", "a test driver submits ..." next to past
   tense for the same runs. Not applied. No fact depends on it. It is the first change to make if the text
   is touched again (Opus 4 asks the same).
3. The recovery sentences drop the v3 scope; the harness ran that check on mainline too. Not applied. "after
   the rejected reply" ties the sentence to v3: mainline rejected none of the five replies, as each mainline
   entry above shows (the published table has "connection kept 3/3" for case 5 on mainline). "worked as on
   mainline" has v3 as its subject from the paragraph's opening "With v3".

## Claude Opus 5.5, NON-BLOCKING

1. "available to maintainers on request" leaves Yongjin, the addressee, out of the offer; write "available
   on request". Not applied. The sentence follows the rule it comes from (security-bugs.rst: "maintainers
   might ask for it privately if they need it", "only maintainers need it") and the wording of round 3's
   blocking point, and the author of v3 has his own scripted peer and test driver (his notes). For the
   judge: if he asks for the logs or the harness, answer him off-list as well, with the tracker link; the
   link stays off the list.
2. Say how the pointer was seen ("seen with a kprobe"). Not applied. The value is measured (a kprobe on
   uvc_video_decode_start(), README "Results"), and his own report uses the same observable ("a kprobe
   recorded the first-frame UVC data pointer at the start of a 1024-byte URB plus 4097"). Worth adding if
   the text is touched again.
3. Name the architecture. Not applied. The build record confirms x86_64 (`arch/x86/boot/bzImage` in
   kernel-build/kernel-image-sha256.txt; `qemu-system-x86_64` in harness/run_matrix.py). The mail gives the
   commit, QEMU (TCG) and KASAN. Worth adding if the text is touched again.
4. Tense of "compare", "use", "submits". Not applied, see Gemini 2.
5. "There," is a weak link; use "In those cases,". Not applied: "There" follows directly on "In cases 1, 2
   and 5".
6. The disclosure line is 140 columns; leave it if the owner's rule stands. Left: the rule stands (one line
   with the steps and models; the skill's checker accepts model names only on that line).
7. Case 2, "KASAN reported nothing", against his own KASAN report for the second frame: no change, keep the
   pointer clause. Agreed: the entry keeps "uvcvideo got a pointer at buffer + 4097".

## If the text is ever edited before sending

These change no fact and were left out only because the round is clean and final. A judge who edits the
text anyway can take them along, and the edited text then needs one more council round: past tense in
paragraph 2 ("compared", "used", "submitted"); "(seen with a kprobe)" after the pointer in case 1; "x86_64"
before "QEMU (TCG) guest"; "available on request" without "to maintainers".

## Record

Critics with a valid critique in rounds 1 to 4: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; each critic
session ran on its configured model in every round (session transcripts, every assistant message), no
refusal fallback. The disclosure line of the mail names these three, so it matches the record.

Mechanical check of the final text (`verify/check-yongjin.sh`): own lines at most 70 columns apart from the
disclosure line, ASCII body, headers as planned, `hsend.py --dry-run` builds the same body with the same
threading headers; `style-check --kind mail --repo linux-usb` on the whole file and on the body as sent: 0
failures, 0 warnings.
