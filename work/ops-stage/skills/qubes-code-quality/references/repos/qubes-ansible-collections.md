# qubes-ansible-collections

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | YAML (Ansible), Jinja2 |
| Test | `sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci`, then `tests/cleanup.yml` |
| Lint | `yamllint .`; `ansible-lint`; `shellcheck -x -e SC1117` on shell scripts |
| Reuse | `ansible.builtin.assert` with a clear `fail_msg` for every variable; `collections: [qubesos.setup]` with short role names |
| Fixtures | `tests/setup.yml`, `verify-<feature>.yml`, `cleanup.yml` |

## 1. What it is

The `qubesos.setup` Ansible collection of ready-to-use Qubes OS playbooks and roles, packaged as `qubes-ansible-setup`. It automates common multi-qube setups (`bind_dirs`, `qsvc`, `qubes_u2f`, `split_gpg`, `split_ssh`) on top of `qubes-ansible` (`qubesos.core` and `qubesos.security`).

## 2. Code style

- Languages: YAML/Ansible + Jinja2 templates only (38 YAML files, 2,272 lines; 0 Python files; two 4-line `#!/bin/sh` `.j2` templates under `roles/split_ssh/templates/`).
- Formatting: enforced by `.yamllint` and `.ansible-lint` in CI. Every YAML file begins with `---` (38/38), 2-space indentation, max line length **120** (`.yamllint:8`; 0 lines > 120), truthy values restricted to `true`/`false`/`yes`/`no` (`.yamllint:9-10`), `min-spaces-from-content: 1` for comments.
- FQCN & role rules (`.ansible-lint:3-18`):
  - Always use FQCNs for modules (`ansible.builtin.assert`, `ansible.builtin.file`, `ansible.builtin.template`, `qubesos.core.qube`, `qubesos.core.qube_facts`, `qubesos.core.qubes_dom0_update`).
  - **Exception for roles:** playbooks MUST declare `collections: [qubesos.setup]` and call short role names (`role: split_gpg`, `role: split_ssh`, `role: bind_dirs`), NOT FQCN role names, because `qubes_proxy` ships roles by basename to `disp-mgmt-*` disposables (`.ansible-lint:5-7`, `playbooks/split_gpg.yml:135-145`).
  - Skip list in `.ansible-lint`: `name[template]`, `fqcn[keyword]`, `var-naming[no-role-prefix]` (shared `qsvc_*` prefix), `galaxy[no-changelog]`, `package-latest`.
- Playbook architecture: follow the phased pattern in `playbooks/split_gpg.yml` and `playbooks/split_ssh.yml`: (1) validate inputs and build inventory groups on `localhost` (`connection: ansible.builtin.local`, `gather_facts: false`), (2) gather qube facts on `localhost` (`strategy: ansible.builtin.linear`, `any_errors_fatal: true`, `delegate_to: localhost`), (3) discover templates and assign `ansible_connection: qubesos.core.qubes`, (4) run template phase then AppVM phase (relying on default `qubes_proxy` strategy), (5) install dom0 policy (`mode: "0664"`, `owner: root`, `group: qubes`, under `/etc/qubes/policy.d/30-*.policy`), (6) shut down modified templates and qubes.
- Role structure: each role under `roles/<name>/` has `defaults/main.yml`, `meta/main.yml` (`min_ansible_version: "2.16"`, Fedora + Debian platforms, `GPL-2.0-or-later`), and `tasks/main.yml` dispatching via `ansible.builtin.import_tasks` on `*_phase` (`template`/`appvm`) and `*_role`.
- Input validation: validate every playbook and role variable up front with `ansible.builtin.assert` and a clear `fail_msg` (`roles/bind_dirs/tasks/main.yml:2-9`, `roles/qsvc_dom0/tasks/main.yml:2-9`, `playbooks/split_gpg.yml:8-37`). Validate names passed into policy/systemd units with an explicit regex allowlist, e.g. `item is match('^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$')` (`roles/split_ssh/tasks/main.yml:17-20`).

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): includes `common.yml`, `r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`.
- Lint jobs (overrides `.lint` script, plus `.shellcheck`):
  ```sh
  yamllint .
  ansible-lint
  git ls-files -z | xargs -0 file --mime-type | \
    awk -F': *' '$2 == "text/x-shellscript" && $1 !~ /\.(j2|tpl|jinja2?)$/ {print $1}' | \
    xargs -r shellcheck -x -e SC1117
  ```
- End-to-end deploy test (`r4.3:ansible-deploy`, KVM Qubes 4.3 VM with `TEST_TEMPLATE=fedora-44-xfce`):
  ```sh
  sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci
  sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
  ```
- Test layout (`tests/`): `setup.yml` clones the template (preserving the original) and creates prefixed throwaway qubes, `cleanup-mgmt-dispvms.yml` resets mgmt disposables between playbooks, `verify-<feature>.yml` asserts files/services/policies, and `cleanup.yml` tears down test qubes. New playbooks/roles should add a deploy step and a `tests/verify-*.yml` playbook wired into `tests/test.yml`.

## 4. Packaging

- Targets (`.qubesbuilder`): RPM only (`rpm_spec/qubes-ansible-setup.spec.in`, built for both `host` and `vm`); no `debian/` or `archlinux/` packaging.
- Manifests: `Makefile` runs `cp -a roles` and `cp -a playbooks` into `/usr/share/ansible/collections/ansible_collections/qubesos/setup/`, and the spec packages `%{collection_dir}/playbooks/` and `%{collection_dir}/roles/` wholesale. New files under `roles/` or `playbooks/` need no spec edits, but any new top-level non-collection file must be added to `galaxy.yml` `build_ignore`.
- Versions: `version` (`0.2.0`) and `rel` (`1`) are bumped only by `marmarek` (`7933bac`, `7c4dac0`). Do not bump `version`, `rel`, or `galaxy.yml` (`0.1.0`) in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 31 commits (entire repo history; 0 excluded; 2 version bumps; 1 merge). Authors: Frédéric Pierret (26), Marek Marczykowski-Górecki (4), Guillaume Chinal (1).
- Subject length: median 44 chars, p90 65.0, max 70 (non-version: median 47, p90 65.6). 0/31 end with a period.
- Prefixes: 22/31 (71.0%) use lowercase `area: summary` with lowercase after `: ` (only 1/22 capitalized after `: `). Top prefixes: `ci:` (7), `split_ssh:` (5), `split_gpg:` (3), plus `split_gpg/split_ssh:`, `qsvc:`, `doc:`, `review:`.
- Bodies & trailers: 6/31 (19.4%) have bodies; 1 issue ref (`QubesOS/qubes-issues#10703`); 0 trailers (`Signed-off-by` not used); 0 fixups; 31/31 GPG-signed. Median 2 files/commit (p90 14.0).

## 6. PR descriptions

- Human merged PRs (`n=3`, plus 1 open #4; 0 excluded): median **0** visible words, p75 **2.5**, max 5 (2/3 empty; #1 has 5 words). Maintainers rely on commit messages and inline review threads rather than long PR essays.
- Real examples:
  - https://github.com/QubesOS/qubes-ansible-collections/pull/1 (5w, `fepitre`): *"Setup bind-dirs, qsvc, split-ssh, split-gpg."*
  - https://github.com/QubesOS/qubes-ansible-collections/pull/3 (0w, `fepitre`): title + 9 granular commits (`split_ssh:`, `split_gpg:`, `ci:`).
  - https://github.com/QubesOS/qubes-ansible-collections/pull/2 (0w, `Guiiix`): title + 1 commit (`add: playbook to install qubes_ctap package`).
- Closed-unmerged (`n=0`): none yet in this young repository.

## 7. What reviewers ask for

Primary reviewers: `marmarek` (46 comments/reviews across 4 PRs), `ben-grande` (11). Recurring requests:
- **Minimal-template compatibility:** use `remote_user: root`, never `become: true` — *"`become: true` fails on templates without passwordless root (like minimal ones...)"* (https://github.com/QubesOS/qubes-ansible-collections/pull/2).
- **Use Qubes modules & upstream packages (owning layer):** call `qubesos.core.qube` instead of shelling out to `qvm-*` — *"Better use `services` from the `qubesos.core.qube` module, instead of manual qvm-service call"* (https://github.com/QubesOS/qubes-ansible-collections/pull/1, https://github.com/QubesOS/qubes-ansible-collections/pull/4); never import `qubes` outside `qubesd` — *"Importing `qubes` outside of `qubesd` is a bad idea"* (https://github.com/QubesOS/qubes-ansible-collections/pull/4); move default profile/autostart files into the owning RPM package instead of managing them from playbooks (https://github.com/QubesOS/qubes-ansible-collections/pull/1, https://github.com/QubesOS/qubes-ansible-collections/pull/4).
- **Qrexec policy & drop-in hygiene:** use `0664` on policy files (`ben-grande`), omit redundant final `deny` rules — *"Final deny isn't needed - if no earlier rule matches, the call will be denied"* (`marmarek`), prefer `@default` + `target=<vault>`, and drop `/rw/config/rc.local.d/*.rc` snippets instead of editing `rc.local` with block markers (https://github.com/QubesOS/qubes-ansible-collections/pull/1).
- **Docs & CI:** README describes final configured state, not step-by-step playbook mechanics (*"description should be about what gets configured (final state), not necessarily what steps are taken"*, https://github.com/QubesOS/qubes-ansible-collections/pull/4); keep `yamllint` and `r4.3:ansible-deploy` green (*"CI on main should stay green"*, https://github.com/QubesOS/qubes-ansible-collections/pull/2, https://github.com/QubesOS/qubes-ansible-collections/pull/3).

## 8. Avoid

- Do not use FQCN role names (`qubesos.setup.split_gpg`) in playbooks; `qubes_proxy` requires `collections: [qubesos.setup]` + short role names.
- Do not exceed 120 columns in YAML or omit leading `---` (fails `yamllint`).
- Do not run `gather_facts: true` by default on qubes or omit `any_errors_fatal: true` on fact-gathering plays.
- Do not leave templates or test qubes running after playbook completion; shut them down or restore initial state (`playbooks/qubes_u2f.yml:79-91`).
- Do not bump `version`, `rel`, or `galaxy.yml` in PRs.

## 9. Sources

- Commit read: `71aa2456e23875fcb8353af684811cb7d800d214` (`main`, https://github.com/QubesOS/qubes-ansible-collections/commit/71aa2456e23875fcb8353af684811cb7d800d214).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`common.yml`, `r4.3/gitlab-{base,host}.yml`, commit `47b178b862`).
