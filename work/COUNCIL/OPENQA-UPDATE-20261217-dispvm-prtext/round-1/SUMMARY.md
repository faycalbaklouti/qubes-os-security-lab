# Council OPENQA-UPDATE-20261217-dispvm-prtext, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 43 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 77 s |
| cut pr-body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 53 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext/round-1/cut-pr-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "a start in progress" WITH "ongoing startup"

### Reader

1. This is about cleaning up a disposable qube while it’s still starting. The proposed fix makes cleanup wait for startup to finish.

2. Not stated. The title suggests a race but gives no symptom or affected user.

3. `DispVM.cleanup()` waits for an ongoing startup to finish.

4. Not stated.

5. What happens today if cleanup runs during startup? Can cleanup hang if startup fails or is cancelled? Can another startup begin between the wait and cleanup?

6. None. I read the whole title.

7. Yes. I’d look for a test that reproduces the race before the fix and confirms cleanup completes after both successful and failed startup.

## pr-body.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext/round-1/cut-pr-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A preloaded disposable can finish starting after qubesd has removed it from its list of qubes." WITH "A preloaded disposable can finish starting after qubesd stops tracking it."
- REPLACE "The preload code calls `DispVM.cleanup()` when it drops a preload that is still starting, for example when `preload-dispvm-max` goes down." WITH "Dropping a preload during startup, for example by lowering `preload-dispvm-max`, calls `DispVM.cleanup()`."
- REPLACE "Removing its volumes then fails because they are in use, and the start completes on a qube that qubesd no longer tracks." WITH "Removing its volumes fails because they are in use."
- REPLACE "In openQA, `system_tests_dispvm` fails from `test_016_preload_race_less` on for this reason." WITH "This breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward."
- REPLACE "On main, `kill()` first cancels a start in progress ("Cancel startup on request for domain to stop")." WITH "On main, `kill()` first cancels any pending start."
- REPLACE "So `cleanup()` takes the startup lock instead, as `admin.vm.Remove` does, and acts once the start has finished." WITH "Instead, `cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`."
- REPLACE "The race shows in openQA's log of the failing job on 4.3.55:" WITH "In the failed openQA job on 4.3.55,"
- REPLACE "In the integration tests, TC_21 gives the same results with both packages: `test_021` fails with both because the machine has no net qube." WITH "Both packages give the same TC_21 results: `test_021` fails because the machine has no net qube."
- REPLACE "The integration runs used the installed test harness with one line changed, because its cleanup reads `default_netvm.name`." WITH "I changed one line in the installed integration harness because cleanup reads `default_netvm.name`."
- REPLACE "With the cancellation commits from #867 cherry-picked instead, `qvm-start` got no answer within 150 s when `qvm-kill` or `qvm-shutdown` ran during its start." WITH "With #867's cancellation commits cherry-picked, `qvm-start` timed out after 150 s if killed or shut down during startup."

### Reader

1. On release4.3, qubesd can delete a preloaded disposable from its records while it’s still starting. The PR makes cleanup wait for startup to finish before removing the qube.

2. Anyone dropping a preload during startup, for example by lowering `preload-dispvm-max`, can end up with a running qube that qubesd no longer tracks and volumes it couldn’t remove. This also breaks openQA’s `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`.

4. Main cancels pending starts in `kill()`, but backporting that behavior to release4.3 made `qvm-start` hang when the qube was killed during startup. Waiting on the existing lock avoids that regression.

5. Can a failed start call `cleanup()` while already holding the lock? Can cleanup block indefinitely if the net qube never finishes starting? I’d check that both successful and failed starts leave no untracked qube or orphaned volumes.

6. “The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3.”

   “Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. Yes. I’d want to see whether the affected openQA tests pass with the fix and whether the `qvm-start` regression was checked against the proposed patch as well as the rejected backport.
