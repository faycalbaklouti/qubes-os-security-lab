1. Lowering the preload limit can remove a disposable from qubesd while it is still starting. The fix makes cleanup wait for startup to finish, following the same locking pattern as `admin.vm.Remove`.

2. Users who lower the preload limit while a disposable is starting can end up with a running domain that qubesd no longer tracks and volumes that can't be removed. This also breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` acquires the qube's startup lock before checking whether the qube still exists.

4. The release4.3 backport omitted the changes that let `kill()` cancel an ongoing start. Taking the existing startup lock prevents premature deletion without reverting the named disposable fix.

5. Can a failed startup call `cleanup()` while already holding the startup lock? I'd check for deadlocks, verify that concurrent cleanup calls are safe, and run the full `system_tests_dispvm` job in openQA.

6. I skimmed these two sentences:

   > As ben asked in the [status room](https://matrix.to/#/#qubes-audit-status:matrix.org/$qiYSW947nmGtbULpR639GB6ozuGr80HTRy121KF_iAA), this fixes the regression that #1005 brought to release4.3 in qubes-core-dom0 4.3.55, instead of reverting it.

   > Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

7. Yes. The full openQA job hasn't run on this branch. I'd want to see whether the targeted test reproduced the race before the fix and verified both domain and volume cleanup afterward.
