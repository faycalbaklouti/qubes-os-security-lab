# REV-193-MARMAREK-A2: summary

Status: done. The code of the revision was written again on 16 Dec (section at the end); the revision and the reply to marmarek's inline comment 4928925920 are queued for the judge.

## Queued (JUDGE-QUEUE/items/ on aws, 2026-12-16T02:08Z)

| Item | Kind | What the judge does |
|---|---|---|
| REV-193-MARMAREK-A2-revision | pr-revision | publish the proof as proofs/QubesOS__qubes-gui-daemon__193-r2/, then push the signed commit and set body and title with resubmit_apply.py |
| REV-193-MARMAREK-A2-reply | reply, in_reply_to 4928925920 | after the push, post the reply in marmarek's review thread with post_apply.py |

## What is in them (lane dir on aws: /srv/qubes-lab/runs/completion-20261212/REV-193-MARMAREK-A2/)

| Part | State | Where |
|---|---|---|
| Patch | marmarek's condition `map_request_pending \|\| local_frame_winid` in `validate_override_redirect()`, with the request serial; one commit 73b5b928 on main 4d8c2519, tree 1310f3d9, +27/-5 in 2 files, unsigned, noreply author and committer, no trailers | qubes-gui-daemon-193-rev.bundle, 0001-xside-do-not-change-override-redirect-of-a-managed-window.patch |
| Code council | plan round 1, patch rounds 2-3, shape round 4: `ship` from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon on tree 1310f3d9 | COUNCIL/REV-193-MARMAREK |
| Build | `make all` with -Werror 0 warnings and black clean on main and on 73b5b928 (re-run 16 Dec 01:53Z); one commit, no test commit because the repository has no test harness for the C daemon | check-rerun-20261216-session3.log |
| Live test | bare-metal Qubes OS 4.3.2 (run 1) and Qubes OS 4.3.2 in a KVM virtual machine (runs 3-5), RPMs built as shipped, stock restored with rpm -V clean. Overridden frames: main 5/5 minimized and 88/105 races (xfwm4), 101/105 (i3); this commit 0 in all | proof-for-publish/QubesOS__qubes-gui-daemon__193/ (README 0 FAIL) |
| PR body | written again by prose_writer.py from FACTS.md (writer card, the patch, three merged bodies by marmarek), four placement fixes, round 4 cut-only with a reader test clean; 295 visible words, no placeholders | body.md, title.txt, COUNCIL/REV-193-MARMAREK-A2/round-4 |
| Reply | the round's cut text with two recorded edits; clean | reply.md, COUNCIL/REV-193-MARMAREK-A2-reply-v2/round-1 |

Mechanical checks: pr-body 0 FAIL, 1 WARN (S6 on the one required disclosure sentence); reply 0/0; commit-msg 0/0; shape 0 FAIL, 1 WARN (size 32 changed non-test lines, reason in NOTES.md); proof README 0 FAIL, 1 WARN (S6 on the one-line model list).

## Decisions the orchestrator should know

1. The reply is its own `reply` item, not a `reply_file` in the revision. resubmit_apply.py posts `reply_file` as a top-level comment (POST /issues/193/comments), but the answer belongs in marmarek's review thread (qubes-description-quality D5.1; ben on qubes-desktop-linux-manager#338). post_apply.py posts a `reply` item with `in_reply_to` there, as it did for REV-2071-DEEPLOW-reply. The reply item says to post it only after the revision is pushed.
2. The body links the proof on `main` (blob/main, raw/main for the two screenshots), not at a tracker commit. The tracker is read-only for this lane and the commit only exists after publishing, and the resume note asked for no placeholders. The folder name is new, so its content won't change after publishing.
3. The reply's round under the new standard ran as council item REV-193-MARMAREK-A2-reply-v2, round 1. council.py keeps one folder per item and round; REV-193-MARMAREK-A2-reply already has rounds 1-4, and a fifth would need its own grant.
4. Before round 4 I made four placement fixes to the writer's text that a cut-only round can't make: the disclosure sentence, `Fixes` below the folds, the screenshot links into the testing fold, and "I reproduced this" in the security grounds. After the cuts I restored that phrase and deleted one skimmed sentence. All are listed in round-4/RESPONSES.md.

## Models

- This lane: Claude Opus 5.5 wrote the commit message, FACTS.md, the PR body (in a clean prose_writer.py session), the reply, the proof README and the notes. Fable 5.2 was unavailable (family.note). The patch code is the earlier lane's Claude Opus 5.5 revision of a first version by Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json).
- Critics: GPT 6.3 Astra (round 4 cut and reader passes for both texts; earlier rounds), Gemini 4 Neon and Gemini 4 Carbon (earlier rounds).
- Fallbacks: the GPT 6.3 Astra turns of 2026-12-15T23:58:55Z-23:59:38Z wrote nothing (checked in the previous session); this session's 63 turns were all Claude Opus 5.5.

## Follow-ups for the orchestrator (not part of this item)

- resubmit_apply.py: `reply_file` can only post a top-level comment. An `in_reply_to` option there would let a revision and its review reply go out in one step.
- OPS-POST-APPLY/post_apply.py: the placeholder check `\b(?:TRACKER_SHA|TRACKER_PROOF_URL|PROOF_URL)\b` misses tokens such as `<PROOF_URL_RAW>`. This item uses none.
- perf2bm: on 15 Dec about 21:40Z its /root/e2e/LOCK and LOCK.display were held by another lane's leftover `qvm-start-daemon --all --watch`. Not re-checked since.

## 16 Dec, from 02:53Z: code written again (session 01a27cc4, Claude Opus 5.5)

The pre-judge held the revision because the authorship of tree 1310f3d9 couldn't be checked. This session wrote every changed line again (DECISION.md). The new commit c56d250f (tree acc76afa, +26/-4) has the same behaviour. The queue item REV-193-MARMAREK-A2-revision is updated in place and the reply item still waits for the push.

| Step | Result |
|---|---|
| Build and lint (CI commands) | main and c56d250f: -Werror 0 warnings, black clean |
| Shape round, item REV-193-MARMAREK-A2-code round 1 | GPT 6.3 Astra: ship, clean, on tree acc76afa |
| Live run 6, Qubes OS 4.3.2 in KVM | this tree 0/5 minimized, 0/105 race, 0/105 under i3, must-keep 13/13; main bad before and after (1/1, then 5/5 and 30/30); stock restored, rpm -V clean |
| Bare metal | not run: perf3bm's lock is held by a paused lane's leftover hold loop (left alone); the body and README say so |
| Proof | new folder proof-for-publish/QubesOS__qubes-gui-daemon__193-r3, publish as proofs/QubesOS__qubes-gui-daemon__193-r3 (r2, already published, stays as the earlier tree's proof) |
| Body | rewritten through prose_writer.py (facts changed: tree, where it ran, proof path), cut-only round REV-193-MARMAREK-A2-body-r3 clean, pr-body 0 FAIL |
| Reply | unchanged, still true |

Rewritten in this session: gui-daemon/xside.c and xside.h (commit c56d250f), the bundle and patch, FACTS.md, body.md (plus body-writer-r3.md and body-r5-input.md), the r3 proof folder and its README, DECISION.md, both queue items, NOTES.md and this section. The earlier versions are kept in round4-texts/ and superseded-tree1310f3d9/. Every turn of this session ran on Claude Opus 5.5.

Follow-up for the orchestrator: on perf3bm, /root/e2e/LOCK has been held since about 22:50Z on 15 Dec by EXP-U45-01-FABLE-A2's `flock ... while [ -e /root/e2e/U45A2/hold ]` loop, and that lane's STATUS is blocked (paused). It blocks every bare-metal run there.

## 16 Dec: answer to the pre-judge hold (session 01a27db7, Claude Opus 5.5, from 07:18Z)

The pre-judge held REV-193-MARMAREK-A2-revision (automatic round 1) because two council folders had no RESPONSES.md and the body linked the proof at `main`. Done, changing nothing else:
- COUNCIL/REV-193-MARMAREK-A2-code/round-1/RESPONSES.md: the shape round's five non-blocking points, each checked against tree acc76afa, no change.
- COUNCIL/REV-193-MARMAREK-A2-body-r3/round-1/RESPONSES.md: the 14 cuts taken, with the three edits made when the round ran: "I reproduced this" restored (security grounds), "may map it again" back to "then maps it again" (the case needs the map), and one skimmed sentence deleted. Also the reader's answers.
- body.md 602e733b -> a905125c: the proof link and both screenshot links pinned to tracker commit 8abb59f5 (README byte-identical, all three URLs answer 200, PNGs checked by eye). Only those three URL path segments differ. style-check pr-body: 0 FAIL, 1 WARN (S6 on the disclosure sentence).
- Plan round COUNCIL/REV-193-MARMAREK-A2-holdfix round 1 (GPT 6.3 Astra) agreed with pinning, but blocked on 3 points that would restructure the body against the pre-judge's instruction. They are answered in its RESPONSES.md and left for the orchestrator in the item's notes.
- Queue item updated in place (07:27Z, newer than its hold): planned_sha256 of body.md, council_record, models.hold_fix and models.hold_fix_plan_review, notes. Code, tree acc76afa, bundle e65a38f7, title, commit message, proof README and the reply item are unchanged. Thread re-checked: nothing newer than 4928925920.

Files written in this session: the three RESPONSES.md files, PLAN.md (hold-fix section and decision), PLAN-holdfix.md, council-holdfix-r1.log, body.md, round4-texts/body-before-holdfix-602e733b.md, tmp/holdfix_item.py, tmp-revision-item-before-holdfix-*.json, the queue item, this section, NOTES.md and STATUS. No off-Claude turn in this session (PI_MODEL claude-opus-5-5).
