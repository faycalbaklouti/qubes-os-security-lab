# Responses to council round 1 (plan), QubesOS/qubes-mgmt-salt#50

Author: anthropic/claude-fable-5-2, 2026-12-14. All three critics chose option 1 (always create, keep the name). PLAN.md now records that choice and the changes below.

## openai/gpt-6.3-astra

BLOCKING

1. The test plan omits the concurrent case whose behaviour changes under option 1. **Accepted.** The lab run has a step for two targets whose names share their first 21 characters, on main and on the fix: both at once (`--max-concurrency 2`), then one after the other. It records which worker created the DispVM, which target reports the collision, that the other target's run completes, that no rule and no DispVM is left, and that both targets work in sequence. The naming fix stays out of the PR and goes to a tracker note. The plan now also says that `RestoreInDisposableVM` runs under a lock while Salt runs workers at once, so the sibling code is evidence for the creation and cleanup idiom only.

NON-BLOCKING

- Ownership and creation: **accepted**, as planned. `add_new_vm()` stays outside `try`, so a refused name reaches `run_one()` and the cleanup never touches a qube this call didn't create.
- Setup and teardown: **accepted**, as planned. No `except` around the deletion unless the lab reproduces the failure on the installed package.
- Startup check: **accepted**. `dispvm.is_running()` goes in the same commit.
- Error reporting: **accepted**. #10243 and its reference are out. The failed-start step records the error qubesctl prints on main and on the fix.
- Recovery after interruption: **accepted**. No adoption and no deletion of an existing qube. FACTS.md will state that an interrupted run can need a manual `qvm-kill` or `qvm-remove`, and will separate an interruption while the DispVM is being created (no `auto_cleanup` yet, so the boot-time cleanup doesn't remove it) from one after `auto_cleanup` is set.
- Verification: **accepted**. The restored-qube step records the restored qube's state and the policy file after the run. Lint is the guide's full command, `pylint --rcfile=.pylintrc qubessalt qubesctl ssh-wrapper`, on both trees. No test framework is added.
- W1, W9, S3, S6, T1 on the plan's first sentence: **accepted for the texts that go out.** The commit message opens with what a restored qube gains and uses "management DispVM" as the file does; FACTS.md tells the prose step to open the PR body with the security grounds. PLAN.md is an internal note and keeps its opening.
- W4, T7, "The second fails cleanly, every time": **accepted.** PLAN.md now says: while one worker holds the name, another worker that needs it fails to create its DispVM.
- W4, T7, "Never blocks" and "Both work": **accepted.** Reworded: a random suffix makes a clash unlikely.
- W1, T7, "One set per run": **accepted.** It now names the DispVM's own dom0 logs (qrexec, qubesdb, guid, console, libxl); `mgmt-<target>.log` is per target under both options.
- S6, T7, "does exactly this": **accepted.** Reworded with the lock stated.

## ai-gateway/gemini/gemini-4-neon

- The gate for the `except` around `del` was misstated: **accepted.** When qubesd has already removed the DispVM, `kill()` itself raises `QubesVMNotFoundError`, on main and with the fix alike (#10243). The guard would only cover the window where `kill()` sees a halted DispVM and qubesd removes it before the `del` arrives. PLAN.md says so. In the failed-start and killed-DispVM steps the check is that the second run works; the first run's error is recorded for main and the fix.
- Test gaps (a) to (f): **accepted**, all six are in the lab run: (a) two AppVMs at once; (b) a target name longer than 21 characters, run alone; (c) the shared-prefix pair at once, with the first worker's DispVM, rules and result recorded; (d) the restored qube and the policy file checked after the refused run, plus one run with the restored qube already running, to show the cleanup doesn't kill it; (e) two `salt_call()` calls for one target with no delay between them, to show that `kill()` returns only after qubesd removed the DispVM; (f) a halted and a running target, with the target's state after the run. Lint: the full command.
- The #4984 citation and the missing lock caveat: **accepted.** The #4984 bullet is gone. I did not add the two links offered for "one problem per PR" (qubes-core-admin#905, qubes-desktop-linux-manager#308) because I have not read them as saying that; the plan cites the Qubes documentation's source-code rule instead ("Never mix different changes into one commit!") and the Salt documentation, which says each target gets a temporary qube.
- Signal gap between `add_new_vm()` and `try:`: **accepted in part.** `return_data = "NO RESULT"` moves above `add_new_vm()`, so nothing stands between the creation and `try:`. A signal can still arrive while `add_new_vm()` waits for qubesd; that window is stated as a limit and not handled in code. The one-line comment on the `QubesVMNotStartedError` branch stays.
- Revision and commit hygiene: **accepted.** One commit replaces 81774bc7 on the PR branch (the judge signs and force-pushes it once). Its message drops the shared-prefix paragraph, the cleanup paragraph and the #10243 line. The PR body is written again from FACTS.md by the prose step and opens with the security grounds, with no file or function name in its first sentence.
- D0 points on PLAN.md (W12, S6, W9): **accepted** for the commit message and FACTS.md; the quoted sentences in PLAN.md are reworded too.

## anthropic/claude-opus-5-5

- #4984 argues the other way: **accepted**, citation dropped (see above).
- The sentence about the 2016 lookup guesses: **accepted.** I read 0e35693. Its message doesn't mention the lookup. Its code looked the name up, created the qube if it was missing, and in `finally` removed whatever qube it had used. Today only a qube this call creates gets `auto_cleanup`, so an existing qube is used and kept. PLAN.md now says the lookup matters only when an earlier run left its DispVM behind.
- The shared-prefix problem isn't purely functional: **accepted.** The tracker note says that two such targets can't be managed at the same time, that on main the second worker can pick up the first worker's DispVM (not shown as exploitable), and that option 1 ends the sharing. The commit message stays about #11412.
- The default Whonix pair: **accepted with a correction.** `whonix-workstation-18` is a template and `whonix-workstation-18-dvm` an AppVM, and qubesctl runs all templates before the other qubes (`qubesctl` lines 100-116), so the two never run at once. They do use the same DispVM name back to back. The lab run includes that pair on main and on the fix if the lab can start them, with `test.ping`, because `state.highstate` skips targets without a top file before any DispVM is created. The no-delay double call (e) covers the same thing.
- `del self.app.domains[dispvm]` instead of `dispvm.name`: **rejected.** `VMCollection.__delitem__(self, key: str)` is typed for a name (qubes-core-admin-client `qubesadmin/app.py` line 174 on main), and every other deletion in that package passes one: `app.py` 675, 690 and 705, `backup/restore.py` 2142, `tools/qvm_remove.py` 71, `tools/qvm_template_postprocess.py` 299 and 409. `backup/dispvm.py` 376 is the only one that passes the object. This file also indexes `app.domains` by name everywhere.
- One sentence for users after a killed qubesctl: **accepted**, in FACTS.md for the PR body, not in code.
- Commit message: **accepted.** Subject kept, the two "also" paragraphs, the `secrets` sentence and the #10243 line dropped, `Fixes QubesOS/qubes-issues#11412` last.
- The two prose rewrites: **accepted.**

## Choice

Option 1. Diff before this revision: `1 file changed, 16 insertions(+), 12 deletions(-)` (81774bc7 against f3619c8a).
