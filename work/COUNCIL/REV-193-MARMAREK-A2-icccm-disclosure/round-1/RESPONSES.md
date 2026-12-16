# RESPONSES, REV-193-MARMAREK-A2-icccm-disclosure round 1 (author Claude Opus 5.5, 16 Dec 2026)

## BLOCKING

1. Line 1 shows verification results as visible text. **Rejected as out of scope for this hold.** The pre-judge's hold asks to "rewrite only the disclosure sentence ... and requeue with the same tree and bundle". Line 1 passed icccm-body rounds 1 and 2 (cut-only, with reader test) and the pre-judge, who read the whole body and raised only the disclosure. The line states the precondition and the observed result on `main`. That is the threat-model grounds the 14 Dec rule wants first in a `sec` item, not testing narration. Editing it would reopen a cleared text against the hold. Recorded in the item notes as a possible follow-up for the orchestrator.
2. "GPT 6.3 Astra cut it" misnames the review. **Fixed.** The new line reads "GPT 6.3 Astra reviewed the plan, the patches and this text". That matches README.md:119 ("with their reviews by GPT 6.3 Astra").
3. The draft lumps writing the tests together with running them. **Fixed.** The new line says Claude Fable 5.1 ran the final tests on Qubes OS 4.3.2 (run 7, per README.md:119). Claude Opus 5.5 is named for the first commit and its earlier tests.
4. "70.8% of the title bar covered" is not backed by the proof page. **Rejected with evidence.** The proof page links `logs/run-1.log` (README.md line 86). That log's lines 46, 50 and 54 read `wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, ...)` for `main`. The claim sits on the linked page's log, and this hold doesn't touch it.

## NON-BLOCKING

- "by reading the code": dropped.
- Restore the verb for Gemini 4 Neon: done ("Gemini 4 Neon reviewed the final tree").
- Drop "the proof page lists the model for each step": kept. The 15 Dec rule's form says the proof page lists the model for each step, and the clause tells a reviewer where the full list is. Short as it is.
- "It maps them as managed windows", the "Not tested" wording, embedded screenshots: out of scope for this hold (only the disclosure line changes); they passed two cut-only body rounds.
- Run style-check on the final text and account for each WARN: done in the lane note.
