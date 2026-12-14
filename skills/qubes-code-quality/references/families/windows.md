# Family: windows

Windows Support Family Style Guide.

| Repository | Test | Guide |
|---|---|---|
| qubes-core-agent-windows | `build.cmd Release` with the EWDK, then install QWT in a Windows qube | [repos/qubes-core-agent-windows.md](../repos/qubes-core-agent-windows.md) |
| qubes-gui-agent-windows | `build.cmd Release` with the EWDK, then a Windows qube with the agent | [repos/qubes-gui-agent-windows.md](../repos/qubes-gui-agent-windows.md) |
| qubes-installer-qubes-os-windows-tools | `build.cmd` with the EWDK, then install the ISO in a Windows qube | [repos/qubes-installer-qubes-os-windows-tools.md](../repos/qubes-installer-qubes-os-windows-tools.md) |
| qubes-pecheck | `make check` with GCC and with Clang (branch `for-review`) | [repos/qubes-pecheck.md](../repos/qubes-pecheck.md) |
| qubes-vmm-xen-windows-pvdrivers | the QWT build (`build.cmd`) and openQA | [repos/qubes-vmm-xen-windows-pvdrivers.md](../repos/qubes-vmm-xen-windows-pvdrivers.md) |
| qubes-windows-tools-cross | deprecated (R4.1/R4.2 placeholder) | [repos/qubes-windows-tools-cross.md](../repos/qubes-windows-tools-cross.md) |
| qubes-windows-utils | `build.cmd Release` with the EWDK | [repos/qubes-windows-utils.md](../repos/qubes-windows-utils.md) |
| qvm-create-windows-qube | create a Windows qube end to end with the changed script | [repos/qvm-create-windows-qube.md](../repos/qvm-create-windows-qube.md) |

## 1. What holds across the family

These eight repositories form three distinct technical sub-families, not one uniform Windows codebase:
1. **Active Qubes Windows Tools (QWT) for R4.3 (5 repos):** `qubes-windows-utils`, `qubes-core-agent-windows`, `qubes-gui-agent-windows`, `qubes-vmm-xen-windows-pvdrivers`, `qubes-installer-qubes-os-windows-tools`. Built natively with Visual Studio 2022 (`PlatformToolset=v143`, Microsoft EWDK) via `qubes-builderv2` (`r4.3/gitlab-host-qwt.yml` or `devel/gitlab-host-qwt.yml`), maintained by Rafał Wojdyła (`omeg`) and Marek Marczykowski-Górecki (`marmarek`).
2. **Legacy cross-build packaging (1 repo):** `qubes-windows-tools-cross`. Inactive since July 2023 (`version 4.1.70-1`), shipping a placeholder ISO (`%global dummy_package 1`, QSB-091). Superseded on R4.3 by native MSVC builds in `qubes-installer-qubes-os-windows-tools`.
3. **Standalone companion tools (2 repos):**
   - `qubes-pecheck`: Linux POSIX C11 PE validator for UEFI Secure Boot on branch `for-review` (sole author Demi Marie Obenour).
   - `qvm-create-windows-qube`: MIT-licensed dom0 Bash + `windows-mgmt` Bash/POSIX `sh` (`mido.sh`) + XML answer-file automation tool (maintained by `marmarek` and `fepitre`, originally Elliot Killick).

Shared rules that hold across all active repos in this family:
- **Zero automated CI linters on QWT repos:** None of the five active QWT repos run `clang-format`, `black`, `pylint`, `shellcheck`, or unit tests in CI. Build cleanliness under MSVC (`WarningLevel=Level4`, `TreatWarningAsError=true`, `LanguageStandard_C=stdc17` in `windows-utils`, `gui-agent`, and 16/17 projects of `core-agent`) and live Windows 10/11 HVM verification carry the quality bar.
- **Preserve each file's existing line endings:** Almost all C/H/PS1/SH/RC source files are **LF** in git; **CRLF** is mainly Visual Studio project/solution files (`.sln`, `.vcxproj`, `.filters`, `.wixproj`), `.cmd` scripts, WiX `.wxs`, and a handful of specific legacy C/H files.
- **Reuse `qubes-windows-utils` in QWT C code:** Never duplicate logging (`Log*`, `win_perror*`), exact pipe/file I/O (`Qio*`), registry reads (`Cfg*`), UTF-8/UTF-16 conversion (`ConvertUTF*`), vchan wrappers (`Vchan*`), or `|`-delimited argument parsing (`GetArgument`).
- **Maintainers bump versions and releases:** `version` (and `rel` in the installer) is bumped only by maintainers (`marmarek`, `omeg`) in standalone `version X.Y.Z[-R]` commits.
- **100% OpenPGP-signed commits since 2024-12-14** across all seven active repos (100% in every active repo's recent window). Zero `Co-authored-by:` tool trailers.
- **Maintainer PR descriptions are ultra-terse:** Real human merged PRs across this family have very low word counts (see Section 2), zero headings, zero code blocks, and rely on concise explanation plus `Fixes`/`For:`/`Depends on` links. Our PRs still keep full test traces folded in `<details>`, end titles with `[kind:priority]`, and end with `Written with AI assistance.`.

## 2. Where the repositories differ

| Repository | Default branch | Primary language / indent / braces | Source EOL (git blob) | Enforced checks / compiler gate | Maintainers (since 2024-12-14) | Commits since 2024-12-14 (human) | Merged human PR words (p50 / p75) |
|---|---|---|---|---|---|---|---|
| `qubes-core-agent-windows` | `main` | C (4sp, Allman) + PS1 (4sp, K&R) | LF (21/22 `.c`, 9/9 `.h`, 6/6 `.ps1`); CRLF `autologon.c` + VS/`.cmd` | MSVC `v143` `/W4 /WX stdc17` (16/17; `relocate-dir` native NT) | `omeg` (13), `marmarek` (3) | 16 | 10.0 / 18.0 (n=13) |
| `qubes-gui-agent-windows` | `master` | C (4sp, Allman) | LF (10/11 `.c`, 10/12 `.h`); CRLF 3 code files + VS/`.cmd` | MSVC `v143` `/W4 /WX stdc17` (`gui-agent`); `/W3` (`watchdog`, `dump-windows`) | `marmarek` (6), `omeg` (5) | 11 (4 AI excl.) | 9.5 / 19.0 (n=10) |
| `qubes-windows-utils` | `main` | C (4sp, Allman) | 100% LF (14/14 `.c`, 15/15 `.h`); CRLF VS/`.cmd` | MSVC `v143` `/W4 /WX stdc17` | `omeg` (10), `marmarek` (3) | 13 | 3.5 / 16.8 (n=8) |
| `qubes-vmm-xen-windows-pvdrivers` | `master` | C (`snake_case`, 4sp, Allman) + PS1 + 5 submodules | LF (4/4 `.c`, 2/2 `.h`); CRLF `build.ps1` + VS/`.cmd` | MSVC `v143` `/W3`; driver fixes go upstream | `omeg` (36), `marmarek` (2) | 38 (14 authored since cutoff) | 4.0 / 7.5 (n=6) |
| `qubes-installer-qubes-os-windows-tools` | `main` | WiX v4 XML (2sp) + C (4sp, Allman) + PS1 + RPM spec | CRLF (`.wxs`, `.wixproj`, `.sln`, `.cmd`, `install-helper.c`); LF spec/PS1/`.sha256` | MSVC `v143` `/W3`; WiX 4.0.5 `.nupkg` SHA-256 | `omeg` (20), `marmarek` (8) | 28 | 7.0 / 13.0 (n=9) |
| `qubes-windows-tools-cross` | `main` | Makefile + RPM spec + WiX v3 + VS2019 (deprecated) | LF spec/Makefile/`.wxs`/`.sha512`; CRLF VS2019/`.bat` | Deprecated (`%global dummy_package 1`, QSB-091) | none (inactive since 2023-07-27) | 0 | 2.0 / 4.0 (n=4) |
| `qubes-pecheck` | `for-review` | Linux C11 (**3sp**, K&R control / Allman fn) | 100% LF (`.c`, `.h`, `Makefile`) | `Makefile`: GCC/Clang `-Wall -Wextra -pedantic-errors` + Clang `-Weverything` + UBSan; `make check` | Demi Marie Obenour (38) | 38 | 66.0 / 66.0 (n=1) |
| `qvm-create-windows-qube` | `master` | Bash (4sp) + POSIX `sh`/`dash` (`mido.sh`) + XML + `.bat` | LF (all scripts, XML, `.bat`, `.ps1`) | `shellcheck --external-sources --source-path=SCRIPTDIR **/*.sh`; 100% signed (`maintainers.asc`) | `marmarek` (14), `fepitre` (1) | 15 | 15.0 / 24.5 (n=14) |

Key behavioral splits inside the family:
- **Naming:** QWT user-mode C (`windows-utils`, `core-agent`, `gui-agent`, `install-helper`) uses PascalCase functions, `g_` globals, and camelCase locals (not full Systems Hungarian). `libxenvchan` (`pvdrivers`) and `qubes-pecheck` use `snake_case`.
- **Commit bodies and `Signed-off-by:`:** `omeg` puts a `Signed-off-by:` trailer on nearly every QWT commit with no prose body (0–2 prose bodies per repo since 2024-12-14). `qubes-pecheck` (100% prose, 0% `Signed-off-by:`) and `qvm-create-windows-qube` (66.7% prose, 0% `Signed-off-by:`) write explanatory bodies and omit `Signed-off-by:`.
- **Untrusted naming:** `qubes-pecheck` enforces snake_case `untrusted_` (`125` matches in `winpe.c`); `qubes-core-agent-windows` uses camelCase `untrusted*` / `g_untrustedName` -> `trusted*` in `file-receiver/unpack.c`; `qubes-gui-agent-windows` uses `header.untrusted_len` from `qubes-gui-common`.
