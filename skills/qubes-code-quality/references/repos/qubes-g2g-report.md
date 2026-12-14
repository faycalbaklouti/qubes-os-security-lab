# qubes-g2g-report

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | Python |
| Test | `python3 -m py_compile g2g-report.py qubes_g2g_report/*.py qubes_g2g_report/enums/*.py`, then a report run |
| Lint | none in CI |
| Reuse | the existing report modules and enums |
| Fixtures | none; a before/after screenshot for layout changes |

## 1. What it is

`qubes-g2g-report` is an internal Qubes OS CI infrastructure script that queries GitLab's GraphQL API for `QubesOS` pipeline statuses (`build`, `install`, `repro`), reads component branch overrides from `qubes-builderv2` example configs, and renders HTML and Markdown status dashboards via Jinja2 (`g2g-report.py`, `qubes_g2g_report/`, `templates/`). It runs as a scheduled GitLab Pages job (`.gitlab-ci.yml:15-24`) and is not packaged for Qubes OS dom0 or VMs. Its default branch is `master`, last updated November 2024.

## 2. Code style

- **Language and layout:** Python 3 CLI (`g2g-report.py`) plus package `qubes_g2g_report/` (`component.py`, `job.py`, `report_builder.py`, `enums/job_status.py`, `enums/job_type.py`), Jinja2 templates in `templates/` (`.j2`), SVG badges in `public/`, and `requirements.txt` (`babel`, `requests`, `jinja2`, `PyYAML`).
- **Headers:** Every `.py` file begins with `#!/usr/bin/python3`, `# -*- encoding: utf8 -*-`, and the standard Qubes GPLv2+ header (`g2g-report.py:1-20`).
- **Formatting and typing:** 4-space indentation, no formatter or linter config (no `.pylintrc`, `pyproject.toml`, or `black` in CI). Lines exceed 80 columns in `report_builder.py` (26 lines > 80, max 205), `component.py` (12 lines > 80, max 123), and `g2g-report.py` (4 lines > 80, max 107); `job.py` stays <= 80. New code should keep PEP 8 and stay within 80-88 chars where practical without reformatting untouched lines. Mixed single/double quotes; standard `typing` annotations (`Dict`, `List`, `Optional`, `qubes_g2g_report/component.py:30-91`), `Enum`/`auto()` for statuses (`enums/job_status.py:26-29`), and `@property` accessors (`job.py:34-73`).
- **Error handling and logging:** Uses plain `print()` to stdout for progress (`* Getting ...`, `  -> Getting ...`) and `sys.stderr` for warnings/errors; fatal errors call `ReportBuilder._error_and_exit()` (`report_builder.py:75-79`), which prints to `stderr` and raises `RuntimeError` caught in `g2g-report.py:47-48` to `sys.exit(1)`.
- **Untrusted / external API input:** Uses `yaml.safe_load()` for remote builder YAML (`report_builder.py:89`) and strips non-alphanumerics via `re.sub('[^A-Za-z0-9]+', '', branch_name)` for GraphQL alias identifiers (`component.py:55,97`), though Jinja2 templates are constructed with raw `Template()` (no autoescape; note GraphQL and HTML template injection risk if branch/component names are untrusted). Avoid `yaml.load()` and prefer `jinja2.Environment(autoescape=...)` for new HTML template paths.

## 3. Tests and CI

- **CI (`.gitlab-ci.yml:1-24`):** Skips push pipelines (`$CI_PIPELINE_SOURCE == "push" -> never`); runs `pages` job in `python:3` Docker image:
  ```sh
  pip3 install -r requirements.txt
  git submodule update --init --recursive
  python3 ./g2g-report.py --current-release "${CURRENT_RELEASE}" --next-release "${NEXT_RELEASE}"
  ```
- **Tests and lint:** None configured in CI and no test files exist in the repo.
- **Local checks before submitting:**
  ```sh
  python3 -m py_compile g2g-report.py qubes_g2g_report/*.py qubes_g2g_report/enums/*.py
  python3 ./g2g-report.py --current-release 4.2 --next-release 4.3
  ```
  (Set `GITLAB_API_TOKEN` or `~/.gitlab-token` if hitting GitLab API rate limits, `g2g-report.py:40-44`.)

## 4. Packaging

Not packaged as RPM or DEB (no `.qubesbuilder`, no `version`/`rel`, no spec file). Dependencies are tracked unpinned in `requirements.txt`.

## 5. Commits

Zero commits since `2024-12-14` (`HEAD` is `e346cb60e3`, 2024-11-04). Across all 47 non-merge commits on `master` (Guillaume Chinal 34, Marek Marczykowski-Górecki 9, Frédéric Pierret 4):

- **Subject length:** median 27 chars, p90 45.0, range 6-75 (95.7% <= 60 chars, 93.6% <= 50 chars).
- **Prefix and case:** 38.3% (18/47) use verb prefixes (`fix:`, `refactor:`, `add:`, `clean:`), all lowercase after prefix; 72.3% start lowercase overall; 0% trailing period.
- **Body and trailers:** Only 8.5% (4/47) have a commit body (median 1 line). Zero `Signed-off-by:` or `QubesOS/qubes-issues#` trailers; 0 fixups/reverts; median 1 file per commit (p90 5.0).

## 6. PR descriptions

From the PR export (4 PRs total; 3 merged human PRs by `Guiiix`, 1 closed-unmerged `marmarek` test PR `#1`, 0 excluded):

- **Length and structure:** Short 2-3 sentence plain prose: **median 25 visible words, p75 30.0, range 0-35** (1 empty body). Zero headings, bullets, code blocks, or `<details>` folds; 1/3 includes `Fixes QubesOS/qubes-issues#9469`.
- **Real merged examples:**
  - https://github.com/QubesOS/qubes-g2g-report/pull/4 (35 words): `"When a given job is not found in a pipeline, an \"unknown\" badge is displayed in the report."`
  - https://github.com/QubesOS/qubes-g2g-report/pull/2 (25 words): `"The file distfile.json is no more required."` + `Fixes QubesOS/qubes-issues#9469`.
  - https://github.com/QubesOS/qubes-g2g-report/pull/3 (0 words): title summarized the refactor and screenshots were shared in review comments.
- **Closed-unmerged PRs (1):** https://github.com/QubesOS/qubes-g2g-report/pull/1 (`Test`, empty body, test PR).

## 7. What reviewers ask for

Reviews are handled by `marmarek` (`MEMBER`) and focus on rendered dashboard readability:

- **Visual polish and rendered screenshots:** On https://github.com/QubesOS/qubes-g2g-report/pull/3, `marmarek` posted a screenshot asking for layout fixes (`"Can you make the time to use non-braking spaces"`) and clutter reduction (`"displaying a lot of \"unknown\" only clutters the view."`), and `Guiiix` replied with updated rendered screenshots before approval.
- Include a screenshot of the rendered HTML table when changing report layout or badges.

## 8. Avoid

- Reformatting the entire codebase with `black -l80` (no formatter is configured in CI, and existing files have many > 80-char lines).
- Committing generated files under `public/index.html` or `public/index.md` (gitignored by `public/.gitignore`, generated in GitLab Pages CI).
- Using `yaml.load()` instead of `yaml.safe_load()` (`report_builder.py:89`), or hardcoding `GITLAB_API_TOKEN` in code.
- Opening unsolicited feature or refactoring PRs on this dormant internal CI dashboard without a maintainer request.

## 9. Sources

- Repository commit read: `QubesOS/qubes-g2g-report` `master` at `e346cb60e3` (2024-11-04).
- Computed data: `data/git_commits.json`, `data/code_metrics.json`, , PR dataset  (4 PRs, complete).
- Links: https://github.com/QubesOS/qubes-g2g-report
