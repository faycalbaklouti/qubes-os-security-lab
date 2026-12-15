# qubes-mgmt-salt-base-config

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Salt, packaging (spec, Debian, Makefile) |
| Test | `sudo qubesctl --dom0-only state.sls qubes.directories test=True` in a scratch dom0 (CI targets R4.1/R4.2) |
| Lint | none in CI |
| Reuse | `pillar/vmtype.jinja` |
| Fixtures | none |

## 1. What it is

Small, low-churn Salt formula providing the base `/srv/*` and `/srv/user_*` directory-permission states (`qubes.directories`, `qubes.user-dirs`), starter user top/pillar/locale templates, and the `pillar/vmtype.jinja` helper. It shares the `qubes-mgmt-salt` formula build system documented in the [family guide](../families/management.md).

## 2. Code style

- Languages: Salt SLS/top YAML and Jinja only (8 YAML/SLS/top files, 271 lines; 1 Jinja file `pillar/vmtype.jinja`; 0 Python files; `debian/qubes-mgmt-salt-base-config.postinst`).
- Formatting: 2-space indentation in YAML/SLS (`# -*- coding: utf-8 -*-` + `# vim: set syntax=yaml ts=2 sw=2 sts=2 et :` on 6/8 files), no leading `---`, all lines <= 79 chars (max 79, 0 > 80).
- State conventions (`qubes/directories.sls`, `qubes/user-dirs.sls`):
  - Open each `.sls` with a `##` banner documenting the state name, managed paths, and `qubesctl state.sls ...` invocation.
  - Use explicit unique state IDs (`directory_srv_salt`, `directory_srv_pillar`) with `- name:` rather than bare path IDs to avoid state-ID collisions (`qubes/directories.sls:21-26`).
  - Enforce restrictive permissions on `/srv/{pillar,salt,reactor,formulas,spm}` and `/srv/user_*`: `user: root`, `group: root`, `dir_mode: 750`, `file_mode: 640`, `recurse: [user, group, mode]` (`qubes/directories.sls:27-36`, `qubes/user-dirs.sls:26-35`).
  - `.top` drop-ins target `'dom0'` with `- match: nodegroup` under `base:` (`qubes/directories.top:4-7`).
  - Jinja helper `pillar/vmtype.jinja` uses `{%- ... %}` whitespace-stripped blocks and sets `vmtype` (`'dom0'` vs `'vm'`) from `grains['id']|lower`.
- Untrusted input / security boundary: state runs as root in dom0 and manages ownership/permissions of Salt roots; preserve `750`/`640` `root:root` modes and `replace: False` on user-owned files (`qubes/user-dirs.sls`) so upgrades never overwrite user states.

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only, still referencing `r4.1` and `r4.2` templates (`gitlab-base.yml`, `gitlab-dom0.yml`/`gitlab-host.yml`; not yet updated to `r4.3`). No linter or test job in CI.
- Manual verification in a scratch dom0:
  ```sh
  sudo qubesctl --dom0-only state.sls qubes.directories test=True
  sudo qubesctl --dom0-only state.sls qubes.user-dirs test=True
  sudo qubesctl --dom0-only state.sls qubes.directories
  ```

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM, VM RPM (`rpm_spec/qubes-mgmt-salt-base-config.spec.in`), VM Deb (`debian/`).
- Build system: `Makefile` includes generated `Makefile.vars` (from `FORMULA`, which sets `formula-files: qubes`, `pillar-files: pillar`, `state-tops: base: enable: [qubes.directories, qubes.user-dirs]`) and `Makefile.install` from `qubes-mgmt-salt`.
- Manifests: `rpm_spec/qubes-mgmt-salt-base-config.spec.in:43-55` lists every single `.sls`, `.top`, and `.jinja` file explicitly under `/srv/salt/qubes/` and `/srv/pillar/vmtype.jinja`. Any added or renamed file must be updated in `%files`.
- Versions: `version` (`4.1.2`), `FORMULA` (`version:`), and `debian/changelog` are bumped only by `marmarek` (`b3d2837`, `b804ca0`). Do not bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has **0 commits** (HEAD `24f61088` is from 2024-10-06).
- All-time context (62 non-merge commits): authors Marek Marczykowski-Górecki (35), Jason Mehring (13), Frédéric Pierret (11), Markus Bach (2). Subject length median 32.0, p90 65.0; 27/62 prefixed historically (`rpm:` 8, `travis:` 6, `ext_config:` 3, `spec:` 1); recent non-packaging fixes are short plain imperatives (`fix typo in top.sls`, `remove duplicate word in user-dirs.sls`).

## 6. PR descriptions

- Human merged PRs (`n=11`; 0 excluded): median **0** visible words, p75 **3.0**, max 6; 6/11 empty (non-empty median **3**). 0/11 use headings, bullets, or `<details>` folds; 3/11 cite an issue number only.
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt-base-config/pull/12 (6w, `dingensundso`): *"This fixes some typos in comments."*
  - https://github.com/QubesOS/qubes-mgmt-salt-base-config/pull/9 (6w, `fepitre`): *"We don't need Travis CI anymore."*
  - https://github.com/QubesOS/qubes-mgmt-salt-base-config/pull/8 (3w, `fepitre`): `QubesOS/qubes-issues#6568`.
- Closed-unmerged (`n=2`): #11 and #13 (`DemiMarie`) both tried to work around empty-top errors by permanently enabling `qubes.user-dirs` here; `marmarek` closed both because the real fix belonged in `qubes-mgmt-salt#42`.

## 7. What reviewers ask for

Primary reviewer: `marmarek` (11 comments/reviews). Recurring themes:
- **Owning layer (`qubes-mgmt-salt` vs `base-config`):** do not patch around Salt runner/top bugs by enabling default states here — *"The actual fix is at https://github.com/QubesOS/qubes-mgmt-salt/pull/42"* (https://github.com/QubesOS/qubes-mgmt-salt-base-config/pull/11) and *"This just enables `qubes.user-dirs` formula (permanently)"* (https://github.com/QubesOS/qubes-mgmt-salt-base-config/pull/13).
- **Minimal churn:** 9/11 merged PRs are infrastructure/packaging maintenance by `fepitre`; non-packaging PRs are rare and tiny (typo fixes).
- **Rejection signals:** altering default enabled states (`qubes.user-dirs`) to mask a bug owned by `qubes-mgmt-salt` or `qubes-mgmt-salt-base-topd`.

## 8. Avoid

- Do not loosen `/srv/*` permissions from `dir_mode: 750` / `file_mode: 640` or drop `replace: False` on user-editable starter files.
- Do not add or rename `.sls`/`.top`/`.jinja` files without updating `rpm_spec/qubes-mgmt-salt-base-config.spec.in` `%files`.
- Do not open churn PRs on this dormant repo (0 commits since Oct 2024) without a real user-reported bug.
- Do not bump `version`, `FORMULA` version, or `debian/changelog` in PRs.

## 9. Sources

- Commit read: `24f6108842484faa0dd5b0e71c35b57a26d336f7` (`main`, https://github.com/QubesOS/qubes-mgmt-salt-base-config/commit/24f6108842484faa0dd5b0e71c35b57a26d336f7).
- Shared family guide: the [family guide](../families/management.md).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`r4.2/gitlab-{base,host}.yml`, commit `47b178b862`).
