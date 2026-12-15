# Brief F10558-PR: one PR to QubesOS/qubes-core-admin-client for QubesOS/qubes-issues#10558

## Why
User report (Euwiiwueir): with "Ignore missing templates and net qubes", restoring a qube whose template is missing does nothing and doesn't say why when `default_template` is unset. Two maintainers answered our diagnosis (https://github.com/QubesOS/qubes-issues/issues/10558#issuecomment-7659662820) on 13 Dec:
- ben-grande (https://github.com/QubesOS/qubes-issues/issues/10558#issuecomment-7672115178): "The backup should fail early", at the latest "before restoring any of the selected qubes"; the client may not be able to read `app.default_template`, so the server could raise.
- marmarek (https://github.com/QubesOS/qubes-issues/issues/10558#issuecomment-7672382845): not replacing the template without a default is expected, "But this could be improved. Maybe a note that missing template could not be replaced with the default since it's not set either?"
The judge posts CT-20261214-QubesOS-qubes-issues-10558 (planned/10558-reply.md) once this lane exists, so the PR is promised.

## Scope
- qubesadmin/backup/restore.py `restore_info_verify()` (main around lines 1716-1733, release4.3 around 1694-1707): when `--ignore-missing` cannot replace a missing template because `default_template` is None, set a distinct problem (or a distinct summary text) so `get_restore_summary()` says the template is missing and no default template is set.
- `qvm-backup-restore` (`handle_broken()` in qubesadmin/tools/qvm_backup_restore.py, check the current path): stop with a clear error before extracting or creating anything when a selected qube has that problem.
- Qube Manager: check whether its restore window shows the summary text from the client unchanged (`qubesmanager/restore.py`, `all_vms_good()` around lines 300-308). If it needs a change, that is a separate small PR to qubes-manager, decided after this one.
- Keep everything else as is: a set `default_template` still replaces the template, normal restores unchanged. If reading `default_template` fails with an access error, decide with the smallest safe behaviour and say it in the PR.

## Rules
- No duplicate submissions (user rule, 14 Dec): right before you queue the PR, search again for an existing one by us or anyone: GitHub search including closed and merged PRs in qubes-core-admin-client and qubes-manager (terms: 10558, ignore-missing, default_template, restore_info_verify), #10558's linked PRs and timeline cross-references, /tmp/opencode/completion-20261212/ACTIONS.md, the tracker and the judge queue. If one exists, don't open another: report it, or work on the existing one. As of 14 Dec 04:29Z none exists (COMMENTS-20261214/SUMMARY.md, "Duplicate check").
- On #11402 we told ben (12 Dec 23:55Z) that we wanted a maintainer's view on #10558 before a PR, and ben had invited "Diagnose and PR to the mentioned issues are welcome." Link the PR body to #10558 only ("Fixes"); don't post on #11402 again.
- Claim the issue first in ISSUE-FIX-CLAIMS.txt (flock, see ISSUE-FIX-RULES.md section 1).
- Maintainer-view pre-review (rule 7e): read restore.py and qvm_backup_restore.py as a whole and prefer the smallest general change.
- Our open QubesOS/qubes-core-admin-client#545 also changes restore.py: check overlap with `git merge-tree` and name it in the PR body. #545's CI is red since 12 Dec 17:35Z (pipeline 3190134725); don't copy whatever breaks there.
- Pacing: we have 9 open PRs in this repo with no maintainer activity; at most one new PR per repo per 24 h, and IF5-9323-pr-spaced already waits until 2026-12-17T00:40Z, so set not_before after that. The priority judge sets [bug:low] or [bug:mid].
- Tests in the repo's style (qubesadmin/tests/backup*), black/pylint as the repo uses them.
- Proof (PROOF-RULES.md three-arm rule): the new tests fail on main, pass with the fix, fail with the fix reverted. End to end in a private nested 4.3.2 lab (ISSUE-FIX-RULES.md section 3): back up a qube, remove its template, set default_template to none, restore with and without --ignore-missing, before and after; must-keep-working list: restore with default_template set and --ignore-missing, a normal full restore, --verify-only. The main client needs a 4.4 dom0, so test a 4.3 port of the same change on the 4.3.2 lab (as #545 did) and say so in the PR.
- Commit author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (the judge signs).
- Queue a new-pr manifest; body in plain prose, "Fixes QubesOS/qubes-issues#10558", "Written with AI assistance." last. Never post yourself. Destroy the lab when done.
