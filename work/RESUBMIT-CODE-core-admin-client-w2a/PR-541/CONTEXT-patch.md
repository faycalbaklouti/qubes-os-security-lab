# Context for the patch round: QubesOS/qubes-core-admin-client#541, revised commit

- The artifact is the revised commit 8b2203ba (tree 0405e062) on main e0746d6, as `git format-patch`. It replaces the posted commit 873d64a6 on 9bd168a (pr-current.diff here). Written by Claude Opus 5.5 (Fable 5.2 and 5.1 were unavailable).
- Read-only checkouts on this host: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-541 (the commit) and /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-main (main e0746d6). Don't edit them.
- The plan's round 2 was clean; the author's answers to it are RESPONSES.md here.
- The touched function: `VMCollection.refresh_cache()` in qubesadmin/app.py lines 86-125. Related: `get_blind()` 133-150, `QubesBase._update_power_state_cache()` 842-889, `_invalidate_cache_all()` 891-911, `EventsDispatcher.handle()` in qubesadmin/events/__init__.py 262-300. Tests: qubesadmin/tests/app.py, TC_00_VMCollection test_010 to test_012 (existing, from Marek's 79c7392) and test_013, test_014 (new).
- Size: `git diff --shortstat e0746d6 HEAD`: 2 files changed, 43 insertions (app.py 5, tests 38). The posted commit: 64 insertions (12 and 52).
- Loops over `_vm_objects` in `refresh_cache()`: 1 on main, 2 on the posted head, 1 on this commit.

## CI results on this commit (CI image, digest 01037ac482d8, the commands of .gitlab-ci.yml)

| Run | Result |
|---|---|
| main + new tests, TC_00_VMCollection | test_013 FAIL (unexpected admin.vm.CurrentState), test_014 ok |
| this commit, TC_00_VMCollection | 15 tests OK |
| this commit, app.py hunk reverted | test_013 FAIL, test_014 ok |
| this commit, fill made unconditional (`elif ... is None:` -> `else:`) | test_013 ok, test_014 FAIL ('Running' != 'Halting') |
| pylint (checks:pylint) | 10.00/10, as on main |
| full suite (checks:tests, ENABLE_SLOW_TESTS=1) | 895 tests; 2 errors, both test_300_r4_no_space (sudo mount inside the container), the same 2 on main (893 tests) |

Full logs: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/PR-541/ci/r2-*.txt and tests-main.txt.
