# FINDINGS-EXP-U57, round 1 (prose): responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critic of both passes: GPT 6.3 Astra. Result: clean (0 open reader points).
Diff size before the round: 3 files, 266 insertions, 1 deletion (docs.patch sha256 4e6b9673...). After: see round 2's inputs.

## Cuts (14)

1. DELETE "The signal also shows activity, not data." Accepted: the grounds paragraph already says the process can't read what the registers held.
2. DELETE "R4.4 isn't affected, because its Xen 4.22 has no lazy mode." Accepted: the Affected row of the table right below says it.
3. REPLACE the record and notes sentence with two short ones. Accepted as cut. Both links stay: the re-check record is the proof link, and it is the advisory's only link to the audit notes.
4. REPLACE the two-sentence eager-switching definition with one. Accepted.
5. DELETE "The probes read no register contents." Accepted: "What was not tested" says the probes read only the XINUSE bits.
6. DELETE "The cost on a CPU that switches lazily by default wasn't measured." Rejected: it is the one case a reader of the workaround would assume was tested (AMD users, for whom the page is written). It stays next to the Xeon cost sentence.
7. DELETE "This audit checked those results." Accepted.
8. REPLACE the cross-qube qubes sentence. Accepted.
9. REPLACE the table lead-in. Accepted.
10. DELETE "So the receiver a test uses decides whether `performance` looks like a fix." Accepted: the page's first paragraph says the result depends on how the receiver samples its clock.
11. REPLACE the hybrid-CPU sentence. Accepted.
12. REPLACE "That confirms the point of the item ..." Accepted.
13. DELETE "Below it, this page keeps its own numbers as measured." Accepted: the note says where the re-check disagrees, and the pointers mark each paragraph.
14. REPLACE "The source answers the question instead: ..." Accepted.

## Reader, question 5 (checks before merging)

- Missing boot log read as lazy switching: fixed. The advisory now says the check applies when the command prints both lines, and that an empty result means the start of the log is gone, with the next step.
- The issue body doesn't say "only" `CR4.PKE=0` guests: fixed. Finding 8 now says the body names only `CR4.PKE=0` guests, and its verdict reads "incomplete, and `main` has no lazy mode".
- `desired:35` "closes" the channel: fixed. One run got 42 of 64, so both pages now say that neither receiver decoded the payload at that setting (first record: table verdict and paragraph; audit notes: finding 4).
- REVIEWERS placeholders: filled with GPT 6.3 Astra on all three pages. The linked proof record is in the tracker since 16daf53b4 (proofs/QubesOS__qubes-issues__11369-recheck/README.md, render check 0 errors).

## Reader, question 6 (sentences it would skim)

- "The boundary is the isolation between qubes." Kept: one of the four security grounds.
- "The [re-check record][re] lists runs, probes and source lines." Kept: the proof link.
- "The [audit notes][notes] cover all results." Kept: the advisory's only link to the full results.
- "That day we corrected [our comment][c] there in place, after the re-check." Deleted: history, and the table already says the comment gives these results.
- "That matters here, because the tests measure timing and register state." Deleted; the KSM state itself stays.
- "Nothing was fuzzed." Kept: the brief asks the audit page to state the methods, fuzzing included.
- "The [re-check record][re] has the logs, probes and commands." Kept: the proof link.
- "Where it disagrees with this page, its result stands." Kept: the brief asks the page to say that the verifier's verdict wins.
- "In the table, "bare metal" means runs on machine B ..." Deleted: the section's first paragraph says both.
- "The frequency result depends on how the receiver samples its clock." Kept: it is the claim the paragraph's numbers support.
- "For lock hardening, the re-check compared the fastest of seven runs per boot." Merged into the next sentence ("the fastest of seven one-thread runs"), on both pages.
- "The source shows it." Merged into the pointer sentence before it.

## Question 7

No Testing and verification fold: these are tracker pages, not a PR; the proof record is linked instead.
