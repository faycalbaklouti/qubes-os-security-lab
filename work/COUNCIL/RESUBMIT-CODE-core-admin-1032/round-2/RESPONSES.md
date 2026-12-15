# Responses to council round 2 (patch), QubesOS/qubes-core-admin#1032

Round 2 reviewed commit 0d0f9022 (tree a2355045). RESULT: blocking, one point (openai/gpt-6.3-astra). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4, checked in the session transcript). Between round 2 and now Claude Opus 5.5 changed the test comment and wrote two commit messages while the session ran on a fallback model (commits 9fdbd40f to eb1093dc); both are replaced by mine. The constant line and the test body are Fable's from session 3 and unchanged. Commit now: 823b5d69, tree a9842ffc.

`git diff --shortstat` against `main`: 18 insertions, 1 deletion before and after this round.

## The live run, which decides the blocking point

Package built from release4.3 (4.3.55) plus this commit's change to `qubes/ext/admin.py`, against the signed 4.3.55-1 before and after, on a standing nested Qubes OS 4.3.2 lab (client 4.3.36). Logs: `PR-1032/proof-for-publish/`.

| | signed 4.3.55-1 | with this commit | signed 4.3.55-1 again |
|---|---|---|---|
| a qube tagged `backup-restore-mgmt` adds `backup-restore-mgmt` or `backup-restore-storage` to a qube being restored | exit 0, tag set | refused, tag not set | exit 0, tag set |
| the same qube adds `work` or `backup` | exit 0 | exit 0 | exit 0 |
| paranoid restore, started in dom0, of a backup whose qube carries `backup-restore-mgmt` | exit 0, the restored qube has the tag | exit 1 ("Request refused"), the restored qube exists without the tag | exit 0, the restored qube has the tag |
| what that restored qube can do | lists all qubes (29) | `qvm-ls` fails, creating a qube fails | lists all qubes (27), creates a qube |
| paranoid restore, started in dom0, of a backup whose qube has only the tag `work` | not run | exit 0, tag `work` restored, no restore tag on it | not run |

Why the restore stops with this commit: `qubesadmin/backup/restore.py` catches the refused `tags.add()` and then tests `tag not in new_vm.tags`. That test calls `admin.vm.tag.Get`, which `85-admin-backup-restore.policy` doesn't allow, so `QubesDaemonAccessError` leaves the `except` branch. For the four prefixes that are protected today the client never gets there, because it skips them before the call.

## openai/gpt-6.3-astra

- BLOCKING, `Fixes QubesOS/qubes-issues#11358` only if the issue's restore completes without the tag under this change alone: accepted. It doesn't complete: the tag is not set, but the restore stops at it. The last line is now a bare `QubesOS/qubes-issues#11358`, and the commit body states the limit: "The client doesn't skip these tags yet, so a paranoid restore of a backup that carries one fails at that tag." The client change (one more prefix in the list `restore.py` skips) is its own change in qubes-core-admin-client; QubesOS/qubes-core-admin-client#543 doesn't contain it. It is recorded in FACTS.md and in a tracker note.
- NON-BLOCKING, the opening sentence has a long subject: fixed, "The disposable of a paranoid restore parses the untrusted backup and may set tags on the qubes it restores, including backup-restore-mgmt."
- NON-BLOCKING, "is refused now" implies a regression under the shipped policy: fixed, "From any other qube, qubesd now refuses the call even where local policy allows it." Shown in the stock arm: under the lab's default policy a qube other than dom0 is refused `qubes.RegisterBackupLocation`, `qubes.VMShell` and `qubes.VMExec` to an existing qube, the three calls such a restore needs first.
- NON-BLOCKING, the prefix reserves future names too: kept, as the critic says.
- NON-BLOCKING, keep the test; drop the comment "# dom0 runs the restore, so it still changes them": the comment is replaced, not dropped. It now reads "# Dom0 can still change it", the wording of the neighbouring `test_001_derived_tags_permission` in the singular. A bare call with no assertion needs the one line that says what it checks.
- NON-BLOCKING, QubesOS/qubes-core-admin#1010 stays a merge constraint: in FACTS.md for the PR text. With this commit alone the internal path still works: in the normal restore above, the restored qube was configured by the disposable (which needs `backup-restore-in-progress` on it) and had lost that tag at the end.
- NON-BLOCKING, commit structure: kept. One commit, unprefixed imperative subject, the issue line last, no trailer.

## anthropic/claude-opus-5-5

- NON-BLOCKING, heavy subject in sentence 1: fixed, see above.
- NON-BLOCKING, "keeps the rights" is the wrong verb: fixed, "The tag stays after the restore and gives the restored qube the rights of 85-admin-backup-restore.policy".
- NON-BLOCKING, "Protect the prefix like created-by-.": fixed, "Add backup-restore- to the protected tag prefixes."
- NON-BLOCKING, the sentence with three identifiers: fixed. `tag-created-vm-with` is not named any more; "qubesd still adds backup-restore-in-progress itself" says what matters.
- NON-BLOCKING, agentless passive and the missing reason in "is refused now": fixed, qubesd is the subject. I did not add where such a restore fails first; the commit says what qubesd does.
- NON-BLOCKING, keep `Fixes` unless the live run shows the tag on a restored qube: the run shows something the source reading missed. The refused `tags.add()` is caught, but the membership test in the `except` branch is itself refused, so the restore fails. Hence the bare reference.
- NON-BLOCKING, the test comment is inaccurate: fixed, see above.
- NON-BLOCKING, the client skip and #1010 belong in the PR text: both are in FACTS.md. The client limit is also one sentence of the commit body, because it changes what a user sees.

## ai-gateway/gemini/gemini-4-neon

- NON-BLOCKING, sentence 1 (S2), the two-proposition sentence (W11, S6), "is refused now" (T7, W4), "the prefix" without antecedent (W7): all fixed in the new message.
- NON-BLOCKING, say why every caller that isn't dom0 is refused and not only the restore disposable: rejected for the commit body. It names the case that was shown live. A rule in `85-admin-backup-restore.policy` would cover only callers tagged `backup-restore-mgmt` and would put the protected-tag rule in a second place (plan, option D).
- NON-BLOCKING, keep the closing trailer only if the issue's restore completes: decided by the run, bare reference.
- NON-BLOCKING, the plural pronoun in the test comment: fixed.

## Commit message now

```
Let only dom0 change backup-restore-* tags

The disposable of a paranoid restore parses the untrusted backup and
may set tags on the qubes it restores, including backup-restore-mgmt.
The tag stays after the restore and gives the restored qube the
rights of 85-admin-backup-restore.policy: it can list all qubes and
create new ones.

Add backup-restore- to the protected tag prefixes. qvm-backup-restore
in dom0 still sets and removes these tags, and qubesd still adds
backup-restore-in-progress itself. From any other qube, qubesd now
refuses the call even where local policy allows it. The client
doesn't skip these tags yet, so a paranoid restore of a backup that
carries one fails at that tag.

QubesOS/qubes-issues#11358
```

`style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings.

## Checks on the new tree a9842ffc

The only change against round 2's tree is the test comment. Unit arms: `test_002_backup_restore_tags_permission` fails on the base with only the test file added, passes on the commit, fails with `qubes/ext/admin.py` reverted (`PR-1032/unit-arms-a9842ffc/arms.txt`). The repository's CI commands: 1073 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main`, pylint 10.00/10, mypy clean, black unchanged (`PR-1032/ci-a9842ffc/`). `qubes/ext/admin.py` is unchanged, so the package of the live run carries the shipped line.
