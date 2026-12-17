A preloaded disposable can finish starting after qubesd stops tracking it. Lowering `preload-dispvm-max` can drop a starting preload and call `DispVM.cleanup()`. `kill()` reports the qube as not running, so `cleanup()` deletes it but cannot remove its volumes while they're in use. This breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3. On main, `kill()` first cancels any pending start. On release4.3, backporting that change made `qvm-start` hang if the qube was killed during startup. Instead, `cleanup()` waits for startup to finish on the lock used by `admin.vm.Remove`.

[collapsed: Testing and verification]

[collapsed: openQA, 4.3.55: the race in test_016_preload_race_less]

[collapsed: Preload dropped while its net qube starts]

[collapsed: Integration tests]

[collapsed: Cancellation commits cherry-picked: qvm-kill during qvm-start]

[collapsed: Unit tests (qubes.tests.vm.dispvm and neighbours)]

Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
