# qubes-dist-upgrade

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Shell |
| Test | none in CI; the openQA `release_upgrade` job is the real test |
| Lint | none in CI (`shellcheck qubes-dist-upgrade.sh scripts/*.sh` locally; 8 findings exist on `main`) |
| Reuse | `confirm()`, `update_prechecks()`, `shutdown_nonessential_vms()`, `boot_backup()`/`cleanup_boot_backup()`, `restore_rpmsave_policy()` and the trap `error_handler()`; release-specific code stays in its release script |
| Fixtures | none: openQA `release_upgrade` |

## 1. What it is

The in-place release upgrade tool for dom0 and templates: `qubes-dist-upgrade --releasever=4.3` (`qubes-dist-upgrade.sh`) checks the option and hands over to a per-release script, `scripts/qubes-dist-upgrade-r4.3.sh` (or `-r4.2.sh`), which runs the upgrade in stages, plus helpers copied into templates (`upgrade-template-standalone.sh`, `qubes-dist-upgrade-r4.3-vm.sh`) and two small Python helpers. It runs on the old release, before anything is upgraded: the `release4.2` branch is the same commit as `main` (`2e50777`), so the R4.3 upgrade script ships to R4.2 systems. A mistake here can leave a system unbootable, which is why the code makes `/boot` and root-volume backups and checks before each stage.

## 2. Code style

Read at `2e50777` (main, 14 Jun 2026).

- **Bash only** (`#!/bin/bash` or `#!/usr/bin/bash` in every script), 4-space indent, `set -e` (`qubes-dist-upgrade.sh:5`, `scripts/qubes-dist-upgrade-r4.3.sh:5`) and `set -x` when `VERBOSE>=2` or `DEBUG=1` (`qubes-dist-upgrade.sh:7-9`).
- **Layout**: functions first, separated from option parsing and the stages by `#---...---#` rulers (`qubes-dist-upgrade-r4.3.sh:14`, `:185`). Options are parsed with `getopt` long options (`:190`), and values are checked against an allow-list in `case` (`--releasever` accepts only `4.2|4.3`, `qubes-dist-upgrade.sh:46-50`).
- **Helpers to reuse**: `confirm()`, `update_prechecks()`, `shutdown_nonessential_vms()`, `boot_backup()`/`cleanup_boot_backup()`, `restore_rpmsave_policy()`, and the trap `error_handler()` (`qubes-dist-upgrade-r4.3.sh:58-173`). A new safety step goes into this structure rather than inline code in a stage.
- **Errors stay visible**: "Hiding errors is bad practice" was the reason for a merged contributor fix ([#5](https://github.com/QubesOS/qubes-dist-upgrade/pull/5)); failures that should not stop the upgrade are made non-fatal on purpose and say why ([#22](https://github.com/QubesOS/qubes-dist-upgrade/pull/22)).
- **Release-specific code stays in its release script.** R4.3 work changes `-r4.3.sh` and its helpers; `-r4.2.sh` (the upgrade from 4.1) is left alone unless the fix is for that upgrade. When the same check exists in the dispatcher and the release script, change both ([#19](https://github.com/QubesOS/qubes-dist-upgrade/pull/19)).

## 3. Tests and CI

CI only builds the dom0 RPM for R4.2 and R4.3 (`.gitlab-ci.yml` includes the r4.2 and r4.3 `gitlab-base.yml`/`gitlab-host.yml`). No shellcheck job runs; `shellcheck qubes-dist-upgrade.sh scripts/*.sh` (0.11.0) reports 8 existing findings on `2e50777` (SC2086, SC2048), so run it on your change and add none.

The real test is an upgrade: openQA runs a `release_upgrade` job, and marmarek reviews from its results ("This doesn't work" with the openQA link, [#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15)). Run the stages you touched on an installed R4.2 system and say which stages and templates were covered. Stage limits matter: after stage 3 no new qrexec service works, so plugging a USB input device back in fails ([#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15)).

## 4. Packaging

`qubes-dist-upgrade.spec.in` installs each script with its own `install -D` line and lists it in `%files`; a new helper needs both. Runtime tools go into `Requires` (`lvm2`, `xinput`, added by [#20](https://github.com/QubesOS/qubes-dist-upgrade/pull/20) and [#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15)) and must exist on the release being upgraded from. `%changelog` is `@CHANGELOG@` (`spec.in:40-41`). `version` is bumped only by marmarek (all 6 `version` commits since Dec 2024).

## 5. Commits

`git log --since=2024-12-14 --no-merges`: 36 commits, 35 after leaving out one from an AI-generated PR (authored `anon <@>`). marmarek wrote 28, Jordan Mynes 3, Yanase Yuki 3, Ben Grande 1.

| Measure | Value |
|---|---|
| Subject length, median / p90 | 34 / 58 |
| Prefix | 2 of 35 (`rpm:`, `CI:`); subjects are capitalised imperative sentences (25 of 33 unprefixed): `Make preset-all failure non-fatal`, `Skip templates without qrexec` |
| Body | 49 %; 3 lines median, wrapped at 72 |
| Issue reference | 15 of 35: `Fixes QubesOS/qubes-issues#N` 8, bare `QubesOS/qubes-issues#N` 7; `For: <URL>` from ben |
| Size | 1 file and 4 lines median, p90 33 lines |
| Signed (OpenPGP) | 35 of 35 |

marmarek's own work comes as multi-commit PRs whose commits carry the explanation (median 4.5 commits per core-team PR), for example `e70bd4f` "Hide confusing 'Script done' message" with a two-line body and `Reported by @deeplow`. Counterexamples that were merged anyway: GitHub's default web-editor subject `Update qubes-dist-upgrade-r4.3.sh`, and the `anon <@>` author identity.

## 6. PR descriptions

All 26 PRs (Jan 2021 to Dec 2026): 24 merged human PRs, 1 AI-generated, 1 ours (open). None was closed unmerged.

| Merged human PRs | n | Visible words median | p75 | p90 |
|---|---|---|---|---|
| All | 24 | 13 | 22 | 42 |
| Created since 14 Dec 2024 | 9 | 20 | 24 | 25 |
| marmarek and other core team | 18 | 5 | 17 | 25 |
| Other contributors | 6 | 22 | 43 | 54 |

No PR has a heading or fold; one contributor showed the exact error in a code block ([#18](https://github.com/QubesOS/qubes-dist-upgrade/pull/18)). Core-team PRs often only point to the commits ("See individual commits for details.", [#6](https://github.com/QubesOS/qubes-dist-upgrade/pull/6), [#7](https://github.com/QubesOS/qubes-dist-upgrade/pull/7)) and list the issues they fix ([#23](https://github.com/QubesOS/qubes-dist-upgrade/pull/23)). Our open PR has 629 visible words with a heading, code block and fold. Examples:
- [#25](https://github.com/QubesOS/qubes-dist-upgrade/pull/25) (marmarek): the confusion and its cause, the message "may suggest all went well, while the actual success / failure message is earlier", and who reported it.
- [#22](https://github.com/QubesOS/qubes-dist-upgrade/pull/22) (marmarek): why a failure becomes non-fatal, "While not ideal, it isn't the reason to block further update."
- [#18](https://github.com/QubesOS/qubes-dist-upgrade/pull/18) (contributor): the failing command and its exact error, then the one-line fix.

## 7. What reviewers ask for

Reviewers: marmarek (18 reviews and comments), Frédéric Pierret (5).

- **Same check, every place**: "There is also a similar check in the main script, also covering --help option." ([#19](https://github.com/QubesOS/qubes-dist-upgrade/pull/19))
- **Works in the real upgrade, per stage**: openQA results and stage constraints decide ([#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15), [#11](https://github.com/QubesOS/qubes-dist-upgrade/pull/11)).
- **Simplest shell**: "just the `grep -q` line? the if+true+false part is redundant"; correct array building for options such as `--exclude` ([#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15)).
- **Honour unattended runs**: with `--assumeyes`, pass the matching force option too ([#11](https://github.com/QubesOS/qubes-dist-upgrade/pull/11)).
- **Dependencies declared in the spec** ([#15](https://github.com/QubesOS/qubes-dist-upgrade/pull/15), [#20](https://github.com/QubesOS/qubes-dist-upgrade/pull/20)).

No PR here was rejected; the risk signal is an openQA `release_upgrade` failure.

## 8. Avoid

- Hiding errors (`2>/dev/null`, `|| true`) on commands whose failure the user must see.
- Changing the R4.2 script for R4.3 work, or adding dependencies the old release lacks.
- Skipping the backups or safety checks before a stage, or making a stage depend on qrexec services after stage 3.
- Web-editor commit subjects, `anon` identities, bumping `version`.
- Long descriptions: core-team PRs here average one sentence; contributors about 20-50 words.

## 9. Sources

- Code and history: https://github.com/QubesOS/qubes-dist-upgrade at `2e5077735aaba6dd9bdceba331f6406ff14805f5` (`main` and `release4.2`).
- shellcheck 0.11.0 on `2e50777` (not a CI job).
