# DOCS-PROOFS-05-A2, round 3: answers (author Claude Opus 5.5)

Round 3 ran on `docs.patch` sha256 `b1400c8dc5ec2449260c24e0f779fc79abaa0fec75e534ec364d218036ef149d`. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 43 cuts, all found in the text. This is the last round (at most three), so no new wording of the author's was added after it: each cut was taken exactly as written or rejected.

## Cuts

38 cuts were applied exactly as written (two of them on two pages each: the "live, bare-metal" sentence on #709 and #711, and the `git patch-id` sentence on #257 and #261). Five were rejected, two of them after the check pass showed a new warning:

| # | Cut | Reason |
|---|---|---|
| 4 | #707: "shows that the drop-in has the same bytes as in the head tested here." -> "shows that the tested drop-in is byte-identical." | it no longer says what the drop-in is identical to, which is the point of the sentence |
| 9 | #712: "one with the whole run and one with what gpg wrote to stderr during it." -> "one with the full run and one with gpg's stderr." | a possessive on a program name, which the description skill rules out (W12) |
| 22 | desktop entry: the two role-name sentences -> one sentence with a semicolon | the semicolon was removed earlier for the long-sentence rule (S6); the two short sentences stay |
| 32 | #257: the log-name sentences -> "Log name endings: `-cstock` for the stock caller, `-c257` for the PR caller and `-b` for the target." | taken back after the check pass: three code names in one sentence (W11), where the original has at most two |
| 34 | #262: -> "In the logs the caller's name ends in `-reg` and the target's in `-b`." | taken back after the check pass: two possessives in one sentence (W12) |

## Reader

- Answer 5, "Why do some pages repeat the model credits after an existing per-step table?": the protected table is written by the pipeline and describes the upstream PR or issue (finding, patch, review, the PR text). The closing `Models used:` line credits this page: who ran its tests, who wrote and reviewed the page text. The publication checker also requires that line on a tracker page. No change.
- Answer 5, the check of #261 (standard input against command line) and of #88 (binary hashes): both are in the pages and their logs (`261-v3` for the first, `daemon-hashes.txt` for the second). No change.
- Answer 6: the same sentences as in rounds 1 and 2, kept for the reasons given there (the KSM state every proof must give, pointers to the traces, the lab names in the captures, the cleanup, the disclosure lines).
- Answer 7: proof pages have no Testing and verification fold.
