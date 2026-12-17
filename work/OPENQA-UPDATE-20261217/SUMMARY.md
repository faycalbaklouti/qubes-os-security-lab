# OPENQA-UPDATE-20261217: openQA "Qubes OS updates" R4.3 build 2026121704-4.3, failure triage

Priority: maintainer (ben-grande asked in the status room on 17 Dec 10:29 UTC: "Check failures on openqa update
group, especially the ones related to restoring backup, as you have modified those.").

## Result

- One failure is ours: `system_tests_dispvm`. Our release4.3 backport QubesOS/qubes-core-admin#1005 (merged
  12 Dec, in qubes-core-dom0 4.3.54) took "Skip cleanup of named disposables" from #867 without "Cancel startup on
  request for domain to stop". `DispVM.cleanup()` then deletes a preloaded disposable that is still starting.
  The leaked qube fails the teardown of every later test. The evidence for the race is openQA's own log of job
  209536 (the `DispVM.cleanup()` traceback ending in "Logical volume ... in use"). On the bare-metal test machine the
  first integration runs failed for an unrelated reason: the machine has no net qube and the test harness reads
  `default_netvm.name` in its cleanup. With that line worked around, `test_016` passes there with both packages (a
  disposable starts too quickly to hit the window). A halted net qube widens the window: on signed 4.3.55 the preload
  dropped while its net qube started kept running untracked by qubesd, with its volumes and libvirt definition, both
  times; with the patch it was killed and removed once its start finished, both times. TC_21 and TC_20 give the same
  results with both packages, and TC_10 and TC_04 pass with the patch.
- The backup restore failures are not ours: fepitre's "gui: refuse guivm loops, protect guivm, audiovm and relayvm
  tags" (4.3.54) meets qubes-core-admin-client 4.3.35 in the Debian and Whonix templates. marmarek's client fix
  (4.3.36) is released only for Fedora (QubesOS/updates-status#7055). None of our backup PRs is merged.
- Every other failure also failed in earlier R4.3 update builds (table in FINDINGS.md).
- Fix: a release4.3 PR titled "Wait for ongoing startup in DispVM.cleanup() [bug:mid]", with the commits "Wait for a
  start in progress in DispVM.cleanup()" and "tests: check that cleanup() waits for a start in progress" (tree
  23f57aaf), queued **held** until ben or marmarek choose it over a revert of #1005. The Matrix reply asks them.
- The Matrix reply `texts/matrix-reply-ben-2.md` is ready to post now (council clean, round 2, sha256
  3620da67e5734462454aaef567648f16b28ef52cb789698088708ad06aa5690b). It says the dispvm tests are still running.
  The short follow-up `texts/matrix-followup-ben.md` gives their result (council clean, round 1, sha256
  3f1fbe5dbc779cda00299735eb6369b85196d2ce65dcb88eac968f1a2c8e8e83); post it after the reply, in the same thread.

## Deliverables

| File | What |
|---|---|
| FINDINGS.md | one row per failure with cause, ours or not, and openQA links |
| texts/matrix-reply-ben-2.md, texts/matrix-followup-ben.md | reply and follow-up for the status room (the orchestrator posts them) |
| fix/PLAN.md | options, maintainers' preference, decisions and the revision after the live run |
| planned/pr-title.txt, planned/pr-body.md, planned/qubes-core-admin-release4.3-dispvm-cleanup-lock.bundle | the PR |
| proof-for-publish/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/ | proof page and raw logs (publish before posting; PROOF_URL in the body) |
| JUDGE-QUEUE items/OPENQA-UPDATE-20261217-dispvm-pr.json and held/OPENQA-UPDATE-20261217-dispvm-pr.md | queue item, held |

## What was tried and dropped

The first plan (council round 1) was to cherry-pick the four #867 commits that make `kill()` and `shutdown()`
cancel a start in progress. On the bare-metal test machine that backport made `qvm-start` hang whenever the qube was
killed or shut down during its start: the cancelled `admin.vm.Start` handler task never answers, because the Admin
API `respond()` catches `Exception` only. It also made `qvm-run --dispvm` hang when the disposable's domain was
destroyed during its start (`_domain_stopped_coro()` waits for the cancelled start while that start waits for the
stop). Builds `4.3.55-1.B1t` and `4.3.55-1.B2` in the proof; branches `release4.3-cancel-start-v2` and `b1t-v2` in
the lane's scratch clone on aws2.

## Leads for other lanes (not submitted; tracker notes only)

- main has the same cancellation code and the same `respond()`. By code reading, `qvm-start` on main probably never
  gets an answer when its qube is killed during the start, and a cancelled start may leave the snapshot volumes
  active, as the pure backport did on release4.3 (with our extra domain-stopped change, a domain also stayed paused). Not tested on main. It is ben's merged code, so
  per the standing rule it stays a tracker note until someone reproduces it on main.
- The integration test harness needs a default net qube: `remove_vms()` reads `self.app.default_netvm.name`
  (marmarek, 2019, "tests: add workaround for Whonix re-starting VMs"). Machines without one (our two bare-metal
  hosts) fail every integration test in cleanup. Minor and test-only; tracker note at most.

## Style-check warnings and how they were answered

- Commit messages: 0 failures, 0 warnings on both final commits.
- Branch (`--kind shape`): 0 failures, 2 warnings, both on code that was there before. `prod-copy` (the kill-then-
  delete pattern in `cleanup()` and `start()`, from ben's commit) and `same-stmt` (`if self not in
  self.app.domains:`, 3 places on base and 3 on head; the diff only moves one inside the lock).
- FINDINGS.md (`--kind issue`): 0 failures, 0 warnings.
- Matrix reply (`--kind comment`): 0 failures, 0 warnings.
- PR body (`--kind pr-body` with the title): 0 failures, 1 warning, a long sentence in the disclosure, which keeps its
  one-sentence form.
- Proof README (`--kind issue`): 0 failures, 4 warnings. `models-line` fires because the checker treats the page as a
  body, but the per-step model list belongs on the proof page. Three W11 identifier-density sentences name the
  package, the tests and the harness code that a reviewer needs verbatim.

## Models (from this lane's transcript: all 1677 assistant messages are anthropic/claude-opus-5-5, no fallback)

| Step | Model |
|---|---|
| openQA triage, history comparison, cause analysis, FINDINGS.md | Claude Opus 5.5 |
| Fix code, test, commit messages, builds, unit and live tests | Claude Opus 5.5 |
| PR text, proof README, Matrix reply and follow-up | Claude Opus 5.5 |
| Council: plan (round 1), patch (round 2), shape on tree 23f57aaf (round 3, "ship") | GPT 6.3 Astra (actual gpt-6.3-astra) |
| Council: Matrix reply, rounds 1 and 2 (cut and reader test, clean) | GPT 6.3 Astra |
| Council: PR text, rounds 1 to 3 (cut and reader test, each clean), and the follow-up note, round 1 (clean) | GPT 6.3 Astra |

## Corrections to my own earlier notes

- An earlier draft of this summary said the bare-metal machine reproduced `test_016` and `test_017` failing as in
  openQA. That was wrong. Those first integration runs failed in the test harness itself, because the machine has no
  net qube. With the harness line worked around, `test_016` passes there with both packages. The leak shows only with
  the net qube scenario. Nothing with the wrong claim was posted or queued.
- In the first live pass, the cherry-picked `qvm-run --dispvm` case (S2) looked fine, but the domain was destroyed too
  early (during libxl creation). The second pass timed it on the journal ("Activating qube") and found the hang.

## Machine state left behind

perf2bm has qubes-core-dom0 4.3.53 again, with `rpm -V` the same as before every pass and no test qubes left. Four
dying domains without a name (0 MiB, `--p--d`) stayed after the integration runs with both packages, and `xl destroy`
doesn't remove them. A dom0 reboot clears them. This is noted in /root/e2e/SWAP.log there.

STATUS: done: one openQA failure is ours (dispvm, from #1005); fix PR queued held for the maintainers' choice; reply and follow-up ready
