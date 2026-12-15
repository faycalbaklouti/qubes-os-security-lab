# STYLE-SALT Coverage Summary

All nine management (Ansible and Salt) repositories are complete with code/CI/packaging inspection, git commit statistics (`--since=2024-12-14 --no-merges`, plus all-time baseline for dormant `qubes-mgmt-salt-base-config`), and GitHub PR/review dataset analysis. Zero datasets were missing.

## Repository Coverage

| Repository | HEAD Commit Read | Commits Since 2024-12-14 (Human / Excl) | PR Dataset (Merged / Closed / Open / Excl) | Guide |
|---|---|---|---|---|
| `qubes-ansible` | `81a852b5e8` | 199 / 0 | 51 / 7 / 1 / 0 | `repos/qubes-ansible.md` (87 lines) |
| `qubes-ansible-collections` | `71aa2456e2` | 31 / 0 | 3 / 0 / 1 / 0 | `repos/qubes-ansible-collections.md` (79 lines) |
| `qubes-mgmt-salt` | `f3619c8a66` | 8 / 2 | 45 / 2 / 0 / 3 | `repos/qubes-mgmt-salt.md` (76 lines) |
| `qubes-mgmt-salt-base` | `1e7a340126` | 4 / 0 | 19 / 1 / 0 / 0 | `repos/qubes-mgmt-salt-base.md` (77 lines) |
| `qubes-mgmt-salt-base-config` | `24f6108842` | 0 / 0 (62 all-time) | 11 / 2 / 0 / 0 | `repos/qubes-mgmt-salt-base-config.md` (69 lines) |
| `qubes-mgmt-salt-base-topd` | `2faac0e0b4` | 9 / 0 | 15 / 1 / 1 / 0 | `repos/qubes-mgmt-salt-base-topd.md` (77 lines) |
| `qubes-mgmt-salt-dom0-qvm` | `763d186277` | 22 / 1 | 36 / 4 / 1 / 2 | `repos/qubes-mgmt-salt-dom0-qvm.md` (74 lines) |
| `qubes-mgmt-salt-dom0-update` | `320420b88e` | 8 / 0 | 32 / 1 / 0 / 0 | `repos/qubes-mgmt-salt-dom0-update.md` (81 lines) |
| `qubes-mgmt-salt-dom0-virtual-machines` | `e0836d5424` | 55 / 0 | 86 / 9 / 5 / 1 | `repos/qubes-mgmt-salt-dom0-virtual-machines.md` (73 lines) |

## Missing Data

None. All 9 `STYLE-DATA-20261214/prs/<repo>.jsonl` files (with `.done` markers) were present and analyzed (298 human merged PRs, 27 closed-unmerged PRs, 9 open PRs, 6 excluded AI/self PRs, and 376 substantive human review items after bot filtering). `qubes-mgmt-salt-base-config` had 0 git commits since 2024-12-14 (HEAD 2024-10-06), so its commit section reports `0` for the window and includes its 62-commit all-time history as supplemental context.

## Key Corrections Proposed in `FAMILY.md`

1. `qubes-code-quality/references/repos.md` omitted 7 of the 9 repos (`qubes-ansible`, `qubes-ansible-collections`, and 5 Salt formula repos) and inaccurately stated `.pylintrc` exists for `qubes-mgmt-salt-dom0-qvm` (only `qubes-mgmt-salt` and `qubes-mgmt-salt-base` have `.pylintrc`, and CI runs zero linters on all 7 Salt repos).
2. `qubes-code-quality/SKILL.md` C2.2 needs to warn against running `black` on Salt repos (single-quoted legacy Python, plus upstream-Salt double-quoted `yumpkg.py` fork in `dom0-update`) while adding `yamllint` (120 cols) + `ansible-lint` for `qubes-ansible-collections` and `antsibull-docs` for `qubes-ansible`.
3. `qubes-code-quality/SKILL.md` C2.5 (`qubes.exc.*`) does not apply here; these repos use `qubesadmin.exc.*`, `salt.exceptions.*`, and Ansible `module.fail_json()` / `QubesProxyError`.
4. `qubes-code-quality/SKILL.md` C4.4 and C1.2 need Salt explicit `%files` / `FORMULA` / `saltutil.sync_all` rules, release-bump ownership (`marmarek` only), and concrete owning-layer boundaries (`salt-base` vs `dom0-qvm`, `mgmt-salt` vs `base-config`, RPMs vs `qubes-ansible-collections`, `qubesd` vs `dom0-virtual-machines`/`qubes-ansible`).
5. `qubes-description-quality/SKILL.md` D2.2's 150-word target / 250-word cap is 6–30x above human norms in this family (median 8.0 visible words across all 298 merged PRs: Salt 6.0, Ansible 26.5; 0/298 folds). `FAMILY.md` proposes a tighter 40–90 word target (150 cap) for management PRs and extending anti-narration rules to `README.md` edits (`qubes-ansible-collections#4`).

## Deliverables

- `repos/<repo>.md` (9 files, 69–87 lines each, all passing automated heading/quote/sanitization/line-ref checks)
- `FAMILY.md` (107 lines)
- `data/` (`code_metrics.json`, `git_commits.json`, `git_commits_summary.csv`, `packaging_ci_summary.csv`, `pr_summary.csv`, and 9 `prs_<repo>.json` files)
- `SUMMARY.md`
- `STATUS` (`done`)
