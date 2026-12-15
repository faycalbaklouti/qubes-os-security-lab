BLOCKING: none

NON-BLOCKING:
- Smallest fix | Unpack into an empty directory and move the requested entry into place only if it arrived alone. The diff does that and preserves executor error handling for the new filesystem operations.
- Ownership | `QubesExecutor.copy_out()` owns the destination at `qubesbuilder/executors/qubes.py:121`. It stages once at lines 139-150, checks once at 151-153 and moves once at 154. The calls at 102 and 177 serve different RPCs. The repeated `ExecutorError` raises report distinct failures.
- Existing helpers | I searched `qrexec.py`, `common.py`, the local and container executors, `rpc/qubesbuilder.FileCopyIn`, `tests/conftest.py` and `tests/test_executors.py`. `qrexec_call()` already handles RPC failures. `FileCopyIn` stages in the opposite direction. Neither validates the received directory. The existing `executor` fixture parametrizes three backends; these tests require Qubes specifically.
- Deletions | Keep both tests. `tests/test_executors.py:414-436` checks rejection and the contents of both destination directories. Lines 439-447 check that an unwritable destination produces an `ExecutorError` rather than an uncaught filesystem error. Neither merely exercises a guard. The latter requires an unprivileged test runner and does not independently verify disposable cleanup.
- Scope | Missing, mismatched and extra entries now fail copy-out for both Linux and Windows Qubes executors. The existing removal of the requested destination before transfer remains at `qubes.py:120-126`. No defaults, existing operators, ignore patterns or existing tests change.
- Verification | Static shape review of tree `e3435757cf79e68340a39cc7dfcee6dab0c663b4`. I compared both supplied branch files against the local base and patch. I did not run the live Qubes tests.

CHOICE: n/a

VERDICT: ship
