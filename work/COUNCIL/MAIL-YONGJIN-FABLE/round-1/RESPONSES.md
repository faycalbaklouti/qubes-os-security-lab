# Responses, council MAIL-YONGJIN-FABLE round 1 (plan), author anthropic/claude-fable-5-2

Round result: blocking (3 valid critiques, 9 blocking points). Every point is answered below. The decision
is recorded at the end of PLAN.md. Outcomes: accepted (with the change), out of scope (recorded as its own
item), rejected (with the reason and its evidence).

## GPT 6.3 Astra, BLOCKING

1. "The mail judge sends" conflicts with Linux's coding-assistants.rst, step 9 ("the assistant must never
   send anything itself"). Out of scope for the text, recorded as its own item for the account owner. I
   can't decide who sends: the brief for this text says "for the mail judge to send", and the owner's
   standing instruction is "There is no human to hand tasks to, so all work, replies included, stays AI-done
   and disclosed" (workspace AGENTS.md). No wording resolves it, so it is carried to the owner: SUMMARY.md,
   "Decisions for the orchestrator", and the queue item note "SEND DECISION", which tells the judge not to
   send before the orchestrator has confirmed it.
2. The SG row of the proof page shows only "status -71, 0 bytes", so "-EPROTO in every frame, actual_length
   0" is not backed for the SG reply. Accepted (also Gemini 3 and Opus 1). The text gives per-frame status
   and actual_length only for the UVC, UAC1 and packet-count cases, where the page shows the usbmon frame
   tuples, and "-EPROTO, 0 bytes" for the SG case. The raw log does show the SG frame
   (`frame0_status=-71 frame0_actual=0`), but the linked page doesn't, and the page is already published.
3. "Carries every number above" is wrong for our RFC's -EPROTO result and the request layout, which are on
   the v1 proof page. Accepted: paragraph 1 no longer gives a result code for our RFC. It says the request
   "fails here too, while mainline completes it". The linked page says our 2/4 "breaks his SG request" and
   links the v1 proof for the runs; mainline's result for the request is in its table.

## GPT 6.3 Astra, NON-BLOCKING

1. Open with the observed regression, addressed to him. Accepted: "Your report of 13 Dec on my RFC v2 2/4 is
   right. With that patch, an ISO IN request that uses a scatterlist and needs no padding fails here too,
   while mainline completes it."
2. Separate the withdrawal from the endorsement; the whole 2/4 is withdrawn, v3 doesn't replace its stub
   changes. Accepted: "I withdraw 2/4. For the VHCI side, your patch is the one to take."
3. Prefer B, with the self-contained sentence from the v3 notes as an inline quote. Accepted in part:
   Gemini wants no quote (his own test report on this list quotes nothing, and his sentence also names the
   Raspberry Pi tests, which our runs don't cover), Opus wants one clause that points to the note. The text
   takes the clause: "Your notes say the UVC tests were not repeated on v3." It gives the reason for the
   results, as B would, and lifts nothing.
4. "Three runs per case on each kernel"; keep base, QEMU, KASAN and the scripted peer visible, the rest
   behind the link. Accepted.
5. Keep the five cases identifiable, give the packet count its own before and after, leave usbmon lines,
   error_count and the reattach in the proof. Accepted in part: five numbered entries, each with mainline's
   outcome and v3's. error_count 2 is in the packet-count entry, because Gemini and Opus both ask for it and
   it checks a change v3 states ("set error_count to the number of frames"). One sentence says that
   vhci_hcd dropped the connection after the three rejected UVC replies and a newly attached device
   streamed: v3's message announces that it closes the connection, and the sentence shows the device
   recovers. No usbmon line is in the mail.
6. Distinguish acceptance from a sanitizer report; give both KASAN frequencies and say frame 1 had none.
   Accepted: each entry says what mainline did, and KASAN counts stand only where KASAN reported.
7. Normal cases: past tense, the SG request with its result, the 4-byte controls stay in the proof.
   Accepted: "With v3, normal UVC streaming, UAC1 capture and the SG request from your report gave the same
   results as mainline."
8. Scope the limitation to these runs; name SG relocation. Accepted: "These runs cover only the replies
   above, on ISO IN in QEMU. Not tested: ISO OUT, SG replies that need relocation, real USB hardware."
9. Headers, plain text, no salutation, one labelled permalink, no trailers, the final disclosure. Accepted.
10. Timing: not before 14 Dec 19:47:55 UTC, 24 hours after his report. Accepted: the queue item's
    `not_before` becomes 2026-12-14T19:48:00Z, with a note to re-read the thread for a v4 or a human reply
    right before sending.

## Gemini 4 Neon, BLOCKING

1. "His report" has no antecedent on the v3 thread. Accepted: "Your report of 13 Dec on my RFC v2 2/4".
   v3's commit message links that patch, and the report is the reply to it.
2. Withdrawal scope. Accepted, see GPT 2. Nothing asks the maintainers not to apply the series.
3. Per-frame claim for the SG case, and "actual_length 0" without saying whose. Accepted, see GPT 2. The
   entries say "each frame's actual_length 0" and "the frame's actual_length 0".
4. Mainline's outcome is missing for three of the five cases. Accepted: every entry starts with mainline's
   outcome as the proof page gives it.
5. Semicolon chain, non-parallel items, present tense, loose "his SG request". Accepted: five parallel
   entries (case, mainline, v3), past tense for what the runs showed, and "the SG request from your report".

## Gemini 4 Neon, NON-BLOCKING

1. Move error_count 2 and the dropped connection with the working fresh attach to the visible text.
   Accepted, see GPT 5.
2. "We" and "our" against first person singular; "I" for runs a model did. Accepted: singular throughout,
   and "I" only for what is the account owner's (my RFC v2 2/4, I withdraw). The runs have no "I": "fails
   here too", "The runs below cover ...", "Not tested: ...".
3. Add x86_64, TCG and "3 times on mainline and 3 times on v3". Accepted in part: TCG and "three times per
   case on each kernel" are in. x86_64 is left out because the linked page doesn't state the architecture
   (D6 check 9a), and the page is already published.
4. The untested list omits other descriptor changes. Accepted as a scope sentence: "These runs cover only
   the replies above".
5. Pin the full permalink and the model line. Accepted: the 40-character commit URL on its own line under
   "Logs and harness:", and the ledger in PLAN.md (tests by Claude Opus 5.5, lanes USBIP-YL, -V2 and -V3;
   text by Claude Fable 5.2; review by the critics that returned a valid critique).
6. Justify A over B by his own unquoted report; re-check lore before sending. Accepted: PLAN.md decision,
   and the re-check is a note for the judge.

## Claude Opus 5.5, BLOCKING

1. Per-frame claim for the SG reply goes beyond the page. Accepted, see GPT 2.

## Claude Opus 5.5, NON-BLOCKING

1. "2/4 is withdrawn in favour of his patch": agentless and overclaiming; write "Please drop my RFC 2/4.
   For the vhci side, your v3 is the patch to take." Accepted in part: the second sentence is taken ("For
   the VHCI side, your patch is the one to take"). The first is "I withdraw 2/4": GPT and Gemini ask for a
   plain withdrawal, and a request to drop a series Greg already refused asks the maintainers for something
   they have done.
2. "Mainline accepted all five" is vague. Accepted, see Gemini 4.
3. Normal cases in the past tense with their scope. Accepted, see GPT 7; the setup sentence says that every
   result held in all three runs unless a count is given.
4. One limitation sentence; drop the packet-count variants he tested himself. Accepted.
5. error_count 2 as a clause in the packet-count case. Accepted.
6. "A scripted USB/IP server", the thread's term. Accepted.
7. One plain-text entry per case, under 72 columns, mainline first. Accepted.
8. Link the README with a full-SHA permalink. Accepted.
9. Fill the last line from the records and name no critic that failed. Accepted.

## Choice

GPT chose B, Gemini chose A, Opus chose A with one clause that points to his note. Decision: A with that
clause. Evidence: his own report on this list is unquoted plain paragraphs
(<20261213194755.2030-1-contact@marulee.dev>); his "not repeated" sentence names the Raspberry Pi tests as
well, which our runs don't cover; the clause still tells the reader why UVC results on v3 are in the mail.
Open questions: (2) plain withdrawal plus "For the VHCI side, your patch is the one to take"; (3) all five
replies stay in the mail, one entry each.
