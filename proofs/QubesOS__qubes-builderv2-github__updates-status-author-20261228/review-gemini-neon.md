# Independent Cross-Family Code & Removal-Only Shape Review: W12-1-01

- **Reviewer model:** Gemini 4 Neon (independent cross-family review of Claude Sonnet 5.6 / 5.5 implementation)
- **Repository:** `QubesOS/qubes-builderv2-github` (`/work/repo`, read-only; untouched)
- **Base (`origin/main`):** `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d` (tree `d9c18a79a98f9ea021da1899a45063d5552fa3c8`)
- **Branch / `HEAD`:** `fix/verify-updates-status-author` at `32cdb3bc2659b4978b1a313fe458dbaaea35c5a7`
- **Reviewed `HEAD^{tree}` (`git rev-parse HEAD^{tree}`):** `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`
- **Commit 1 (production):** `c7d9dce4756ddf3b29b8a4eca6a6228ad32712a1` (tree `298afb525d8ec7f949d12194bc2c306fe31390ea`)
- **Commit 2 (tests + CI):** `32cdb3bc2659b4978b1a313fe458dbaaea35c5a7` (tree `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`)
- **Reference criteria:** `/work/w12/triage-w12-1-neon.json`, `/root/.omo/agent/skills/qubes-code-quality/SKILL.md`, `/root/.omo/agent/skills/qubes-code-quality/references/repos/qubes-builderv2-github.md`
- **Verdict:** **SHIP** (push only tree `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`)

---

## 1. Commit Hygiene, Identity, Trailers, and Exported Patch Parity

All checks passed on `origin/main..HEAD`:

| Check | Result |
|---|---|
| Commit 1 scope (`c7d9dce4756ddf3b29b8a4eca6a6228ad32712a1`) | Production only: `githubbuilder/notify_issues.py`, `utils/cleanup-updates-status`, `utils/updates-upload-repo` (`56 insertions(+), 12 deletions(-)`) |
| Commit 2 scope (`32cdb3bc2659b4978b1a313fe458dbaaea35c5a7`) | Tests + CI job for the new test file only: `.gitlab-ci.yml`, `tests/conftest.py`, `tests/test_notify.py`, `tests/test_updates_status.py` (`180 insertions(+), 1 deletion(-)`) |
| Author & committer (both commits) | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` |
| GPG status (pre-judge) | `N` (unsigned as expected prior to judge signing) |
| Forbidden trailers (`Co-authored-by`, `Signed-off-by`) | None present in either commit message |
| Exported patch parity (`git am patches/0001-*.patch patches/0002-*.patch` on clean `origin/main`) | Applied cleanly (`rc=0`); reproduced exact Commit 1 tree `298afb525d8ec7f949d12194bc2c306fe31390ea`, exact `HEAD^{tree}` `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`, and byte-identical commit messages |
| `git diff --check origin/main HEAD` | Clean (`rc=0`) |

---

## 2. Independent Test Suite, Linters, Attack-Scenario & Real-Data Verification

All execution was performed on isolated scratch clones (removed afterward); the source repository was never modified.

### 2.1 Linters and Static Checks (per `.gitlab-ci.yml` and `references/repos/qubes-builderv2-github.md`)

| Tool / Command | Result | Notes |
|---|---|---|
| `black -l80 --check --diff .` (CI `.lint`) | **PASS** (`rc=0`) | 21 `.py` files unchanged |
| `black -l88 --check --diff utils/updates-upload-repo utils/cleanup-updates-status` (informational; CI skips extensionless scripts) | No new diffs | `utils/cleanup-updates-status` clean; `utils/updates-upload-repo` has only pre-existing formatting differences untouched by the patch |
| `mypy` (`mypy.ini`, with `qubes-builderv2` on `PYTHONPATH`/`MYPYPATH`) | **PASS** (`rc=0`) | `Success: no issues found in 4 source files` (`githubbuilder/action.py`, `command_report.py`, `notify_issues.py`, `github-command.py`) |
| `mypy --ignore-missing-imports --check-untyped-defs` on `utils/*` individually (informational; not in `mypy.ini`) | 0 new errors | Only pre-existing `auth=()` (`arg-type`), `resp.content` (`str-bytes-safe`), and `latest_updates = {}` (`var-annotated`) errors from `origin/main` |
| `pylint` diff (`origin/main` vs `HEAD`, informational; repo has no `.pylintrc` and does not run pylint in CI) | Clean delta | `notify_issues.py`: 62 -> 61 (removed `too-many-branches`); `cleanup-updates-status`: 36 -> 36; `updates-upload-repo`: 57 -> 59 (+2 `consider-using-f-string` because new `print` calls intentionally match the file's `.format()` idiom per C2.1); `conftest.py`: 23 -> 23; `test_notify.py`: 40 -> 42 (+1 `missing-function-docstring` and +1 unused `env` matching existing tests in the file); `test_updates_status.py`: docstring-only messages matching the rest of `tests/` |

### 2.2 Independent `pytest` & Three-Arm Verification (Isolated Clone)

Run with the repository's `venv/bin/python3 -m pytest` on an isolated clone:

- **New tests (`tests/test_updates_status.py` + `tests/test_notify.py::test_notify_060_adopt_only_issues_of_builders`):**
  - **Arm A (`origin/main` production files + Commit 2 test files):** `11 failed, 2 passed` (the 2 passes are the positive controls: cross-builder cleanup and own-account adoption).
  - **Arm B (`HEAD` = Commit 1 + Commit 2):** `13 passed` (`rc=0`).
  - **Arm C (Commit 1 reverted on top of `HEAD`):** `11 failed, 2 passed`.
- **Existing offline-runnable tests (`tests/test_unit.py` + `tests/test_common.py`):** `16 passed` (`rc=0`).
- **Tests not runnable offline here:** `tests/test_notify.py` integration tests (require live `GITHUB_API_KEY` for `fepitre2-bot`), `tests/test_rpc.py` / `tests/test_action*.py` (require Fedora `dnf`, sequoia, and Qubes executor).

### 2.3 Independent Attack-Scenario Verification (Against `triage-w12-1-neon.json`)

Every attack scenario from `triage-w12-1-neon.json` and the review brief was independently exercised on an isolated clone of `HEAD`:

1. **Duplicate unlabeled attacker issue on `QubesOS/updates-status` (`updates-upload-repo --all` and `--dists`) — CLOSED:**
   - Unprivileged attacker opening duplicate unlabeled component issue for a `buggy` package (`Upload-component r4.3 core-admin <sha> current all`): `sign_command` and `comment_issue` are NOT called on the attacker's issue; genuine `buggy` builder issue remains skipped; genuine non-buggy `fepitre-bot` issue is signed and commented.
   - Unprivileged attacker opening duplicate unlabeled template issue (`Upload-template r4.3 fedora-42 4.3.0-202601010101 templates-itl`): neither `--all` nor `--dists fedora-42` signs or comments.
   - Pre-aged attacker issue (`createdAt` >5 days old) carrying a Day-0 testing command: rejected at the author gate before age/parsing, closing Day-0 signature harvesting via attacker issues.
2. **Malformed command body DoS (`updates-upload-repo --all`, `--list`, `--components`) — CLOSED:**
   - Tested malformed token counts (too many / too few fields) across `Upload-component`, `Upload-template`, and legacy `Upload` from BOTH an unprivileged attacker and a trusted builder account, plus empty body: none raise `ValueError`; subsequent valid builder issues are processed normally in `--all`, `--list`, and `--components`.
   - Cross-component (`linux-kernel` title vs `core-admin` command), cross-release (`(r4.2)` title vs `r4.3` command), cross-template (`qubes-template-debian-13` title vs `fedora-45` command), and malformed titles (`core-admin v4.3.1`, `core-admin v4.3.1 (r4.3) extra`) are all rejected with a warning even if authored by a trusted builder.
3. **Pre-created attacker issue matching `<component> <version> (<release>)` (`NotifyIssueCli`) — CLOSED:**
   - Exercised full `NotifyIssueCli.run()` end-to-end against a fake repo containing a pre-created attacker issue with the exact title `core-admin v4.3.1 (r4.3)`. The attacker's issue received zero comments and zero labels; `NotifyIssueCli` created a new builder-owned issue and applied `r4.3-host-cur-test` and the upload comment exclusively to the new issue.
   - Verified cross-builder adoption (`qubesos-secondary-bot` issue adopted past an attacker issue) and token-owner adoption (`own-bot`, preserving CI's `fepitre2-bot` and custom deployments).
4. **Unprivileged attacker issue causing `cleanup-updates-status` to close genuine builder issues — CLOSED:**
   - Newer unlabeled attacker issue (`core-admin v9.9.9 (r4.3)`) and attacker issue with `-stable` label are filtered out before both passes; genuine open `qubesos-bot` issues are untouched.
   - Genuine cross-builder supersession (`qubesos-secondary-bot` superseding `qubesos-bot`) and `-stable` closure (`fepitre-bot`) continue to work.
5. **Missing / null `author` (`deleted` / `ghost` account) — CLOSED (with one non-blocking REST edge-case note):**
   - `utils/updates-upload-repo`: `author: None`, `author: {}`, and `author: {"login": "ghost"}` are all safely rejected without exception (`--verbose` prints `untrusted author None` / `ghost`).
   - `utils/cleanup-updates-status`: `author: None`, `author: {}`, and `author: {"login": "ghost"}` are all safely filtered out before both passes.
   - `githubbuilder/notify_issues.py`: `user.login == "ghost"` (what GitHub REST API v3 returns for deleted accounts) is safely rejected. *Non-blocking note:* `githubbuilder/notify_issues.py:295` evaluates `issue.user.login in trusted` without a `None` guard on `issue.user`. Real GitHub REST API v3 maps deleted accounts to `@ghost`, and PyGithub types `Issue.user -> NamedUser` non-optional, so this is not triggered by real GitHub deleted accounts (C3.8(d)); however, GitHub's OpenAPI schema marks `issue.user` nullable and PyGithub returns `None` if JSON literally contains `"user": null`, which would raise `AttributeError` outside `except GithubException`. If `notify_issues.py` is ever revised for another reason, `issue.user and issue.user.login in trusted` is a zero-line hardening improvement, but it does not warrant blocking or reopening this tree.

### 2.4 Real-Data Compatibility Replay (Isolated Clone)

Independently re-ran `evidence/compare_real_data.py` on an isolated clone against both captured snapshots from live `QubesOS/updates-status`:

- `open-issues-snapshot.json` (30 open issues, 22 runs across `devel`/`r4.3`, `--list`/`--all`/`--dists`/`--components`, `cleanup-updates-status`): **22/22 runs identical** (only omitting standing human issue `#566` from cleanup output; zero action changes).
- `all-issues-snapshot.json` (1,000 most recent issues, 30 runs across `devel`/`r4.2`/`r4.3`): **30/30 runs identical** (654 `r4.3 current` commands, 129 `r4.3 templates-itl` commands, 2,151 cleanup actions).
- Audited all 1,000 historical issues against the tightened regexes and title check: **0 title mismatches**, and the only `Upload`-containing issue unmatched (`#6923`, release `devel`) was already unmatched on `origin/main`.
- Verified all component/template names in `qubes-builderv2/example-configs/*.yml` fit `[a-z0-9.-]+` (no regressions on valid Qubes component or template names).

---

## 3. Removal-Only Shape Review (C5.5 — Five Questions)

Reviewed strictly against `origin/main..HEAD` on tree `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`:

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   - The vulnerability spans three independent consumers of `QubesOS/updates-status` (`githubbuilder/notify_issues.py`, `utils/updates-upload-repo`, and `utils/cleanup-updates-status`). Fixing it requires filtering by issue author at each entry point, plus bounding field counts and cross-checking the parsed command against the issue title in `utils/updates-upload-repo` (explicitly in scope for W12-1-01 to close single-issue `ValueError` crashes and title/body target swaps).
   - Commit 1 does only that in 56 insertions / 12 deletions (collapsing two duplicate search loops in `notify_issues.py` into `_find_issue`, filtering once up front in `cleanup-updates-status`, and checking author, exact token counts, and title agreement in `updates-upload-repo`). No parser rewrite, no CLI flag churn, no retry-timing change.

2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (with file and line):**
   - GitHub owns the issue author (`user.login` in REST, `author.login` in GraphQL). Each of the three consumers owns its trust decision when ingesting issues; `NotifyIssueCli` additionally owns the authenticated token's own login so non-Qubes/CI report repositories keep working.
   - `builder_accounts` tuple: 0 places on base -> 3 places on `HEAD`: `githubbuilder/notify_issues.py:46`, `utils/cleanup-updates-status:14`, `utils/updates-upload-repo:7`. Because `utils/updates-upload-repo` and `utils/cleanup-updates-status` are standalone release-manager CLI scripts with no `githubbuilder` import (and already repeat `updates_repo`, `q_template`, `graphql`, `comment_issue`, and `close_issue`), duplicating this 3-element tuple avoids introducing new packaging/import machinery (C3.2).
   - Null-author extraction `(i["author"] or {}).get("login")`: 0 places on base -> 2 places on `HEAD` (`utils/cleanup-updates-status:126`, `utils/updates-upload-repo:153`), one per standalone GraphQL script; `cleanup-updates-status` filters once at line 126 before both passes (`:130` and `:155`).
   - Title parsing (`split(" ")[0]` and `split("(")[-1].rstrip(")")`): 1 place on base (`utils/cleanup-updates-status:157-158`) -> 2 places on `HEAD` (`utils/updates-upload-repo:215-216`), matching the existing script idiom across the two standalone utilities.
   - Notifier issue search loop: 2 places on base -> 1 place on `HEAD` (`githubbuilder/notify_issues.py:293-297`, called at `:318` and `:330`), with `trusted` built once inside `try` at `:311`.
   - Test helpers: shared `run_script_on_issues` in `tests/test_updates_status.py:38-58` owns all GraphQL/CLI stubbing for both upload and cleanup tests; no duplicated setup.

3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   - Searched the entire repo (`git grep`) for `updates-status`, `get_issues`, `get_user`, `builder_accounts`, `qubesos-bot`, `Upload-component`, and `Upload-template`, and inspected `githubbuilder/command_report.py`, `githubbuilder/action.py`, `utils/parse-command`, `utils/combine-status.py`, `utils/upload-release-status`, `tests/conftest.py`, and `tests/test_notify.py`.
   - No existing builder-account list or author filter existed anywhere in the repository.
   - `utils/parse-command` (`validate_upload_component_command`, `validate_upload_template_command`) validates signed raw command bytes on the build qube, not Markdown issue bodies or issue titles on the release manager's machine.
   - `githubbuilder/command_report.py:82` (`CommandReport._find_issue`) targets the separate command-reporting repo (comments only, no labels, not read by `updates-upload-repo` or `cleanup-updates-status`); leaving it out of this PR matches C1.6 (one problem per PR).
   - Tests properly reuse `tests/conftest.py:load_module` (extended minimally to support extensionless `utils/` scripts via `SourceFileLoader`) and `tests/test_notify.py:make_notify_cli`.

4. **Hunks, branches, and tests to delete:**
   - **None.** Every production hunk enforces a distinct part of the fix, and every one of the 13 new test cases covers a distinct failure mode or positive control (3 notifier cases in `tests/test_notify.py:572-607`, 1 upload author-matrix test, 6 upload malformed/mismatch command cases, and 3 cleanup author cases in `tests/test_updates_status.py:61-130`). Removing any test case would leave an attack path or positive control unverified.

5. **Changes beyond the bug:**
   - None beyond the bug and requested verification scope. Tightening the three regexes to exact field counts and adding the title-vs-command check in `utils/updates-upload-repo` directly close the `ValueError` crash DoS and cross-component/release swap vectors documented in `triage-w12-1-neon.json`. Updating `conftest.load_module` (2 lines) and adding the `test-updates-status` CI job (`.gitlab-ci.yml:134-137`) are strictly required to run the new tests in CI.

---

## 4. Independent `style-check` Results

Executed `/root/.omo/agent/skills/qubes-description-quality/tools/style-check` directly against `/work/repo`:

- **`--kind commit-msg --repo QubesOS/qubes-builderv2-github` on Commit 1 (`c7d9dce4`):**
  ```text
  INFO subject: 53 characters; QubesOS/qubes-builderv2-github subjects: median 43, p90 62
  result: 0 failures, 0 warnings
  ```
- **`--kind commit-msg --repo QubesOS/qubes-builderv2-github` on Commit 2 (`32cdb3bc`):**
  ```text
  INFO subject: 48 characters; QubesOS/qubes-builderv2-github subjects: median 43, p90 62
  result: 0 failures, 0 warnings
  ```
- **`--kind shape --repo QubesOS/qubes-builderv2-github --git <repo> --base origin/main`:**
  ```text
  INFO tree: 9f740a330bc65a6ee265c5ce6de111bc4a056fb1 (record this hash with the shape review; push only this tree)
  WARN size: 68 changed non-test code lines (above 30 needs a written reason, C3.1)
  WARN test-ratio: 91 test code lines for 27 non-test lines (3.4; WARN above 60, FAIL above 120 lines at ratio > 3.0, C4.3)
  WARN old-tests: 1 lines removed from existing test files; say why in one sentence
  INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
  result: 0 failures, 3 warnings
  ```
  All three warnings are justified and documented in `SUMMARY.md` (and verified in §3 above):
  - `size` (68 changed non-test lines): required across three independent entry points plus exact field-count regexes and title verification (including 9 deletions from deduplicating the notifier search loops).
  - `test-ratio` (91 test lines / 27 non-test lines = 3.4, inside the C4.3 61–120 WARN band): 13 compact test cases covering every rejection branch and positive control across all three tools.
  - `old-tests` (1 removed line): `tests/conftest.py:53` replaced `spec_from_file_location` with `SourceFileLoader` + `spec_from_loader` so `load_module` can import extensionless scripts under `utils/`.

---

## 5. Non-Blocking Caveats to Retain in PR Description / Follow-Ups

1. **Token `/user` permission assumption:** `NotifyIssueCli.search_or_create_issue()` calls `self.gi.get_user().login` once per invocation inside the `GithubException -> NotifyIssueError` handler. This matches `tests/conftest.py:138` and works for PAT-authenticated bot accounts (`qubesos-bot`, `qubesos-secondary-bot`, `fepitre-bot`, `fepitre2-bot`), but would fail closed (`NotifyIssueError`) if a builder ever used a GitHub App installation token (`ghs_...`).
2. **Nullable `issue.user` in `notify_issues.py:295`:** GitHub REST API v3 returns `@ghost` for deleted accounts (safely rejected), whereas a literal `"user": null` payload would raise `AttributeError`. No change required for this tree under C3.8(d)/C5.5, noted for awareness.
3. **Explicitly out-of-scope follow-ups (separate PRs if desired):** `githubbuilder/command_report.py:82` (`CommandReport._find_issue` on the separate command-report repo), global per-component `buggy` hold across duplicate builder-created issues, `cleanup-updates-status` vacuous `all([])` among genuine builder issues, and `Upload-component`/`Upload-template` replay-window enforcement.

---

## Final Verdict

**SHIP** — Exact reviewed tree: `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`.
