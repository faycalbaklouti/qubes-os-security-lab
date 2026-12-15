BLOCKING: none

NON-BLOCKING:
- Sentence 1 says the disposable "may set tags", which hides who the attacker is (W4, T7). The live run in `logs-B/s1032-patched/journal-tag-calls.txt` and the issue's run A show that an unmodified disposable copies the tags stored in the backup. So the person who wrote the backup is enough, and nothing has to be compromised. The message should say that, because it is the reason for the change. | Replace it with: "The disposable of a paranoid restore copies the tags stored in the untrusted backup to the qubes it restores, so a backup can give a restored qube backup-restore-mgmt."
- In "From any other qube, qubesd now refuses the call even where local policy allows it.", "the call" points back to "sets and removes these tags", which is a clause, not a call (W7). | Replace it with: "qubesd now refuses these tag changes from any other qube, even where local policy allows them."
- "The client doesn't skip these tags yet, so a paranoid restore of a backup that carries one fails at that tag." has three problems. "The client" is not the project's term (W1). "yet" promises a change in signed history that nobody has submitted, which goes beyond the evidence (T7). "fails" is vaguer than the log, which shows `Request refused` and exit 1 (W8). | Replace it with: "The restore code in qubes-core-admin-client doesn't skip these tags, so a paranoid restore of a backup that carries one stops with "Request refused" at that tag."
- The client-side skip is one more `startswith("backup-restore-")` next to the four prefixes in `qubesadmin/backup/restore.py:2186-2194` at 9bd168a. It is recorded only in the tracker. The norms (qubes-core-admin.md §4, "Say in the PR which other PR it needs") and the cross-repository pattern ([#857](https://github.com/QubesOS/qubes-core-admin/pull/857)) expect the companion to be linked. With this commit alone, restoring a crafted backup fails closed, which is acceptable, but a maintainer will ask why the restore aborts instead of skipping the tag. | Send the one-line client skip as its own qubes-core-admin-client PR. Link it from this PR's text as a companion, not as `Requires:`, since this commit works without it. Do not fold it into client#543.
- A merge constraint and the backport question belong in the PR text, not the commit. QubesOS/qubes-core-admin#1010 as posted must not be merged unchanged together with this change. The release4.3 backport should also be stated (qubes-core-admin.md §4). | Put both in the PR text's fact list. Leave the commit message without them.
- Test: it follows the neighbouring pattern (`test_000_tags_permission` loop, the `test_001_derived_tags_permission` dom0 mock and comment, next free number), so it is fine as is. There is no non-protected-tag check, but `test_001` already covers that. | No change.

CHOICE: n/a. The artifact offers no options. The plan's option B (one prefix in `PROTECTED_TAG_PREFIXES` plus one small test) is the shape maintainers would pick. It is how fepitre protected the `guivm-`/`audiovm-`/`relayvm-` families in 1f590d4d ([#904](https://github.com/QubesOS/qubes-core-admin/pull/904)): one list, enforced in qubesd. A deny rule in `85-admin-backup-restore.policy` would cover only callers tagged `backup-restore-mgmt` and would keep the rule in two places.

Trade-offs, and the side maintainers would take:
- **Prefix or exact tag names:** prefix. It matches the existing constant and reserves the family the way `guivm-` does.
- **Enforce in qubesd or in policy:** qubesd, one place per idea (qubes-core-admin.md §8, #999).
- **Fail closed (restore aborts) or client skip (restore continues without the tag):** both. The core-admin check is the boundary and the client skip is how users see it, hence the companion PR above.
- **Dom0-only even where local policy grants more:** dom0-only, the same choice as the existing derived-tag families. With the shipped policy a paranoid restore started outside dom0 is refused earlier anyway: `qubes.RegisterBackupLocation` has no rule, and `qubes.VMShell`/`qubes.VMExec` are denied.

Checks run in this round on tree a9842ffc:
- `style-check --kind commit-msg`: 0 failures, 0 warnings. Subject 42 characters, longest body line 69.
- `style-check --kind shape`: 0 failures, 0 warnings. 8 changed non-test lines.
- The issue line is a bare `QubesOS/qubes-issues#11358`, which is correct, since this commit alone doesn't complete the issue's restore (§5).
- No model trailer, which is correct (C5.3).

VERDICT: ready after the non-blocking changes
