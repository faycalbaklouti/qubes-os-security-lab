# Council OPENQA-UPDATE-20261217-dispvm-prtext, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 30 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut pr-body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 48 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 54 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext/round-3/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The PR addresses a race between starting a disposable qube and cleaning it up. Cleanup should wait for startup to finish.

2. not stated

3. `DispVM.cleanup()` waits for any startup already in progress to finish.

4. Not stated.

5. Can cleanup deadlock if startup fails and calls cleanup itself? Does cleanup still remove the disposable qube after a failed or cancelled startup?

6. None.

7. Yes. I’d look for a test that reproduces the race and checks both successful and failed startup. No such section is visible in the supplied text.

## pr-body.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext/round-3/cut-pr-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Instead, `cleanup()` waits for startup to finish on the lock used by `admin.vm.Remove`." WITH "Instead, `cleanup()` waits for startup to finish using `admin.vm.Remove`'s lock."
- REPLACE "In the failed openQA job on 4.3.55, the preload code drops `disp3745` while it starts, and `cleanup()` fails with" WITH "In the failed 4.3.55 openQA job, dropping `disp3745` during startup makes `cleanup()` fail with"
- REPLACE "In both runs on 4.3.55, the preload disappeared from `qvm-ls` but kept running with its volumes intact. In both runs on this branch, it was killed and removed after startup." WITH "In both 4.3.55 runs, the preload vanished from `qvm-ls` but kept running with its volumes intact. In both patched runs, it was killed and removed after startup."
- REPLACE "With both packages, TC_21's `test_021` fails because the machine has no net qube. TC_20's two GUI tests fail with both packages too, with the same errors." WITH "Both packages fail TC_21's `test_021` because the machine has no net qube. Both fail TC_20's two GUI tests with the same errors."
- REPLACE "With #867's cancellation commits, `qvm-start` got no answer within 150 s when the qube was killed or shut down during startup." WITH "With #867's cancellation commits, `qvm-start` timed out after 150 s when the qube was killed or shut down during startup."

### Reader

1. On release4.3, removing a preloaded disposable while it's starting can leave a running qube that qubesd no longer tracks. The fix makes cleanup wait for startup to finish before removing the qube.

2. Users who lower `preload-dispvm-max` while a disposable is starting can end up with an untracked qube whose volumes are still in use. The race also breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` takes the same lock as `admin.vm.Remove` so it waits for startup to finish.

4. The cancellation mechanism on main caused `qvm-start` to hang when backported to release4.3. Reusing the removal lock avoids that regression.

5. I'd check whether cleanup can be called while the caller already holds the lock, particularly after a failed start. I'd also check that the disposable and its volumes are removed after both successful and failed starts, and that named disposables survive.

6. “Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. Yes. I'd want to see whether the affected openQA tests passed with the fix and whether the tests covered startup failure and deadlocks.
