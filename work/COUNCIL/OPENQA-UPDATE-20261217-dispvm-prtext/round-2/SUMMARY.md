# Council OPENQA-UPDATE-20261217-dispvm-prtext, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 35 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut pr-body.md: openai/gpt-6.3-astra | 8 cuts applied, 1 not found | - | - | 40 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext/round-2/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This addresses a race between starting a disposable and cleaning it up. Cleanup should wait for startup to finish.

2. Not stated. The title doesn't say what happens if cleanup runs during startup or who encounters it.

3. `DispVM.cleanup()` waits for an ongoing startup to finish.

4. Not stated.

5. I'd check whether cleanup can deadlock when startup fails and triggers cleanup itself, and whether concurrent cleanup requests still remove the disposable exactly once.

6. None. There's only a title.

7. Yes. I'd want to see the race reproduced and the failed-start case tested. No testing section is visible here.

## pr-body.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext/round-2/cut-pr-body.md` (8 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "Dropping a preload during startup, for example by lowering `preload-dispvm-max`, calls `DispVM.cleanup()`." WITH "Lowering `preload-dispvm-max` can drop a starting preload and call `DispVM.cleanup()`."
- REPLACE "`kill()` reports such a qube as not running, so `cleanup()` deletes it. Removing its volumes fails because they are in use." WITH "`kill()` reports the qube as not running, so `cleanup()` deletes it but cannot remove its volumes while they're in use."
- REPLACE "Cherry-picked to release4.3, that change made `qvm-start` hang when its qube was killed during the start." WITH "On release4.3, backporting that change made `qvm-start` hang if the qube was killed during startup."
- REPLACE "Instead, `cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`." WITH "Instead, `cleanup()` waits for startup to finish on the lock used by `admin.vm.Remove`."
- REPLACE "A disposable starts quickly there, so I widened the window: the disposable template's net qube was halted, and the preload limit dropped while the preload waited for it." WITH "To widen the startup window, I halted the disposable template's net qube and lowered the preload limit while the preload waited for it."
- REPLACE "On 4.3.55 the preload then kept running while `qvm-ls` no longer listed it, and its volumes stayed, both times. With this branch it was killed and removed once its start finished, both times." WITH "In both runs on 4.3.55, the preload disappeared from `qvm-ls` but kept running with its volumes intact. In both runs on this branch, it was killed and removed after startup."
- REPLACE "Both packages give the same TC_21 and TC_20 results. `test_021` fails with both because the machine has no net qube, and so do the two GUI tests of TC_20." WITH "On both packages, TC_21's `test_021` and TC_20's two GUI tests fail because the machine has no net qube."
- REPLACE "With #867's cancellation commits cherry-picked, `qvm-start` got no answer within 150 s when its qube was killed or shut down during startup." WITH "With #867's cancellation commits, `qvm-start` timed out after 150 s if the qube was killed or shut down during startup."

### Reader

1. On release4.3, lowering the preload limit can leave a disposable running after qubesd has deleted its record. The fix makes cleanup wait for startup to finish before removing the disposable.

2. Users who lower `preload-dispvm-max` while a disposable is starting can end up with an untracked running qube and volumes that remain in use. The race also breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`.

4. Backporting main's cancellation logic made `qvm-start` hang when the qube was killed during startup. Waiting on the existing lock avoids that regression.

5. I'd check whether any startup failure path calls `cleanup()` while already holding the lock, whether cleanup still completes if startup fails, and whether named disposables remain protected.

6. “The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3.”

   “Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. Yes. I'd want to see whether the original openQA failure was reproduced and fixed, whether the volumes were actually removed, and whether killing a starting qube still lets `qvm-start` return.
