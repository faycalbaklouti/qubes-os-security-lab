A preloaded disposable can finish starting after qubesd stops tracking it. Dropping a preload during startup, for example by lowering `preload-dispvm-max`, calls `DispVM.cleanup()`. `kill()` reports such a qube as not running, so `cleanup()` deletes it. Removing its volumes fails because they are in use. This breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3. On main, `kill()` first cancels any pending start. Cherry-picked to release4.3, that change made `qvm-start` hang when its qube was killed during the start. Instead, `cleanup()` waits for startup to finish using the same lock as `admin.vm.Remove`.

[collapsed: Testing and verification]

[collapsed: openQA, 4.3.55: the race in test_016_preload_race_less]

[collapsed: Preload dropped while its net qube starts]

[collapsed: Integration tests]

[collapsed: Cancellation commits cherry-picked: qvm-kill during qvm-start]

[collapsed: Unit tests (qubes.tests.vm.dispvm and neighbours)]

Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
