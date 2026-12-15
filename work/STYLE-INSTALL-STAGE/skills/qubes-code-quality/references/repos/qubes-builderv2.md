# qubes-builderv2

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Python, Shell |
| Test | `./run-tests.sh tests/test_functions.py` (pytest-3 with CI's flags); a new module goes into a job's `PYTEST_TARGETS` |
| Lint | `black -l80 --check --diff qubesbuilder`; `mypy --install-types --non-interactive qubesbuilder`; `shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))` |
| Reuse | `fetch/scripts/get-and-verify-source.py` with `VerificationMode`, `qubesbuilder.common.sanitize_line`, `is_filename_valid`, `deep_check`; plugin errors as `<Name>Error(PluginError)`; options through `Config.get()` |
| Fixtures | pytest fixtures in `tests/conftest.py` |

Read at `12fc331` (main, 2026-12-01). Commits: `git log --since=2024-12-14 --no-merges` (373 commits, 371 after excluding 2 by a placeholder `Your Name <you@example.com>` identity). PRs: 200 most recently updated (2022-12 to 2026-12): 178 merged PRs by maintainers and regular contributors, 3 of ours, 2 AI-assisted.

## 1. What it is

The Qubes OS package, template and ISO builder (Python, run from a git checkout with `./qb`). It fetches component sources and verifies their signed tags, builds them in executors (Docker, Podman, Qubes disposables, local, Windows), signs, publishes and uploads repositories. Stages are plugins under `qubesbuilder/plugins/<name>/`; the official build servers and GitLab CI of every Qubes component run it.

## 2. Code style

- Layout: `qubesbuilder/{cli,executors,plugins}`, one plugin per directory with `__init__.py` and helper `scripts/`; qrexec services in `rpc/`, Ansible roles in `ansible/`, sample configs in `example-configs/`, tests in `tests/`.
- Every module starts with the GPL header and `SPDX-License-Identifier: GPL-3.0-or-later` (`qubesbuilder/exc.py:1-18`). Someone who writes a substantial part adds their own copyright line (`qubesbuilder/executors/__init__.py:4`).
- Formatting is black at 80 columns (`pyproject.toml`), which excludes the `qubesbuilder/plugins/publish/mirrors/` submodule (from qubes-infrastructure-mirrors, `.gitmodules`). `# fmt: off` appears only around aligned tables (`qubesbuilder/config.py:110-136`). pylint does not run: the repo has no `.pylintrc`, so the shared `.lint` job skips it.
- Typing: mypy with `check_untyped_defs = True` (`mypy.ini`). Older code annotates little (103 of 558 functions have a return annotation), newer modules annotate everything (`qubesbuilder/self_upgrade.py:53`). Annotate what you add.
- f-strings everywhere (1018 against 4 `.format` calls). Names: `snake_case` functions, `CamelCase` classes, plugin classes end in `Plugin`.
- Errors: each plugin defines `<Name>Error(PluginError)` and raises it with a message naming the entity (`qubesbuilder/plugins/upload/__init__.py:33,83`); the base is `QubesBuilderError` (`qubesbuilder/exc.py:21`). Validation helpers raise `ValueError` (`qubesbuilder/common.py:143`).
- Logging goes through the plugin logger, prefixed with the entity: `self.log.info(f"{self.dist}: No remote location defined. Skipping.")` (`qubesbuilder/plugins/upload/__init__.py:104`). Silent ignores of config are flagged in review: log a warning (marmarek on PR #185).
- Options: kebab-case YAML keys read with `Config.get()` and exposed as properties in the table at `qubesbuilder/config.py:112-135`. Each option is documented in README under "Qubes builder configuration" as `` - `key: type` --- description (default: X). `` (`README.md:1403`). Never change the meaning of an existing option (PR #136).
- Commands run through the executor (`self.executor.run(cmd)`), with paths from `executor.get_builder_dir()` and the `@BUILDER_DIR@` placeholders (`qubesbuilder/executors/__init__.py:103-115`). Shell arguments are joined with `shlex.quote` (`qubesbuilder/plugins/fetch/__init__.py:530,596`).
- The builder must keep working outside Qubes: optional imports such as `qubesadmin` may not crash it (marmarek on PR #181).

Untrusted input: component sources, `.qubesbuilder` files, downloaded files and executor output. Reuse the existing checks; don't add parallel ones:
- source verification: `fetch/scripts/get-and-verify-source.py` with `VerificationMode` (signed tag by a configured maintainer key by default, `qubesbuilder/common.py:62-65`);
- downloads: `fetch/scripts/download-file` and `verify-file` (checksum or signature, raw values named `untrusted_*`);
- `.qubesbuilder` content: `deep_check()` rejects `..` and stage file names (`qubesbuilder/common.py:132`, called at `qubesbuilder/component.py:258`);
- file names taken from sources: `is_filename_valid()` (`qubesbuilder/common.py:72`, used in `source_rpm/__init__.py:199-220`);
- text from executors or qrexec: `sanitize_line()` (`qubesbuilder/common.py:111`, used in `executors/__init__.py:129-147`). A new output path without it drew "Sanitize too?" (PR #196).
- qrexec services are named `qubesbuilder.*`, ship a policy in `rpc/policy/`, and find their files relative to `$(dirname "$0")` rather than hardcoded paths (marmarek on PR #181).

## 3. Tests and CI

Run locally exactly as CI does (`run-tests.sh` header):

    ./run-tests.sh tests/test_functions.py           # pytest-3 with CI flags
    ./run-tests.sh component docker vm-fc43          # build a test component
    ./run-tests.sh template fedora-43-xfce           # needs a Qubes disposable
    black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesbuilder
    mypy --install-types --non-interactive --junit-xml mypy.xml qubesbuilder
    shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))

CI (`.gitlab-ci.yml`): `lint` (shared `.lint`, `DIR: qubesbuilder`, line 322), `mypy` on a `fedora:40` image (line 328), its own `shellcheck` job (lines 342-350), and pytest jobs that each run a `PYTEST_TARGETS` list (lines 352-432). Component, template, ISO, Windows and Ansible jobs run only with `CI_RUN_*` variables or on `test-*` branches. PR pipelines run on the GitLab mirror; maintainers re-run them by commenting `PipelineRetry` (30 times on 26 PRs). Don't push empty commits for that.

Tests are pytest functions with plain `assert`, `pytest.raises` and fixtures from `tests/conftest.py` (`tests/test_functions.py:15-60`), one module per area (`test_functions.py` for helpers, `test_cli*.py` end to end through `qb`, `test_executors.py`, `test_windows.py`). A new test module must be added to a CI job's `PYTEST_TARGETS` (commit `f233f89` "ci: run tests/test_pipeline.py"). Codecov comments on PRs (164 of 200) and reviewers read it ("Codecov says template upload is not tested", PR #259). A behaviour change comes with a test that exercises the real path: 42 of 163 code commits change `tests/` in the same commit and 30 commits are tests-only.

## 4. Packaging

Not packaged. Users run a git checkout; `qb self upgrade` moves it only to commits or tags signed by configured maintainer keys (`qubesbuilder/self_upgrade.py:402-435`, README "Self-upgrade"). There is no version file or changelog to bump. Host tools are listed in `dependencies-fedora.txt`, `dependencies-debian.txt`, `dependencies-fedora-qubes-executor.txt` and `dockerfiles/`; keep them and the commit message in step (PR #252). Signing keys under `keys/` are updated by their owners (PRs #229, #268).

## 5. Commits

| Measure | Value (371 commits) |
|---|---|
| Subject length, median / p90 | 45 / 63 characters (14.8% over 60) |
| `component: summary` prefix | 64%: `windows:` 52, `example-configs:` 34, `tests:` 30, `ci:` 18, `README:` 9, `ansible:` 9, `fetch:`, `installer:`, `template:`, `cli:` |
| Case after the prefix | lowercase 64% (`fetch: read import status from a dedicated fd`); unprefixed subjects are capitalized |
| Final period | 0% |
| Body present | 63%, often only a reference line; wrapped at 72 |
| Issue reference | 22.6% of commits; `Fixes QubesOS/qubes-issues#N` 6.2%, otherwise a bare `QubesOS/qubes-issues#N` line; `Fixes: <sha> "<subject>"` for a fix to an earlier commit (6) |
| Trailers | `Signed-off-by:` on 62 commits (61 from omeg's Windows work, 1 from a contributor); no other trailers |
| Size | files median 1 (p90 5), changed lines median 12 (p90 158) |
| Signed | 99.7% of commits; all 57 merges (marmarek, `Merge remote-tracking branch 'origin/pr/N'`) |

The reference form is functional: the build bot comments on every issue a commit mentions and announces a fix upload only for `Fixes QubesOS/qubes-issues#N` (no colon) or `Fixes <full issue URL>` (qubes-builderv2-github `githubbuilder/notify_issues.py:45-50`). Use `Fixes` only when this commit's package fixes the issue.

Authors: fepitre 140, marmarek 134, omeg 62, Aaron Rainbolt 8, Janik Besendorf 6. One logical change per commit: README, tests and CI changes often go in their own commits (`README: point to qubes-os-r4.3.yml`, `tests: check every example config`, both "Fixes QubesOS/qubes-issues#11105").

## 6. PR descriptions

Merged PRs (178): median 12 visible words, p75 36, p90 64; maintainers 11, other contributors 22. 21% are empty, none use headings or `<details>`, 6% bullets, 5% code blocks. 35% reference a qubes-issues ticket (17% with `Fixes`/`Closes`), and 11% mention testing. A one-commit PR usually repeats the commit message. Median time to merge 2.1 days; median size 30 changed lines, one commit.

Good examples:
- https://github.com/QubesOS/qubes-builderv2/pull/267 (64 words): why `git fetch` fails after a submodule URL change, the error text, the fix.
- https://github.com/QubesOS/qubes-builderv2/pull/99 (71 words): what changed in upstream `repo-add` (linked commit) and why creating empty metadata is safe.
- https://github.com/QubesOS/qubes-builderv2/pull/190 (64 words, contributor): the rsync flags added, the manpage lines in a code block, one open question.

Issue links use the full form because the tracker is another repository: `Fixes QubesOS/qubes-issues#N` or the full URL; ben-grande corrected a bare `#11108` on PR #263.

Closed without merge (12): maintainers' own WIP or "DO NOT MERGE" branches (#118, #130, #182, #236); a maintainer implemented a different design (#150, self-update done in #250; #233); the change altered existing behaviour or configs (#136, #173); the approach was wrong for the project (#154, timestamp-based reproducibility, which fepitre rejected); the problem was fixed elsewhere (#109).

## 7. What reviewers ask for

marmarek gives 144 of the 231 reviews and 259 comments, fepitre 63 reviews; omeg reviews Windows parts. marmarek runs the change himself before merging.
- **Tests that exercise the real behaviour.** "The test shouldn't set this one, as it's one of the things the test is supposed to verify" (https://github.com/QubesOS/qubes-builderv2/pull/263); fepitre on the same PR: the test didn't reproduce the bug. Also #259 (coverage), #250 ("There should be also a tests with actual signature verification"), #170.
- **Don't break existing configs or behaviour.** "Requiring a change to the existing `baseurl` values is not an option I'm afraid" (https://github.com/QubesOS/qubes-builderv2/pull/136); #173 (changes how `qb` behaves), #216 ("it's a bit early to break installing dependencies on bookworm"), #242 (unpublish removed other distributions' packages).
- **The general design, no special cases.** "I don't like windows special case here." (https://github.com/QubesOS/qubes-builderv2/pull/233); #252 (an "obscure interaction" between cache and ISO content), #237.
- **Clean, accurate commits.** "Please squash fixup into original commit" (https://github.com/QubesOS/qubes-builderv2/pull/215); "There is still `WIP` in the commit message" (#246); "Please make the commit message accurate." (#252); "Your commit is not signed, intentional?" (#226).
- **Pass the linters.** "Run `black -l80` on this, or apply its complains manually based on CI logs" (https://github.com/QubesOS/qubes-builderv2/pull/170); #193.
- **Show the failure.** "Can you give specific example where it is broken?" (https://github.com/QubesOS/qubes-builderv2/pull/195); #203 asked whether the case can happen at all.
- **Docs and terms.** New options and services documented in README (#77, #234, #250); "Technically, cross-compile is something else" (https://github.com/QubesOS/qubes-builderv2/pull/185).
- **Verification paths.** Consider only explicitly configured maintainer keys (#250), add the signed-tag check to setup steps (#234), sanitize new output (#196).
- **No stray files.** "Please don't add your temporary files" (https://github.com/QubesOS/qubes-builderv2/pull/154).

Rejection signals: a maintainer says the change breaks existing configs, proposes another design, or links his own implementation.

## 8. Avoid

- Changing the meaning or default of an existing option, or the behaviour of `qb`, as a side effect.
- Windows- or distribution-specific branches in generic plugins (`source`, `fetch`); put them in the specific plugin.
- New verification or sanitizing code next to the existing helpers in `common.py` and `fetch/scripts/`.
- Tests that set up the state the code is supposed to produce, or new test modules that no CI job runs.
- `WIP`, fixup or unsigned commits; empty commits to re-trigger CI; temporary files.
- A 400-word body: the norm here is one to three sentences plus `Fixes QubesOS/qubes-issues#N` (our open PRs #272-#274 carry 244-535 visible words).

## 9. Sources

- Code at `12fc331`: `pyproject.toml`, `mypy.ini`, `.gitlab-ci.yml`, `run-tests.sh`, `.gitmodules`, `qubesbuilder/{common,config,exc,log,component,self_upgrade}.py`, `qubesbuilder/executors/__init__.py`, `qubesbuilder/plugins/{upload,fetch,source_rpm}/__init__.py`, `rpc/qubesbuilder.FileCopyIn`, `tests/test_functions.py`, `README.md`.
- Threads: https://github.com/QubesOS/qubes-builderv2/pull/N for N = 77, 99, 109, 118, 130, 136, 150, 154, 170, 173, 181, 182, 185, 190, 193, 195, 196, 203, 215, 216, 226, 229, 233, 234, 236, 237, 242, 246, 250, 252, 259, 263, 267, 268, 272, 273, 274.
