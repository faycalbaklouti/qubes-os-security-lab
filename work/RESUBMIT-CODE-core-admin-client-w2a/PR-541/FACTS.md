# Facts for QubesOS/qubes-core-admin-client#541

Internal input for the prose step. Claude Opus 5.5 prepared the facts for c401443b (tree 43b50ff4). GPT 6.3 Astra checked the completed live run and recorded the counts and limits on 15 Dec 2026. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin-client/pull/541, branch `faycalbaklouti:power-state-from-vm-list`, base `main`. One commit replaces the PR's one commit.
- Title today: `app: fill empty power-state caches from admin.vm.List [perf:low]`. New title: the commit subject plus the tag, `Fill empty power state caches from admin.vm.List [perf:low]`.
- No issue exists, so there is no issue line. No companion PR.
- No review and no comment by a person on the PR: only marmarek's PipelineRetry of 15 Dec 03:05 UTC. So no reply goes with the revision.

## Facts

- [V] Symptom: clients such as qvm-start-daemon and the domains widget (qui-domains) can ask `admin.vm.CurrentState` for existing qubes at startup or after a qubesd restart even though `admin.vm.List` just returned their states.
- [V] Cause: the handler of `connection-established` drops every cached power state, and the next `admin.vm.List` reply sets the state only on objects created from it (`get_blind()`, 79c7392). Objects that already exist keep an empty cache, so each read asks qubesd.
- [V] Change: `VMCollection.refresh_cache()` fills an empty power-state cache of an existing object from the same reply, in the loop that already reconciles the existing objects with it. A cached state stays, because an event may have set a newer one, for example `Halting` after `domain-pre-shutdown`.
- [V, only if the text explains the design] Why here: one more branch in the existing reconcile loop, no second pass over the objects; the state comes from the same place `get_blind()` takes it; with caching off `refresh_cache()` already drops `state` from the reply, so nothing is cached then.
- [V] Live: 30 s from a qubesd restart, main e0746d6 / c401443b / main e0746d6 again: 35 / 0 / 39 `admin.vm.CurrentState` calls out of 90 / 55 / 97 logged calls. These are host totals, not counts attributed to individual processes or measurements of elapsed time.
- [F] The 15 s startup windows had 70 / 1 / 36 state calls out of 341 / 223 / 1054. The one remaining call concerned the test qube. Two unrelated TemplateVM creations overlap the last startup window. No `admin.vm.Create.*` or `admin.vm.Start` calls appear in any restart window.
- [F] Bare-metal Qubes OS 4.3.2, KSM off in dom0. The run used qubes-core-dom0 main d6f47cb4 with 4.4.3 client RPMs in all three arms. The 4.3 packages were restored afterwards, not used as either measured baseline. Only qubes-dom0-current was logged as enabled. Do not claim security-testing freshness.
- [V] Verification, unit: test_013 fills existing objects from a second list reply without `admin.vm.CurrentState`; test_014 keeps a state set by an event. test_013 fails on main and with the `app.py` hunk reverted; test_014 fails when the fill overwrites a cached state.
- [V] In all three arms qvm-ls showed Halted, Running, then Halted; qubes-guid ran for the test qube. Both session tools remained running. The widget menu was not inspected.
- [F] Each arm logged one traceback and the same `ProtocolError` for `admin.vm.device.webcam.Attached`. The package check returned 1 before and after with only the same mode difference on `/var/run/qubes`. The run removed the test qube and logging override, restored stock packages and left qubesd active.
- [P] Evidence: `PR-541/proof-r2/raw/run-541.log`, six `calls-*.txt` journals, daemon logs, `e541.sh`, and `../ci/` relative to the raw directory. A Claude writer must add the README before publication. The judge supplies the permanent link for `QubesOS__qubes-core-admin-client__541-r2`.
- [F] CI's commands in the CI image GitLab uses: `TC_00_VMCollection` 15 tests OK, pylint 10.00/10, the full suite 895 tests with the same 2 errors as main (test_300_r4_no_space, a `sudo mount` in the container). A first full run with two other container jobs in parallel also hit an X connection reset in test_071_validators; run alone it passes, as on main.
- [F] Release 4.3 has the same gap: its `refresh_cache()` reconciles existing objects the same way and its `get_blind()` takes the state from the list (79c7392 is on `release4.3`). The dictionary is named `_vm_list` there, so a backport needs that name in the new line.
- [X] Lab qube names, lane names, KSM and host details beyond the release, the run on another test host whose dom0 hostname broke qvm-start-daemon in every arm (its numbers measure nothing and are not used).

## What changed in this revision

- `qubesadmin/app.py`: one `elif` at the end of the reconcile loop in `refresh_cache()` (5 lines) replaces the posted second loop with its extra `cache_enabled` check, `typing.cast` and five-line comment (12 lines).
- Tests: two in `TC_00_VMCollection` (38 lines) instead of three (52 lines); the dropped one fed a reply without `state=`, which qubesd never sends.
- Commit message: no `app:` prefix, no `Co-authored-by` trailer.
- Base: current `main` e0746d6 instead of 9bd168a.
- `git diff --shortstat` against the base: 64 insertions before, 43 insertions after.

## Models, for the disclosure line (from RESUBMIT-ATTRIB/attribution.json and this lane's records)

- Finding: not on record (found in the 9 to 12 Dec audit passes; the attribution record names no session).
- Verification: Claude Opus 5.5 (12 Dec run, this revision's unit arms, CI and live test setup); GPT 6.3 Astra (checked the completed run, counted the six journals and checked cleanup).
- Patch: Claude Opus 5.5 (the posted commit, and this revision's code, tests and commit message).
- Review: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (this revision's council rounds).
- Text: to be written by the prose step.
