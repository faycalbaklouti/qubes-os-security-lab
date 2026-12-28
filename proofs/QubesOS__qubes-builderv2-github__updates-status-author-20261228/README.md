# Proof: builder tools act on updates-status issues without checking who opened them

Finding: three tools of qubes-builderv2-github act on every open issue in the public QubesOS/updates-status repository, whoever opened it. An attacker who opens an issue there controls its text and age. In mocked runs the upload tool signs the command of an outside issue for a package held with `buggy`. The notifier labels an outside issue, and the cleanup tool closes a builder's issue because of a newer outside issue. Nothing was run against the live repository.

| Tool | File |
| --- | --- |
| Upload tool | `utils/updates-upload-repo` |
| Notifier | `githubbuilder/notify_issues.py` |
| Cleanup tool | `utils/cleanup-updates-status` |

Security grounds: the attacker is any GitHub user with no role in Qubes OS. They control the title, the body and the creation time of an issue they open in updates-status, and can edit the body later. The boundary is between what the builders and the release manager treat as their own tracking data and what an outsider can write. The README of qubes-builderv2-github describes signed comments on these issues as the way to move packages from testing to stable. It says that the build qube acts on a trusted signature wherever the comment is posted. The precondition is a release manager who runs the upload or the cleanup tool while the issue is open. Signing also needs an issue that is at least `--days` old (5 by default). The tool applies this age check to `current` and to the two template repositories, but not to `security-testing`. The issue lists the limits. A signed command has to pass `utils/parse-command` and name the commit that the builder holds. The publish plugins refuse a package that is too young. I did not run a builder.

Fix: [QubesOS/qubes-builderv2-github#PR_NUM](https://github.com/QubesOS/qubes-builderv2-github/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). A GitHub search on 28 December found no earlier issue or pull request about this. The repository qubes-builderv2-github has no open item, and the items of qubes-issues that name the tools or have updates-status in the title are about other problems ([search log](logs/duplicate-search.log)).

| Item | Value |
| --- | --- |
| Base | `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d`, the tip of `main` on 22 December 2026 and still the tip on 28 December ([log](logs/public-api-checks.log)) |
| Commit 1, the fix | `c7d9dce4756ddf3b29b8a4eca6a6228ad32712a1`, the three files above, 56 lines added and 12 removed |
| Commit 2, the tests | `32cdb3bc2659b4978b1a313fe458dbaaea35c5a7`, `tests/test_updates_status.py` (new), `tests/test_notify.py`, `tests/conftest.py` and `.gitlab-ci.yml`, 180 lines added and 1 removed |
| Reviewed tree | `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`, both commits, unsigned ([log](logs/git-facts.log)) |

The patches are [0001](patches/0001-Act-only-on-updates-status-issues-created-by-builder.patch) and [0002](patches/0002-tests-check-the-author-of-updates-status-issues.patch). The tree is what was tested and reviewed. Signing the commits changes their hashes and leaves the tree as it is. Applying both patches with `git am` to a clean checkout of the base gives the same tree. The one removed test line replaces how `load_module` builds its spec, so that it can read scripts that have no `.py` extension.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Script on the base and on the fix: [base](logs/demo-base.log), [fix](logs/demo-fix.log) | The base signs the command of a random user's issue next to a held one, labels the issue of a random user, and closes a builder's issue because of a newer outside issue. The fix does none of these. | A run with real GitHub or a real signing key. |
| Tests, three runs: [base](logs/tests-three-arms-base.log), [fix](logs/tests-three-arms-fix.log), [fix reverted](logs/tests-three-arms-fix-reverted.log) | 11 failed and 2 passed on the base code, 13 passed with the fix, 11 failed and 2 passed with the fix commit reverted. | Integration tests that need a token. |
| The steps of the issue: [base](logs/steps-base.log), [fix](logs/steps-fix.log) | The same tests, started as the issue says in a fresh clone, with a few more options for a shorter log. | The pull request itself. The fix branch came from a local path, because the pull request did not exist yet. |
| The modules the steps need: [log](logs/prerequisites-clean-venv.log) | The same tests in a new virtual environment with pytest, PyGithub and PyYAML (pytest brings `packaging`): 3 setup errors for the missing `pathspec`, then 3 for the missing `dateutil`, then 11 failed and 2 passed on the base code, and 13 passed with the fix. | The pull request itself, for the same reason. |
| Replay on real issues: [open](logs/real-data-open-issues.log), [last 1,000](logs/real-data-last-1000-issues.log) | The old and the new upload and cleanup tools print the same lines and take the same actions on the real data. | Anything about an outside issue, because the data has none. |
| Real PyGithub objects: [log](logs/real-pygithub-check.log) | The adoption logic works on real objects of the public repository. | The `GET /user` call of a real token, which is stubbed. |
| Public API, read-only: [log](logs/public-api-checks.log) | The repository is public with issues enabled, and `authorAssociation` is `NONE` for two of the three builder accounts. | Who can open an issue there. |

## The script

[`scripts/author_demo.py`](scripts/author_demo.py) builds stubbed issues and runs the real files of a checkout, once on the base and once on the fix. It takes the checkout and a qubes-builderv2 checkout as arguments. The stubbed issues date from 1 January 2026, so the age check passes.

| Case | Base | Fix |
| --- | --- | --- |
| 1. Upload tool: a builder's issue is held with `buggy`, and a random user's issue has the same command | Skips the builder's issue, then signs and comments the command of the random user's issue | Skips both |
| 2. Notifier: a random user already has an issue with the expected title | Comments on that issue and adds its label | Creates its own issue and labels that one |
| 3. Cleanup tool: a random user's issue is newer and has the same component and release | Comments "Superseded by #2" and closes the builder's issue | Does nothing |

## The tests

Ten cases are in `tests/test_updates_status.py` and three in `tests/test_notify.py`. The three runs use the same cases. The first run keeps the production files of `main` and adds the new tests. The second is the branch. The third reverts the fix commit on top of the branch.

| Case | Base | Fix | Fix reverted |
| --- | --- | --- | --- |
| Upload tool signs only issues of builders (another account, a deleted account, two builders) | fails | passes | fails |
| Upload tool skips a command for another component than the title | fails | passes | fails |
| Upload tool skips a command for another release than the title | fails | passes | fails |
| Upload tool skips an `Upload-component` command with too many fields | fails | passes | fails |
| Upload tool skips a legacy `Upload` command with too few fields | fails | passes | fails |
| Upload tool skips a command for another template than the title | fails | passes | fails |
| Upload tool skips an `Upload-template` command with too few fields | fails | passes | fails |
| Cleanup tool ignores an issue of another account | fails | passes | fails |
| Cleanup tool ignores an issue of a deleted account | fails | passes | fails |
| Cleanup tool still closes issues of a second builder (control) | passes | passes | passes |
| Notifier skips an issue of another account and creates its own | fails | passes | fails |
| Notifier skips an issue of another account and adopts one of another builder | fails | passes | fails |
| Notifier adopts an issue of the account of its token (control) | passes | passes | passes |

On the base the three cases with the wrong number of fields stop with a `ValueError`. The three cases for a command that doesn't match its title fail because the tool signs it. The other five failures are comments on the issues of other accounts, closes because of an issue of another account, and adoption of an issue of another account.

## Real data

The two snapshots come from the public API, read-only, on 28 December: [open issues](data/updates-status-open-issues.json) and [last 1,000 issues](data/updates-status-last-1000-issues.json).

| Snapshot | Content |
| --- | --- |
| The 30 open issues | 25 by qubesos-bot, 2 by qubesos-secondary-bot, 2 by fepitre-bot and 1 by marmarek. Issue 566, "Place for build template commands", has an empty body and dates from 2018. |
| The 1,000 most recent issues | Issue numbers 6126 to 7125, created from 23 October 2025 to 26 December 2026. 853 by qubesos-bot, 84 by qubesos-secondary-bot and 63 by fepitre-bot. 971 are closed and 29 are open. |

[`scripts/compare_real_data.py`](scripts/compare_real_data.py) runs the upload and the cleanup tool of `main` and of the branch on a snapshot, with GitHub and the signing stubbed. It runs every release and repository name in list mode and in upload mode with no minimum age. It adds four runs that use the dists and components options, and runs the cleanup tool in dry-run mode and for real. Then it compares the output and every sign, comment and close action. Run it from a checkout of the fix branch whose `origin/main` is the base commit.

| Snapshot | Runs | Result |
| --- | --- | --- |
| 30 open issues | 22 | All identical. The cleanup tool no longer prints the line for issue 566, and no action changes. |
| 1,000 most recent issues | 30 | All identical. For example 654 identical signed commands for `r4.3 current --all --days 0`, and 2,151 identical cleanup actions. |

[`scripts/real_pygithub_check.py`](scripts/real_pygithub_check.py) runs the notifier with real PyGithub objects against the public repository, without a token and without writes. Only the `/user` call is stubbed. It finds three open issues titled "app-thunderbird v3.0.0 (r4.3)": 7120 and 7118 by qubesos-secondary-bot, and 7119 by qubesos-bot. A builder with no issue of its own adopts one of them. An unrelated account adopts nothing. The account of the token is trusted whoever it is, and the issue of a person isn't adopted.

The [public API log](logs/public-api-checks.log) shows why the list of accounts is needed. `authorAssociation` is `NONE` for qubesos-bot and for qubesos-secondary-bot, the same as for an outsider. It is `COLLABORATOR` for fepitre-bot.

## Checks and reviews

- `black -l80 --check --extend-exclude artifacts/ .` as in the CI lint job reports 21 files unchanged. As in the CI, mypy finds no issue in the 4 files that `mypy.ini` lists ([log](logs/static-checks.log)).
- The existing offline tests give 16 passed on the base and on the fix ([base](logs/existing-tests-base.log), [fix](logs/existing-tests-fix.log)). The other test files expect the CI setup of the repository, which has a token for `fepitre2-bot`, sequoia, `psutil` and a Qubes executor. The probes of `test_action.py` and `test_action_bis.py` error the same way on both trees. So do the probes of `test_command_report.py` and `test_rpc.py` ([log](logs/other-tests-probe.log)). Each probe ran the selection of one CI job. No run on this page covers `test_command.py` or the other cases of `test_notify.py`.
- Both commit messages pass the style check of the Qubes description guidelines with 0 failures and 0 warnings ([log](logs/commit-messages-style-check.log)).
- A reviewer of another model family reviewed the patch in two rounds, read-only, with removal as the only change it could ask for. [Round 1](logs/review-shape-round-1.md) covered an earlier tree and said shrink. The tests were larger than needed. One test name claimed signing where the test observes comments. The notifier asked twice for the login of its token. All three were fixed, and [round 2](logs/review-shape-round-2.md) covered the final tree and said ship.
- A reviewer of a third model family then reviewed the final tree on its own ([review](logs/review-neon.md)). It re-ran the tests, the lint, mypy, the three runs and the real-data replay on an isolated clone. It tried each attack path and said SHIP. Two caveats come from it. The notifier assumes that the token of each builder can call `GET /user`. A GitHub App installation token could not, and the notifier would then fail closed. The notifier also reads `issue.user.login` without a guard for a missing `user`. GitHub reports `ghost` for a deleted account, so only a payload with `"user": null` would raise there.

Eight lines of `logs/review-neon.md` differ from the original: the internal ID of the job is removed, and local paths are replaced with `<checkout>` or a plain description. In the two step logs, the line that names the root directory shows `<checkout>`. The other logs, the patches and the data are as they were. The log `logs/prerequisites-clean-venv.log` is new: the revision of the text made it, and it has no local path to replace.

## What is not shown

- Any run against the live repository. I opened no issue in updates-status, and no builder or release manager machine was involved. The signing is stubbed.
- Who can open an issue in updates-status. The repository is public with issues enabled, and the last 1,000 issues all come from the three builder accounts. I can't see whether QubesOS limits who can open one.
- A real GraphQL call. It needs a token, and `author { login }` is a standard field of the GitHub `Issue` type.
- The `GET /user` call of the production tokens.
- The integration tests, the other test files and a run on Qubes OS. The code is build-server glue and isn't installed on Qubes OS.

## Not changed

- The same title-only lookup is in `CommandReport._find_issue` of `githubbuilder/command_report.py`. That one serves the commands repository and adds comments, no labels. It was left out so that the change stays on one problem.
- The `buggy` hold is per issue. The real data has duplicates of one component version by different builders, for example 7118, 7119 and 7120, so a `buggy` label on one duplicate doesn't hold the others.
- In the superseded pass of the cleanup tool, a newer builder component issue supersedes an older one for the same component and release whatever their labels. The label test is always true for them, because the code strips the `-cur-test` suffix before it looks for it.
- I found no expiry check for `Upload-component` commands. I looked in `github-command.py` and in `validate_upload_component_command`. `Build-template` commands must be at most an hour old, according to the README.

After this change a person who isn't a builder can no longer start the three paths of this issue.

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Carbon, 22 replies, no fallback. It found the weakness in an audit of qubes-app-linux-gpg-sign, qubes-builderv2-github and qubes-mgmt-salt. |
| Triage | Gemini 4 Neon, 18 replies, no fallback. It confirmed a weakness of the release infrastructure and not of Qubes OS at run time. It suggested `sec:mid` and listed what the attacker can't do. |
| Patch, tests and commit messages | Claude Sonnet 5.5 wrote all of it, in 88 replies. Claude Sonnet 5.6 opened the run with one reply, a plan and the first reads. Two provider errors (HTTP 503), one on each route, ended its next attempts before it wrote anything. |
| Review of the patch | GPT 6.3 Astra in two rounds, shrink and then ship. Gemini 4 Neon on its own, 16 replies, no fallback, SHIP. |
| The script, the step logs and the searches of this page | Claude Sonnet 5.5 wrote and ran them. |
| The text, first round: this page, the issue and the pull request | Claude Sonnet 5.6 wrote the opening reply of the run, a plan and the first reads of the writing guides. Two provider errors (HTTP 503), one on each route, ended its next attempts. Claude Sonnet 5.5 did the rest, in 77 replies. It read the artifacts, ran the checks and wrote every file. |
| Review of the text | Gemini 4 Neon, 16 replies, no fallback. It read the first round against the logs, scripts and data of this page and asked for changes. |
| The text, second round | Claude Sonnet 5.6 was tried first and ended twice with a provider error (HTTP 503), one on each route, before it sent a reply. Claude Sonnet 5.5 made the changes, ran the check of the modules the steps need ([log](logs/prerequisites-clean-venv.log)) and ran the checks of the text again. |

</details>

Written with AI assistance: Gemini 4 Carbon and Neon, Claude Sonnet 5.5 and GPT 6.3 Astra did the finding, triage, patch, review and text, no check by hand.
