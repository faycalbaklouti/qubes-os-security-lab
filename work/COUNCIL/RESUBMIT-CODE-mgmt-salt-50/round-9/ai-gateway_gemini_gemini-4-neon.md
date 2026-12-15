1. The smallest change that fixes the reported exploit is deleting the `self.app.domains[name]` lookup in `ManageVM.salt_call()` so `self.app.add_new_vm()` always creates a fresh DispVM (and dropping the then-dead `if not dispvm.is_running():` check). The diff also moves the four post-creation property assignments into `try:`, removes an unstarted DispVM in `finally:` on `QubesVMNotStartedError`, and catches `QubesVMNotHaltedError` on that deletion; each of those additions prevents a concrete regression introduced by removing reuse (pre-start failures permanently blocking subsequent runs, and Ctrl-C during DispVM startup hanging `qubesctl` until `SIGKILL` on Qubes OS 4.3, both reproduced on built packages in `TESTS.md` and `LIVE-FINDING.md`).

2. `ManageVM.salt_call()` (`qubessalt/__init__.py:140-253`) owns the management DispVM lifecycle. Every place in the diff touches that single function:
   - `qubessalt/__init__.py:149-162`: unconditional `add_new_vm()`, post-creation configuration inside `try:`, and unconditional `dispvm.start()`.
   - `qubessalt/__init__.py:242-250`: `finally:` teardown splitting `QubesVMNotStartedError` from `QubesDaemonNoResponseError`, deleting the unstarted DispVM via `del self.app.domains[dispvm.name]`, and ignoring `QubesVMNotHaltedError`.
   No two places in the diff compute, filter, or schedule the same thing.

3. Searched `qubessalt/__init__.py` (`qubessalt-init-main.py` and `qubessalt-init-fix.py`), `qubes-mgmt-salt.md` (repository file layout, lint, CI, and `tests/`), `management.md`, and `sibling-backup-dispvm.py` (`qubesadmin/backup/dispvm.py`). Existing helpers and constants already reused unchanged by the diff:
   - `qrexec_policy()` (`qubessalt/__init__.py:363-421`), which already ignores `ValueError` and unlinks an empty policy file when `finally:` runs before rules were added.
   - `EXIT_SIGNALS` (`qubessalt/__init__.py:50`) and `signal.pthread_sigmask` (`qubessalt/__init__.py:237, 252`), which already protect the `finally:` block including the new `del self.app.domains[dispvm.name]`.
   - `self.app.add_new_vm()` and `self.app.domains`, matching `qubesadmin/backup/dispvm.py:372-376` (`except qubesadmin.exc.QubesVMNotStartedError: del self.app.domains[self.dispvm]`).
   `qubes-mgmt-salt` has no automated test suite or fixtures (`tests/` holds legacy manual Fedora 21 scripts; CI builds packages only).

4. None of the code hunks or branches should be deleted: Hunk 1 (`qubessalt/__init__.py:149-162`) is net -3 lines and removes dead reuse logic; Hunk 2 (`qubessalt/__init__.py:242-250`) prevents unstarted DispVMs from blocking future runs (`TESTS.md` feature-write, policy-add, and out-of-memory failures) and prevents the Qubes OS 4.3 Ctrl-C startup hang (`LIVE-FINDING.md`). All three inline comments (`qubessalt/__init__.py:149, 243, 247`) state non-obvious invariants rather than narrating code. The diff adds no unit tests; the live verification in `TESTS.md` exercises user-visible behavior (including Ctrl-C exit status 130 vs hang) rather than a mock guard. In the commit message, one sentence in paragraph 3 can optionally be dropped (see `NON-BLOCKING`).

5. Operators, defaults, DispVM naming (`disp-mgmt-<vm>` truncated to 31 chars), CLI options, imports, packaging, and `QubesOS/qubes-issues#10243` are unchanged, and no existing tests exist to modify. Public behavior changes that follow from the fix:
   - A leftover `disp-mgmt-<target>` from a `SIGKILL`ed or interrupted run is no longer reused; the next `qubesctl` run for that target fails with `"already exists"` until removed manually.
   - Pre-start failures (feature write, policy setup, or out-of-memory before Xen domain creation on Qubes OS 4.3.2) now remove the halted DispVM so the next run succeeds instead of reusing a broken leftover.
   - On Qubes OS 4.3, `SIGINT` during DispVM startup still exits 130 and leaves the DispVM running as on `main`, but waits for `qubesd` to finish the start before returning (`8.3 s` vs `1.0 s` in the direct `salt_call()` probe in `TESTS.md`).
   - One fewer `dispvm.is_running()` RPC call per `salt_call()`.

BLOCKING: none

NON-BLOCKING:
- Commit message paragraph 3, second sentence (explaining how the user removes a running qube with `qvm-kill` and a halted one with `qvm-remove`) | Delete that sentence: it states basic Qubes CLI usage to Qubes maintainers (`qubes-description-quality` D1.5) and interrupts the transition from the leftover-DispVM consequence to the `auto_cleanup` removal rationale.

CHOICE: n/a

VERDICT: ship
