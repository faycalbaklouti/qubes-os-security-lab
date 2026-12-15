# tests-hw-setup

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Python, Salt |
| Test | applied to the test lab with salt-ssh (maintainer-run repository) |
| Lint | none in CI |
| Reuse | the helper scripts in `states/files/` that the openQA tests call |
| Fixtures | none |

Read at `7ea9ebe` (main, 2026-05-08). Commits: 80 since 2024-12-14 (79 by marmarek). PRs: 1 (2025-04), merged.

## 1. What it is

The salt-ssh configuration of the hardware test lab behind openqa.qubes-os.org: openQA workers that drive real laptops and desktops through KVM-over-IP boards (PiKVM, Rock 5B+, Orange Pi 5 Plus, Raspberry Pi 4), power and boot-mode control, serial consoles, a Wi-Fi access point for tests, and GitLab runners (`Saltfile`, `config/master`, `pillar/`, `states/*.sls`, helper scripts and patches in `states/files/`). `TODO.md` keeps the manual kernel steps for the PiKVM boards.

## 2. Code style

- Salt states in YAML with Jinja: state IDs are package groups, services or file paths; values come from the pillar with `salt['pillar.get']('hostapd:ap_name')`; templated files end in `.jinja` and are rendered with `template: jinja` and a `context` (`states/hostapd.sls`).
- Per-board states (`rpi4.sls`, `rock5bp.sls`, `opi5plus.sls`, `pikvm.sls`, `kvmd.sls`) and per-role states (`openqa-worker.sls`, `gitlab-runner.sls`, `gadget.sls`); examples for local values in `pillar/pillar-example.sls` and `states/top-example.sls`.
- Helper scripts in `states/files/` (`testbed-control`, `power-press`, `connect-serial-console`, `openqa-claim-wrap`) are what the openQA tests call; marmarek rewrote the test-control script in Python (his comment on the one PR).

## 3. Tests and CI

None. Changes are applied to the lab with salt-ssh (`Saltfile` sets `config_dir: ./config`) and checked on the hardware.

## 4. Packaging

None.

## 5. Commits

| Measure | Value (80 commits) |
|---|---|
| Subject length, median / p90 | 35.5 / 55 characters |
| Prefix | 14%: `gadget-control:` 4, `thor:` 2, `testbed-control:` 2; new test machines get one-line "Add <host>" commits |
| Body present | 66%, median 3 lines: the hardware reason ("Disk space on the worker has nothing to do with disk space on the SUT here.") |
| qubes-issues reference | 2.5% |
| Signed | 1.3% (this repository isn't fetched by the builder) |

## 6. PR descriptions

One PR: https://github.com/QubesOS/tests-hw-setup/pull/1 (46 words, a bullet list of how the help text was reordered). marmarek merged it after pushing his own pending changes.

## 7. What reviewers ask for

No review data beyond that PR. The repository mirrors one person's lab: changes are expected from its maintainer.

## 8. Avoid

- Outside PRs without talking to the maintainer first; the states encode a specific physical lab.
- Copying host names, addresses or credentials from pillar examples into public text.

## 9. Sources

- Code at `7ea9ebe`: `Saltfile`, `TODO.md`, `states/hostapd.sls`, `states/` listing, `pillar/` listing.
- Thread: https://github.com/QubesOS/tests-hw-setup/pull/1.
