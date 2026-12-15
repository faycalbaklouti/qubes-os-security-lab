# qubes-trousers-changer

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Shell |
| Test | none; on hardware: identify, migrate, then seal and unseal |
| Lint | none in CI |
| Reuse | the `log()` and `hex()` helpers shared with `anti-evil-maid-lib` |
| Fixtures | none |

Part of the Anti Evil Maid family. The shared rules (shell style, commit series, review culture, hardware testing) are in `qubes-antievilmaid.md`; this file lists only what is specific to this repository.

## 1. What it is

A wrapper around the TPM service for portable AEM installations: a systemd drop-in for `tcsd` (`systemd/system/tcsd.service.d/trousers-changer.conf`) points `/var/lib/tpm` at a per-TPM directory chosen by a 20-byte TPM ID kept in TPM NVRAM, so one Qubes install can move between machines. `tpm_id` and `tpm2_id` read or create that ID; `trousers_changer_identify` and `_migrate` switch the state. Split out of qubes-antievilmaid in 2019 (`6bedfb2`); TPM 2.0 support since 2023. No commits since August 2024 (`5983773`, `version 4.2.2`).

## 2. Code style

Read at `5983773`.

- `sbin/tpm_id` and `sbin/tpm2_id`: bash with `set -e -o pipefail` and `export LC_ALL=C`, a `usage()` heredoc, and the same `log()` and `hex()` helpers as `anti-evil-maid-lib` (`tpm2_id:1-30`). `trousers_changer_identify` and `_migrate` are `#!/bin/sh -e`. Keep each file's shell.
- Pipelines run under `pipefail`, so a reader that stops early breaks the pipe: `763a5be` dropped `grep -q` for that reason ([#8](https://github.com/QubesOS/qubes-trousers-changer/pull/8), "Do not use `-q` flag of grep.").
- Names: `tpm2_` prefix for the TPM 2.0 variant, `trousers_` rather than `tcsd_` for service-related names (`fa04588`, [#6](https://github.com/QubesOS/qubes-trousers-changer/pull/6)).

## 3. Tests and CI

CI only builds the dom0 RPM for R4.2 and R4.3; no tests and no shellcheck job. The behaviour is about moving one install between TPMs, so test on hardware: identify, migrate, then seal and unseal with AEM (`qubes-antievilmaid.md` section 3). [#8](https://github.com/QubesOS/qubes-trousers-changer/pull/8) states where it was seen: "Observed on Qubes OS 4.2 with TPM2".

## 4. Packaging

`trousers-changer.spec.in` (noarch since `32c9e5c`) copies `sbin/` to `/sbin` and `systemd/` to `/usr/lib/systemd`, lists each file in `%files`, runs `systemctl daemon-reload` in `%post`/`%postun`, and requires `trousers tpm-tools tpm2-tools systemd tpm-extra >= 4.0.0`. `%changelog` is `@CHANGELOG@`. qubes-antievilmaid requires `trousers-changer >= 4.0.0`. `version` is bumped only by the maintainer.

## 5. Commits

All time (20 commits, none since Dec 2024): Frédéric Pierret 9 (CI and builder), marmarek 7, Sergii Dmytruk 4. Subjects: median 24, p90 40 characters, plain imperative (`Fix tpm*_id failing to find existing NVRAM area`) or `travis:`/`ci:`/`rpm:` prefixes. 3 of 20 have a body; the best one explains the cause in four lines and where it was observed (`763a5be`). All 20 are OpenPGP-signed; Sergii Dmytruk's 4 carry `Signed-off-by:`.

## 6. PR descriptions

All 8 PRs were merged (2019-2024); visible words median 4.5 (CI changes), contributors' median 22. Examples: [#8](https://github.com/QubesOS/qubes-trousers-changer/pull/8) explains the `grep -q` and `pipefail` interaction in one paragraph; [#6](https://github.com/QubesOS/qubes-trousers-changer/pull/6) names the AEM PR it is a prerequisite for and the one rename it makes.

## 7. What reviewers ask for

7 review comments in the dataset (marmarek 3, Frédéric Pierret 2, others 2), too few for a pattern beyond the family rules in `qubes-antievilmaid.md` section 7.

## 8. Avoid

- `grep -q` or other early-exit readers inside `pipefail` pipelines.
- Changing the NVRAM index or ID format (existing installs depend on it) unless that is the point of the change.
- Files without a `%files` line; changes to the `tcsd` drop-in without a `daemon-reload` path.

## 9. Sources

https://github.com/QubesOS/qubes-trousers-changer at `5983773eb3624da0b7d591947d6e23dd748e61bd`; `data/commits-qubes-trousers-changer.json` (all time), `data/prs-qubes-trousers-changer.json`, `data/review-qubes-trousers-changer.jsonl`, `data/pr-summary.json`, from the GitHub PR dataset collected on 14 Dec 2026 (all 8 PRs).
