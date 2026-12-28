# Round 2 shape review

Tree `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`, confirmed with `git rev-parse 'HEAD^{tree}'`. I reviewed `git diff origin/main HEAD` from `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d` through `c7d9dce4` and `32cdb3bc`. All three round-one findings are resolved. I would remove nothing else.

## 1. Smallest change

Each of the three tools needs to select issues by creator. The notifier shares one lookup between searches (`githubbuilder/notify_issues.py:292-297,318,330`). Cleanup filters once before both passes (`utils/cleanup-updates-status:126,130,155`). Upload filters before parsing, bounds each existing command format and checks the title once (`utils/updates-upload-repo:153-159,163,178,191,210-223`). These changes cover the requested behavior without changing the retry schedule or introducing a new parser.

## 2. Ownership and duplication

GitHub supplies the creator. Each independent entry point selects the issues it acts on. Only the notifier needs the token owner's login.

- The three-account tuple went from zero definitions to three: `githubbuilder/notify_issues.py:46`, `utils/cleanup-updates-status:14` and `utils/updates-upload-repo:7`. No shared definition exists. Deleting any copy would leave an independent entry point without its list.
- Both utilities request the author and handle null (`utils/cleanup-updates-status:27-29,126`; `utils/updates-upload-repo:20-22,153-154`). They issue separate queries. Upload now extracts the same title key at `:215-216` as cleanup at `:157-158`. Upload's two-field patterns at `:178,191` belong to different command formats.
- Two notifier loops became one. The set at `githubbuilder/notify_issues.py:311` is constructed once and passed unchanged at `:318,330`. Only the issue list is refreshed.
- The two upload tests invoke the same script at `tests/test_updates_status.py:68-71,103-106`. The shared harness at `:38-58` owns the setup. The two tests check different results.

## 3. Existing helpers and fixtures

I searched for `builder_accounts`, bot logins, `get_user`, `_find_issue`, `search_or_create_issue`, `linux-template-builder`, `validate_upload_component_command`, `load_*module` and `make_notify_cli`. The revised tests use `tests/conftest.py:49-60` directly at `tests/test_updates_status.py:39`, and `tests/test_notify.py:15-24` constructs the notifier. `utils/parse-command:43-87` validates command bytes, not issue text. `githubbuilder/command_report.py:64-100` tracks commands in a dedicated repository. Its title search is not part of updates-status selection.

## 4. Further deletions

None. Each remaining case would cost distinct coverage:

- `tests/test_notify.py:571-607`: creating after two misses, continuing past another author's matching title to a builder, and adopting the token owner's issue.
- `tests/test_updates_status.py:61-72`: rejecting other and deleted accounts while retaining both builders in the same result.
- `tests/test_updates_status.py:78-95`: component name, release, excess component fields, short legacy command, template name and short template command, respectively. The valid second issue at `:101-107` distinguishes skipping one command from stopping the run.
- `tests/test_updates_status.py:110-130`: unrelated author, null author and a second builder. The positive case checks stable closure and cross-builder supersession. Removing it would let a cleanup that never closes anything pass.

## 5. Beyond the bug

None beyond the stated scope. Field count and title agreement were explicit requirements. The loader change at `tests/conftest.py:54-55` supports extensionless scripts. The job at `.gitlab-ci.yml:134-137` runs their tests.

## Problems found

No blocking or nonblocking defect in the reviewed diff. One evidence correction outside the tree: `evidence/real_pygithub_check.py:49-50` searches as `qubesos-secondary-bot` and expects the first match. `evidence/real_pygithub_check.log:2` shows that same bot opened the first match, issue 7120. Drop the claim that this run demonstrated adoption by a different builder. The unit test at `tests/test_notify.py:571-607` does exercise different logins.

## Checked and fine

- Round 1, size: resolved. My raw line count was not the checker's normalized count. The supplied shape result is 91 test lines for 27 production lines (3.4:1), a C4.3 warning, not a failure. The separate notifier and utility fixtures and cases above justify it. The 68 changed production lines span three consumers and three formats. The one removed test line replaces the loader specification, not an assertion. The reported result is zero failures and three warnings; I did not rerun the checker.
- Round 1, test name: resolved. `tests/test_updates_status.py:61-72` now names exactly what it observes: comments on issues 3 and 4, not signatures.
- Round 1, identity lookup: resolved. `githubbuilder/notify_issues.py:307-313` translates a `GithubException` from the single login lookup to `NotifyIssueError`, caught at `githubbuilder/action.py:538-551`. The PyGithub probe stubs `/user`, so it does not establish live token compatibility.
- I reran `evidence/compare_real_data.py` in a fresh scratch copy with `TMPDIR` inside scratch. All 22 comparisons on 30 open issues and all 30 on 1,000 historical issues matched. The open comparison excludes issue 566's diagnostic from base output. The historical r4.3 current run matched 654 simulated comment actions including command text. Both versions produced no `devel` uploads. GitHub and signing were stubbed. `git diff --check origin/main HEAD` passed.
- The supplied base/fix/revert logs show 11 failures and two passes, 13 passes, then 11 failures and two passes. The two base passes were the cleanup and own-login positive controls. Existing tests recorded 16 passes on each tree. The pinned static log reports Black 80 clean, unchanged Black 88 differences and mypy clean on all four configured files.

VERDICT: ship
