# QubesOS/qubes-mgmt-salt#50: decision (RESUBMIT-V3, 16 Dec 2026)

Written by Claude Opus 5.5 (`anthropic/claude-opus-5-5`), this lane's writer model, on 2026-12-16.

Decision: **rewrite** the PR's commit, using the earlier rework's revision as it is. The final branch is one commit, `17909d5f6ab3ba0e35cbdd516836e245521a3a1c`, tree `2875bb75a1282568a1adaedbe63baedab71cf04f`, on `main` `f3619c8a`. Queue kind: `pr-revision`.

| | Commit | Tree | `git diff --shortstat origin/main` |
|---|---|---|---|
| On the PR now | `81774bc7` | `4a8501ba` | 1 file changed, 16 insertions(+), 12 deletions(-) |
| Final | `17909d5f` | `2875bb75` | 1 file changed, 15 insertions(+), 12 deletions(-) |

## Why the commit on the PR goes

The earlier rework's reasons still hold, because neither the PR head nor `main` has moved since it read them (`/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt/PR-50/DECISION.md`, "Why it doesn't meet the rules as it is"):

- It fixes three things in one commit: the reuse of an existing `disp-mgmt-<target>` qube (the security bug), the name clash of two targets that share 21 characters, and QubesOS/qubes-issues#10243 ("No such domain" in place of the real start error). C1.6.
- Its random name suffix changes the documented DispVM name for every user (qubes-doc `salt.rst`, Debugging, step 3) and gives every run its own dom0 log files. C3.3.
- It guards a race that nobody reproduced, and it keeps an `is_running()` check that is dead once nothing is reused. C2.4, C3.8 (d).

## Why the earlier revision is the final code

I read `ManageVM.salt_call()` in full on `main` and on the final tree, and the revision is the change I would write:

1. Owner: `ManageVM.salt_call()` in `qubessalt/__init__.py` creates, configures, starts, uses and kills the management DispVM; nothing else in the repository touches it. The revision changes only that function: the creation block and the `kill()` handler in its cleanup.
2. Reuse: `self.app.add_new_vm('DispVM', ...)` already exists in the function; qubesd refuses a name that is taken, which is the whole fix. `del self.app.domains[name]` is the client's removal. The same idiom is in the maintainer's `RestoreInDisposableVM` in qubes-core-admin-client (`qubesadmin/backup/dispvm.py`: a constant name, `add_new_vm` on every run, `kill()` and on `QubesVMNotStartedError` `del self.app.domains[...]`).
3. Each hunk has its reason. Creation: the lookup goes, `add_new_vm()` runs on every call outside `try:`, so a refused name fails the call before any rule or pillar exists, and the cleanup never touches a qube this call didn't create; the four property writes move inside `try:`, so a failure there is cleaned up too; `start()` loses the dead `is_running()` check. Cleanup: a DispVM that never started is removed, because `auto_cleanup` only acts on shutdown and a leftover would now block the next run; inside that removal `QubesVMNotHaltedError` is ignored, because on qubesd 4.3 Ctrl-C early in the start otherwise replaced the `SystemExit` and qubesctl hung until SIGKILL (reproduced on the installed package, `RESUBMIT-CODE-mgmt-salt/PR-50/LIVE-FINDING.md`).
4. Duplication (C3.7) and size (C3.1) are in `NOTES.md`: no second place does the same job, and 27 changed non-test lines.

The trade-off a maintainer will see: a DispVM that an earlier run couldn't clean up (SIGKILL, or Ctrl-C while the DispVM is created or starts) now makes the next run for that target fail with "already exists" until the user removes it; `main` reused it. The earlier plan weighed this against the random name (`RESUBMIT-CODE-mgmt-salt/PR-50/PLAN.md`), and its council chose the stable name in round 1. The commit message states it.

## The standards of 15 Dec

- Tests in their own commits: the repository has no unit tests and no test fixtures (guide: "Test: none in CI", "Fixtures: none"), and its CI only builds packages. The PR is one fix commit; there is no test commit to split off and none to add (C4.1: verified by building the package and running the installed package).
- Each commit builds and passes on its own: one commit. RPMs were built from this tree in the earlier proof (`build/verify-rpms.log`: the packaged `qubessalt/__init__.py` matches git), and pylint gives the same messages on `main` and on this tree (re-run here, `NOTES.md`).
- Shape round: run again in this lane on tree `2875bb75`, one critic from a family other than the code's author (council item `RESUBMIT-V3-mgmt-salt-PR-50-shape`).
- End-to-end proof: the earlier proof ran on this exact tree on bare-metal Qubes OS 4.3.2 (shipped package, `main`, the fix, the fix reverted, normal use, nine failure and interruption cases). The tree, the base and the PR head are unchanged, so it is not repeated. It is published in the tracker at `5b975265`; this lane only updates its README's model list.
- Body: written new from `FACTS.md` by `prose_writer.py`, then one cut-only prose round; the disclosure sentence is added from the records.
- Commit message: kept. It passes `style-check --kind commit-msg` (0 failures, 0 warnings) and says what was wrong, what the call does now and the behaviour change, with `Fixes QubesOS/qubes-issues#11412` last.

## Not in this PR (unchanged from the earlier rework)

- QubesOS/qubes-issues#10243: a non-security bug, kept as a tracker note (`RESUBMIT-CODE-mgmt-salt/notes/10243-start-error-replaced.md`).
- The clash of two targets that share 21 characters: already in the tracker (`proofs/t6-live__mgmt-salt-disp-mgmt-name-collision`); the revision behaves as `main` there.
