# TIGHTEN-COMMENTS: rewrites of eleven posted comments and reviews

Ten of the eleven comments have a rewritten text that passed the council and sits in its JUDGE-QUEUE item. The
eleventh, r01 on QubesOS/qubes-issues#11369, is withdrawn: a later re-measurement refutes two of its statements, and
lane EXP-U57-11369-FABLE owns the correction of that comment and the reply to the person who answered it. Two
threads changed on 15 Dec and were handled in this run: palainp merged palainp/qubes-mirage-dnshole#14 (r14 keeps
its rewrite; a confirmation round checked that against the merge), and the queued revision of
QubesOS/qubes-core-admin#1030 changes one of the tests r19 describes (r19 has a new text for after that push, and
the round-6 text as the fallback if the push doesn't happen).

Each folder rNN/ holds the text (comment.md), its style-check output, the plans, the thread as read, the posted
original and the answers to every council round. The council records are in COUNCIL/TIGHTEN-COMMENTS-rNN/. Each
JUDGE-QUEUE item TIGHTEN-POSTS-20261214-rNN-*.json points at rNN/comment.md (`planned`, `rewrite.text`,
`rewrite.text_sha256`, `rewrite.council`, `rewrite.final_round`); the earlier draft path is kept in
`superseded_planned`. All eleven items still carry the orchestrator's `held/` note of 14 Dec 16:01 UTC, which waits
for this lane. Releasing them is the orchestrator's step: nine can go now; r19 should stay held until judge item
RESUBMIT-CODE-core-admin-w2d-1030 is done or closed, because its text waits for that push (the queue has no field
for one item waiting on another, so the held note is the guard); r01 stays held.

| Comment | Outcome | Council result |
|---|---|---|
| [r01](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383) QubesOS/qubes-issues#11369 | Withdrawn, no edit from this lane. ryrona2 answered on 15 Dec 08:45 UTC, and judge item EXP-U57-comment-7690500383-edit then re-measured the frequency channel: with the HWP `performance` preset a receiver that sleeps between short reads decoded 59 to 64 of 64 bits, and the lock-hardening cost can't be told apart from the difference between two stock boots. The cleared text says the opposite on both. Lane EXP-U57-11369-FABLE writes the corrected text and the reply to ryrona2, and its plan names this item as superseded; a second correction would be a duplicate edit. The queue item has `planned: []`, the reason, and the ordering condition from round 7 for the owner lane. | Text round 8 clean (3 valid critiques, 0 blocking); plan round 7 (after the reply) blocking on one point, the order of edit and reply, answered and passed on. Rounds: 1-5 blocking, 6 clean, 7 blocking, 8 clean. |
| [r02](https://github.com/mirage/qubes-mirage-firewall/pull/244#issuecomment-7676366459) mirage/qubes-mirage-firewall#244 | Rewritten. Narrows the posted merge claim to the #239 cases that ran on the merged build, separates the harness checks from code reading in the answer to the point-3 question, says a late reply carries an address only when the name resolves, and replaces the three trace folds with links (the short harness fold stays). | Clean in round 6 (2 valid critiques, 0 blocking). Rounds: 1-3 blocking, 4-6 clean. |
| [r10](https://github.com/mirage/qubes-mirage-firewall/pull/243#issuecomment-7676363623) mirage/qubes-mirage-firewall#243 | Rewritten, shorter. Narrows "gave the same results on that build" to the cases that ran on the merged build, keeps the probes as a two-row table and replaces the three trace folds with links. | Clean in round 5, the arbiter round (3 valid critiques, 0 blocking). Rounds: 1-4 blocking, 5 clean. |
| [r14](https://github.com/palainp/qubes-mirage-dnshole/pull/14#issuecomment-7676368626) palainp/qubes-mirage-dnshole#14 | Rewritten, kept after the merge. palainp merged #14 on 15 Dec 10:40:58 UTC with no comment or review. The merge makes no sentence of the rewrite stale ("I closed #13 in favour of this PR" is still true), so the edit doesn't confuse a reader of the merged PR. A closing-line-only edit would post the old body again, which fails the style checker 141 times (lab qube names and public addresses in its folds; PLAN-merged.md). The rewrite replaces the capture excerpts and the two trace folds with a three-row table that labels each probe with its mode, and links the record. | Clean in round 8, a confirmation round after the merge (3 valid critiques: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; 0 blocking). Rounds: 1-3 blocking, 4 clean, 5-6 blocking, 7-8 clean. |
| [r19](https://github.com/QubesOS/qubes-issues/issues/8867#issuecomment-7688858107) QubesOS/qubes-issues#8867 | Rewritten, then revised on 15 Dec for the queued #1030 revision, in which the immutable-file test no longer checks the owner of the restored copy. The new sentences are true of the PR today and after the push; the closing line credits Claude Fable 5.2's reworked tests, so the edit waits for that push. If the push is held or dropped, the round-6 text applies instead (`rewrite.alternate`). Same answer to ben-grande, emanruse and rustybird as posted. | Clean in round 8, a confirmation round after round 7 (2 valid critiques: GPT 6.3 Astra and Gemini 4 Neon; Gemini 4 Carbon timed out; 0 blocking). Rounds: 1-2 blocking, 3 clean, 4 blocking, 5-6 clean, 7 blocking, 8 clean; a first attempt of round 8 was stopped while its spare critic waited for a slot (kept as round-8-attempt-1-stopped/). The fallback text is round 6's artifact, clean in round 6. |
| [r20](https://github.com/QubesOS/qubes-issues/issues/10754#issuecomment-7690929767) QubesOS/qubes-issues#10754 | Rewritten. Opens with the symptom in the report's title, which didn't reproduce, attributes each stale-list symptom to where it was reported, and merges the three folds into one. | Clean in round 5, a confirmation round (3 valid critiques, 0 blocking). Rounds: 1 blocking, 2 clean, 3 blocking, 4-5 clean. |
| [r22](https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7695928876) reynir/qubes-mirage-ssh-agent#19 | Rewritten. Corrects the posted claim that no documentation page covers the empty argument by quoting the qrexec documentation, and links the 4.1 policy tool that set the argument. The question to reynir stays word for word. | Clean in round 4 (2 valid critiques, 0 blocking). Rounds: 1-3 blocking, 4 clean. |
| [r23](https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7690041101) QubesOS/qubes-core-admin-linux#254 | Rewritten, shorter. Same revision reply to marmarek; the backport offer is now a question. | Clean in round 5, the arbiter round (2 valid critiques, 0 blocking). Rounds: 1 blocking, 2 clean, 3-4 blocking, 5 clean. |
| [r25](https://github.com/QubesOS/qubes-core-admin-linux/pull/246#pullrequestreview-6324499544) QubesOS/qubes-core-admin-linux#246 | Rewritten. Splits the 40-word first sentence, replaces "in a nested VM", and says that the test change was in a local copy of the tests. | Clean in round 3 (3 valid critiques, 0 blocking). Rounds: 1-2 blocking, 3 clean. |
| [r26](https://github.com/mirage/mirage-qubes/pull/84#issuecomment-7674964247) mirage/mirage-qubes#84 | Rewritten, shorter. Same revision reply; the results stay in the PR body. | Clean in round 2 (3 valid critiques, 0 blocking). Rounds: 1 blocking, 2 clean. |
| [r27](https://github.com/QubesOS/qubes-core-admin-linux/pull/246#discussion_r4908161024) QubesOS/qubes-core-admin-linux#246 | Rewritten. Same inline finding and a byte-identical suggestion block; the limit for images in excluded directories is stated as untested. The posted comment had no disclosure line; the rewrite has one. | Clean in round 4 (3 valid critiques, 0 blocking). Rounds: 1-2 blocking, 3-4 clean. |

Apart from r01, which another lane corrects, no comment is left unchanged or limited to its closing line. The only
thread that moved on is r14's (merged), and there the closing-line-only edit can't pass the style checker while the
rewrite stays true (above). Nobody has quoted or edited any of the eleven comments, and the only person who answered
one is ryrona2 on #11369 (r01).

Threads read again on 15 Dec 2026 at 11:03 and 12:16 UTC through the GitHub API (work/threads-2026-12-15T1103/ and
work/threads-2026-12-15T1216/ on the lane host), with the same result both times: the only comments after ours are
ryrona2's on #11369 and the openQA bot's on #254; palainp/qubes-mirage-dnshole#14 was merged at 10:40:58 UTC and #12
closed with it, with no comment; the other PR heads are unchanged (#243 9a2b99ed, #244 60482a73, #246 821b1e47
draft, #254 07d3c732, mirage/mirage-qubes#84 2660400d, #1030 323a8efc on tree 54a5114e), judge item
RESUBMIT-CODE-core-admin-w2d-1030 is still open, and mirage/qubes-mirage-firewall main is still 80bdb884.

## Length

Visible words by the style checker, without the closing disclosure line (which grew from four words to 31-62
because it now names every step and model; r27's posted inline comment had none), and the size of the whole comment:

| Comment | Posted words | Rewrite words | Posted bytes | Rewrite bytes |
|---|---|---|---|---|
| r01 (withdrawn) | 1,082 | 521 | 15,005 | 12,041 |
| r02 | 709 | 867 | 55,502 | 6,414 |
| r10 | 351 | 335 | 42,127 | 2,465 |
| r14 | 250 | 322 | 45,179 | 2,124 |
| r19 | 185 | 175 | 1,152 | 1,309 |
| r20 | 186 | 256 | 8,156 | 5,135 |
| r22 | 127 | 133 | 984 | 1,540 |
| r23 | 139 | 97 | 933 | 820 |
| r25 | 103 | 154 | 782 | 1,252 |
| r26 | 117 | 70 | 902 | 566 |
| r27 | 113 | 147 | 1,290 | 1,808 |

Four visible texts got shorter and six longer. The run of 15 Dec 10:21 UTC read each longer one beside its posted
version against the cut pass (D1.5) and D0: the added words come from corrections the critics required (r02, r14,
r20, r22) and from splitting dense sentences under the W11 and S6 checks (r25, r27), not from repetition. In r02,
r10 and r14 the posted trace folds (42 to 55 KB each) became links to the published records.

## Before each edit the judge checks

- the thread still has no reply or quote after our comment, and the live text's sha256 matches `original_sha256`;
- r14: #14 is merged at head db3cdc8d (merge commit 0f72c419) and has no comment, review or reply after ours, and
  palainp/qubes-mirage-dnshole#12 none after its close;
- r19: neither text while RESUBMIT-CODE-core-admin-w2d-1030 is open; comment.md once that item is done and #1030's
  head has tree 131973b2; `rewrite.alternate.text` (the round-6 text) only if that item is closed as held or dropped
  and #1030 is still on tree 54a5114e; any other tree, hold;
- r23: #254 is still on head 07d3c732; if a revision replaces that commit, drop the edit, because the revision brings
  its own reply;
- r25 and r27: draft #246 is still on head 821b1e47; r27 is edited with PATCH on pulls/comments/4908161024 and its
  suggestion block is byte-identical to the posted one;
- r26: mirage/mirage-qubes#84 is still on head 2660400d; r02 and r10: the tested heads 60482a73 and 9a2b99ed, and
  mirage/qubes-mirage-firewall main still on 80bdb884 (both queue notes now say so);
- r22: the edit corrects the posted claim that no documentation page covers the empty argument. An edit sends no
  notification, so reynir may still act on the old answer. The held item REYNIR-20-rebase waits for reynir's answer
  to the question this comment asks, which stays word for word.

## Corrections to what we posted

Four rewrites correct a claim in the posted comment, not just its wording: r22 (a documentation page does cover the
empty argument), r02 and r10 (the local merge of main, #243 and #244 ran only some of the cases), and r20 (it drops
"in the stable repository since July", which the linked record doesn't show, and says which symptom came from the
comments and which from the linked #10618). r19's revision keeps the posted text true once the #1030 revision is
pushed. r01's posted comment needs a correction too; lane EXP-U57-11369-FABLE owns it.

## Model record

The closing line of each text lists the steps and models; the steps before this lane come from
RESUBMIT-ATTRIB/attribution.json and the lanes' records (MV2-T's SUMMARY.md for r02, r10 and r14: "every step was
run on Claude Opus 5.5"; the #1030 lane's FACTS.md and transcripts for r19), the critics from the council folders.
For every judge's record:

| Comment | Closing line of the new text | New text written by |
|---|---|---|
| r01 | not applied (withdrawn) | Claude Opus 5.5 and Claude Fable 5.2 |
| r02 | tests, code reading and harness by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2 | Claude Opus 5.5, keeping sentences from Claude Fable 5.2's reviews |
| r10 | tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 | Claude Opus 5.5, keeping sentences from Claude Fable 5.2's reviews |
| r14 | tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2 | Claude Opus 5.5, keeping one sentence from Claude Fable 5.2's reviews |
| r19 | patch, first tests and their runs by Claude Opus 5.5, reworked tests and their runs by Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2 | Claude Fable 5.2 (rounds 1-3), Claude Opus 5.5 (rounds 4-8) |
| r20 | tests and analysis by Claude Opus 5.5, code audit by Gemini 4 Carbon, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2 | Claude Opus 5.5, keeping sentences from Claude Fable 5.2's reviews |
| r22 | code analysis by Claude Opus 5.5, documentation reference by Gemini 4 Neon, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2 | Claude Fable 5.2 (rounds 1-2), Claude Opus 5.5 (rounds 3-4) |
| r23 | revision and tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2 | Claude Fable 5.2 (rounds 1-2), Claude Opus 5.5 (rounds 3-5) |
| r25 | tests by Claude Fable 5.2 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2 | Claude Fable 5.2 (rounds 1-2), Claude Opus 5.5 (round 3) |
| r26 | revision and tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 | Claude Fable 5.2 (rounds 1-2) |
| r27 | finding and suggested change by Claude Fable 5.2, tests by Claude Fable 5.2 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2 | Claude Fable 5.2 (rounds 1-2), Claude Opus 5.5 (rounds 3-4) |

Checks behind this table, run on 15 Dec: every model a closing line names under "text review" gave a valid critique
(a file with a verdict) in at least one round of that item, and every critic with a valid critique is named
(tmp/reviewer_check.py). Where a critic configured as Claude Fable 5.2 answered on Claude Opus 5.5 (council.py's
"actual" column: r01 rounds 7-8, r19 round 7), Claude Opus 5.5 is named. Where that slot answered on Claude Fable 5.1
with no critique (r14 round 8 and the first attempt of r19's round 8), it counts as not done and isn't named. In r14
the spare critic, Gemini 4 Carbon, then answered. In r19's second attempt Carbon timed out, the round was clean with
GPT 6.3 Astra and Gemini 4 Neon, and Carbon stays named for its round-4 critique. For r19, the #1030 lane's
transcripts show the test rework and its runs (patch 21:22 UTC, logs 21:47 UTC on 14 Dec) before that lane's first
Claude Opus 5.5 message at 22:07 UTC; its Gemini 4 Neon span (16:28 to 16:43 UTC) isn't used.

This lane's own sessions (transcripts, assistant messages by model):

| Time (UTC) | Model | What it did |
|---|---|---|
| 14 Dec 15:48-17:12 | Claude Fable 5.2 (direct, then gateway) | plans and first rounds of all eleven |
| 14 Dec 17:14-22:23 | Claude Opus 5.5 (after a provider failure, not a refusal) | later rounds, wording audit, delivery |
| 14 Dec 22:54-22:56, 15 Dec 03:08-03:11, 08:13-08:17 | Claude Fable 5.2 | nothing: error turns with no tool call |
| 15 Dec 09:33-10:09 | Claude Fable 5.2 | thread check, r19 round 6, r01 rounds 7 and 8, delivery of the ten |
| 15 Dec 10:16-10:40 | Claude Opus 5.5 (writer gate) | r01 withdrawal, r19 revision for #1030 and round 7 |
| 15 Dec 10:40-10:49 | Claude Fable 5.1 (36 messages), Claude Opus 5.5 (3) | nothing: provider errors (503, a suspended route), no tool call and no text |
| 15 Dec from 10:53 | Claude Opus 5.5 (direct; the gateway route 12:08-12:13 after a provider failure) | this run: r19 round-7 answers and round 8, r14 merge plan and round 8, queue notes, this summary |

## Follow-ups (not done here)

- Lane EXP-U57-11369-FABLE, when it queues its edit of comment 7690500383: round 7 of r01 asked that the edit and the
  reply to ryrona2 go out in one judge run, the edit first and the reply right after it, the reply saying in one
  sentence that the comment above was replaced, and that the edit be held while the reply isn't approved. ryrona2's
  offer of a 12th gen hybrid laptop answers our sentence "We do not have a bare-metal Intel 12th-15th Gen hybrid CPU
  or a bare-metal AMD Zen 4/5 CPU in this lab.", so the corrected comment needs to keep that point.
- Judge item RESUBMIT-CODE-core-admin-w2d-1030: its push.md step 4 (changed 15 Dec 10:55 UTC) points at the r19 item
  and says our text "can land before or after the push". The sentences can; the closing line credits the reworked
  tests, so the r19 item applies after the push. Running step 4 after the push, as written, meets that.
- QubesOS/qubes-core-admin-linux#254, commit 07d3c732: it carries a `Co-authored-by: sisyphus-dev-ai` trailer, which
  the 14 Dec rules bar; and the openQA summary of 14 Dec 23:27 UTC lists failures in
  TC_00_Dom0Upgrade_whonix-gateway-18 that the PR's own lane has to look at.
- The posted r14 comment carries two lab qube names and public addresses in its folds until the edit is applied.
- Tracker proof pages still name lab qubes (for example in the #10754 record and its screenshot captions); the
  rewrites name test qubes by role only. The dnshole #14 record README, row 3, should say that the spoofed-source
  result holds in both modes.
- r20: the record says #293 was "first tagged" in 4.3.25 while the text keeps the posted "first released"; changing
  either is a judge's edit and needs one more council round.
- council.py: the critic slot configured as Claude Fable 5.2 ran on Claude Fable 5.1 in both rounds 8 of 15 Dec and
  answered with one routing line and no critique, so each round waited for its spare critic. Also, a running
  council.py keeps the slot limits it read at its start; r19's first round-8 attempt waited 35 minutes under the
  old limit after the file changed at 11:41 UTC, and was stopped and run again (round-8-attempt-1-stopped/).

## Process notes

- Skills loaded at the start of every run and after the compaction of 14 Dec (NOTES.md has each `skills loaded:`
  line). This lane started no VM, build or lab job; its only background work was council.py rounds.
- Rounds after the fourth: the council skill allows four rounds and one arbiter round. r19, r23, r10 and r01 used the
  arbiter round. Later rounds were confirmation rounds that checked one change made after a clean or arbiter round,
  and only that change (for r14 round 8, a change in the thread with the text unchanged).
- council.py allows TIGHTEN items only the slots that priority work leaves free, so rounds waited for critics. Two
  rounds were stopped by mistake on 14 Dec and run again, and r19's round 8 was stopped on purpose on 15 Dec (see
  the council.py follow-up); round-N-attempt-1-stopped/ keeps their answers, each with its RESPONSES.md.
- The JS kernel of this session restarted twice on 15 Dec (about 11:25 and 11:53 UTC); all work was on disk and
  nothing was lost.
