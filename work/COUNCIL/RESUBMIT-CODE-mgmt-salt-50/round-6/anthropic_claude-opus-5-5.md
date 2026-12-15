1. The smallest fix is to drop the `self.app.domains[name]` lookup in `salt_call()` and always call `add_new_vm`, so qubesd refuses a name that is already taken. The diff does that and two more things the fix makes necessary. It moves the feature, netvm and `auto_cleanup` setup into the `try`, and the cleanup removes a DispVM that never started. Without these, a DispVM left behind by a failed run would block every later run for its target. TESTS.md shows main leaving such qubes behind and reusing them. The diff also drops `if not dispvm.is_running():`, which can never be true for a qube just created, and it adds the guard around `del`, which LIVE-FINDING.md shows is needed on qubesd 4.3. It drops the `QubesVMNotFoundError` and qubes-issues#10243 part of the current PR, so the change is now one problem.

2. `ManageVM.salt_call()` owns the DispVM's whole life: it creates the qube, sets it up, starts it and removes it in `finally`. The places in the diff, all in `qubessalt/__init__.py` on the fixed tree:
   - Line 150: `add_new_vm`, the only place that creates the qube.
   - Lines 156-159: the setup, done once.
   - Line 162: `start()`, the only start.
   - Lines 241-250: the one cleanup path (`kill()`, or `del` when the qube never started).

   The name is computed once, at lines 145-148, which the diff doesn't touch. Nothing is computed, filtered or scheduled twice.

3. I searched `qubessalt/__init__.py` for `domains[`, `add_new_vm`, `kill(`, `auto_cleanup`, `is_running` and `QubesVM*Error`. I also searched the sibling `qubesadmin/backup/dispvm.py` (`RestoreInDisposableVM.create_dispvm()` and `run()`), and the guide's Reuse and Fixtures rows. The sibling's `finally` already has the same pattern: `kill()`, then `except QubesVMNotStartedError: del self.app.domains[self.dispvm]`. The diff copies that idiom and doesn't invent a new one. `qrexec_policy()` is reused unchanged. The repository has no test fixtures or unit tests, so there is nothing to reuse there.

4. I would delete nothing.
   - The guard at lines 244-248 is the only branch that only handles a race. LIVE-FINDING.md reproduced the hang without it on the installed package: a direct `salt_call()` raised `QubesVMNotHaltedError` over `SystemExit: 130` after 8.0 s. The tree with the guard exits with 130, as main does.
   - The `del` branch is reached naturally: in TESTS.md, a start that fails for lack of memory leaves a halted DispVM on main and none on this tree.
   - No tests are committed. Two of the live steps (the failure injected at the first feature write, and the one when the rules are added) are fault injection that exercises the `del` branch rather than a natural user path. They support the change and add no code.
   - The Ctrl-C-at-0.3 s step and the direct `salt_call()` step exercise the guard, but through a behaviour the user sees (exit versus hang).

5. No command-line option, default or test changes. The visible behaviour changes are:
   - A DispVM left by SIGKILL, or by Ctrl-C during creation or start, now makes the next run for that target fail with "already exists" until the user runs `qvm-kill` or `qvm-remove`. Main reused it instead. The commit message says this.
   - A second qubesctl run for a target that already has a management DispVM now fails instead of sharing that DispVM.
   - A DispVM that never started is now removed in the cleanup.

BLOCKING: none

NON-BLOCKING:
- `qubessalt/__init__.py:247`, the comment "qubesd completed a start that was interrupted here" | "here" is unclear; make it `# a start interrupted by a signal has completed meanwhile`
- PR body versus tree | the PR body on #50 is now behind this tree. It still describes the random suffix, the `QubesVMNotFoundError` handling and the qubes-issues#10243 reference, and all three are gone from the tree. Rewrite the body from this commit's message so it carries `Fixes QubesOS/qubes-issues#11412` only.
- `qubessalt/__init__.py:245` | if `del` raises `QubesDaemonNoResponseError`, that error replaces the original exception. It's a gap shared with main's handling of `kill()` and not a reason to change this tree; record it as a tracker note.

CHOICE: n/a

VERDICT: ship
