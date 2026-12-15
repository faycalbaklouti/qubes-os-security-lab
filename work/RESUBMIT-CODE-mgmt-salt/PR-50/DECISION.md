# QubesOS/qubes-mgmt-salt#50: decision

Decision: **rewrite**, smaller. Written by anthropic/claude-fable-5-2 on 2026-12-14. Brought up to the final tree by anthropic/claude-opus-5-5 on 2026-12-15; the decision and the code are Fable's.

| | Commit | Tree | Diff against main f3619c8a |
|---|---|---|---|
| On the PR now | 81774bc7 | 4a8501ba | 16 insertions, 12 deletions, 3 hunks |
| Revision | 17909d5f | 2875bb75 | 15 insertions, 12 deletions, 2 hunks |

## State of the PR when read (2026-12-14T15:26Z, read again at 19:29Z and on 2026-12-15 at 10:44Z and 11:19Z, unchanged)

- "Always create a new management DispVM [sec:mid]", open, not a draft, one commit 81774bc7 on main f3619c8a, which is still the tip of main. It changes `qubessalt/__init__.py` only.
- No review, no review comment and no issue comment. The only events are our commit and our cross-reference from QubesOS/qubes-issues#11412. The GitLab pipeline passed and the signature check passed.
- On QubesOS/qubes-issues#11412 andrewdavidwong added labels ("C: core", "needs diagnosis", "pr submitted", "affects-4.3") and assigned the issue to us at 14:59Z. He wrote nothing, and nobody set a "security" label.
- The commit was written on 13 Dec by the lane EXP-U17-REV2, before the rule that Claude Fable 5.2 writes every patch. No council record and no shape review exist for it.
- No other open pull request exists in the repository, and no other item in our queue prepares a code change for this PR. The two body edits queued for the PR and the issue (TIGHTEN-POSTS r04 and r28) are held as superseded by the rework.

## The problem

`ManageVM.salt_call()` looks up a qube named `disp-mgmt-<target>` and uses it as the management DispVM if it exists. It then adds the qrexec rules that give that qube a root shell in the target and copies the target's rendered pillar into it. A qube with that name can come from a backup restored with `qvm-backup-restore --paranoid-mode`.

## Owner note (C1.2)

1. Owner: `ManageVM.salt_call()` in `qubessalt/__init__.py`. It creates, configures, starts, uses and kills the management DispVM; nothing else in the repository touches it.
2. Existing code that already does part of the job: `self.app.add_new_vm('DispVM', ...)` in the same function. qubesd refuses a name that is taken. `del self.app.domains[name]` removes a qube.
3. Sibling entry points:
   - `RestoreInDisposableVM` in qubes-core-admin-client (`qubesadmin/backup/dispvm.py`, written by the maintainer) handles the same kind of object: `create_dispvm()` always calls `add_new_vm('DispVM', 'disp-backup-restore', ...)` with a constant name and never looks one up, and its cleanup is `try: self.dispvm.kill()` / `except QubesVMNotStartedError: del self.app.domains[self.dispvm]`.
   - `_start_mgmt_disp_vm()` in qubes-ansible (`qubes_proxy.py`) has the same lookup-then-reuse as Salt. It is another repository and another queue item (EXP-U45, held for its own rewrite).
4. Places this patch changes: `salt_call()` only: the creation block and the `kill()` handler in its cleanup.

## What the commit on the PR does, hunk by hunk

| Hunk | Needed for the problem? |
|---|---|
| Drop the lookup, always call `add_new_vm` | Yes. This is the fix. |
| Property writes inside `try`, never-started DispVM removed in the cleanup | Yes. Without reuse, a DispVM left behind by a failure before the start would make the next call fail on the taken name. |
| Random suffix: `disp-mgmt-` + 12 characters of the target + 8 hex digits, `import secrets` | No. It changes the documented name (qubes-doc `salt.rst`, Debugging step 3: "Open terminal in disp-mgmt-qube_NAME"), gives every run its own dom0 log files, and also fixes a second problem: two targets whose names share 21 characters. |
| `kill()` also ignores `QubesVMNotFoundError` | No. This is QubesOS/qubes-issues#10243 (the start error is replaced by "No such domain"), a different, non-security bug. |
| `try/except QubesVMNotFoundError` around the `del` | No. It guards a race nobody reproduced. The maintainer's sibling code has no such guard. |
| `if not dispvm.is_running():` kept before `start()` | Leftover. A DispVM this call just created is never running. |

## Why it doesn't meet the rules as it is

- C1.6, one problem per PR: the commit message needs "also" twice. It covers the reuse, the shared-prefix name clash and the #10243 error.
- C3.3, no behaviour change beyond the bug: the DispVM's name changes for every user.
- C3.1, smallest correct diff: the same fix is possible in fewer lines without the suffix.
- CG4 (d): one `except` exists for a case that needs a hypothetical race.
- C2.4, no leftovers: the `is_running()` check is dead after the change.
- No shape review and no council record, and the patch was not written by Fable.

## What the revision is

Keep the name. Always create the DispVM. Remove it in the cleanup when it was never started. Drop the now dead `is_running()` check. Nothing else. That is the shape of the maintainer's own `RestoreInDisposableVM`.

One sentence per hunk (C0.1):

1. Creation block: the lookup goes, `add_new_vm()` runs on every call and stays outside `try:`, so a refused name fails the call and the cleanup never touches a qube this call didn't create. `try:` now starts before the four property writes, so a failure there is cleaned up too. `start()` loses its `is_running()` check, which is dead once nothing is reused.
2. Cleanup: `QubesVMNotStartedError` from `kill()` now removes the DispVM, because `auto_cleanup` doesn't remove one that never started; `QubesDaemonNoResponseError` is still ignored. Inside that removal `QubesVMNotHaltedError` is ignored. qubesd in 4.3 can't cancel a start, so after a signal early in the start `kill()` reports the DispVM as not started and the removal fails once the start completes. Without the guard that error replaced the `SystemExit`, and qubesctl kept running until SIGKILL. This was reproduced on the installed package (`LIVE-FINDING.md`, council round 4), which is why the guard is a new branch (C3.8 (b)).

`return_data = "NO RESULT"` stays directly above `try:`, where it is on main. Git shows it as moved because the property writes now come after `try:`. Duplication (C3.7): `add_new_vm(`: 1 place on base, 1 on head. `del self.app.domains[`: 0 on base, 1 on head. `except qubesadmin.exc.`: 1 handler with two exceptions on base, 3 handlers with one each on head (not started, not halted inside it, no response), because each exception needs different handling.

A qube that already has the name now makes the call fail with qubesd's "already exists" error instead of being used. That is the intended result for a restored qube. It also applies to a DispVM left by a qubesctl that could not clean up: the next call for that target fails until the qube is removed. The old code reused such a leftover. PLAN.md weighs this against the random name, and the council chose the stable name in round 1.

## What leaves this PR and where it goes

- The #10243 error (one more exception in the `kill()` handler): a note in this lane's folder (`notes/10243-start-error-replaced.md`) with what the live run showed. It is non-security, so no PR is prepared (stop on non-security submissions, 14 Dec).
- Two targets whose names share their first 21 characters can't be managed at the same time: already in the tracker as `proofs/t6-live__mgmt-salt-disp-mgmt-name-collision` ("Not sent"). This lane adds no second note; the live run records the behaviour on main and with the revision.
