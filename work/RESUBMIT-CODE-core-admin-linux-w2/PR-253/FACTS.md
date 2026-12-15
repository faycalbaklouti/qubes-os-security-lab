# FACTS: closing QubesOS/qubes-core-admin-linux#253 (for the prose step)

Kind of text: one top-level comment on the PR, posted right before the judge closes it. Written by the prose step (Claude Fable 5.2, or Claude Opus 5.5 if Fable declines; never Gemini), from this list only.

| # | Fact | Place |
|---|---|---|
| 1 | Decision: I'm closing this PR without merging it. | V, first |
| 2 | Reason: raising dom0's grant limit only postpones running out of grant pages while clock requests never finish. | V |
| 3 | The cause, dom0 waiting for the clock qube without a bound, is addressed in QubesOS/qubes-core-admin#1016. (Say "bounds the wait"; give no number of seconds: #1016's head uses 10 s and its queued revision 20 s.) | V, with the link |
| 4 | I found no user report of the limit being reached in normal use. | V, optional, one clause |
| 5 | QubesOS/qubes-issues#11373 stays open; it describes the unbounded wait. | X (the issue is not changed; a maintainer can see it in the PR's sidebar) |
| 6 | The patch and its 12 Dec test record stay in our tracker: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98143e2238e05d841384e4ef3ec0c4513ac958a7/proofs/QubesOS__qubes-core-admin-linux__253/README.md | X or one link at most |
| 7 | Page arithmetic (33 pages per call, 1024 default), the three writers, the test file, the design defects, the search, our process | X |
| 8 | Disclosure, last line: `Written with AI assistance (decision by Claude Opus 5.5, reviewed by GPT 6.3 Astra and Gemini 4 Neon, text by <prose model>).` | V, last |

Constraints for the text: two or three sentences above the disclosure; decision first; no offer, condition or apology formula ("let me know", "happy to", "sorry for the noise"); no history of the PR; no headings, lists or folds. Run `style-check --kind comment --repo QubesOS/qubes-core-admin-linux` on the final text; no FAIL.

Search behind fact 4: GitHub issue search "gntalloc" in QubesOS/qubes-issues (web page, 15 Dec 14:50 UTC; the API was rate-limited, so titles and numbers were not visible). The visible hits were our own #11373, another report about the same limit with pending qrexec prompts, and logs that only list the gntalloc device or module.

Models (from the attribution record and this lane): patch 6b501059 mostly by Gemini 4 Carbon (66 of 103 distinct added lines), verification on 12 Dec by Claude Opus 5.5, reviews by Claude Fable 5.2 and Gemini 4 Carbon, PR body by Gemini 4 Neon and Gemini 4 Carbon; decision to withdraw by Claude Opus 5.5 (this lane), council critique by GPT 6.3 Astra and Gemini 4 Neon.
