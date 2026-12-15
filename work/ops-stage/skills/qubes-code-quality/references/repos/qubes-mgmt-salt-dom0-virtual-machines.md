# qubes-mgmt-salt-dom0-virtual-machines

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Salt, packaging (spec, Debian, Makefile) |
| Test | `sudo qubesctl --dom0-only state.sls qvm.<state> test=True`, then without `test=True`, in a scratch dom0 |
| Lint | none in CI |
| Reuse | `qvm/template-gui.jinja` (`gui_common`) and the existing state files |
| Fixtures | none (openQA covers install-time states) |

## 1. What it is

Dom0 Salt formula that installs default templates and creates/configures Qubes OS system and user qubes (`sys-net`, `sys-firewall`, `sys-usb`, `sys-whonix`, `anon-whonix`, `sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`, `sys-audio`, `default-dispvm`, `default-mgmt-dvm`, `work`, `personal`, `untrusted`, `vault`) plus their qrexec policies and pillar toggles. Pure Salt SLS/top/Jinja — zero Python files.

## 2. Code style

- Languages: Salt YAML/SLS/top and Jinja2 macros only (79 YAML/SLS/top files, 1,814 lines; 3 `.jinja` templates: `qvm/template.jinja`, `qvm/template-gui.jinja`, `qvm/whonix.jinja`; `etc/salt/minion.d/formula-virtual-machines.conf`).
- Formatting: no linter in CI or repo. 2-space YAML indentation in `qvm/*.sls` and `*.top` (`# -*- coding: utf-8 -*-` + `# vim: set syntax=yaml ts=2 sw=2 sts=2 et :` on 64/79 files; `pillar/qvm/disposable-*.sls` use 4 spaces), no leading `---`, p90 line length 58.7 (52 lines > 80, mostly qrexec policy tables in `template-gui.jinja`). Scalar values in `{% load_yaml as defaults -%}` blocks align in columns (`qvm/sys-net.sls:25-39`, `qvm/work.sls:24-30`).
- Reusable macros & state idioms:
  - Standard VM states import `load` from `qvm/template.jinja` (`:93-112`): define `{% load_yaml as defaults -%}` with `name`, `present`, `prefs`, `features`, `service`, `require`, then call `{{ load(defaults) }}`. `load()` merges `pillar.get('qvm', {})` overrides and skips existing VMs via `salt['qvm.check'](vm.name, 'missing').passed()` unless `force: true` is set (`qvm/template.jinja:104-112`).
  - GUI qubes (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`) reuse `{% from "qvm/template-gui.jinja" import gui_common -%}` to write `/etc/qubes/policy.d/50-gui-{{ vmname }}.policy` and `admin-local-rwx`/`admin-global-*` includes (`qvm/template-gui.jinja:9-84`).
  - Whonix states import `whonix_version` and `whonix_repo` from `qvm/whonix.jinja` (`qvm/anon-whonix.sls:22`).
  - Interpolate dynamic lists into YAML with the `|yaml` filter (e.g. `pcidevs: {{ usb_pcidevs|yaml }}` in `qvm/sys-usb.sls:62`, `qvm/sys-net.sls:39`).
  - Respect kernel cmdline exclusions such as `rd.qubes.dom0_usb` (`qvm/sys-usb.sls:21-29`) and keep qrexec policy filenames lowercase under `/etc/qubes/policy.d/` (`45-sys-gui-gpu.policy`, `50-config-input.policy`, `50-config-updates.policy`, `50-gui-*.policy`, `50-sys-audio.policy`).
  - Set `default-dispvm` only after setting `template_for_dispvms` (`73d2e963`), and set `video-model: none` plus disable `qubes-update-check` on memory-constrained service HVMs like `sys-net`/`sys-usb` (`qvm/sys-net.sls:41-50`, `afff123b`, `a882851f`).

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`). No automated unit tests or linters run in CI; end-to-end validation runs via Qubes openQA installer/initial-setup tests.
- Manual verification in a scratch dom0 (never run mutating states on a production dom0):
  ```sh
  sudo qubesctl --dom0-only state.show_sls qvm.<state>
  sudo qubesctl --dom0-only state.sls qvm.<state> test=True
  sudo qubesctl --dom0-only state.sls qvm.<state>
  ```

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM only (`rpm_spec/qubes-mgmt-salt-dom0-virtual-machines-dom0.spec.in`, requires `qubes-core-admin-addon-whonix`, `Conflicts: qubes-core-dom0 < 4.3.19`). `debian.dom0/` is legacy/unused (frozen at `3.0.0-1` from 2015).
- Build system: `Makefile` includes `Makefile.vars` (`FORMULA`: `formula-files: README.md LICENSE qvm`, `pillar-files: pillar/qvm`) and `Makefile.install`, plus `install-custom::` for `etc/salt/minion.d/formula-virtual-machines.conf`.
- Manifests: `rpm_spec/qubes-mgmt-salt-dom0-virtual-machines-dom0.spec.in:70-163` lists **every single** `.sls`, `.top`, and `.jinja` file by exact path (57 formula files + 26 pillar files, with `%config(noreplace)` on pillar `.sls`/`.top`). Any added or renamed state/pillar file MUST be added to `%files`.
- Versions: `version` (`4.4.0`) and `FORMULA` (`version:`) are bumped only by `marmarek` (`e0836d5`, `823040c`). Do not bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 55 commits (0 excluded; 23 version bumps, 32 state/pillar/packaging changes; 6 merges). Authors: Marek Marczykowski-Górecki (45), Rusty Bird (4), Ben Grande (3), Ali Mirjamali (1), Frédéric Pierret (1), jayesh v (1).
- Subject length: median 28 chars, p90 59.4, max 71 (non-version: median 45.5, p90 61.0). 0/55 end with a period.
- Prefixes: 3/55 (5.5%) prefixed (`template-gui:`, `ci:`, `rpm:`); overwhelming norm is plain capitalized imperatives (`Set video-model: none for sys-net and sys-usb`, `Increase sys-net memory to 400`, `Switch default template to F44`).
- Bodies & trailers: 27/55 (49.1%) have bodies; issue refs are very common — bare `QubesOS/qubes-issues#N` (16), `For:` (4, Ben Grande), `Fixes QubesOS/qubes-issues#N` / `Fixes:` (3). 0 `Signed-off-by`; 55/55 GPG-signed; median 2 files/commit (p90 4.2).

## 6. PR descriptions

- Human merged PRs (`n=86`; 1 excluded: `faycalbaklouti` #101): median **7.0** visible words, p75 **26.0**, p90 **44.5**, max 94; 14/86 empty (non-empty median **12.5**, p75 **28.2**).
- Structure: 0/86 use headings or `<details>` folds, 4/86 use bullets, 59/86 link `QubesOS/qubes-issues#N` (12 with `Fixes`, plus Ben Grande's `For: <url>`). Most PRs are 1–3 plain sentences stating why the default/policy changes, or just the issue reference.
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/99 (12w, `fepitre`): *"gui-daemon now asks with qubes.ClipboardPaste+text or +image."* + `QubesOS/qubes-issues#9833`.
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/91 (16w, `marmarek`): *"Those qubes are very memory constrained, and update check may use quite some memory, causing OOM."*
  - https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/89 (33w, `ben-grande`): 2 sentences explaining the 16 GB RAM preload failure + `Fixes:` URL.
- Closed-unmerged (`n=9`): overly broad Admin API policy (#73) or misdiagnosed policy warning (#75), undermined by `qubesd` overwriting the feature (#63), superseded by upstream/core changes (#88, #87, #48, #31), or wrong target branch (#13).

## 7. What reviewers ask for

Primary reviewers: `marmarek` (124 comments/reviews), `ben-grande` (10), `adrelanos` (9). Recurring requests:
- **Minimal qrexec/Admin API policies:** justify every added rule — *"What specifically fails if you don't allow it?"* (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/74); reject wildcards — *"This is very broad, and unnecessary"* (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/73); always include `target=dom0` on `admin.*` rules targeting other qubes (*"all `admin.*` calls need `target=dom0` parameter if not already targeting dom0"*, #74).
- **Safe RPM `%post` and configurable pillars:** guard `%post` migrations because *"User may not have sys-usb at all"* and initial installs have no VMs yet (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/76); keep new defaults pillar-configurable and gate `include:`/`require:` behind pillar flags (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/30, https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/77).
- **Owning-layer coordination & signing:** verify `qubesd` won't undo a state feature (*"won't work on its own. Because qubesd helpfully will remove the feature"*, https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/63); don't recreate files already packaged by `qubes-core-admin-client` (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/38); keep commits GPG-signed (#74).
- **Rejection signals:** broad `admin.vm.*` policies without concrete failure proof, unguarded `%post` assumptions about VM names, or non-existent Qubes properties/features in policies (#74).

## 8. Avoid

- Do not add a `.sls`, `.top`, or `.jinja` file without adding its exact path to `rpm_spec/qubes-mgmt-salt-dom0-virtual-machines-dom0.spec.in` `%files`.
- Do not interpolate Python lists directly into SLS YAML without `|yaml` (breaks rendering when lists are empty or contain colons).
- Do not overwrite existing user VMs unintentionally; use `qvm/template.jinja`'s `load(defaults)` unless `force: true` is specifically required.
- Do not write uppercase qrexec policy filenames under `/etc/qubes/policy.d/`.
- Do not edit stale `debian.dom0/` or bump `version`/`FORMULA` in PRs.

## 9. Sources

- Commit read: `e0836d5424d984fa4e3ba69509889efd44bb7dfe` (`main`, https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/commit/e0836d5424d984fa4e3ba69509889efd44bb7dfe).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`r4.3/gitlab-{base,host}.yml`, commit `47b178b862`).
