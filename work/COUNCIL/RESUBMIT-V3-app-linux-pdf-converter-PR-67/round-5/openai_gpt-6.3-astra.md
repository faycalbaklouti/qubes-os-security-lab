BLOCKING: none

NON-BLOCKING:
- The smallest fix is to fall back to `shutil.move()` only when renaming the original fails with `EXDEV`. The diff does only that. | Keep `qubespdfconverter/client.py:803-811`. `Job._archive()` owns the move. Line 807 computes the rename destination, lines 809-810 preserve other errors, and line 811 delegates the cross-filesystem move. No duplicate scheduling.
- I searched for `_archive`, `.rename(`, `shutil.move`, `EXDEV`, `QubesUntrustedPDFs` and temporary-directory fixtures. | Reuse the existing `shutil` import at `client.py:30`. The move at `client.py:733` handles trusted output separately. `Job._start()` already schedules archiving at lines 747-751. No other archive helper exists.
- Neither test merely exercises a guard. `tests/test_client.py:358-370` checks the archived bytes and removal of the original. Lines 372-385 check that permission failure preserves both files and propagates the error. | Keep both tests and their existing `TC_ClientCancel` temporary-directory pattern. The supplied revert run confirms the first test catches the original bug.
- Cross-filesystem collisions now report an existing destination instead of `EXDEV`. The supplied RPM runs R4 and R8 confirm that both files survive and a same-name directory stays empty. | Keep the directory argument at `client.py:811`. Same-filesystem replacement, other rename errors, `--in-place`, defaults and existing tests remain unchanged. No hunks, branches or tests to delete from tree `3d0ea89bf6362d75cf4c95656b0252b6faf711e7`.

CHOICE: n/a

VERDICT: ship
