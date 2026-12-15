1. The smallest fix is to stop looking up `disp-mgmt-<target>` in `self.app.domains` and always call `add_new_vm()`, so qubesd refuses a name that is already taken. The diff does that at `qubessalt/__init__.py:149-153`. It also does the two things that this change makes necessary. First, a leftover now blocks the next run where main reused it, so the feature writes move inside the `try` (`:155-159`) and the cleanup removes a DispVM that never started (`:242-245`). Second, the `QubesVMNotHaltedError` guard (`:246-248`) covers the hang that was reproduced on the installed package of tree c4bdb40c on qubesd 4.3.53 (LIVE-FINDING.md), which is outcome (b) under C3.8. Dropping `if not dispvm.is_running()` (`:162`) removes a check that is always true for a new DispVM. Nothing else changes.

2. The owner is `ManageVM.salt_call()`, which runs the DispVM's whole lifecycle. It creates the DispVM in one place (`:150`) and starts it in one place (`:162`). Removal happens in two places that cover separate cases: `auto_cleanup = True` (`:159`) for a DispVM that started, and `del self.app.domains[...]` (`:245`) for one that didn't. This is the same split the sibling `RestoreInDisposableVM` uses (`auto_cleanup = True` in `create_dispvm()`, then `kill()` / `except QubesVMNotStartedError: del self.app.domains[self.dispvm]`). No logic is repeated.

3. I searched `qubessalt-init-fix.py` and `qubessalt-init-main.py` for `domains[`, `add_new_vm`, `kill()`, `auto_cleanup`, `QubesVMNot*` and `qrexec_policy`, and `sibling-backup-dispvm.py` for `kill()`, `del self.app.domains`, `auto_cleanup` and `create_dispvm`. `qrexec_policy()` is reused unchanged. The cleanup copies the existing core-admin-client idiom in `RestoreInDisposableVM` line for line. The repository has no test fixtures (guide: "Fixtures: none"), and no helper here creates or removes a DispVM.

4. There is nothing to delete. Every hunk is either the fix or required by it, and the nested guard has a live reproducer. The diff adds no tests and the repository has none to change, so no test only exercises a guard.

5. One public behaviour changes on purpose: a DispVM left over from an interrupted or SIGKILLed run now makes the next run for that target fail with "already exists", until the user runs `qvm-kill` or `qvm-remove`. The commit message says this. A DispVM that never started is now removed instead of left halted. No CLI options, defaults, operators, versions or tests change. Dropping `QubesVMNotFoundError` and the random suffix from the current PR keeps qubes-issues#10243 and the 31-character collision out of this change. Both behave as on main (TESTS.md rows "Start fails after the domain exists" and "Two targets that share their first 21 characters").

The commit message is clean. Each paragraph covers one needed point: the security grounds, the refusal, the new leftover behaviour and the not-started removal, then the guard. I would delete no sentence.

BLOCKING: none

NON-BLOCKING:
- `qubessalt/__init__.py:247` comment `# qubesd completed a start that was interrupted here` | "here" is unclear. Shorten it to `# qubesd 4.3 can't cancel a start; it is running now` or drop the comment, since the commit message explains the case.
- PR #50 head 81774bc7 and its body still describe the `secrets` suffix, the 21-character collision and `QubesVMNotFoundError` / qubes-issues#10243 | Replace the head with 17909d5f (tree 2875bb75) and write the PR body again from this commit message. No text from the old head should stay.
- The Ctrl-C hang in the worker pool while salt runs (TESTS.md last row, also on main) | Keep it in the tracker as its own item. It doesn't belong in this PR.

CHOICE: n/a

VERDICT: ship
