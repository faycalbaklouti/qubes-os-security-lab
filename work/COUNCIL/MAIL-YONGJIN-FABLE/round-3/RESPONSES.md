# Responses, council MAIL-YONGJIN-FABLE round 3 (mail), author anthropic/claude-fable-5-2

Round result: blocking (3 valid critiques, 1 blocking point; Gemini 4 Neon and Claude Opus 5.5: ready after
the non-blocking changes). Artifact judged: yongjin-reply.txt, sha256 84822722ab409c2b... Every point is
answered below; the revised text is yongjin-reply.txt, sha256 fc65f4e5d782e776... (round 4 judges it). The
author's own words before the disclosure went from 388 to 414, in 21 sentences; the growth is the frame
fields of case 4, which a critic asked for, and the sentence that replaces the link. Outcomes: accepted
(with the change), out of scope (recorded as its own item), rejected (with the reason and its evidence).

## GPT 6.3 Astra, BLOCKING

1. "Logs and harness:" with the link points the public list at the reproducer. Accepted: the link is gone,
   and the mail says "The logs and the test harness are available to maintainers on request." Evidence:
   Documentation/process/security-bugs.rst (7.4-rc6): "do not publicly share a reproducer, as this could
   cause unintended harm; just mention that one is available and maintainers might ask for it privately if
   they need it", and "never post a reproducer or an exploit to a public list; only maintainers need it".
   The linked folder holds the scripted server that produces the out-of-bounds reads on mainline. The
   thread itself does the same: v3's notes end "The peer, the test driver and the logs are available on
   request."
   What follows from it:
   - Check 9 of D6 (every number appears on the page the text links) has no linked page to apply to. Each
     result in the mail is still backed by the proof folder (the README table for every case, and the raw
     logs for the frame fields of case 4); the folder stays in the tracker, and the queue item's `proof`
     field names it for the judge.
   - Recorded as its own item for the orchestrator (lane SUMMARY.md): the proof folder with the harness is
     public in the tracker under the owner's rule that everything is published, while the kernel's rule
     keeps reproducers off public lists. The mail now follows the kernel's rule on the kernel's list. If a
     maintainer asks for the logs or the harness, the judge answers that maintainer off-list.

## GPT 6.3 Astra, NON-BLOCKING

1. Threading and recipients. Agreed, unchanged.
2. Keep the concession, the observed SG regression, the comparison with mainline, the withdrawal of the
   whole 2/4 and the recommendation limited to VHCI. Agreed; the sentence about the regression changed for
   another point (Opus 1).
3. Keep "were not repeated". Agreed, unchanged.
4. Setup: the weak "it", and the three paths not kept apart. Accepted: "The runs below compare mainline
   09a36f3815fa with the same tree plus v3. They use uvcvideo and snd-usb-audio as the ISO consumers, and a
   test driver submits the SG request from your report."
5. Keep the five numbered entries, mainline first. Agreed, unchanged.
6. Keep per-frame actual_length only where the published table shows frame tuples, and the SG status and
   byte count alone. Rejected for case 4, because Opus's point 3 has the better evidence: "status 0, 64
   bytes" alone reads as a correct completion, and the defect is that the driver gets the frame with
   offset 4097. The mail no longer links the table, and the raw logs show the frame fields in all three
   runs on each kernel (evidence under Opus 3). The other entries are unchanged, the KASAN counts are as
   before, and the dequeue race stays out.
7. Recovery in the past tense and in its own sentence. Accepted: "In cases 1, 2 and 5 the runs also checked
   recovery. There, vhci_hcd dropped the connection after the rejected reply, and a newly attached device
   then streamed 5 of 5 video frames."
8. Limits and omitted detail. Agreed, unchanged.
9. Plain text, no salutation, no trailer, one disclosure line, no folds. Agreed, unchanged.

## Gemini 4 Neon, NON-BLOCKING

1. "also failed" reads as a second failure. Accepted: "In a QEMU test, that patch failed the unpadded
   scatterlist (SG) ISO IN request you described, which mainline completed."
2. The pronoun "it" in paragraph 2 skips two plural nouns, and the revision is named again in the next
   sentence. Accepted: the comparison comes first and names v3 once; the consumers follow with "They".
3. Case 2 joins a participle, a clause and a noun phrase. Accepted: three finite clauses, `the kernel logged
   "pad_iso: bad dst", uvcvideo got a pointer at buffer + 4097, and KASAN reported nothing`.
4. "The UVC tests (cases 1, 2 and 5)" against the normal UVC streaming two sentences on, and "frames" for
   video output right after the ISO frames of the list. Accepted: "In cases 1, 2 and 5", no parenthetical,
   and "5 of 5 video frames".

## Claude Opus 5.5, NON-BLOCKING

1. "also" can mean "in addition to other failures", and the request is described in general terms although
   it is the one from his report. Accepted, see Gemini 1; "Mainline completed it." is folded into the
   sentence.
2. "it" has three possible antecedents, and one thing is called "tests", "case" and "runs". Accepted: "run"
   is one boot, "case" one entry; "tests" stands only for his UVC tests, and "test driver" for the module.
3. Case 4 on mainline reads as a correct completion. Accepted after checking all three runs on each kernel
   in the proof folder (`runs-tcg/*__sg-bad__r{1,2,3}/serial.log`, the test driver's own line): mainline
   three times `ISOSG round status=0 actual_length=64 frame0_status=0 frame0_actual=64 frame0_offset=4097`,
   v3 three times `ISOSG round status=-71 actual_length=0 frame0_status=-71 frame0_actual=0
   frame0_offset=0`. The entry now reads "mainline: status 0 and 64 bytes, with frame offset 4097 passed to
   the test driver" and "v3: URB and frame -EPROTO, the frame's actual_length 0, and the submitted offset 0
   kept".
4. Present tense in a paragraph that reports runs. Accepted: "also checked recovery".
5. The reviewers in the disclosure must match this round's critics. They do: GPT 6.3 Astra, Gemini 4 Neon
   and Claude Opus 5.5 returned the valid critiques of round 3, each on its configured model with no refusal
   fallback (session transcripts).

## Mechanical check of the revised text

`verify/check-yongjin.sh`: own lines at most 70 columns apart from the disclosure line, ASCII body, headers
as planned, `hsend.py --dry-run` builds the same body with the same threading headers. `style-check --kind
mail --repo linux-usb` on the whole file and on the body as sent: 0 failures, 0 warnings. One low-level
prompt stays as it is ("were not repeated", his own wording).
