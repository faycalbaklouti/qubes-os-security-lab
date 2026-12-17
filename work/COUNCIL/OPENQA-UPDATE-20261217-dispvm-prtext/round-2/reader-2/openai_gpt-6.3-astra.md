1. On release4.3, lowering the preload limit can leave a disposable running after qubesd has deleted its record. The fix makes cleanup wait for startup to finish before removing the disposable.

2. Users who lower `preload-dispvm-max` while a disposable is starting can end up with an untracked running qube and volumes that remain in use. The race also breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`.

4. Backporting main's cancellation logic made `qvm-start` hang when the qube was killed during startup. Waiting on the existing lock avoids that regression.

5. I'd check whether any startup failure path calls `cleanup()` while already holding the lock, whether cleanup still completes if startup fails, and whether named disposables remain protected.

6. “The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3.”

   “Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. Yes. I'd want to see whether the original openQA failure was reproduced and fixed, whether the volumes were actually removed, and whether killing a starting qube still lets `qvm-start` return.
