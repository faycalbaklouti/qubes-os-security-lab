# Family: management

Management Repositories Family Guide (Salt and Ansible).

Covers all nine Qubes OS management repositories: `qubes-ansible`, `qubes-ansible-collections`, `qubes-mgmt-salt`, `qubes-mgmt-salt-base`, `qubes-mgmt-salt-base-config`, `qubes-mgmt-salt-base-topd`, `qubes-mgmt-salt-dom0-qvm`, `qubes-mgmt-salt-dom0-update`, and `qubes-mgmt-salt-dom0-virtual-machines`.

| Repository | Test | Guide |
|---|---|---|
| qubes-ansible | `pytest -vvv tests/qubes/` in dom0 or the management qube (CI wraps it in `coverage run`) | [repos/qubes-ansible.md](../repos/qubes-ansible.md) |
| qubes-ansible-collections | `sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci`, then `tests/cleanup.yml` | [repos/qubes-ansible-collections.md](../repos/qubes-ansible-collections.md) |
| qubes-mgmt-salt | none in CI; `sudo qubesctl --show-output state.sls <state> test=True` in a scratch dom0 | [repos/qubes-mgmt-salt.md](../repos/qubes-mgmt-salt.md) |
| qubes-mgmt-salt-base | none in CI; `sudo qubesctl saltutil.clear_cache && sudo qubesctl saltutil.sync_all refresh=true`, then the state | [repos/qubes-mgmt-salt-base.md](../repos/qubes-mgmt-salt-base.md) |
| qubes-mgmt-salt-base-config | `sudo qubesctl --dom0-only state.sls qubes.directories test=True` in a scratch dom0 (CI targets R4.1/R4.2) | [repos/qubes-mgmt-salt-base-config.md](../repos/qubes-mgmt-salt-base-config.md) |
| qubes-mgmt-salt-base-topd | clear the cache and `sync_all`, then `sudo qubesctl --dom0-only top.status` and `top.enabled` | [repos/qubes-mgmt-salt-base-topd.md](../repos/qubes-mgmt-salt-base-topd.md) |
| qubes-mgmt-salt-dom0-qvm | `tests/tests-salt-call`; `sudo qubesctl --dom0-only state.single qvm.prefs <test-vm> memory=500 test=True` | [repos/qubes-mgmt-salt-dom0-qvm.md](../repos/qubes-mgmt-salt-dom0-qvm.md) |
| qubes-mgmt-salt-dom0-update | clear the cache and `sync_all`, then `sudo qubesctl --dom0-only pkg.list_upgrades` | [repos/qubes-mgmt-salt-dom0-update.md](../repos/qubes-mgmt-salt-dom0-update.md) |
| qubes-mgmt-salt-dom0-virtual-machines | `sudo qubesctl --dom0-only state.sls qvm.<state> test=True`, then without `test=True`, in a scratch dom0 | [repos/qubes-mgmt-salt-dom0-virtual-machines.md](../repos/qubes-mgmt-salt-dom0-virtual-machines.md) |

## 1. What holds across this family

- **Trust boundary and disposable isolation:** both Salt (`qubesctl` / `qubessalt`) and Ansible (`qubes_proxy`) execute remote qube configuration inside an isolated, networkless `disp-mgmt-<vm>` disposable (name capped at 31 chars), granting temporary qrexec rules under `fcntl.lockf(LOCK_EX)` and tearing down policies and the disposable in `finally:`. Any stdout/stderr coming back from a managed qube or UpdateVM is untrusted and must be stripped of control characters before logging or printing (`filter_control_chars` in `qubes_proxy.py:94`, printable-ASCII strip in `qubessalt/__init__.py:180`, `_sanitize_output` + regex allowlists in `qubes_dom0_update.py:62-66, 186-201`).
- **Release ownership:** in all nine repos, only `marmarek` bumps `version`, `rel`, `FORMULA` (`version:`), and `debian/changelog` in dedicated release commits (`version X.Y.Z` for Salt, `version X.Y.Z-R` for Ansible). PRs must never bump version files, `FORMULA` versions, `galaxy.yml` versions, or changelogs.
- **Signing and commit hygiene:** commits are GPG-signed (`338/339` non-merge commits since 2024-12-14 carry a signature), almost never end subjects with a period (`1/336` human commits; 3 AI-assisted commits excluded), carry zero fixup commits, and do not add `Signed-off-by:` or `Co-authored-by:` tool trailers.
- **Terse, plain-prose PR descriptions:** across all 298 human-merged PRs in the nine repositories, median visible length is **8.0 words** (p75 **30.0**, non-empty median **17**; Salt `n=244`: median **6.0**, p75 **26.0**; Ansible `n=54`: median **26.5**, p75 **55.0**). Zero of 298 use `<details>` folds, and only 5/298 (1.7%) use Markdown headings.
- **Owning-layer discipline in reviews:** across 376 substantive human review items (`marmarek` accounts for 510 reviews/comments across the 9 repos, followed by `ben-grande` with 46), reviewers consistently send work to its owning package or layer — `qubes-mgmt-salt-base` instead of `dom0-qvm` (`dom0-qvm#39`), `qubes-mgmt-salt` instead of `base-config` (`base-config#11`, `#13`), `qubesd`/`qvm-template` instead of `qubes-ansible` workarounds (`qubes-ansible#35`, `#57`), and RPM packages/Ansible modules instead of ad-hoc playbook shell commands (`qubes-ansible-collections#1`, `#4`).
- **Qrexec policy conventions:** generated policy files under `/etc/qubes/policy.d/` and `/run/qubes/policy.d/` use lowercase filenames with numeric priority prefixes (`30-*`, `45-*`, `50-*`) and `0660`/`0664` `root:qubes` permissions.
- **No silent overwrites of user state:** Salt VM states skip existing VMs via `qvm/template.jinja` `load()` unless `force: true`; config edits use `file.replace` (`dom0-update`) or `replace: False` (`base-config`); Ansible deploy tests clone templates rather than mutating the base template (`tests/setup.yml`).

## 2. Where the repositories differ

| Dimension | `qubes-ansible` | `qubes-ansible-collections` | Core/base Salt (`salt`, `base`, `base-topd`, `dom0-qvm`) | `qubes-mgmt-salt-dom0-update` | Pure-SLS Salt (`base-config`, `dom0-virtual-machines`) |
|---|---|---|---|---|---|
| Languages | Python 3 + Bash | YAML/Ansible + Jinja2 | Python 3 + SLS/YAML + Bash | Forked Salt Python (`yumpkg.py`) + SLS + `sh`/`bash` | SLS/top YAML + Jinja2 only |
| CI linters | `black -l80` (`.lint`, no pylint) | `yamllint` (120 cols), `ansible-lint`, `shellcheck` | **None** (builds only) | **None** (builds only) | **None** (builds only) |
| CI tests | `pytest` + `coverage` in dom0 & `mgmtvm`, `antsibull-docs` `pages` | `ansible-playbook tests/test.yml` in Qubes 4.3 KVM | **None** (manual `qubesctl` / `tests/tests-salt-call`) | **None** (manual `qubesctl`) | **None** (manual `qubesctl` / openQA) |
| Python quotes & cols | Double quotes (`black -l80`) | N/A (YAML <= 120, leading `---`) | Single quotes, <= 80 cols (except `dom0-qvm` legacy lines) | Double quotes (upstream Salt style, `# QUBES-DOM0` markers) | N/A (2-space YAML, vim modeline, no `---`) |
| Error idiom | `module.fail_json()`, `QubesProxyError`, `qubesadmin.exc` | `ansible.builtin.assert` with `fail_msg` | `SaltInvocationError`, `CommandExecutionError`, `SaltRenderError`, `Status` | `CommandExecutionError`, `SaltInvocationError` | Salt state `require:` / `qvm.check` |
| Packaging | 2 RPM specs, `debian/`, `archlinux/` | 1 RPM spec (host+vm) | `FORMULA` + `Makefile.install`; explicit `%files`; `debian/` on VM-capable repos, unused `debian.dom0/` on `dom0-*` | Host RPM only (`FORMULA` + explicit `%files`); stale `debian.dom0/` | `base-config`: host+vm RPM + `debian/`; `dom0-virtual-machines`: host RPM only, 83 explicit `%files` |
| Subject prefixes | 30.7% lowercase (`tests:`, `ci:`, `proxy:`) | 71.0% lowercase (`ci:`, `split_ssh:`, `split_gpg:`) | 0–25% (plain capitalized imperatives dominate) | 12.5% (plain capitalized imperatives) | 5.5% in `dom0-virtual-machines` (plain capitalized imperatives) |
| PR words (med / p75, merged) | 29 / 57.5 (`n=51`) | 0 / 2.5 (`n=3`) | 3–12 / 9–44 (`n=115`) | 8.5 / 22.5 (`n=32`) | 0–7 / 3–26 (`n=97`) |
