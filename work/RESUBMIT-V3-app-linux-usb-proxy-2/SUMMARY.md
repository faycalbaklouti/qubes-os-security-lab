# SUMMARY: RESUBMIT-V3-app-linux-usb-proxy-2 (resumed 17 Dec for ben-grande's review of #65)

Writer of everything in this lane: Claude Opus 5.5 (lane.conf anthropic/claude-opus-5-5; 579 of 579 assistant messages in /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/out.jsonl are claude-opus-5-5, with no refusal fallback).

| PR | keep or rewrite | commits | diff before and after (vs main 9d4e53d) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#66](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66) `[bug:mid]` | keep (decided 16 Dec). The judge pushed it signed on 16 Dec 09:06 UTC as 3a15981, tree 8de59312, which equals the tree of shape round 2's `ship`. No reviews or comments since (live 17 Dec 15:52 UTC). | b1c6d3c fix, 3a15981 test | 2 files, +24/-4, before and after | TC_30 16 OK, fix-reverted arm red (16 Dec) | `66-commit-split` (published 16 Dec) | `RESUBMIT-V3-app-linux-usb-proxy-2-PR-66`, done |
| [#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) `[bug:mid]` | rewrite (ben-grande's review 6388377284, 17 Dec) | 0fff5af `q-dev: update the cache after attach or detach succeeds` (tree 86a6ae6f); ab3c29a `q-dev: list attachments from the cache again` (fbe494a + backend fix squashed, as ben allowed; tree f23d6ed8); 1d44ef0 `q-dev: add tests for attachments listed from the cache` (tree 642897d8) | before (PR head 227e4ad): 2 files, +75/-16. After: 2 files, +218/-22 (69 non-test lines, 118 significant test lines). The review asked for new behaviour, not a smaller diff | TC_30 15/15/22 per commit. PR head 227e4ad fails 4 of the new tests. Without the hold, without the comparison after the call, or without the one-call check, its tests fail. mypy clean | `proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec` (to publish), with live runs on bare-metal Qubes OS 4.3.2 of this exact tree | `-PR-65` (pr-revision) and `-PR-65-reply-attach`, `-reply-detach`, `-reply-events` (reply, one per thread), all `"priority": "maintainer"` and all **held for shape round 4** |

## #65: what changed and why
- ben asked to drop the cache entry on any exception (a paused qube raises `QubesVMNotRunningError`), and not to change the cache before the attach or detach is made, without duplicated events. He also allowed squashing the first two commits.
- The cache is now set only after the qrexec call succeeds. While a call runs, `on_qdb_change` keeps that port's cached value, so the QubesDB watch skips that port's event and the caller sends the only one. When the call ends, `_release_port` runs the comparison again if something was held back, so a failed call that still detached, or an unplug, is reported once. `_hold_port` refuses a second attach or detach of a busy port.
- Live, bare-metal perf3bm (17 Dec 15:20 to 15:32 UTC, boot_id 7824a2b8, KSM off):

  | Case | 227e4ad (before) | this branch |
  |---|---|---|
  | E: attach to a paused qube | listed as attached; attach refused after unpause | not listed; attach works |
  | F: detach from a paused backend | hidden; detach refused after unpause | still listed; detach works |
  | G: 5 cycles, attach/detach events | 5/5 | 5/5, and 10/5 without the hold |
  | H: detach that disconnects, then fails | 1 event (stock: 0) | 1 event |
  | I: two detaches at once | first refused "not attached" | second refused "already being attached or detached" |

  A to D (normal use, qubesd restart, failed calls) match stock 4.3.6.

## Council (aws2 /srv/lanes/council/, copies in COUNCIL/ on the lab host; every round has its RESPONSES.md)
- Code `RESUBMIT-V3-app-linux-usb-proxy-2-PR-65`, critic GPT 6.3 Astra in every round:
  - round 1 (plan): blocking, 5 points. All answered; the design gained the comparison after the call, the one-call check and the exact exception classes, and the commit order changed.
  - round 2 (patch): blocking, 1 point (an uncached port), answered with a code change.
  - round 3 (shape, tree 39411d8b): **shrink**. Its 2 removals took out the round-2 addition, which made a busy port look free to auto-attach. That gives tree 642897d8, which is the same tree as before round 2.
  - **Round 4 is needed on 642897d8** (GRANT-ROUND-4; the inputs in PR-65/ are ready).
- Body `-PR-65-body` round 1 (prose, GPT 6.3 Astra): clean. I took the cut text with 2 restorations (a list separator, and the behaviour sentence on refusing a second call) and 3 deletions the reader flagged, all recorded.
- Replies `-reply-attach`, `-reply-detach`, `-reply-events` round 1 (reply, GPT 6.3 Astra): clean. The final texts are the cut texts byte for byte.

## style-check
- Commit messages (`--kind commit-msg`): 0/0 on all three.
- Branch (`--kind shape --git ... --base origin/main`): 0 FAIL, 2 WARN.
  - WARN size, 69 non-test lines. About 20 lines restore fbe494a (14 of them delete `get_all_devices`), and about 49 are the fix. Option B (rollback in `finally`) would be smaller, but it keeps the early update ben rejected. No smaller change gives "only after success" and "no duplicate events" together.
  - WARN test-ratio, 118/30 = 3.9 (WARN up to 120). The tests cover what ben asked about: the paused qube in both handlers, no duplicate events, and the cache changing only after the call. They also cover the three correctness cases of the new hold: a failed call after a real change, an unplug during a call, and a second call on a busy port. Each test fails when its piece is removed. Setup lives in the fixture and three helpers.
- Body (`--kind pr-body`, title unchanged): 0/0, 227 visible words.
- Replies (`--kind reply`): attach 0/0 and events 0/0. Detach has 1 WARN (S6 semicolon), which the critic's cut introduced. I kept it byte for byte, since an edit after the round would need another review.
- Proof README (`--kind issue`): 0/0. The first run failed on lab qube names and the word KSM in the text. Both now point to the logs, which carry them.

## Models, per step (#65)
| Step | Model |
|---|---|
| finding | ben-grande (the paused-qube case and the early cache update, a person); GPT 6.3 Astra (council: failed call after a change, overlapping calls, unplug, the uncached-port race); Claude Opus 5.5 (earlier lane: failed calls not undone); #11379 itself unknown (attribution-v1.json) |
| verification | Claude Opus 5.5 (this lane: unit arms, perf3bm live runs) |
| code | Claude Opus 5.5 (this lane: commit 1 and the test rework); commit 2 is fbe494a (Ben Grande) plus the backend fix by Claude Opus 5.5 (lane RESUBMIT-V3-app-linux-usb-proxy, attempt-2/out.jsonl) |
| review | GPT 6.3 Astra (plan, patch and shape rounds; prose and reply rounds); shape round 4 pending |
| text | Claude Opus 5.5 (prose_writer.py, MODEL.txt claude-opus-5-5, for the body and the three replies; edits and disclosure by this lane); cuts by GPT 6.3 Astra |
| kind judgement | `[bug:mid]` kept (original unknown; re-checked earlier by Claude Opus 5.5 and GPT 6.3 Astra; functional bug, no security claim) |

## For the orchestrator
1. Grant shape round 4 for `RESUBMIT-V3-app-linux-usb-proxy-2-PR-65` on tree 642897d8 (held note in JUDGE-QUEUE/held/ has the exact command). On `ship`, remove the four held notes.
2. Publish `proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/` (43 files, `git check-ignore` clean). PROOF_URL in body.md and the three replies points to its README.md.
3. Order: push the pr-revision first (no title change, no reply_file), then post the three replies in their threads (in_reply_to 4959885534, 4959889468, 4959935515).
4. Checked at 17 Dec 15:52 UTC: #65 head 227e4ad, main 9d4e53d, PR `updated_at` still 09:30:03Z, no new issue comments. The review-comment query hit the anonymous rate limit, but a new review comment would have moved `updated_at`.
5. Known limit, stated on the proof page: an attach that starts in the milliseconds between a plug and the QubesDB watch still sends one extra `device-attach`, as before this PR.

## Lab hygiene
- perf3bm: one locked run, 15:20:21 to 15:32:57 UTC (SWAP.log START, SWAP and END lines). Stock qubes-usb-proxy-dom0-4.3.6 is back with `rpm -V` clean. Throwaway qubes e2e-v4usb-back and e2e-v4usb-front were removed, 0 left. A second run, queued for tree 39411d8b, was cancelled before it took the lock, and its directory was removed. /root/e2e/V4USB keeps the logs and the three test RPMs.
- aws3 and aws4 didn't answer SSH (timed out), so the three small noarch RPM builds ran on aws2 under nice.

## PR-65, shape round 4 point N3 (17 Dec 18:2xZ, Claude Opus 5.5)

The message of commit 1 no longer says only the caller reports a successful attach or detach, and the hold sentence now names its condition (a port already in the cache). Trees unchanged (642897d8). New commits 3fdfe2a 92bb842 a7c7646 (old head 1d44ef0). The same claim was narrowed in body.md and in the events reply; the attach and detach replies did not repeat it. style-check: 0 FAIL. Old and new texts, diffs and hashes: PR-65/n3-review/. Waiting for a cross-family review of that folder. Holds unchanged.

## N3-REVIEW follow-up (17 Dec ~18:40Z)

The events reply for #65 is revised per N3-REVIEW (GPT 6.3 Astra): the gap sentence no longer states timing or certainty, "as before" and "still" are cut, and ", so it sends no second event" is cut. Writer: Claude Opus 5.5. Commit messages, PR body and tree (642897d8, head a7c7646) are unchanged. style-check --kind reply: 0 FAIL, 0 WARN. Files: PR-65/n3-review/ (reply-events.reviewed.md, reply-events.final.new.md, reply-events.review-fix.diff). All four holds stay. Open point for the orchestrator: proof README line 37 repeats the rejected gap wording; a proposed rewording is in n3-review/README.md.


## Hold fix, PR-65 proof page (17 Dec ~19:5xZ, Claude Opus 5.5, anthropic/claude-opus-5-5)

The pre-judge held RESUBMIT-V3-app-linux-usb-proxy-2-PR-65 because the published proof page was out of date (hold text in PR-65/proof-fix/HOLD.md). All four points are fixed in proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/:

| Point | Fix |
|---|---|
| branch-patches/0001 had the old commit-1 message | all three patches regenerated with `git format-patch 9d4e53d..a7c7646`; `git am` on 9d4e53d gives trees 86a6ae6f, f23d6ed8, 642897d8; "only the caller" no longer appears |
| gap sentence had the wording N3-REVIEW rejected | now says the same as the events reply that passed N3-REVIEW-3 |
| commit table stated the hold without the cache condition | "For cached ports, the QubesDB watch defers attachment changes until the call ends" |
| models table said the N3 review was pending | the item's `models.review` and `council` now record N3-REVIEW, -2 and -3 and the proof-page council; the pipeline regenerates the table |

Two more lines changed after the plan critique: case G now gives the observed count instead of "every attach is reported twice", and the disclosure line credits Ben Grande's fbe494a.

Council (critic GPT 6.3 Astra): RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof round 1 (plan, 3 blocking points, answered) and round 2 (prose, cut-only, clean). RESPONSES.md is in both rounds. `style-check --kind issue` on the final README: 0 failures, 0 warnings. Renders checked on desktop and phone, light and dark. No file in the folder is ignored by the tracker's .gitignore (only `!proofs/**/*.log` re-include rules matched).

Code, commits, trees and bundle are unchanged: head a7c7646, tree 642897d892276198766e2c2bbf492238a79b32f6, bundle sha256 ccd5382a...9be8. body.md, push.md and the three replies have PROOF_URL back in place of the old permalink. In body.md and reply-events.final.md that is the only change against the bytes N3-REVIEW-3 passed, checked with cmp. push.md also drops the "N3 review pending" clause. All four items now point `proof` at the local folder, so the publisher republishes it once and fills the same permalink into all five texts. Old and new files, diffs and the item update script are in PR-65/proof-fix/.

Models for this hold fix: README and item edits, patch regeneration and checks by Claude Opus 5.5 (this lane); review by GPT 6.3 Astra (openai/gpt-6.3-astra, council rounds above).
