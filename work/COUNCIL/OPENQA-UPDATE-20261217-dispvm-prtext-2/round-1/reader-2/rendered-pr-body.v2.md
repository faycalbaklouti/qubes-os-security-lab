Lowering the preload limit can delete a disposable while it starts. The preload code calls `DispVM.cleanup()` before the disposable has a domain. `kill()` reports it as not running, so `cleanup()` deletes it immediately. Startup continues without qubesd tracking the qube. Its volumes can't be removed while the new domain uses them. In openQA this breaks `system_tests_dispvm` from `test_016_preload_race_less` on.

As ben asked in the [status room](https://matrix.to/#/#qubes-audit-status:matrix.org/$qiYSW947nmGtbULpR639GB6ozuGr80HTRy121KF_iAA), this fixes the regression that #1005 brought to release4.3 in qubes-core-dom0 4.3.55, instead of reverting it. #1005 took "Skip cleanup of named disposables" from #867 but not the commits that make `kill()` cancel a start in progress first. Like `admin.vm.Remove`, `cleanup()` now takes the qube's startup lock. It waits for startup to finish before checking whether the qube still exists.

The whole `system_tests_dispvm` job hasn't run on this branch. Please run it in openQA.

[collapsed: Testing and verification]

[collapsed: openQA, 4.3.55: the race in test_016_preload_race_less]

[collapsed: Preload dropped while its net qube starts]

[collapsed: Integration tests]

[collapsed: Unit tests (qubes.tests.vm.dispvm and neighbours)]

Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
