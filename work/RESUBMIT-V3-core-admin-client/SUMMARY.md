# RESUBMIT-V3-core-admin-client: summary

Lane on aws2. First pass 16 Dec 2026, 03:24 to 05:00 UTC; resumed 17 Dec 2026, 03:08 to 03:58 UTC for #541, after upstream merged #445 into `main` and #541 got a merge conflict; resumed again 17 Dec from 14:27 UTC, when proof_step.py held the #541 item over its proof README. Model in all three sessions: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, the writer gate's choice while Fable is unavailable; every assistant message of the three transcripts, attempt-1/out.jsonl, attempt-2/out.jsonl and out.jsonl, is `claude-opus-5-5`, no refusal fallback). Nothing was pushed, posted or mailed, no subagent was started, and nothing went to Matrix.

| PR | keep or rewrite | commits | diff before and after (insertions against the base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#546](https://github.com/QubesOS/qubes-core-admin-client/pull/546) `[sec:low]` | rewrite (16 Dec), posted by the judge on 16 Dec | 2: fix b81ae05, test 539765f (tree d3341bcf) | 46 -> 52 | see the 16 Dec record below | proof-for-publish/QubesOS__qubes-core-admin-client__546-r3/ | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-546.json (done) |
| [#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541) `[perf:low]` | rebase of the 16 Dec rewrite onto `main` 5045a7b (overlap with #445, not superseded) | 3: test 711a7df, fix 456f758, test 6ae22af (tree 63b99eb1) | 40 (3e3dbeb on e0746d6) -> 40 (6ae22af on 5045a7b) | reconnect test fails on `main` 5045a7b and with the fix reverted; event test fails if the fill overwrites a cached state; CI pylint 10.00/10 and the full suite with `main`'s 2 container errors on every commit | proof-for-publish/QubesOS__qubes-core-admin-client__541-r4/ (live run on bare-metal Qubes OS 4.3.2: `admin.vm.CurrentState` calls after a qubesd restart 39 / 0 / 39 and at start 39 / 0 / 39 for `main` / branch / `main`) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-541-r4.json (pr-revision; held at 03:59 UTC over the README's CI-log glob, README fixed and item touched at 14:33 UTC) |

## #541, 17 Dec 14:27 UTC: proof hold

- Hold: proof_step.py held RESUBMIT-V3-core-admin-client-PR-541-r4 at 03:59 UTC because the proof README wrote the CI logs as the glob `logs/ci-*.log`. Its file check reads every backticked `logs/...` token as a literal path, so the glob counted as one missing file.
- The four logs were in the folder all along: ci-main-5045a7b.log, ci-c1-test-711a7df.log, ci-c2-fix-456f758.log and ci-c3-test-6ae22af.log. Each one names its commit, ran as `gitlab-runner`, and shows pylint at 10.00/10 and `FAILED (errors=2, ...)` from the two `test_300_r4_no_space` classes. They differ from the originals in r4/ci/logs only in the image tag (`rv4cac-ci` shown as `cac-ci`), so nothing needed restoring.
- Fix: the README now names the four logs as links. That one sentence is the only change (the copy from before the fix is internal/README-541-r4-before-ci-log-names.md). The body, the bundle, the tree and FACTS.md are unchanged, and neither body.md nor FACTS.md uses the glob.
- Checks on the fixed folder: proof_step.py's file check, run with its own regexes (internal/evidence_check_541r4.py), finds 13 references and none missing. `git check-ignore` matches no file except through the `!proofs/**/*.log` re-include. gemini_text_check.py, run from aws2 as proof_step.py runs it, says OK. style-check `--kind issue` gives 0 failures and 0 warnings, with the same INFO lines as before the edit.
- State checked before touching the item: #541's head is still 3e3dbeb (GitHub snapshot of 10:10 UTC: 2 comments, 0 reviews), and upstream `main` is still 5045a7b (clone fetched at 14:10 UTC), so the queued tree 63b99eb1 is current.
- Item touched at 14:33 UTC with one sentence added to its notes; every other field is unchanged. The held record stays for the orchestrator to release.
- Model for every step of this session (the README edit, the checks, these notes): Claude Opus 5.5.

## #541, 17 Dec resume

- State: open, head 3e3dbeb (our signed 16 Dec revision), `mergeable_state: dirty` since #445 was merged (17 Dec 02:27 UTC: 723b9f1, aad17bf, 2036cc5, merge 5045a7b). The only maintainer word is marmarek's `PipelineRetry` of 15 Dec 03:05 UTC, a CI retrigger; we never answered it and no reply is owed, so the item has no reply_file. The #445 thread doesn't mention #541.
- Decision: overlap, not superseded and not independent (PR-541/DECISION.md). #445 rewrote `refresh_cache()` but, like the old code, gives the listed power state only to objects it creates, and the `connection-established` handler still clears the cached state of every existing object. The rebase keeps only what `main` lacks: one `elif` after #445's rename branch, the existing protected-access pragma idiom, and the two tests renumbered to test_019 and test_020 after #445's test_013 to test_018. Commit messages and title unchanged.
- Code: every line of the three commits written in this session by Claude Opus 5.5, in the checkout with the edit tool. They repeat this lane's own 16 Dec lines (attempt-1/out.jsonl) on the new loop.
- Councils: COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-shape/round-2 (GPT 6.3 Astra, `ship`, tree 63b99eb1, RESPONSES.md, TREE.txt) and COUNCIL/RESUBMIT-V3-core-admin-client-PR-541-prose/round-2 and round-3 (GPT 6.3 Astra, cut-only with reader tests, both clean). The 16 Dec plan and patch rounds (COUNCIL/RESUBMIT-V3-core-admin-client-PR-541) still cover the design, which didn't change.
- Body: the live body edited in place, as the orchestrator's note asked ("a one-line body update if the numbers changed"), plus the two sentences #445 made untrue (caching off now names `get_power_state()`; the #445 conflict sentence is gone). In round 2 I rejected cut 1 (it put a frame before the main clause of the first sentence, style-check `WARN T1 [high]`) and the split in cut 5 (it made the testing fold six sentences, over the limit of five); round 3 reviewed that version, and body.md is round 3's cut text byte for byte. Title unchanged.
- Live run: perf2bm under /root/e2e/LOCK and LOCK.display, 03:27 to 03:36 UTC, two SWAP START/END pairs. The first run counted no call in any window, `main` included: another lane moves this dom0's clock, the journal holds out-of-order timestamps, and `journalctl --since/--until` missed the entries. The counting run reads the journal by cursor with the same 15 s and 30 s windows. The proof README says so and publishes the first run's log.

## Style-check results and answers

- Commit messages (3): 0 failures, 0 warnings; one low INFO on "is cached" in the fix message, a passive whose subject is the topic (the cache), kept as reviewed on 16 Dec.
- Shape (`--kind shape --git work/cac --base origin/main`): 0 failures, 0 warnings, tree 63b99eb1.
- body.md (`--kind pr-body`): 0 failures, 3 warnings, all on the disclosure sentence (`S6 long_sentence`, two `S6 dash_semicolon`). It is the live PR's sentence word for word, in the account-wide form the MODELS-SENTENCE-20261216 lane wrote and today's DISCLOSURE-AUDIT passed; splitting it would break the rule that the body ends with one disclosure sentence.
- Proof README (`--kind issue`): 0 failures, 0 warnings after removing a KSM mention outside a timing claim and splitting three sentences.

## Models, per step (#541, as in the queue item's `models` field)

| step | model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB with DEEP-ATTRIB: 9-12 Dec expansion passes, no session on record) |
| verification | Claude Opus 5.5 (L1-e2e-dom0, 12 Dec); Claude Opus 5.5 (this lane, 16 and 17 Dec: unit arms, CI jobs, live runs) |
| code | Claude Opus 5.5 (this lane, every line of 711a7df, 456f758, 6ae22af; the first posted 873d64a was Claude Opus 5.5 too) |
| review | Claude Opus 5.5 (judge JQ2-L1, 12 Dec); GPT 6.3 Astra (plan r1, patch r2 and r3, shape r1 on 16 Dec; shape r2 on tree 63b99eb1 and prose r2 and r3 on 17 Dec) |
| text | Claude Fable 5.1 (16 Dec body via prose_writer.py), cut by GPT 6.3 Astra; Claude Opus 5.5 (17 Dec edits, commit messages, FACTS.md, disclosure sentence, proof README); models clause from the MODELS-SENTENCE-20261216 lane |
| kind judgement | unknown for the original `[perf:low]`; this lane (Claude Opus 5.5) kept it |

The 17 Dec critics answered as `gpt-6.3-astra` in every round (council SUMMARY.md lists the actual model of each answer).

## Noticed, not changed

- RESUBMIT-ATTRIB/attribution.json, the file DEEP-ATTRIB updated in place, is missing on the lab host; only attribution-v1.json, the untouched input, is there. Copies of the updated file survive in aws2 lane scratch dirs, for example /srv/lanes/PREJUDGE-20261216-0441-1/scratch/attribution.json. For the orchestrator: restore it before other lanes read the earlier steps from the v1 file.
- On perf2bm, other lanes' clock tests leave the journal's wall-clock timestamps out of order, so any `journalctl --since/--until` count there can silently miss entries. Count by journal cursor instead.
- In every arm of both runs, the user journal had one `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'`, `main` included.

## Cleanup (17 Dec)

The live runs held /root/e2e/LOCK and LOCK.display and wrote SWAP.log START/END lines; stock packages were restored with `rpm -V` as before (only the old `/var/run/qubes` mode difference), the throwaway qube and the qubesd drop-in were removed, and the lock was released. The two images on the lab host (localhost/rv4cac-ci:f45, localhost/rv4cac-f41build) and all RPM and bundle copies on the lab host, perf2bm and aws2 scratch were deleted. Run logs stay in /root/e2e/RV4C541 (perf2bm) and r4/ (lab lane dir).

## 16 Dec 2026 record (first pass)

Lane on aws2, 16 Dec 2026, 03:24 to 05:00 UTC. Model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; the writer gate's choice, Fable unavailable at start). All assistant messages of this session are `claude-opus-5-5` (transcript out.jsonl, no refusal fallback). Nothing was pushed, posted or mailed, no subagent was started, and nothing went to Matrix.

| PR | keep or rewrite | commits | diff before and after (insertions against the base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#546](https://github.com/QubesOS/qubes-core-admin-client/pull/546) `[sec:low]` | rewrite: the posted check missed a template directory the dom0 user can't list (shown live and in unit tests as the CI user) | 2: fix b81ae05, test 539765f (tree d3341bcf) | 46 (1657a8a on 9bd168a) -> 52 (on e0746d6); the 6 added test lines are the regular-file case asked for by the council | new test fails on main, with the fix reverted, and with regular files refused; passes on the branch; CI pylint 10.00/10 and the full suite with main's 2 container errors on every commit | proof-for-publish/QubesOS__qubes-core-admin-client__546-r3/ (live run on Qubes OS 4.3.2: stock, main, earlier head, branch, 4.3.36 RPM with the fix, stock again) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-546.json (pr-revision) |
| [#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541) `[perf:low]` | rewrite: the posted commit added a second loop over the objects with a redundant cache check; now one `elif` in the existing loop | 3: test 84517bc, fix ed67ba4, test 39e87cb (tree c92aa706) | 64 (873d64a on 9bd168a) -> 40 (on e0746d6) | reconnect test fails on main and with the fix reverted; event test fails if the fill overwrites a cached state; CI pylint 10.00/10 and the full suite with main's 2 container errors on every commit | proof-for-publish/QubesOS__qubes-core-admin-client__541-r3/ (live run on bare-metal Qubes OS 4.3.2: CurrentState calls after a qubesd restart 49 / 0 / 49 for main / branch / main) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-541.json (pr-revision) |

Duplicate check: JUDGE-QUEUE (items, claimed, done, held, held-archive, held-released, prejudge, verdicts) had nothing for either PR except the creation record of #546. The tracker's docs/submissions.md lists both as ours, and no other PR covers them. Both PRs were re-read at 04:5x UTC: heads 1657a8a and 873d64a, 2 comments each (marmarek's PipelineRetry and Codecov), 0 review comments.

### Per PR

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

### Style-check warnings and their answers

Commit messages (5), both shape checks and both proof READMEs: 0 failures, 0 warnings. #541 body.md: 0 failures, 0 warnings. #546 body.md: 0 failures, 3 warnings, answered here:

- `lead` (the first sentence names code): it names the command `qvm-template install`, through which the malicious package enters, because the security grounds come first with the attacker as subject (D4.1). It names no file, function or variable.
- `S6 long_sentence` and `W12 possessive`, both on the same 42-word sentence: it is the "what was shown" ground, one demonstration with its two effects. The body comes from prose_writer.py and the cut round, and this lane may change it only to restore a fact a cut removed (15 Dec standard), so the sentence stays as the council reviewed it.

The proof READMEs passed after rewording what the checker flagged on the first run: the missing disclosure line on both, one KSM mention outside a timing claim on #541, and D0 warnings on parentheticals, possessives and identifier density. The writer of those pages is Claude Opus 5.5 (this lane).

### Models, per step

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

### Earlier reworks

Lanes RESUBMIT-CODE-core-admin-client (PR-546, a6720915) and RESUBMIT-CODE-core-admin-client-w2a (PR-541, c401443b) chose the same designs but queued nothing. They ran on another lane host, whose transcripts aren't on aws2, so their code counts as unverified: this lane wrote every line again and ran its own proofs. Their notes and logs were read as input only.

### Noticed, not changed

- `test_300_r4_no_space` (two backup-compatibility classes) errors on main and on every commit in an unprivileged container (`sudo mount` of a tmpfs). That's an environment limit, not code.
- `test_071_validators` errored once while three CI containers shared the host (Xvfb under load); a solo run is clean.
- In #541's arms, the user journal on the test machine had one `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'` per arm, main included.
- The live run's widget screen captures stay internal (perf2bm /root/e2e/RV3C541/shots): they show other lanes' windows and qube names on the shared display.

### Cleanup

Both live runs held /root/e2e/LOCK (and LOCK.display on perf2bm) and wrote SWAP.log START/END lines. All throwaway qubes and templates were removed, stock packages were restored and verified with `rpm -V` and `rpm -K`, the scratch home directory on the dom0 lab and all RPM copies were deleted, and the lane's CI image on the lab host was removed. The run logs stay in /root/e2e/RV3C546 (dom0 lab) and /root/e2e/RV3C541 (perf2bm).