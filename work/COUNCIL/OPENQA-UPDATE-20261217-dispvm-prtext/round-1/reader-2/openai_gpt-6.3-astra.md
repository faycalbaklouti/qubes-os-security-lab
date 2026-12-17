1. On release4.3, qubesd can delete a preloaded disposable from its records while it’s still starting. The PR makes cleanup wait for startup to finish before removing the qube.

2. Anyone dropping a preload during startup, for example by lowering `preload-dispvm-max`, can end up with a running qube that qubesd no longer tracks and volumes it couldn’t remove. This also breaks openQA’s `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`.

4. Main cancels pending starts in `kill()`, but backporting that behavior to release4.3 made `qvm-start` hang when the qube was killed during startup. Waiting on the existing lock avoids that regression.

5. Can a failed start call `cleanup()` while already holding the lock? Can cleanup block indefinitely if the net qube never finishes starting? I’d check that both successful and failed starts leave no untracked qube or orphaned volumes.

6. “The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3.”

   “Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. Yes. I’d want to see whether the affected openQA tests pass with the fix and whether the `qvm-start` regression was checked against the proposed patch as well as the rejected backport.
