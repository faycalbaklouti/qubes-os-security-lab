# RESUBMIT-V3-core-admin-client: summary

Lane on aws2, 16 Dec 2026, 03:24 to 05:00 UTC. Model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; the writer gate's choice, Fable unavailable at start). All assistant messages of this session are `claude-opus-5-5` (transcript out.jsonl, no refusal fallback). Nothing was pushed, posted or mailed, no subagent was started, and nothing went to Matrix.

| PR | keep or rewrite | commits | diff before and after (insertions against the base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#546](https://github.com/QubesOS/qubes-core-admin-client/pull/546) `[sec:low]` | rewrite: the posted check missed a template directory the dom0 user can't list (shown live and in unit tests as the CI user) | 2: fix b81ae05, test 539765f (tree d3341bcf) | 46 (1657a8a on 9bd168a) -> 52 (on e0746d6); the 6 added test lines are the regular-file case asked for by the council | new test fails on main, with the fix reverted, and with regular files refused; passes on the branch; CI pylint 10.00/10 and the full suite with main's 2 container errors on every commit | proof-for-publish/QubesOS__qubes-core-admin-client__546-r3/ (live run on Qubes OS 4.3.2: stock, main, earlier head, branch, 4.3.36 RPM with the fix, stock again) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-546.json (pr-revision) |
| [#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541) `[perf:low]` | rewrite: the posted commit added a second loop over the objects with a redundant cache check; now one `elif` in the existing loop | 3: test 84517bc, fix ed67ba4, test 39e87cb (tree c92aa706) | 64 (873d64a on 9bd168a) -> 40 (on e0746d6) | reconnect test fails on main and with the fix reverted; event test fails if the fill overwrites a cached state; CI pylint 10.00/10 and the full suite with main's 2 container errors on every commit | proof-for-publish/QubesOS__qubes-core-admin-client__541-r3/ (live run on bare-metal Qubes OS 4.3.2: CurrentState calls after a qubesd restart 49 / 0 / 49 for main / branch / main) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-541.json (pr-revision) |

Duplicate check: JUDGE-QUEUE (items, claimed, done, held, held-archive, held-released, prejudge, verdicts) had nothing for either PR except the creation record of #546. The tracker's docs/submissions.md lists both as ours, and no other PR covers them. Both PRs were re-read at 04:5x UTC: heads 1657a8a and 873d64a, 2 comments each (marmarek's PipelineRetry and Codecov), 0 review comments.

## Per PR

### #546

- Maintainer words: marmarek's `PipelineRetry` only (2026-12-15T03:03:49Z). No reply owed, so no reply_file.
- Decision and reasons: PR-546/DECISION.md. Plan: PR-546/PLAN.md. Facts: PR-546/FACTS.md. Push steps: PR-546/push.md.
- Councils: COUNCIL/RESUBMIT-V3-core-admin-client-PR-546 (plan round 1 clean; patch round 2 blocking, 3 points answered; patch round 3 clean), COUNCIL/RESUBMIT-V3-core-admin-client-PR-546-shape (round 1: ship, tree d3341bcf), COUNCIL/RESUBMIT-V3-core-admin-client-PR-546-prose (round 1, cut-only plus reader test: clean; 12 cuts, taken byte for byte).
- New title: `qvm-template: allow only regular files and directories [sec:low]` (two critic families asked for the subject to name directories).

### #541

- Maintainer words: marmarek's `PipelineRetry` only (2026-12-15T03:05:18Z). No reply owed, so no reply_file.
- Decision and reasons: PR-541/DECISION.md. Plan: PR-541/PLAN.md. Facts: PR-541/FACTS.md. Push steps: PR-541/push.md.
- Councils: COUNCIL/RESUBMIT-V3-core-admin-client-PR-541 (plan round 1 blocking, 4 points answered; patch rounds 2 and 3 clean), COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-shape (round 1: ship, tree c92aa706), COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-prose (round 1, cut-only plus reader test: clean; 9 cuts, taken byte for byte).
- New title: `Fill empty power state caches from admin.vm.List [perf:low]` (the fix commit's subject; the file's history uses no `app:` prefix).

## Style-check warnings and their answers

Commit messages (5), both shape checks and both proof READMEs: 0 failures, 0 warnings. #541 body.md: 0 failures, 0 warnings. #546 body.md: 0 failures, 3 warnings, answered here:

- `lead` (the first sentence names code): it names the command `qvm-template install`, through which the malicious package enters, because the security grounds come first with the attacker as subject (D4.1). It names no file, function or variable.
- `S6 long_sentence` and `W12 possessive`, both on the same 42-word sentence: it is the "what was shown" ground, one demonstration with its two effects. The body comes from prose_writer.py and the cut round, and this lane may change it only to restore a fact a cut removed (15 Dec standard), so the sentence stays as the council reviewed it.

The proof READMEs passed after rewording what the checker flagged on the first run: the missing disclosure line on both, one KSM mention outside a timing claim on #541, and D0 warnings on parentheticals, possessives and identifier density. The writer of those pages is Claude Opus 5.5 (this lane).

## Models, per step

From RESUBMIT-ATTRIB/attribution.json (earlier steps) and this lane's transcript and council records (this lane's steps). The same text is in each queue item's `models` field.

| step | #546 | #541 |
|---|---|---|
| finding | Gemini 4 Carbon (EXP-U1b, original finding). The gap in the posted check was first recorded by lane RESUBMIT-CODE-core-admin-client on Claude Fable 5.2 (its notes; its transcript is not on aws2), and this lane reproduced it on Claude Opus 5.5 | unknown (RESUBMIT-ATTRIB: 9-12 Dec expansion passes, no session on record) |
| verification | Claude Opus 5.5 (EXP-U1b-ver, 12 Dec); Claude Opus 5.5 (this lane: tar reproduction, unit arms, CI jobs, live run, template header check) | Claude Opus 5.5 (L1-e2e-dom0, 12 Dec); Claude Opus 5.5 (this lane: unit arms, CI jobs, live run) |
| code | Claude Opus 5.5 (this lane, every line; the posted 1657a8a was Claude Opus 5.5 too) | Claude Opus 5.5 (this lane, every line; the posted 873d64a was Claude Opus 5.5 too) |
| review | Claude Opus 5.5 (judge JQ12-U1b, 12 Dec); GPT 6.3 Astra (plan r1, patch r3, shape, prose); Gemini 4 Neon (patch r2, where GPT 6.3 Astra returned an empty answer) | Claude Opus 5.5 (judge JQ2-L1, 12 Dec); GPT 6.3 Astra (plan r1, patch r2 and r3, shape, prose) |
| text | Claude Fable 5.1 (body, prose_writer.py), cut by GPT 6.3 Astra in the cut-only round; Claude Opus 5.5 (commit messages and title, FACTS.md, disclosure sentence, proof README) | same |
| kind judgement | Claude Opus 5.5 (JQ12-U1b set [sec:low]; this lane kept it) | unknown for the original [perf:low]; this lane (Claude Opus 5.5) kept it |

This lane's transcript: every assistant message is `claude-opus-5-5` (no refusal fallback). The prose writer runs recorded `claude-fable-5-1` (prose.log, prose2.log, prose3.log). Council critics were checked against the actual model of each answer (SUMMARY.md of every round).

## Earlier reworks

Lanes RESUBMIT-CODE-core-admin-client (PR-546, a6720915) and RESUBMIT-CODE-core-admin-client-w2a (PR-541, c401443b) chose the same designs but queued nothing. They ran on another lane host, whose transcripts aren't on aws2, so their code counts as unverified: this lane wrote every line again and ran its own proofs. Their notes and logs were read as input only.

## Noticed, not changed

- `test_300_r4_no_space` (two backup-compatibility classes) errors on main and on every commit in an unprivileged container (`sudo mount` of a tmpfs). That's an environment limit, not code.
- `test_071_validators` errored once while three CI containers shared the host (Xvfb under load); a solo run is clean.
- In #541's arms, the user journal on the test machine had one `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'` per arm, main included.
- The live run's widget screen captures stay internal (perf2bm /root/e2e/RV3C541/shots): they show other lanes' windows and qube names on the shared display.

## Cleanup

Both live runs held /root/e2e/LOCK (and LOCK.display on perf2bm) and wrote SWAP.log START/END lines. All throwaway qubes and templates were removed, stock packages were restored and verified with `rpm -V` and `rpm -K`, the scratch home directory on the dom0 lab and all RPM copies were deleted, and the lane's CI image on the lab host was removed. The run logs stay in /root/e2e/RV3C546 (dom0 lab) and /root/e2e/RV3C541 (perf2bm).
