# qubes-core-admin: test_001_suspend_post passes only after test_000_suspend_pre

Tracker note, not for submission (non-security, test code only). Found 16 Dec 2026 by Claude Opus 5.5 while checking QubesOS/qubes-core-admin#1036.

What breaks: `qubes/tests/api_internal.py::TC_00_API_Misc::test_001_suspend_post` fails when it runs on its own on `main` (e4f81ba1, unchanged on fb2b66d8). It expects the paused mock qube "SleepingBeauty" to stay paused, which `suspend_post()` does only for qubes listed in `PREVIOUSLY_PAUSED` (`/tmp/qubes-previously-paused.tmp` in the test). Only `test_000_suspend_pre` writes that file, and `suspend_post()` deletes it after reading. So the test depends on running right after `test_000`; with `-k`, a different order or a parallel runner it fails.

How to see it, in the repository's test container:

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests qubes/tests/api_internal.py::TC_00_API_Misc::test_001_suspend_post
E       AssertionError: ('run_service', ('qubes.SuspendPostAll',), <ANY>) unexpectedly found in [call.get_power_state(),
E        call.resume(),
E        call.is_running(),
E        call.features.check_with_template('qrexec', False),
E        call.run_service('qubes.SuspendPostAll', user='root', stdin=-3, stdout=-3, stderr=-3),
E        call.run_service().wait()]
1 failed, 1 warning in 0.12s
```

The fix is to let `test_001` write the file itself (or patch `PREVIOUSLY_PAUSED` to a temporary file it fills with "SleepingBeauty") before it calls `internal.SuspendPost`. Patch not written: it is outside the PRs of this lane, and non-security work stays in the tracker.
