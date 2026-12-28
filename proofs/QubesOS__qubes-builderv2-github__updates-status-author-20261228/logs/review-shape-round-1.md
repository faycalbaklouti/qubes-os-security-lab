# Shape review

Tree: `caa384e879ea1885e5232146379af9157d9e0c66`, confirmed with `git rev-parse 'HEAD^{tree}'`. Base: `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d`. I reviewed `git diff origin/main HEAD` and `git show --stat HEAD^ HEAD`. This is a scope and compatibility review, not a bypass assessment.

## 1. Smallest change

Check authors on both notifier searches, before upload parsing and before either cleanup pass. For the requested command checks, constrain the three existing patterns and compare the parsed name and release with the title once. The production diff does that in 55 insertions and 12 deletions. A single notifier check cannot cover the two standalone utilities. The retry needs fresh issues, not a fresh identity.

## 2. Owner and duplication

GitHub supplies the creator. Each consumer owns its selection. The notifier owns the additional token identity. The issue title comes from `githubbuilder/notify_issues.py:314-316`.

- `builder_accounts`: zero definitions on base, three on HEAD (`githubbuilder/notify_issues.py:46`, `utils/updates-upload-repo:7`, `utils/cleanup-updates-status:14`). The two scripts run independently of the notifier package. No existing shared account definition turned up.
- Both scripts request `author.login` (`utils/updates-upload-repo:20-22`, `utils/cleanup-updates-status:27-29`) and normalize a null author before membership testing (`:153-154` and `:126`, respectively). These are separate queries. Cleanup shares one filtered list across both passes.
- Title key extraction went from one place to two: `utils/cleanup-updates-status:157-158` and `utils/updates-upload-repo:215-216`. The latter's component and template field pairs at `:178,191` use the same two-field pattern in different command formats.
- Notifier title-search loops went from two to one (`githubbuilder/notify_issues.py:296-299`). The two calls at `:317,329` also repeat the identity lookup at `:295`. There is still only one delay.
- `tests/test_updates_status.py:74-77,110-113` repeat the same upload arguments and invocation. Lines 63 and 108 both associate the issue factories with repository names.

## 3. Existing helpers and fixtures

I searched for `builder_accounts`, `qubesos-bot`, `get_user`, `_find_issue`, `search_or_create_issue`, `linux-template-builder`, `validate_upload_component_command`, `load_*module` and `make_notify_cli`. `tests/conftest.py:49-65` and `tests/test_notify.py:15-24` already load modules and construct the notifier. The patch reuses both. `utils/parse-command:43-87` validates command bytes, not Markdown or title agreement. `githubbuilder/command_report.py:64-100` tracks signed commands in a dedicated repository. Leaving its title lookup alone is consistent with this scope.

## 4. Cuts

Shrink the upload tests first. Drop the second run of the author matrix (`tests/test_updates_status.py:61-73`): the author check precedes every parser, and `:93-114` already exercises rejection and acceptance of templates. Drop the short component case at `:91` if retaining the long component case at `:86-90` and short template and legacy cases at `:92,98-102`. Keep both title dimensions, the valid issue after a skipped command, the own-account case and cross-builder cleanup. The suggested cuts alone are not a verified size pass.

## 5. Beyond the bug

Field counts and title agreement go beyond author selection but were explicitly requested. The new CI job (`.gitlab-ci.yml:134-137`) runs the new file. No unrelated production behavior change appeared in the snapshot.

## Problems found

1. **Medium, blocking under C4.3: test size.** `git diff --numstat origin/main HEAD` gives 15 + 42 + 137 test insertions against 55 production insertions. Counting added nonblank, non-comment lines gives 171 against 43, above 3:1 and above 120 test lines. Reproduce with `git diff -U0 origin/main HEAD -- tests | awk '/^\+[^+]/ && !/^\+[[:space:]]*(#|$)/ {n++} END {print n}'`, then replace `tests` with `githubbuilder utils`. This is a manual count, not a style-check result. Remove redundant test setup and cases as in §4 before submitting.
2. **Low: the upload test claims more than it observes.** `tests/test_updates_status.py:45,49,78` returns the input from the signing stub, discards the comment body and checks only issue numbers. Returning the unsigned command directly at `utils/updates-upload-repo:276` would leave those assertions unchanged. The smallest removal-only correction is to narrow the test name at `:65` to `test_upload_repo_comments_only_on_builder_issues`. Do not count this as independent proof of signing.
3. **Low: duplicate identity request.** `githubbuilder/notify_issues.py:295,317,329` requests the same login twice on a creation miss. Installed PyGithub `MainClass.py:446-457` returns a fresh lazy `/user` object, and `AuthenticatedUser.py:316-318` completes it on `.login`. Remove the second identity lookup by keeping the same identity for the retry. A failed lookup is outside the `GithubException` handler at `:309-312`; `githubbuilder/action.py:538-551` catches only `NotifyIssueError`. I did not establish a production token failure.

## Checked and fine

- I reran `evidence/compare_real_data.py` against a scratch copy with `TMPDIR` inside scratch. All 22 comparisons matched on 30 open issues, excluding only issue 566's diagnostic from base output. GitHub and signing were stubbed. The r4.3 runs included 21 current and seven templates-itl actions with `--all --days 0`; cleanup had eight actions.
- Both versions skip the `devel` template because the release pattern already required `r[0-9.]*`. The snapshot does not establish legacy `Upload` compatibility.
- Cross-builder adoption and supersession still work by inspection and recorded tests. Both GraphQL filters exclude null authors. The notifier fixture uses a different login (`tests/conftest.py:147-151`). Missing API keys and dry runs skip notification (`githubbuilder/action.py:538-548`). The author's `real_pygithub_check.py` stubs `get_user`; it does not verify token compatibility.
- The supplied base/fix/revert logs report 13 failures, 15 passes, then 13 failures. `evidence/static_checks.log` records Black 80 clean, no new Black 88 differences and mypy clean on all four configured files. I did not rerun those checks. `git diff --check origin/main HEAD` was clean.

VERDICT: shrink
