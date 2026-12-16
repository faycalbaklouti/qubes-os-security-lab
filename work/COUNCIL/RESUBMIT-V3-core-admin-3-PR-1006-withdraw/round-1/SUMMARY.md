# Council RESUBMIT-V3-core-admin-3-PR-1006-withdraw, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 30 s |
| reader comment.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1006-withdraw/round-1/cut-comment.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I split the commits as you asked in a rework, but I haven't pushed it, because each review of the rework found another case where this change leaves a memory target wrong, and main corrects it on the next update." WITH "I split the commits as you asked but haven't pushed the rework. Each review found another case where this change leaves a memory target wrong that main corrects on the next update."
- REPLACE "One example is a small maxmem change that is never applied." WITH "For example, a small maxmem change is never applied."
- REPLACE "Main catches these because it counts Xen's free memory when it decides whether to balance. That is the count this PR removes when memory is plentiful." WITH "Main catches these by counting Xen's free memory when deciding whether to balance. This PR skips that count when memory is plentiful."
- REPLACE "I think changing when qmemman balances needs a design discussion first, for example whether a rate limit should sit in front of the existing check instead of changing what the check counts." WITH "Before changing when qmemman balances, we should discuss whether to rate limit the existing check instead of changing what it counts."
- REPLACE "This page lists the cases the reviews found and which ones the unpushed rework handles. It also has the one still open, with a reproduction:" WITH "This page lists the cases the rework handles and how to reproduce the one still open:"

### Reader

1. The author is withdrawing the qmemman balancing change because it misses memory adjustments that main handles correctly. They propose discussing whether to run the existing check less often instead.

2. With the proposed change, a qube can keep the wrong memory target indefinitely after a small `maxmem` change. Main corrects it on the next update.

3. The PR skips counting Xen's free memory when memory is plentiful. The author is closing it without pushing the reworked commits.

4. Repeated reviews found more cases where skipping the count produced incorrect targets. Rate limiting might preserve the existing balancing decisions while reducing the cost of checking.

5. Nothing needs merging now. Before considering a replacement, I'd ask how long a memory adjustment could be delayed and whether the existing check is expensive enough to justify that delay.

6. I would have skimmed:
   - “I split the commits as you asked but haven't pushed the rework.”
   - “Written with AI assistance (the rework, the reproductions in a test container and this comment by Claude Opus 5.5, reviews by GPT 6.3 Astra, nothing checked by hand).”

7. No. There's no “Testing and verification” section in this comment. I'd open the proof link if I were evaluating the rate-limiting alternative, but the example already explains why the author is withdrawing the PR.
