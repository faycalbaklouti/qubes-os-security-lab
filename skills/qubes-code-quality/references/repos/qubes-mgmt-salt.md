# qubes-mgmt-salt

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Python |
| Test | none in CI; `sudo qubesctl --show-output state.sls <state> test=True` in a scratch dom0 |
| Lint | none in CI (`pylint --rcfile=.pylintrc qubessalt qubesctl ssh-wrapper` and `shellcheck -x -e SC1117 qubes.SaltLinuxVM` locally) |
| Reuse | the existing runner and `qubesctl` code paths |
| Fixtures | none |

## 1. What it is

Core Qubes OS Salt integration: the `qubesctl` dom0 CLI and `qubessalt` Python package that runs `salt-ssh` inside isolated `disp-mgmt-<vm>` disposables, the VM-side `qubes.SaltLinuxVM` RPC service and `ssh-wrapper`, Salt minion/top configs, and the shared formula builder machinery (`Makefile.builder`, `Makefile.install`, `FORMULA-DEFAULTS`, `yaml-dumper`) reused by every `qubes-mgmt-salt-*` repository.

## 2. Code style

- Languages: Python 3 (`qubesctl`, `qubessalt/__init__.py`, `ssh-wrapper`, `yaml-dumper`, `setup.py`, `python-override/certifi/`; 8 files, 829 lines), Bash (`qubes.SaltLinuxVM`, `debian/*.postinst`, `tests/*`, `template/*`; 15 files), Salt YAML/Jinja (`srv/salt/top.{sls,jinja}`, `srv/pillar/top.sls`, `etc/salt/*`).
- Formatting: `.pylintrc` (`max-line-length=80`, 4 spaces, `good-names=e,i,j,k,m,p,ex,Run,_,log,vm,xc,xs,ip,fd,fh,rw,st,tb`) and `setup.cfg` (`flake8` `max-line-length=80`, `yapf` `column_limit=80`) exist on disk, **but CI does not run them**. Code uses single quotes predominantly (224 single vs 31 double), 4-space Python / 2-space YAML, `.format()` (16 vs 1 f-string), `# coding=utf-8` + GPLv2+ header (`qubessalt/__init__.py:1-22`). Do not run `black` across untouched code.
- Naming & typing: snake_case functions, CamelCase classes (`ManageVM`, `ManageVMRunner`), minimal type hints (2/22 functions, only in `python-override/certifi/core.py`).
- Errors, logging & concurrency:
  - Log per-VM runs to `/var/log/qubes/mgmt-<vm>.log` via `logging.getLogger('qubessalt.vm.' + vm.name)` with `propagate = False` (`qubessalt/__init__.py:58-68`).
  - Raise `qubesadmin.exc.QubesException` for Qubes setup/RPC errors (`qubessalt/__init__.py:77, 194`); catch specific `qubesadmin.exc.*` during cleanup (`:243-244`).
  - Workers use `multiprocessing.get_context('spawn').Pool` (`:345`, not `fork`, to avoid shared open-file corruption) and block `EXIT_SIGNALS` (`SIGTERM`, `SIGHUP`, `SIGINT`) via `signal.pthread_sigmask` around policy/dispvm teardown (`:236-247`).
- Untrusted input & helpers to reuse:
  - Prefix VM output variables `untrusted_stdout`, `untrusted_stderr` (`qubessalt/__init__.py:177, 198`) and strip non-printable bytes outside `0x20 <= ord(c) <= 0x7e` unless `--force-color` is set (`:180, :204-206`).
  - Manage temporary qrexec rules exclusively via `qrexec_policy(src, dst, allow)` (`:360-416`), which locks `/run/qubes/policy.d/30-qubesctl-salt.policy` with `fcntl.lockf(LOCK_EX)`, checks `os.fstat != os.stat` against races, and updates atomically via `NamedTemporaryFile` + `chown(..., 'qubes')` + `0o660` + `os.rename`.
  - Pass `unmask=True` to `pillar.items` on Salt >= 3008 (`:93-96`) and shell-quote arguments with `shlex.quote` (`:190, :307`).

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only (`r4.2` and `r4.3` `gitlab-{base,host,vm}.yml`). Does **not** include `common.yml` (no automated lint or unit tests).
- Local lint & syntax checks to run manually on changed files:
  ```sh
  pylint --rcfile=.pylintrc qubessalt qubesctl ssh-wrapper
  shellcheck -x -e SC1117 qubes.SaltLinuxVM
  make -C doc manpages
  ```
- Test scripts in `tests/` (`local-repo-create`, `local-repo-install`, `uninstall-qubes-mgmt-salt`) are legacy manual Fedora 21 repo helpers, not an automated suite. Verify changes live on a Qubes OS 4.3 scratch dom0 with `sudo qubesctl --show-output --targets=<vm> state.highstate test=True` and `sudo qubesctl --dom0-only state.show_top`.

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM (`qubes-mgmt-salt.spec.in`, `qubes-mgmt-salt-dom0.spec.in`), VM RPM (`qubes-mgmt-salt.spec.in`, `qubes-mgmt-salt-vm.spec.in`), VM Deb (`debian/`). No Arch package.
- Manifests: `rpm_spec/qubes-mgmt-salt.spec.in` lists files explicitly across `qubes-mgmt-salt`, `config`, `admin-tools`, and `shared-formulas` subpackages; `doc/qubesctl.rst` builds `qubesctl.1.gz` via `pandoc` (`doc/Makefile`) — update it whenever adding/changing `qubesctl` flags. Keep `Makefile` (`install-custom`, `install-vm`, `install-dom0`), `rpm_spec/*.spec.in`, and `debian/rules` in sync.
- Versions: `version` (`4.2.4`), `FORMULA` (`version:`), and `debian/changelog` are bumped together exclusively by `marmarek` (`1dbe078`, `bfd270d`). Never bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 10 raw commits; excluding 2 visibly AI-assisted commits (`hippalectryon-0`) leaves 8 human commits (2 version bumps, 6 code/CI; 2 merges). Authors: Marek Marczykowski-Górecki (7), Nihal (1).
- Subject length: median 23.5 chars, p90 56.2, max 66 (non-version: median 30.5, p90 59.0). 0/8 end with a period.
- Prefixes: 2/8 (25.0%) prefixed (`qubesctl:`, `CI:`); most are plain capitalized imperative sentences (`Improve error handling in scp wrapper`, `Adjust for Salt 3008.0`, `Fix reporting exceptions`).
- Bodies & trailers: 5/8 (62.5%) have multi-line explanatory bodies; issue refs use `Fixes QubesOS/qubes-issues#N` or bare `QubesOS/qubes-issues#N`; 0 `Signed-off-by`; 0 fixups; 10/10 GPG-signed. Median 1.5 files/commit (p90 4.2).

## 6. PR descriptions

- Human merged PRs (`n=45`; 3 excluded: `faycalbaklouti` #50, `hippalectryon-0` #48/#49): median **12** visible words, p75 **44.0**, max 222; 10/45 have empty bodies (non-empty median **29**, p75 **53.5**).
- Structure: 0/45 use Markdown headings or `<details>` folds; only 3/45 use bullets; 24/45 link an issue (`Fixes QubesOS/qubes-issues#N` or URL, 18 with `Fixes`/`Closes`); 7/45 mention testing in 1–2 sentences. Maintainers often paste the commit body directly as the PR body.
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt/pull/47 (44w, `marmarek`): *"Salt 3008 doesn't print string values in pillar.items output, but masks them with stars."*
  - https://github.com/QubesOS/qubes-mgmt-salt/pull/45 (41w, `nihalxkumar`): *"Keep --app as a backward-compatible alias so existing scripts and documentation referencing the old flag continue to work."*
  - https://github.com/QubesOS/qubes-mgmt-salt/pull/40 (73w, `lkubb`): short problem statement + 3 numbered changes + testing note.
- Closed-unmerged (`n=2`): #43 masked a non-zero Salt exit code (rejected by `marmarek` as hiding real errors); #19 was superseded packaging work.

## 7. What reviewers ask for

Primary reviewers: `marmarek` (52 comments/reviews), `DemiMarie` (10). Recurring themes:
- **Design & error semantics:** do not silence non-zero Salt exit codes — *"non-zero exit code (including code 20) usually means something did went wrong"* (https://github.com/QubesOS/qubes-mgmt-salt/pull/43); keep `try`/`except` narrow — *"I would only wrap `has_config` in the try-except block"* (https://github.com/QubesOS/qubes-mgmt-salt/pull/39).
- **Readability & simplicity:** avoid over-clever shell workarounds — *"Please, keep it readable for mere mortals."* (https://github.com/QubesOS/qubes-mgmt-salt/pull/36); use `eval` with `shlex.quote()` where input is trusted dom0 Python (https://github.com/QubesOS/qubes-mgmt-salt/pull/37).
- **Dom0/VM boundary & filesystem edge cases:** verify actual root vs default-user paths in `qubes.SaltLinuxVM` (https://github.com/QubesOS/qubes-mgmt-salt/pull/36), handle existing destination dirs before `mv` (https://github.com/QubesOS/qubes-mgmt-salt/pull/40), and justify copying dom0 modules into a VM — *"worried about unexpected side effects of copying dom0 modules to a VM"* (https://github.com/QubesOS/qubes-mgmt-salt/pull/40).
- **Rejection signals:** hiding failures behind success statuses, breaking `qvm-copy-to-vm` user-home paths, or untested changes to the `qubes.SaltLinuxVM` RPC entrypoint.

## 8. Avoid

- Do not reformat existing files with `black` (repo is single-quoted and CI does not run black).
- Do not change `qubesctl` CLI options without updating `doc/qubesctl.rst` (`9d7c3cf1`).
- Do not print or log unsanitized VM output when `--force-color` is false.
- Do not break `Makefile.install` / `Makefile.builder` / `yaml-dumper` interfaces — all six sibling `qubes-mgmt-salt-*` repos include them at build time.
- Do not switch `ManageVMRunner` back to `fork` or drop `EXIT_SIGNALS` masking around `qrexec_policy` cleanup.
- Do not bump `version`, `FORMULA` version, or `debian/changelog` in PRs.

## 9. Sources

- Commit read: `f3619c8a669cc76961f551fae64ed618b0d6e4bb` (`main`, https://github.com/QubesOS/qubes-mgmt-salt/commit/f3619c8a669cc76961f551fae64ed618b0d6e4bb).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`r4.2/gitlab-*.yml`, `r4.3/gitlab-*.yml`, commit `47b178b862`).
