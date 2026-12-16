BLOCKING: none

NON-BLOCKING:
- The smallest fix is to skip updates for auto-cleanup disposables before looking up the GUI qube. | Keep `qubesappmenusext/__init__.py:60-62`. `AppmenusExtension.update_appmenus()` owns dispatch and queueing. This is the only new filter; no handler changes scheduling.
- I searched for `auto_cleanup`, `update_appmenus`, `UpdateAppMenusFor`, `TestVM` and `assertUpdateScheduled`. The existing checks in `qubesappmenus/__init__.py:307,543` govern file creation in the GUI qube. | No shared helper to reuse in qubesd. Keep the existing removal path, which also deletes stored application data.
- `qubesappmenus/tests.py:250-265` checks the outgoing service request for both disposable types. `assertUpdateScheduled()` at lines 192-209 mocks the method under test. | Keep both assertions and the existing `TestVM` fixture. Neither assertion merely exercises the guard.
- The skipped update no longer initializes `menu-items` from `default-menu-items` (`qubesappmenus/__init__.py:634-637`). The commit message says nothing reads it, but `--get-whitelist` can read it at lines 702-708 and 865-867. | Drop “which nothing reads for an auto-cleanup disposable” from the commit message. No existing operators, defaults, CLI options or tests change.

CHOICE: n/a

VERDICT: ship
