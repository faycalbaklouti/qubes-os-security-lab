# qubes-mgmt-salt-dom0-qvm

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Python |
| Test | `tests/tests-salt-call`; `sudo qubesctl --dom0-only state.single qvm.prefs <test-vm> memory=500 test=True` |
| Lint | none in CI |
| Reuse | the existing `qvm.*` state modules and `qubes-mgmt-salt-base` helpers |
| Fixtures | `tests/tests-salt-call` and `tests/init.sls` |

## 1. What it is

Dom0 Salt execution module (`_modules/ext_module_qvm.py`, virtualname `qvm`) and state module (`_states/ext_state_qvm.py`) that expose Qubes VM management (`qvm.present`, `qvm.prefs`, `qvm.devices`, `qvm.service`, `qvm.features`, `qvm.tags`, `qvm.firewall`, `qvm.start`, `qvm.shutdown`, `qvm.vm`, `qvm.template_installed`) to Salt states and `qubesctl`. It builds directly on `ModuleBase` and `Status` from `qubes-mgmt-salt-base` and the `qubesadmin` Python API.

## 2. Code style

- Languages: Python 3 (`_modules/ext_module_qvm.py` 2,423 lines; `_states/ext_state_qvm.py` 499 lines), Salt test SLS/top (`tests/init.{sls,top}`), manual test script (`tests/tests-salt-call`, Bash, 640 lines), RST docs (`README.rst`).
- Formatting: **no `.pylintrc`** or formatter config in repo; CI runs no linter. Single quotes dominate (916 single vs 20 double), 4-space indentation, `.format()` (39 vs 1 f-string), 62 lines > 80 chars (max 119), `# -*- coding: utf-8 -*-` + `# vim: set ts=4 sw=4 sts=4 et :` header, inline `# pylint: disable=...` codes in legacy sections. Do not run `black`.
- Architecture & naming:
  - `_modules/ext_module_qvm.py` uses `_QVMBase(_ModuleBase)` + `_VMAction` + `_Namespace` (`:60-132`) to parse Salt CLI/state args and return `qvm.status()` (a `Status` object).
  - `_states/ext_state_qvm.py` wraps module calls via `_state_action(_action, *varargs, **kwargs)` (`:121-140`), converting `SaltInvocationError`/`CommandExecutionError` into a failed `Status` dict (`vars(status)`).
  - Support both kebab-case and snake_case option aliases in `prefs()` (`--provides-network`, `--provides_network`, commit `8caae9d3`) and keep backwards-compatible aliases (`--memory`/`--mem`, commit `facec4b5`).
  - Newer code uses `qubesadmin` directly (`qubesadmin.Qubes()`, `qubesadmin.device_protocol.{VirtualDevice,DeviceAssignment}`, `qubesadmin.firewall.Rule`, `qubesadmin.vm.POWER_STATES`) instead of shelling out to `qvm-*` (`ext_module_qvm.py:42-46, 940-976, 1811`).
- Errors & test mode: raise `SaltInvocationError` for bad inputs / missing VMs (`:68, 1118`) and `CommandExecutionError` on command failure (`:2416`); catch `qubesadmin.exc.QubesException` and record via `qvm.save_status(retcode=1, message=str(e))` (`:1167, 1727`). Every state/module path must respect `__opts__['test']` without mutating VM state (`:1720, 1832`, `_states/ext_state_qvm.py:478`).
- Untrusted input & validation: validate device specs (`VirtualDevice.from_str`, `parse_device` checking 3-part `type:backend:id` at `:1102-1122`), firewall rules (`qubesadmin.firewall.Rule(r)` catching `(QubesException, ValueError)` at `:1825-1828`), and PCI device existence before assignment (`:940-952`). Keep CLI/YAML docstrings in `_modules/ext_module_qvm.py` and `README.rst` in sync with new options.

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only, targeting `devel` (`devel/gitlab-base.yml`, `devel/gitlab-host.yml`, commit `223835a2`). No automated tests or linters run in CI.
- Manual test harness in repo: `tests/tests-salt-call` (edit `TESTS=(...)` and `TEST_VM_NAME`, runs `qubesctl state.single` with `test=true` and `test=false`) and `tests/init.sls` (`qubesctl state.sls qvm saltenv=test`).
- Live dom0 verification after editing `_modules/` or `_states/`:
  ```sh
  sudo qubesctl saltutil.clear_cache
  sudo qubesctl saltutil.sync_all refresh=true
  sudo qubesctl --dom0-only state.single qvm.prefs <test-vm> memory=500 test=True
  sudo qubesctl --dom0-only state.single qvm.prefs <test-vm> memory=500
  ```

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM only (`rpm_spec/qubes-mgmt-salt-dom0-qvm-dom0.spec.in`, requires `python3-qubesadmin >= 4.4.1`). Note `debian.dom0/` is legacy/unused (changelog frozen at `3.0.0-1` from 2015) and is not built by `.qubesbuilder`.
- Build system: `Makefile` includes generated `Makefile.vars` (from `FORMULA`: `formula-files: _modules _states`, `test-formula-files: README.rst LICENSE tests`) and `Makefile.install` from `qubes-mgmt-salt`.
- Manifests: `rpm_spec/qubes-mgmt-salt-dom0-qvm-dom0.spec.in:38-52` explicitly lists `_modules/ext_module_qvm.py*`, `_states/ext_state_qvm.py*`, and `tests-salt-call`, `init.sls`, `init.top` under `/srv/formulas/test/qvm-formula/qvm/`. Bump `Requires: python3-qubesadmin >= ...` when relying on new `qubesadmin` APIs (`a37ebdf9`).
- Versions: `version` (`4.4.0`) and `FORMULA` (`version:`) are bumped only by `marmarek` (`763d186`, `6f4eae2`). Do not bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 23 raw commits; excluding 1 Codex-assisted commit (`facec4b5`, PR #41) leaves 22 human commits (8 version bumps, 14 code/docs/CI; 3 merges). Authors: Marek Marczykowski-Górecki (14), Corey Ford (3), Ben Grande (1), Piotr Bartman-Szwarc (1), Randy (1), Rohit Yadav (1), deeplow (1).
- Subject length: median 28.0 chars, p90 54.1, max 67 (non-version: median 39.0, p90 62.0). 0/22 end with a period.
- Prefixes: 2/22 (9.1%) prefixed (`qvm.prefs:`, `ci:`); most are plain capitalized imperatives (`Add qube pref 'devices_denied'`, `Consistently use "new" PCI device identifiers`, `Slow deprecation of Transient state`).
- Bodies & trailers: 10/22 (45.5%) have bodies; issue refs use `Fixes QubesOS/qubes-issues#N` (2), bare `QubesOS/qubes-issues#N` (3), `For:` (1), `Requires:` (1). 0 `Signed-off-by`; 23/23 GPG-signed; median 1 file/commit (p90 2.0).

## 6. PR descriptions

- Human merged PRs (`n=36`; 2 excluded: `faycalbaklouti` #43, AI-assisted #41): median **3.0** visible words, p75 **28.2**, p90 **55.0**, max 239; 11/36 empty (non-empty median **19**, p75 **32.0**).
- Structure: 0/36 use `<details>` folds, 1/36 uses headings/bullets/code blocks; 14/36 link an issue (5 with `Fixes`), 3/36 mention testing. Contributors either leave the body empty/short when the commit message explains it, or give 1–3 plain sentences + `Fixes`/`Resolves`/`For:` link.
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/34 (28w, `marmarek`): *"assign() raises DeviceAlreadyAssigned exception, not DeviceAlreadyAttached."* + 1 sentence on skipping unchanged re-assignments.
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/35 (12w, `coyotebush`): *"Other prefs can already be referred to in either kebab-case or snake_case"*
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/40 (19w, `ben-grande`): 1 sentence on depending on `core-admin-client` choices + `For:` and `Requires:` links.
- Closed-unmerged (`n=4`): wrong owning layer (#39 belonged in `qubes-mgmt-salt-base` `Status._finalize()`), abandoned large parser refactor (#10), partially cherry-picked (#7), and obsolete Travis tweak (#12).

## 7. What reviewers ask for

Primary reviewers: `marmarek` (58 comments/reviews), `ben-grande` (3). Recurring themes:
- **Owning layer (`qubes-mgmt-salt-base` vs `dom0-qvm`):** fix shared status bugs in `qubes-mgmt-salt-base` — *"I don't think this is correct place, the issue seems to be in the `Status._finalize()` function"* (https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/39); prefer `qubesadmin` API over shelling out to `qvm-*` (https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/10).
- **Safe defaults & device matching:** never enable unsafe defaults — *"Adding 'no-strict-reset' by default for every PCI device definitely is not a good idea"* (https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/11); compare device backend as well as port, handle missing device-class addons via `try`/`except`, and emit clear parse errors on malformed `type:backend:id` specs (#11).
- **Avoid redundant actions & `print`:** check existing actions (`default` vs adding `unset`, https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/9); *"Avoid direct `print` - use proper logging"* (https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/2); keep multiple small fixes in separate commits (*"Multple small changes in one PR is fine, but please keep them in separate commits"*, https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/7).
- **Rejection signals:** patching symptoms in `_states/ext_state_qvm.py` when `qubes-mgmt-salt-base` owns the bug (#39), or sweeping refactors of `_QVMBase` parsers without clear compatibility (#10).

## 8. Avoid

- Do not assume `.pylintrc` exists here (unlike `qubes-mgmt-salt-base`, this repo has none) and do not run `black` over existing files.
- Do not add a new option to `ext_module_qvm.py` without preserving backwards-compatible aliases and updating `README.rst` / inline docstrings (`facec4b5`, `778eef34`).
- Do not break `test=True` dry-run semantics (never mutate VM prefs/tags/firewall when `__opts__['test']` is true).
- Do not edit stale `debian.dom0/` files or bump `version`/`FORMULA` in PRs.

## 9. Sources

- Commit read: `763d186277bb74a7e5d1c6bcfbf1e7ca39400591` (`main`, https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/commit/763d186277bb74a7e5d1c6bcfbf1e7ca39400591).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`devel/gitlab-{base,host}.yml`, commit `47b178b862`).
