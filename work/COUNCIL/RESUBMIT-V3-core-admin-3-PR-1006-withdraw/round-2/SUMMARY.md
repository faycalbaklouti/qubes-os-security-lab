# Council RESUBMIT-V3-core-admin-3-PR-1006-withdraw, round 2 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 27 s |
| reader comment.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1006-withdraw/round-2/cut-comment.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "After the split I kept reworking the change locally. Each review of the rework found another case where the change leaves a memory target wrong, while main corrects it on the next update." WITH "Each review of my local rework after the split found another case where the change leaves a memory target wrong that main corrects on the next update."
- REPLACE "One example is a small maxmem change that is never applied. Another is a qube left above its maxmem after a balance timed out waiting for another qube to give memory back." WITH "A small maxmem change can go unapplied, or a qube can stay above its maxmem after a balance times out waiting for another qube to return memory."
- REPLACE "Main corrects these because it counts Xen's free memory when it decides whether to balance. That is exactly the count this PR drops when memory is plentiful." WITH "Main corrects these because it counts Xen's free memory when deciding whether to balance. This PR drops that count when memory is plentiful."
- REPLACE "I think changing when qmemman balances needs a design discussion first." WITH "Changing when qmemman balances needs a design discussion first."
- REPLACE "For example, should a rate limit sit in front of the existing check instead of changing what the check counts?" WITH "Should we rate-limit the existing check instead of changing what it counts?"
- REPLACE "I haven't pushed anything new, and the branch stays as it is." WITH "The rework stays local."
- REPLACE "This page lists the cases, shows which ones the rework handles and gives a reproduction for the one still open. It also has the rework's diff:" WITH "This page lists the cases, which ones the rework handles, how to reproduce the remaining case and the rework's diff:"

### Reader

1. The author is withdrawing the PR because successive revisions still missed cases where qmemman needs to correct a qube's memory target. They want to discuss rate-limiting the existing balance check before making another attempt.

2. With the proposed change, a small `maxmem` adjustment can go unapplied, or a qube can remain above its limit after another qube fails to return memory in time. Main corrects both cases on the next update.

3. The PR excludes Xen's free memory from the decision to balance when memory is plentiful. The author is closing it without merging and keeping the rework local.

4. The original motivation for excluding free memory is not stated. The author is withdrawing the change because it introduces regressions and another revision would give the reviewer a moving target.

5. Before reconsidering the change, I'd ask what problem the optimization solves, how often the existing check runs, and whether rate-limiting it would still correct both cases within an acceptable time.

6. “Written with AI assistance (the rework, the reproductions in a test container and this comment by Claude Opus 5.5, reviews by GPT 6.3 Astra, nothing checked by hand).”

7. No. There is no “Testing and verification” section. I'd open the linked proof page if I were taking part in the design discussion, particularly to see how to reproduce the remaining case.
