# qubes-infrastructure-mirrors

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Python |
| Test | run `mkmetalink` or the checker against a real repository directory |
| Lint | `black -l80 --check --diff qubesmirror` (shared `.lint`) |
| Reuse | the existing `qubesmirror` modules |
| Fixtures | none |

Read at `3832a0a` (main, 2026-07-29). Commits: 4 since 2024-12-14; the whole history is 17 commits (2018-05 to 2026-07). PRs: 5 (2023-01 to 2025-09), all merged.

## 1. What it is

`qubesmirror`, a small Python package for the Qubes download mirrors: the metalink generator behind the `mkmetalink` command (`qubesmirror/metalink.py`, entry point in `pyproject.toml`), an asynchronous mirror checker (`check.py`, aiohttp), an aggregate report (`check_aggregate.py`) and mirror-list parsing (`__init__.py`). builderv2 includes it as the submodule `qubesbuilder/plugins/publish/mirrors` and qubes-infrastructure as `build-infra/qubes-infrastructure-mirrors`.

## 2. Code style

- Modules start with the GPL-2.0-or-later header and a one-line docstring (`qubesmirror/metalink.py:1-21`); command-line tools are `main(args=None)` functions using a shared argparse parser (`get_common_parser()`, `qubesmirror/__init__.py:73`).
- black at 80 columns plus pylint with the repository's `.pylintrc` (which disables, among others, `missing-docstring`, `consider-using-f-string` and `raise-missing-from`). Formatting follows the black that Fedora ships: marmarek reformatted the tree when it changed ("Reformat with black 26.5.1", `3832a0a`).
- Dependencies go in `requirements.txt` (aiohttp, lxml, Jinja2, setuptools), which CI installs (`PYREQUIREMENTS`), and in `pyproject.toml`.

## 3. Tests and CI

No unit tests. `.gitlab-ci.yml` runs the shared `.lint` with `DIR: qubesmirror`:

    black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesmirror
    pylint-3 --ignore=artifacts qubesmirror

and two build jobs, `python3 setup.py build` and `python3 -m build`. A behaviour change should be checked by running `mkmetalink` or the checker against a real repository directory and saying what was run.

## 4. Packaging

A Python project (`pyproject.toml`, version 2.1; `setup.py` is a stub; `version` file). It isn't packaged for Qubes; the builder and the infrastructure use it from the submodule.

## 5. Commits

17 commits in total: subjects median 23, p90 45 characters, plain sentences without prefix ("Initialize asyncio event loop before using it"); 24% with a body; 100% signed. Authors: fepitre 10, marmarek 5, two others with one each.

## 6. PR descriptions

5 PRs: four by fepitre with empty or one-line bodies, and https://github.com/QubesOS/qubes-infrastructure-mirrors/pull/6 (21 words): the Python 3.14 behaviour that breaks the code and `resolves: QubesOS/qubes-issues#10188`.

## 7. What reviewers ask for

One data point: on https://github.com/QubesOS/qubes-infrastructure-mirrors/pull/1 marmarek merged only the first commit and held the packaging change "until pyproject.toml support will be more broadly available". Packaging changes are held back until the platforms the infrastructure runs on support them.

## 8. Avoid

- Reformatting with a newer or older black than CI's Fedora image uses; run the CI command.
- Packaging or build-system churn without a need on the build servers.

## 9. Sources

- Code at `3832a0a`: `.gitlab-ci.yml`, `.pylintrc`, `pyproject.toml`, `requirements.txt`, `setup.py`, `qubesmirror/{__init__,metalink,check}.py`; builderv2 `.gitmodules`; qubes-infrastructure `.gitmodules`.
- Threads: https://github.com/QubesOS/qubes-infrastructure-mirrors/pull/1, /6.
