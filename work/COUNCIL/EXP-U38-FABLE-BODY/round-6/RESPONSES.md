# Responses to council round 6 (prose, confirmation round), EXP-U38-FABLE-BODY

Author of the round-6 text and of these responses: anthropic/claude-opus-5-5 (writer gate; this lane's transcripts have no message from any other family). The critics ran with the refusal fallback off (`SENPI_NO_FALLBACK=1`, `REFUSAL_FALLBACK_CHAIN` unset), and SUMMARY.md names only the configured model for each of the three.

RESULT was clean: three valid critiques, no blocking point. Gemini 4 Neon and Gemini 4 Carbon answered "ready", GPT 6.3 Astra "ready after the non-blocking changes". The title and body judged here (`inputs/pr-body.md`, sha256 `8663a7c9d3b55e5fda81d5ab09785d6c3685ef2a62827674cc55ba0b099018e3`; `inputs/title.txt`, sha256 `1605ba672a354f07b3965ff75028875850db1820b9a6b76bbe4be005bed4e69a`) are final and are the bytes the queue item names.

The remaining points are not applied. None of them makes a claim wrong: each asks for different wording of a fact the text states correctly, and two of the three critics found nothing to change. Applying them would change the bytes after a clean round, which needs one more round, after a council that has already run its four rounds, its arbiter round and a confirmation round. qubes-submission-council caps the rounds to stop exactly this kind of loop.

Outcomes: "Kept" (the critic agreed with the text), "Not applied" (the reason).

## openai/gpt-6.3-astra

Blocking: none.

Non-blocking, title and security grounds. Kept.

Non-blocking, cause, fix and scope. Kept.

Non-blocking, live verification and regression coverage. Kept.

Non-blocking, folds 1 to 5. Kept.

Non-blocking, fold 6, "The folder of these logs also has the same runs on Fedora 41 and three broken variants of the fix that the tests catch". Not applied. The sentence speaks of the runs and the variants through their logs ("The folder of these logs also has the same runs ..."), and the link that ends it opens the folder, where each file name says which tree it ran (`fedora41-fix.log`, `fedora44-fix-without-span.log` and so on). Gemini 4 Carbon judged the same sentence correct in this round.

Non-blocking, fold 7. Kept.

Non-blocking, evidence, overlap and disclosure. Kept.

## ai-gateway/gemini/gemini-4-neon

Blocking: none. The critic marked all three points "Optional if edited again".

Non-blocking, "also" in "With the official package, an SVG from the Qt SVG tests also killed the Template Manager, with a segmentation fault in the Qt GUI library." Not applied. "also" adds the crash to what paragraph 1 says the official package did, which is the reading the critic describes, and the sentence stays correct as it is.

Non-blocking, "The new tests" right after the openQA sentence. Not applied. The next sentence says what the tests do ("They fail without the fix when the text has markup, and pass with it"), and the diff adds them as `qubesmanager/tests/test_restore.py` and `test_25_error_shown_as_plain_text`, so they can't be read as openQA tests for long.

Non-blocking, "cherry-picked onto `qubes-manager-4.3.25-1`". Not applied. The sentence names the release the commit was tested on, and the fold titles and the proof page say the package was rebuilt with it on `v4.3.25-1` ("the package rebuilt with this commit"; the proof README: "rebuilt with the same commit cherry-picked onto `v4.3.25-1`"). Round 5's GPT 6.3 Astra proposed this wording.

## ai-gateway/gemini/gemini-4-carbon

Blocking: none; every point says "no change needed". Kept.
