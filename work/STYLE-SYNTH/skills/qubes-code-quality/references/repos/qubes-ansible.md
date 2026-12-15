# qubes-ansible

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Python, Shell |
| Test | `pytest -vvv tests/qubes/` in dom0 or the management qube (CI wraps it in `coverage run`) |
| Lint | `black -l80 -v --diff --color --check --extend-exclude artifacts/ .`; `antsibull-docs` for the docs |
| Reuse | `plugins/module_utils/qubes_module_*.py`; `self.module.fail_json(msg=...)` and `exit_json(...)`; catch `qubesadmin.exc.*` |
| Fixtures | `tests/qubes/ansible_test_utils.py` (`run_module_*`), `tests/qubes/ansible_module_test_utils.py` (`patch_module_args`), `request.node.mark_vm_created(vmname)` |

## 1. What it is

Qubes OS Ansible plugins packaged as two collections (`qubesos.core` and `qubesos.security`) plus a deprecated legacy `qubesos` module and qrexec RPC scripts. `qubesos.core` provides the `qubes` connection plugin and dom0/qube management modules (`qube`, `qube_facts`, `command`, `host_devices_facts`, `qubes_dom0_update`). `qubesos.security` provides the `qubes_proxy` strategy (running plays inside isolated `disp-mgmt-<vm>` disposables via `qubes.AnsibleVM`) and the `qubesos_strategy_guard` callback.

## 2. Code style

- Languages: Python 3 (28 files, 10,559 lines) and Bash (`qubes-rpc/qubes.AnsibleVM`, `ci/*.sh`, `debian/*.postinst`).
- Formatting: enforced by `black -l80` in CI (`.gitlab-ci.yml:10-12`, `common.yml:6`). Double quotes throughout (4,264 double vs 98 single), 4-space indentation, f-strings (240 vs 1 `.format()`). No `.pylintrc` in repo, so CI skips pylint.
- File layout: modules in `ansible_collections/qubesos/core/plugins/modules/*.py` hold `DOCUMENTATION`, `EXAMPLES`, `RETURN` YAML docblocks (built by `antsibull-docs`) and delegate `main()` to `plugins/module_utils/qubes_module_*.py` (e.g. `ansible_collections/qubesos/core/plugins/modules/qube.py:249-255`), except `qube_facts.py` and `qubes_dom0_update.py` which are self-contained. New files carry GPL-3.0-or-later header + `SPDX-License-Identifier: GPL-3.0-or-later` and `from __future__ import absolute_import, division, print_function` + `__metaclass__ = type`.
- Naming & typing: snake_case functions/methods, `Qubes*`/`Qube*` classes, light type hints on newer helpers (21/369 functions, `@dataclass class QubesWants` in `qubes_module_qube.py:42`).
- Errors & logging: Ansible modules report failures via `self.module.fail_json(msg=...)` and succeed via `self.module.exit_json(...)`; catch `qubesadmin.exc.*` (`QubesNoSuchPropertyError`, `QubesValueError`, `QubesException` in `qubes_module_qube.py:335-346`). Strategy/callback plugins use `ansible.utils.display.Display` (`display.vvv`/`error`/`warning`), raise `QubesProxyError(AnsibleError)` (`qubes_proxy.py:140`), or `sys.exit(1)` in `qubesos_strategy_guard.py:103`.
- Untrusted input & helpers to reuse:
  - Sanitize VM stdout/stderr (`untrusted_stdout`, `untrusted_stderr`) with `filter_control_chars(text: bytes)` (`qubes_proxy.py:94-129, 520-526`).
  - Validate vault IDs against `re.fullmatch(r"[\w.-]+", str(vault_id))` (`qubes_proxy.py:637`).
  - Keep policy-file edits in `qubes-rpc/qubes-ansible-manage-policies` under `fcntl.lockf(..., fcntl.LOCK_EX)` (`:48, :64`) and verify caller ownership via `check_tag(dispvm)` (`created-by-{QREXEC_REMOTE_DOMAIN}`, `:32-42`).
  - Reuse `QubesHelper` (`qubes_helper.py`) and `QubeModule.validate_*` (`qubes_module_qube.py:432-549`) rather than duplicating `qubesadmin` calls.

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): includes `common.yml` plus `r4.3/gitlab-{base,host,vm}.yml`.
- Lint job (`lint` extends `.lint`):
  ```sh
  black -l80 -v --diff --color --check --extend-exclude artifacts/ .
  ```
- Unit & integration tests (`tests/qubes/`, pytest; unit-only suite `test_module_dom0_update_units.py` mocks `libdnf5`, while most tests require live dom0 or a configured `mgmtvm` via `ci/install_mgmtvm.sh`):
  ```sh
  # dom0 (r4.3:mgmt-host)
  cd /usr/share/ansible && sudo coverage run --data-file=$CI_PROJECT_DIR/.coverage \
    --include=plugins/modules/qubesos.py,plugins/connection/qubes.py -m pytest -vvv tests/qubes/
  # ManagementVM (r4.3:mgmtvm)
  qvm-run -p -u root mgmtvm 'cd /usr/share/ansible ; PYTHONPATH=. coverage run --data-file=/root/.coverage \
    --include=plugins/modules/qubesos.py,plugins/connection/qubes.py -m pytest -vvv tests/qubes/'
  ```
- Docs job (`pages`, `python:3.14`):
  ```sh
  antsibull-docs sphinx-init qubesos.* --use-current --dest-dir build/
  ANSIBLE_COLLECTIONS_PATH=$(pwd) ./build/build.sh
  ```
- Test helpers: reuse `tests/qubes/ansible_test_utils.py` (`run_module_*`) and `tests/qubes/ansible_module_test_utils.py` (`patch_module_args` for cross-version Ansible compatibility); mark created VMs with `request.node.mark_vm_created(vmname)` so `conftest.py` cleans them up.

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM (`rpm_spec/qubes-ansible-host.spec.in`), VM RPM (`rpm_spec/qubes-ansible.spec.in` with `admin`, `tests`, `vm` subpackages), Debian (`debian/` -> `qubes-ansible`, `qubes-ansible-admin`, `qubes-ansible-vm`), Arch (`archlinux/PKGBUILD.in` -> `qubes-ansible-vm`).
- Manifests: `core/plugins/{modules,module_utils}/*.py` use wildcards in `Makefile`, specs, and `debian/qubes-ansible.install`. Adding a new plugin under `security/`, `connection/`, or `qubes-rpc/` requires updating `Makefile`, both `.spec.in` files, `debian/*.install`, and `archlinux/PKGBUILD.in` if VM-side.
- Versions: `version` (`1.4.3`), `rel` (`1`), and `debian/changelog` are bumped only by `marmarek` in `version X.Y.Z-R` commits (`9a27079`, `fb71697`). Do not bump them or `galaxy.yml` (`1.0.0`) in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 199 commits (0 excluded; 17 version bumps; 29 merges). Active authors: Guillaume Chinal (76), Frédéric Pierret (45), Marek Marczykowski-Górecki (34), TheVamp (15), Jayant-kernel (10).
- Subject length: median 36 chars, p90 61.2 (non-version: median 38.5, p90 62.0, max 90). Only 1/199 ends with a period.
- Prefixes: 61/199 (30.7%) use lowercase `area: summary` with lowercase after the colon (0/61 capitalized after `: `); top prefixes: `tests:` (13), `ci:` (10), `proxy:` (8), `qubesos:` (7), `fix:` (4), `qubes:` (4), `qubes_proxy:` (3). Unprefixed commits use imperative sentences (capitalized or lowercase).
- Bodies & trailers: 56/199 (28.1%) include a body; issue refs use `Fixes QubesOS/qubes-issues#N` (2) or bare `QubesOS/qubes-issues#N` (6). `Signed-off-by:` appears on 6 external commits (not used by Qubes maintainers). Median 2 files/commit (p90 5.0); 0 fixup commits; 198/199 GPG-signed.

## 6. PR descriptions

- Human merged PRs (`n=51`; 0 excluded): median **29** visible words, p75 **57.5**, p90 **119.0**, max 389; 7/51 empty (non-empty median **32.5**, p75 **65.5**).
- Structure: 0/51 use `<details>` folds, 3/51 use Markdown headings, 10/51 use bullets, 8/51 include a short code snippet; 22/51 link an issue (18 with `Fixes`/`Closes`), 10/51 note tests. Put `Fixes QubesOS/qubes-issues#N` in the opening PR body, not a later comment (https://github.com/QubesOS/qubes-ansible/pull/36).
- Real examples:
  - https://github.com/QubesOS/qubes-ansible/pull/50 (30w, `Guiiix`): *"When passing `iterator` and `play_context` to `apply_async`, it was pickled resulting in `iterator._variable_manager._loader` being empty."*
  - https://github.com/QubesOS/qubes-ansible/pull/48 (40w, `Guiiix`): *"Silent errors may occur when qrexec calls fail."* + 1-sentence behavior change.
  - https://github.com/QubesOS/qubes-ansible/pull/53 (76w, `Guiiix`): short summary + 3 bullets of return values across qube classes.
- Closed-unmerged (`n=7`): superseded by another PR (#56 -> #58, #36 -> #40, #47, #4 -> #8), green CI achieved only by disabling fact gathering (#58 -> #59), or design mismatch (`become` vs `remote_user` in #5; incomplete clone error handling in #6).

## 7. What reviewers ask for

Primary reviewers (bots excluded): `marmarek` (157 comments/reviews), `ben-grande` (11), `Guiiix` (6), `andrewdavidwong` (6), `fepitre` (5). Recurring requests:
- **Tests & `black -l80`:** add regression tests — *"Can you add a test for this?"* (https://github.com/QubesOS/qubes-ansible/pull/50); never hardcode distro template versions in tests — *"better not need to update tests just because debian-14-minimal got released"* (https://github.com/QubesOS/qubes-ansible/pull/59); keep `black -l80` clean — *"Black complains..."* (https://github.com/QubesOS/qubes-ansible/pull/38, https://github.com/QubesOS/qubes-ansible/pull/49).
- **Security & defaults:** filter VM control chars — *"do not allow the dispvm to print arbitrary control characters to dom0 terminal"* (https://github.com/QubesOS/qubes-ansible/pull/15); keep security opt-out explicit (*"forgetting to set it ... should not result in weaker"* security, https://github.com/QubesOS/qubes-ansible/pull/15); use `*default*` rather than `default`, because *"The word 'default' is a valid qube name"* (https://github.com/QubesOS/qubes-ansible/pull/3).
- **Owning layer & packaging:** fix `qubesd` or `qvm-template` bugs upstream instead of fragile workarounds (https://github.com/QubesOS/qubes-ansible/pull/35, https://github.com/QubesOS/qubes-ansible/pull/57); keep RPM `Provides`/`Obsoletes` and `.qubesbuilder` in sync when renaming/splitting packages (https://github.com/QubesOS/qubes-ansible/pull/16, https://github.com/QubesOS/qubes-ansible/pull/35); drop unexplained custom commit trailers (https://github.com/QubesOS/qubes-ansible/pull/45).
- **Rejection signals:** green CI achieved by disabling checks/facts (#58), failing `black` lint (#38), or breaking Debian/RPM builds (#41).

## 8. Avoid

- Do not skip `black -l80` formatting (CI fails immediately on line length or single quotes).
- Do not break `DOCUMENTATION`/`EXAMPLES`/`RETURN` YAML syntax in `plugins/modules/*.py` (breaks the `pages` `antsibull-docs` job).
- Do not bypass `qubes_proxy` or weaken `qubesos_strategy_guard` defaults (`qubes_allow_insecure` defaults to `false`).
- Do not dump raw VM stdout/stderr without `filter_control_chars`, or leave temporary tarballs/vault secrets behind (always clean up in `finally:` and `trap ... EXIT`).
- Do not add features to deprecated `plugins/modules/qubesos.py` unless fixing legacy compatibility.
- Do not bump `version`, `rel`, or `debian/changelog` in PRs.

## 9. Sources

- Commit read: `81a852b5e8b4e904411ac0e89e8d62804b5e3586` (`main`, https://github.com/QubesOS/qubes-ansible/commit/81a852b5e8b4e904411ac0e89e8d62804b5e3586).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`common.yml`, `r4.3/gitlab-*.yml`, commit `47b178b862`).
