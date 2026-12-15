# qubes-tpm-extra

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | C |
| Test | none; test on hardware with the matching TPM |
| Lint | none in CI |
| Reuse | keep each script's shell (`#!/bin/sh` or bash with `set -e -o pipefail`); follow the helpers of qubes-antievilmaid |
| Fixtures | none |

Part of the Anti Evil Maid family. The shared rules (shell style, commit series, review culture, hardware testing) are in `qubes-antievilmaid.md`; this file lists only what is specific to this repository.

## 1. What it is

Small TPM helpers that `tpm-tools` lacks, used by Anti Evil Maid in dom0: `tpm_pcr_extend` (C, TPM 1.2 through the trousers TSS), `tpm_z_srk` and `tpm2_z_srk`, `tpm_nvread_stdout`, `tpm_nvwrite_stdin` and `notty`. Split out of qubes-antievilmaid in 2019 (`0c8ccaf`). No commits since August 2024 (`90d4421`, `version 4.2.1`).

## 2. Code style

Read at `90d4421`.

- `tpm_pcr_extend.c`: 4-space indent, function braces on the same line (`_Noreturn void usage(char *argv0) {`, line 12), errors printed as `fprintf(stderr, "ERROR: ...")` with `return 1` after each failing TSS call (lines 29-38), argument length checked with `assert(data_len == 20)` (line 27).
- Scripts: `tpm_z_srk`, `tpm2_z_srk` and `notty` are `#!/bin/sh`; the two NVRAM helpers are bash with `set -e -o pipefail` (`sbin/tpm_nvread_stdout:4`, `sbin/tpm_nvwrite_stdin:4`). Keep each script's shell.
- TPM 2.0 equivalents sit next to the 1.2 tool with a `tpm2_` prefix (`tpm2_z_srk`, [#7](https://github.com/QubesOS/qubes-tpm-extra/pull/7)).

## 3. Tests and CI

CI only builds the dom0 RPM for R4.2 and R4.3 (`.gitlab-ci.yml` includes the r4.2 and r4.3 `gitlab-base.yml`/`gitlab-host.yml`); there are no tests and no shellcheck job. Test on hardware with the matching TPM version, through the AEM flow that uses the tool (see `qubes-antievilmaid.md` section 3).

## 4. Packaging

`tpm-extra.spec.in` builds the C tool with the distribution flags (`%set_build_flags`, then `gcc tpm_pcr_extend.c $CFLAGS -ltspi -o sbin/tpm_pcr_extend`), copies `sbin/` to `/usr/sbin` and lists every file in `%files`, so a new tool needs a `%files` line. `BuildRequires: gcc trousers-devel`. `%changelog` is `@CHANGELOG@`. qubes-antievilmaid and qubes-trousers-changer require `tpm-extra >= 4.0.0`. `version` is bumped only by the maintainer.

## 5. Commits

All time (16 commits, none since Dec 2024): Frédéric Pierret 10 (CI and builder), marmarek 5 (versions, CI), Sergii Dmytruk 1. Subjects are short (median 24, p90 41 characters), plain imperative (`Add tpm2_z_srk (TPM2 version of tpm_z_srk)`) or prefixed for CI (`travis:`, `ci:`, `rpm:`). No commit has a body. All 16 are OpenPGP-signed.

## 6. PR descriptions

All 7 PRs were merged (2019-2023); visible words median 3. Six are CI or builder changes with one-line or empty bodies. The one feature PR names the work it unblocks: "A prerequisite for https://github.com/QubesOS/qubes-antievilmaid/pull/42." ([#7](https://github.com/QubesOS/qubes-tpm-extra/pull/7)).

## 7. What reviewers ask for

The dataset has 2 review comments, both marmarek's; there is no repository-specific pattern. Follow `qubes-antievilmaid.md` section 7.

## 8. Avoid

- Adding a tool without its `%files` line, or bypassing `%set_build_flags`.
- Changing a helper's output format without checking every AEM caller (`qubes-antievilmaid/sbin/anti-evil-maid-lib*`).
- Opening a PR here without the AEM PR that needs it.

## 9. Sources

https://github.com/QubesOS/qubes-tpm-extra at `90d4421efcc6efedc91fa483d57167413831d0a2`; `data/commits-qubes-tpm-extra.json` (all time), `data/prs-qubes-tpm-extra.json`, `data/pr-summary.json`, from the GitHub PR dataset collected on 14 Dec 2026 (all 7 PRs).
