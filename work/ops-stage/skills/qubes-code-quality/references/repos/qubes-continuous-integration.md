# qubes-continuous-integration

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | run a component pipeline with `CI_BRANCH_REF` set to the branch (maintainer-run repository) |
| Lint | none in CI |
| Reuse | the existing `.lint` and `.shellcheck` templates in `common.yml` |
| Fixtures | none |

Read at `47b178b` (main, 2026-11-26). Commits: 103 since 2024-12-14. PRs: 4 in total (2024-04 to 2026-11): 1 merged, 1 open, 2 closed.

## 1. What it is

The shared GitLab CI configuration that every QubesOS component includes: `common.yml` (the `.lint` and `.shellcheck` jobs), per-release job templates in `r4.0/` to `r4.3/` and `devel/` (prepare, build, install, reproducibility and openQA jobs), the scripts those jobs run (`scripts/gitlab-*v2`, `get-prs-sourcesv2`, `combine-and-sign-repo`), and the Dockerfiles of the install and repro test containers. Its own `.gitlab-ci.yml` runs the combined openQA pipeline for open PRs labelled `openqa-pending`, started from the web, the API, a trigger or a schedule.

## 2. Code style

- Job templates are hidden jobs that concrete jobs `extends`: `.r4.3_components_build` and friends in `r4.3/gitlab-base.yml`, used by `r4.3:build:vm-fc43` in `r4.3/gitlab-vm-fedora-build.yml`. Job names carry meaning: the distribution is taken from the name with `${CI_JOB_NAME#r4.3:build:}` (`r4.3/gitlab-base.yml`, `.r4.3_components_build` script), so a new job must follow the `<release>:<stage>:<dist>` pattern exactly.
- One file per distribution family and stage (`gitlab-vm-debian-build.yml`, `gitlab-vm-debian-build-template.yml`, `gitlab-host-install.yml`); components include the ones they need, for example builder-debian includes `r4.3/gitlab-vm-debian-build-template.yml`.
- A new distribution touches the release's job files, a Dockerfile, the `DOCKER_IMAGES` list in `dockerfiles/Makefile` and `scripts/gitlab-builderv2-<release>.yml`; history does these as separate small commits ("Add vm-fc45 docker image", "devel: add vm-fc45 to the config too", "devel: Add F45").
- Shell scripts are bash with `set -ex`, check arguments up front and `exit 1` with a one-line message (`scripts/gitlab-buildv2:1-31`). Python scripts import `qubesbuilder` from the builderv2 checkout and raise a local `CIError` (`scripts/gitlab-installv2:1-15`).
- `common.yml` installs unpinned `python3-black` and `python3-pylint` from `fedora:latest` and patches astroid for a pylint bug (`common.yml:10-16`). `.lint` runs `black $BLACK_ARGS --extend-exclude artifacts/ ${DIR:-.}` (default `-l80 -v --diff --color --check`) and pylint only when `.pylintrc` exists and `SKIP_PYLINT` isn't 1. `.shellcheck` runs `shellcheck -x -e SC1117` on files `file --mime-type` reports as `text/x-shellscript`, skipping `.j2`, `.tpl` and `.jinja` (`common.yml:24-39`).

## 3. Tests and CI

There is no test suite. A change here alters the pipeline of every component that includes it, so maintainers try it on a branch. The prepare job clones this repository at `${CI_BRANCH_REF:-main}` for its scripts and Dockerfiles (`r4.3/gitlab-base.yml`, `.r4.3_components_prepare`), so a component pipeline run with `CI_BRANCH_REF` set tests script changes; YAML template changes reach a component only through its `include:` (`ref:`). Run `shellcheck -x -e SC1117` on changed scripts and build changed Dockerfiles with `make -C dockerfiles build-<image>`.

## 4. Packaging

None; GitLab reads the files from the repository. Container images are built from `dockerfiles/` and pushed by maintainers.

## 5. Commits

| Measure | Value (103 commits) |
|---|---|
| Subject length, median / p90 | 37 / 55 characters |
| Prefix | 31%: `R4.3:` 10, `devel:` 6, `R4.2:` 6, `archlinux:` 2, `gitlab-installv2:` 2, tool names (`pylint:`, `shellcheck:`, `black:`) |
| Body present | 58%, median 1 line, wrapped at 72 |
| qubes-issues reference | 20%, always a bare `QubesOS/qubes-issues#N` line |
| `Fixes: <sha> "<subject>"` | used for a follow-up to an earlier commit (`6df97c0`) |
| Reverts | 5 of 103 (temporary disables are reverted later) |
| Signed | 100% |
| Size, median | 1 file, 5 lines |

Authors: marmarek 94, fepitre 9. Changes go straight to `main` (1 merge in two years).

## 6. PR descriptions

Too few PRs to measure. The one merged outside contribution, https://github.com/QubesOS/qubes-continuous-integration/pull/1, has 16 words: the flag added and the issue link. The AI-account PR #4 was closed because marmarek had already committed the fix ("Done in b855ef7... in the meantime"). #3 has been open as `[WIP]` since 2025-07.

## 7. What reviewers ask for

No review threads exist in the dataset. What the history shows instead: maintainers fix CI themselves within days, often before a PR arrives (#4). A pipeline problem in a component is reported in that component's PR or issue, or on the issue tracker, not as a PR here.

## 8. Avoid

- Renaming jobs or changing a hidden job's interface: every component's pipeline depends on both.
- Pinning or upgrading lint tools in `common.yml` for one repository; set `BLACK_ARGS`, `PYLINT_ARGS`, `DIR` or `SKIP_PYLINT` in that repository's `.gitlab-ci.yml` instead.
- PRs for CI breakage that a maintainer is likely already fixing; check recent commits first.

## 9. Sources

- Code at `47b178b`: `README.md`, `.gitlab-ci.yml`, `common.yml`, `r4.3/gitlab-base.yml`, `r4.3/gitlab-vm-fedora-build.yml`, `scripts/gitlab-buildv2`, `scripts/gitlab-preparev2`, `scripts/get-prs-sourcesv2`, `scripts/gitlab-installv2`, `dockerfiles/Makefile`.
- Threads: https://github.com/QubesOS/qubes-continuous-integration/pull/1, /3, /4.
