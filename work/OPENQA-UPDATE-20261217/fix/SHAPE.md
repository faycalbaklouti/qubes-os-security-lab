# Round 3 (shape): exact tree that would ship

Repository QubesOS/qubes-core-admin, base `release4.3` d092db8bd99f77b08eefa6e63e39b3313c26db34 (version 4.3.55).
Branch `release4.3-dispvm-cleanup-lock`, head 056b42481b105b79efd10ec4427ec9c04be80be1,
tree 23f57aaf3d3363d80e07861b4572fba37be0612f. Commits (author faycalbaklouti, written by Claude Opus 5.5):

1. b52143a5 "Wait for a start in progress in DispVM.cleanup()" (`qubes/vm/dispvm.py`, 9 insertions, 8 deletions;
   7 of the changed lines are indentation of the existing body)
2. 056b4248 "tests: check that cleanup() waits for a start in progress" (`qubes/tests/vm/dispvm.py`, 28 insertions)

The patches are the two files given with this round, made with `git format-patch` from that branch.

## Mechanical checks on this tree

- `style_check.py --kind shape`: 0 failures, 2 warnings.
  - `prod-copy` dispvm.py:980-986 and :1004: the kill-then-delete pattern in `cleanup()` and `start()` comes from
    "Skip cleanup of named disposables" (Ben Grande, cherry-picked in #1005); the two differ on named disposables
    and on re-raising the start error, so this fix leaves them apart.
  - `same-stmt` `if self not in self.app.domains:`: 3 places on base, 3 on head (the diff moves one inside the lock).
  - `except qubes.exc.QubesVMNotStartedError:` 2 on base, 2 on head; `startup_lock` 0 on base, 1 on head.
- black `-l80` clean; pylint 10.00 on both files; mypy output identical to base.
- Unit, Fedora 41 and Python 3.13 as in dom0, modules init, vm.dispvm, vm.qubesvm, vm.mix.dvmtemplate, vm.adminvm,
  vm.init and api_admin: base 479 tests with 34 failures; test commit alone 480 tests, 35 failures (the new one:
  "Expected 'kill' to not have been called. Called 1 times."); fix alone 479 tests, the same 34; both 480 tests,
  the same 34 (all `api_admin` device tests that fail on the untouched base in this container).
- Built as an RPM in Fedora 41 (file digests other than bytecode match the signed 4.3.55 for the base build); the
  build of this tree is `qubes-core-dom0-4.3.55-1.C2`, now running on the bare-metal 4.3.2 test machine.

## For the shape critic

Answer the five shape questions for this tree. Only removals are allowed; a diff you write is new code.
