1. On release4.3, removing a preloaded disposable while it's starting can leave a running qube that qubesd no longer tracks. The fix makes cleanup wait for startup to finish before removing the qube.

2. Users who lower `preload-dispvm-max` while a disposable is starting can end up with an untracked qube whose volumes are still in use. The race also breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` takes the same lock as `admin.vm.Remove` so it waits for startup to finish.

4. The cancellation mechanism on main caused `qvm-start` to hang when backported to release4.3. Reusing the removal lock avoids that regression.

5. I'd check whether cleanup can be called while the caller already holds the lock, particularly after a failed start. I'd also check that the disposable and its volumes are removed after both successful and failed starts, and that named disposables survive.

6. “Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. Yes. I'd want to see whether the affected openQA tests passed with the fix and whether the tests covered startup failure and deadlocks.
