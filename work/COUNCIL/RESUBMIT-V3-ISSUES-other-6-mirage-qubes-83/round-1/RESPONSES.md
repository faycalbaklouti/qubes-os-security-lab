# RESPONSES round 1 (plan), RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83

Critics: openai/gpt-6.3-astra returned no critique (failed, counted as not done); ai-gateway/gemini/gemini-4-neon answered.

## BLOCKING
1. Proof page model list and trailer. Trailer: accepted, the body ends with "Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand." Proof-page model list: rejected for this lane; the lane brief says the pipeline writes the "Models used for each step" table from the queue item's `models` field into the proof page before the pre-judge and repoints the proof link, and forbids the lane from writing it.
2. Fold from paraphrased table; internal names. Accepted: the fold quotes verbatim console lines from raw/out/base/ (rexec_readlines.txt, gui_clipboard.txt, db_nonul64.txt, db_neg.txt, gui_neg.txt, rexec_negframe.txt) with timestamps stripped; "MV2" and the lab qube names stay out of the body (the proof folder name in the URL is unavoidable).
3. Plain-English lead before identifiers; D0 in item 1. Accepted: one plain sentence first (a qrexec service reading lines gets empty lines forever, clipboard pastes from dom0 are dropped, two malformed messages raise instead of being refused); items rewritten with short subjects; run output only in the fold.
4. Item counts and editing-diary wording. Accepted: PLAN corrected (#83 listed seven; #84 proposes fixes for three plus the negative-length check; the remaining three became questions in #85, which also asks about line length). The body states the current state only: "#84 proposes fixes for these four; the size limits, error handling in start_connection and the dom0-only message checks are open questions in #85". No "first version" wording.
5. Unlinked or misattributed preference evidence. Accepted: PLAN now links #45, #25, #19 and the forum post and calls the form an editorial choice (short issues that name the message and the exception, as #45 does), not an established rule.
6. Titles omit the QubesDB bug; length. Accepted. Chosen title: "Parsing bugs in read_line, clipboard data, QubesDB paths and message lengths [bug:low]" (73 characters before the tag; the 70-character figure is a reference, and it names all four).

## NON-BLOCKING
1. D0 in items 2 to 4 (agent, subjects, 2^31 wording). Accepted: name the receiver as the actor; say "a length field that decodes as negative" instead of "2^31 or more".
2. Trigger for bug 1. Accepted: any caller of read_line that reads more than one line; a single read, as in qubes.SetDateTime, works.
3. Base commit and release. Accepted: `9196ab92` and Qubes OS 4.3.2 once, in the fold header.
4. Bundling and kind trade-offs. Accepted and recorded in PLAN: #83 stays one issue paired with #84 (no new issues), `[bug:low]`, the negative-length case is a refused-message crash, not a security claim.

## Decision
Option B as amended.
