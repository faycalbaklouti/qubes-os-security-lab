# Responses to prose round 2 (cut-only and reader test), QubesOS/qubes-doc#1787

Author of the answers: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. Input: round 1's cut text with my corrected disclosure sentence (`inputs/body-round2.md`). Cut critic and reader: GPT 6.3 Astra. Result: clean, the reader restated the lead. This is the last round.

The final text is this round's cut text, byte for byte (`cut-body-round2.md` = `PR-1787/body.md`, sha256 `c27818a2b0bbe91271f64d3050f90c10ac34ba7efab76364df6d25eea5a8ff8d`). All 7 cuts are taken; none removed a required fact: the four security grounds, the precondition, the change, the untested scope, the proof link and the disclosure are all still in it. `style-check --kind pr-body`: 0 failures, 1 warning (`PR-1787/style-body.txt`).

| Point | Outcome |
|---|---|
| Cut: "Example 3's `+445` rule now handles port 445 even below example 1's rule." | Taken. `style-check` warns W12 (two possessives in one sentence); the sentence is short and clear, and changing it would be my own rewrite of the writer's text, which the cut-only rule doesn't allow. Answered in SUMMARY.md. |
| Cut: "the Read the Docs build gave 0 warnings before and after" | Taken. The proof page has the local build with Read the Docs' commands (`logs/sphinx-build.txt`, 0 warnings on `main` and with the change), and the PR's own Read the Docs check on `d7a88f06` succeeded with warnings as errors. |
| Reader answer 5: check why example 4 needs no change | Example 4 already asks for `qubes.ConnectTCP+444` (the shape critic saw it at line 311), and the testing fold says examples 1 to 4 work. Nothing to change. |
| Reader answer 6 quoted only the disclosure sentence | Kept: the disclosure sentence always stays. |
| Reader answer 7: would open the testing fold | Nothing to change. |
