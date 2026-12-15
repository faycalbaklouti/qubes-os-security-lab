# qubes-mgmt-salt-base

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Python |
| Test | none in CI; `sudo qubesctl saltutil.clear_cache && sudo qubesctl saltutil.sync_all refresh=true`, then the state |
| Lint | none in CI (`pylint --rcfile=.pylintrc _grains _modules _pillar _states _utils` locally) |
| Reuse | `ModuleBase.run()` in `_modules/module_utils.py`, `Status`, `coerce_to_list` |
| Fixtures | none |

## 1. What it is

Shared Salt extension modules, states, grains, ext_pillar plugins, and Python utilities installed on both dom0 and Salt-managed VMs (`/srv/salt/_{grains,modules,pillar,states,utils}/`). It provides `ModuleBase`, `ArgumentParser`, and `Status` (the base layer imported by `qubes-mgmt-salt-dom0-qvm`), Qubes-aware grains (`pci_devs`, `boot_mode`, `whonix`, `redefined_dom0_grains`), and `qvm_{prefs,features,tags}` external pillars.

## 2. Code style

- Languages: Python 3 (15 files, 1,500 lines), one 5-line Salt config (`etc/salt/minion.d/qubes_ext_pillar.conf`), and `debian/qubes-mgmt-salt-base.postinst`.
- Formatting: `.pylintrc` (`max-line-length=80`, 4 spaces) is present in the repo, though CI does not run it. Code is strictly <= 80 columns (only 3 lines at 81 chars, 0 > 88), single quotes throughout (255 single vs 9 double), `.format()` (17 vs 0 f-strings), zero type annotations (0/67 functions).
- File conventions: two clear layers — older Salt framework files (`_modules/module_utils.py`, `_utils/qubes_utils.py`, `_states/*.py`) open with `# -*- coding: utf-8 -*-`, `# vim: set ts=4 sw=4 sts=4 et :`, `:maintainer:` RST header, and `from __future__ import absolute_import`; newer ext_pillars (`_pillar/qvm_features.py`, `_pillar/qvm_tags.py`) use `#!/usr/bin/python3`, `# -*- coding: utf-8 -*-`, and `# SPDX-License-Identifier: GPL-2.0-or-later`.
- Salt plugin patterns:
  - Gate `qubesadmin`-dependent plugins with `try: import qubesadmin ... except ImportError: admin_available = False` and `def __virtual__(): return admin_available` (`_pillar/qvm_prefs.py:24-33`, `_pillar/qvm_features.py:11-19`).
  - Use `qubesadmin.Qubes()` API directly instead of shelling out to `lspci` or `qvm-*` (`_grains/pci_devs.py:8-25`, commit `56e81482`).
- Errors & logging: raise `salt.exceptions.SaltInvocationError` or `CommandExecutionError` (`_modules/module_utils.py:144, 282`); return `{}` from `ext_pillar()` on `KeyError` (`_pillar/qvm_prefs.py:39-40`).
- Untrusted input & trust boundary:
  - **Pillar confidentiality (`_pillar/qvm_prefs.py:59`, `_pillar/qvm_features.py:29-30`):** everything returned by `ext_pillar` is rendered and sent to the target VM by `qubessalt.ManageVM.prepare_salt_config_for_vm()`. Expose only properties/features the target VM is allowed to learn (`qvm_features.py` restricts strictly to `vm-config.*` and `service.*`).
  - Reuse `ModuleBase.run()` (`_modules/module_utils.py:201-235`, which quotes list commands with `shlex.quote`, runs as the first `qubes` group member, and respects `__opts__['test']`) and `Status` / `coerce_to_list` / `coerce_to_string` (`_utils/qubes_utils.py`).

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml` — note VM builds are configured in `.qubesbuilder` but not included in `.gitlab-ci.yml`). No automated test suite or linter job.
- Manual checks:
  ```sh
  pylint --rcfile=.pylintrc _grains _modules _pillar _states _utils
  ```
- Live dom0 verification (required after modifying any `_grains`/`_modules`/`_pillar`/`_states`/`_utils` file):
  ```sh
  sudo qubesctl saltutil.clear_cache
  sudo qubesctl saltutil.sync_all refresh=true
  sudo qubesctl --dom0-only grains.items
  sudo qubesctl --dom0-only --id=<vm> pillar.items
  ```

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM, VM RPM (`rpm_spec/qubes-mgmt-salt-base.spec.in`), VM Deb (`debian/`).
- Build system: `Makefile` includes `Makefile.vars` (generated from `FORMULA` by `qubes-mgmt-salt/yaml-dumper`) and `Makefile.install`, plus `install-custom::` for `etc/salt/minion.d/qubes_ext_pillar.conf`.
- Manifests: `rpm_spec/qubes-mgmt-salt-base.spec.in:40-62` lists every `.py*` file explicitly under `/srv/salt/_{grains,modules,states,utils,pillar}/`. Any new Python module must be listed in `%files` (and its top-level directory in `FORMULA` `formula-files:` if new). `%post` runs `qubesctl saltutil.clear_cache` and `saltutil.sync_all refresh=true`.
- Versions: `version` (`4.3.2`), `FORMULA` (`version:`), and `debian/changelog` are bumped only by `marmarek` (`1e7a340`, `ee0bd32`). Do not bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 4 commits (0 excluded; 2 version bumps, 2 code changes; 0 merges), all by Marek Marczykowski-Górecki. All-time: 111 non-merge commits.
- Subject length: recent median 26.0, p90 48.1, max 52 (non-version: median 45.5, p90 50.7: `Fix reporting error status for multi-command actions`, `Use new devices API to list PCI devices`). 0/4 end with a period; 0/4 prefixed.
- Bodies & trailers: 2/2 non-version commits include a 2–3 line why-body and `Fixes QubesOS/qubes-issues#N` or `QubesOS/qubes-issues#N`. 4/4 GPG-signed; median 2.0 files/commit.

## 6. PR descriptions

- Human merged PRs (`n=19`; 0 excluded): median **3** visible words, p75 **9.0**, p90 **23.6**, max 68; 7/19 empty (non-empty median **6.5**, p75 **15.5**).
- Structure: 0/19 use headings, bullets, or `<details>` folds; 9/19 link `QubesOS/qubes-issues#N` (3 with `Fixes`). Maintainers typically paste the short commit body (1–3 sentences) and an issue link.
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt-base/pull/19 (23w, `marmarek`): *"Ask qubesd instead of parsing lspci output. This is necessary for path-based PCI identifiers"*
  - https://github.com/QubesOS/qubes-mgmt-salt-base/pull/20 (68w, `marmarek`): 2 short paragraphs explaining `status_mode=last` multi-command error reporting + `Fixes QubesOS/qubes-issues#10752`.
  - https://github.com/QubesOS/qubes-mgmt-salt-base/pull/17 (13w, `ben-grande`): origin repo link + `qubes-devel` thread link.
- Closed-unmerged (`n=1`): #5 (abandoned multi-year WIP refactor paired with `dom0-qvm#10`).

## 7. What reviewers ask for

Primary reviewer: `marmarek` (18 comments/reviews). Recurring requests:
- **Pillar confidentiality boundary:** scrutinize every property or feature exposed to VMs via `_pillar/` — *"Including them in pillar means the VM will indirectly learn them"* and *"Definitely `vm-config.*` and `service.*` are safe"* (https://github.com/QubesOS/qubes-mgmt-salt-base/pull/17).
- **Defensive lookup for missing domains:** never let `ext_pillar` crash on unknown `minion_id` — *"This will throw KeyError instead of returning None for invalid domain - needs try/except"* (https://github.com/QubesOS/qubes-mgmt-salt-base/pull/2).
- **Multi-version compatibility:** support current and older Salt/Qubes releases or scope explicitly to the next release — *"Either make it work with both versions (handle `AttributeError`?) or mark the PR as for R4.1 only"* (https://github.com/QubesOS/qubes-mgmt-salt-base/pull/4).
- **Rejection signals:** exposing unrestricted VM features or dom0 secrets in `_pillar/`, unhandled `KeyError` in `ext_pillar`, or uncoordinated breaking changes to `ModuleBase`/`Status`.

## 8. Avoid

- Do not expose sensitive dom0/cross-VM properties in `_pillar/*.py` — pillar data for `minion_id` is copied into that VM's management disposable.
- Do not add a new module/grain/pillar file without adding its path to `rpm_spec/qubes-mgmt-salt-base.spec.in` `%files`.
- Do not break `ModuleBase` or `Status` signatures without checking `qubes-mgmt-salt-dom0-qvm` (its primary consumer).
- Do not run `black` (single-quoted legacy style, <= 80 cols) or bump `version`/`FORMULA`/`debian/changelog`.

## 9. Sources

- Commit read: `1e7a3401260365e2943b072875a7d4ef9e3d8252` (`main`, https://github.com/QubesOS/qubes-mgmt-salt-base/commit/1e7a3401260365e2943b072875a7d4ef9e3d8252).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`r4.3/gitlab-{base,host}.yml`, commit `47b178b862`).
