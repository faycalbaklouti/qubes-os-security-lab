# Plan: revision of QubesOS/qubes-mgmt-salt#50

Author: anthropic/claude-fable-5-2. Base: main f3619c8a. Current PR head: 81774bc7 (+16 -12, `current-pr.patch`), no review or comment by anyone yet. Reasons for revising it: `DECISION.md`. Revised after council round 1 (answers in the round's `RESPONSES.md`).

## Problem

`ManageVM.salt_call()` (`qubessalt/__init__.py`) looks up a qube named `disp-mgmt-<target>` and, if one exists, uses it as the management DispVM: temporary qrexec rules give that qube a root shell in the target, and the target's rendered pillar is copied into it. A qube with that name can come from a backup restored with `qvm-backup-restore --paranoid-mode`, the mode for backups that are not trusted (QubesOS/qubes-issues#11412, shown live on Qubes OS 4.3.2).

The lookup is as old as the function (0e35693, 2016); that commit's message doesn't mention it. The 2016 code removed whatever qube it had used. Today only a qube the call creates gets `auto_cleanup`, so the lookup matters only when an earlier run left its DispVM behind. The Salt documentation describes the intended design: "for each target qube, `salt-ssh` is started from a temporary qube" (qubes-doc `user/advanced-topics/salt.rst`).

## Options

All three change only `salt_call()`, which creates, starts, uses and kills the DispVM.

**1. Always create, keep the name.** Remove the lookup and call `add_new_vm('DispVM', ...)` with the same `disp-mgmt-<target>` name on every call. qubesd refuses a name that is taken, so the call fails and the existing qube is never used. Move `try:` above the four property writes, and in the cleanup remove the DispVM when `kill()` says it never started (`del self.app.domains[dispvm.name]`). Replace `if not dispvm.is_running(): dispvm.start()` by `dispvm.start()`: the check is dead once nothing is reused. About +10 -12.

**2. Always create, unique name (the design of the current PR).** As option 1, but name the DispVM `disp-mgmt-` + 12 characters of the target + 8 random hex digits. About +14 -12 once the unrelated parts of the current commit are removed.

**3. Keep the reuse, refuse an existing qube that isn't a DispVM** (`if dispvm.klass != 'DispVM': raise ...`, 3 added lines). The restore DispVM may only create AppVM, StandaloneVM and TemplateVM qubes (`85-admin-backup-restore.policy`), so this stops the demonstrated path and changes nothing else. It decides by what the qube is, not by who created it.

Left out of all three: the handling of `QubesVMNotFoundError` from `kill()` that the current commit has. That is QubesOS/qubes-issues#10243, a separate non-security bug: when qubesd has already removed the DispVM, `kill()` raises that error on main and with the fix alike. It goes to a tracker note. The `except` around the `del` goes too. It would only cover the window where `kill()` sees a halted DispVM and qubesd removes it before the `del` arrives; it comes back only if the lab run reproduces that on the installed package.

## Trade-offs

| | 1, same name | 2, unique name | 3, class check |
|---|---|---|---|
| Which qube gets root in the target | Only one this call created. | Only one this call created. | Any DispVM that has the name. |
| A restored qube with the name | The call for that target fails with the "already exists" error from qubesd until the user removes the qube. | Ignored; the call works. | The call fails with a new error. |
| A DispVM left by a killed qubesctl (SIGKILL, OOM) | The next call for that target fails until the leftover is gone: `qvm-kill`, or the boot-time `cleanup-dispvms` for a halted one. The old code reused it. | A random suffix makes a clash unlikely. Leftovers pile up unseen (the DispVM is `internal`) until killed or reboot. | Reused, as now. |
| Name users see | Unchanged. | Changes: qubes-doc `salt.rst` (Debugging, step 3: "Open terminal in disp-mgmt-qube_NAME") needs an update. | Unchanged. |
| The DispVM's own dom0 logs (qrexec, qubesdb, guid, console, libxl) | One set per target, as now. | One set per run. qubesd in 4.3 never removes them; main does (core-admin 01e36751). | As now. |
| Two targets of one class sharing 21 characters, run at once | While one worker holds the name, the other fails to create its DispVM. On main it fails or picks up the first one's DispVM, depending on timing. | Both work, unless the suffixes clash: a second fix in the same PR. | As on main. |

With qubesd from 4.3, an interrupted start can also leave the DispVM running. The qubesd on main cancels the start in `kill()`. The lab run records what main and the fix do then.

## Which one the maintainers would prefer

Option 1, on this evidence:

- `RestoreInDisposableVM` in qubes-core-admin-client (Marek, cc71dd58; `sibling-backup-dispvm.py`) creates a fresh DispVM with a constant name on every run, starts it without a check, and removes it if it never started: `add_new_vm('DispVM', self.dispvm_name, ...)` at lines 170-175, `try: self.dispvm.kill()` / `except QubesVMNotStartedError: del self.app.domains[self.dispvm]` at 368-376. https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/qubesadmin/backup/dispvm.py#L368-L376 Unlike Salt it runs under a lock (lines 40 and 288-295), one restore at a time, so it is evidence for the creation and cleanup idiom, not for how concurrent workers should behave.
- The Qubes documentation asks for one change per commit: "Never mix different changes into one commit!" (https://doc.qubes-os.org/en/latest/developer/code/source-code.html). Option 2 fixes the shared-prefix clash in the same commit.
- Marek's reviews here ask for the narrow, readable change: "I would only wrap `has_config` in the try-except block" (https://github.com/QubesOS/qubes-mgmt-salt/pull/39), "Please, keep it readable for mere mortals." (https://github.com/QubesOS/qubes-mgmt-salt/pull/36).
- The name is documented (qubes-doc `salt.rst`, Debugging, step 3), and option 1 keeps it.

For option 2: it keeps working after an interrupted run with no action by the user. For option 3: it is the smallest diff. No maintainer statement says how they weigh recovery after a killed run against a stable name.

## Tests and proof

The repository has no test suite and its CI only builds packages (guide, section 3), so there is no unit test to add. `pylint --rcfile=.pylintrc qubessalt qubesctl ssh-wrapper` on main and on the branch, compared.

End to end on Qubes OS 4.3.2 with packages built from the spec. Four arms on the restored-qube scenario: 4.2.4-1 as shipped, main, the fix, the fix reverted. Each arm records the qubesctl output, the root file in the target, the pillar in the restored qube, the restored qube's state and the policy file. One more run, on main and on the fix, has the restored qube already running.

Must keep working with the fix:

- an AppVM target, halted and running, with the target's state after the run;
- the same target twice in a row, and two `salt_call()` calls with no delay between them;
- `state.highstate` with a top file and pillar;
- a dom0-only run;
- a Fedora and a Debian template;
- two AppVMs at once;
- a target name longer than 21 characters;
- a template and an AppVM that map to the same DispVM name (`whonix-workstation-18` and its `-dvm`), if the lab can start them;
- a management DispVM template that can't be used;
- a second run after each of: a failed DispVM start, a failure between creation and start, a DispVM killed during the run.

Recorded on main and on the fix, as observations: two targets sharing 21 characters at once and in sequence (which worker created the DispVM, which target reports the clash, that the other run completes, that no rule and no DispVM is left), and what an interrupted run leaves and what the next call does.

## Revision steps

One commit replaces 81774bc7 on the PR branch; the judge signs it and force-pushes once. The commit message is new: what a restored qube gained, what the call does now, `Fixes QubesOS/qubes-issues#11412` last, nothing about the shared prefix or #10243. The PR body is written again from `FACTS.md` by the prose step.

## Choice

Option 1. All three critics of council round 1 chose it (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5). Changes taken from the round: the test list above; the #4984 citation is gone. Planned here but dropped in round 3: moving `return_data = "NO RESULT"` above `add_new_vm()`. The statement can't raise and takes no time, so where it stands doesn't change what a signal can interrupt; it stays where main has it (round-3 RESPONSES, Gemini point 4). Not taken: `del self.app.domains[dispvm]` with the object, because the client's `__delitem__` is typed for a name and seven of its eight callers in qubes-core-admin-client pass one.

Added after the first live run (council round 4): the deletion in the cleanup ignores `QubesVMNotHaltedError`. qubesd in Qubes OS 4.3 can't cancel a start, so after Ctrl-C early in the DispVM's start the deletion failed, its exception replaced the `SystemExit`, and qubesctl kept running until it was killed (`LIVE-FINDING.md`, reproduced on the installed package on real hardware). All three critics of round 4 chose this guard over leaving the tree as it was, a second `kill()`, and deleting only before the start. The handler for `QubesVMNotFoundError` around the deletion stays out: that race did not occur in any step.
