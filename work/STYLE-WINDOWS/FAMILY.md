# Windows Support Family Style Guide (FAMILY.md)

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

## 3. Corrections and updates to the installed general skills

### 3.1 `qubes-code-quality/SKILL.md` C2.6 (Line endings, Hungarian notation, braces, compiler flags)
- **What is wrong or missing:** C2.6 states `"Windows code keeps its CRLF endings ([QS]) and the repo's Hungarian names."` Both halves misdescribe the actual repositories:
  - **CRLF is wrong for C/H/PS1 source files:** `git ls-files --eol` shows 14/14 `.c` and 15/15 `.h` in `qubes-windows-utils`, 21/22 `.c` and 9/9 `.h` in `qubes-core-agent-windows`, 10/11 `.c` and 10/12 `.h` in `qubes-gui-agent-windows`, 4/4 `.c` and 2/2 `.h` in `qubes-vmm-xen-windows-pvdrivers`, and 3/3 `.c` and 5/5 `.h` in `qubes-pecheck` are **LF**. Only VS project/solution files (`.sln`, `.vcxproj`, `.filters`, `.wixproj`), `.cmd` scripts, WiX `.wxs`, `install-helper.c`, `pvdrivers/build.ps1`, and 4 legacy C/H files use CRLF.
  - **Hungarian notation is overstated:** QWT C uses PascalCase functions, `g_` globals, camelCase locals, and occasional `cb`/`cch` counts (not Systems Hungarian `lpsz*`/`dw*`/`b*`), while `libxenvchan` and `qubes-pecheck` use `snake_case`.
  - **Missing:** QWT C uses 4-space indentation with Allman braces and compiles under MSVC `/W4 /WX` (`stdc17`) in `windows-utils`, `gui-agent`, and 16/17 `core-agent` projects; `qubes-pecheck` is Linux C with 3-space indentation and K&R control braces.
- **Proposed replacement text for the Windows sentence in `qubes-code-quality/SKILL.md` C2.6:**
  > In Qubes Windows Tools C repositories, preserve each file's existing line endings (most `.c`/`.h`/`.ps1` files are LF; `.sln`/`.vcxproj`/`.filters`/`.wixproj`/`.wxs`/`.cmd` and a few legacy C/H files are CRLF). Match the repository's brace, indent, and naming conventions: QWT user-mode C uses 4-space Allman braces, PascalCase functions, `g_` globals, camelCase locals (with occasional `cb`/`cch` counts rather than full Hungarian), `qubes-windows-utils` helpers, and must compile cleanly under MSVC `/W4 /WX` (`stdc17`) where enabled; `libxenvchan` and Linux-side `qubes-pecheck` (3-space indent, K&R control braces, Clang `-Weverything` + UBSan) use `snake_case`.

### 3.2 `qubes-code-quality/SKILL.md` C2.3 (`untrusted_` naming)
- **What is too narrow:** C2.3 requires literal `untrusted_` prefix everywhere. In `qubes-pecheck` (`winpe.c`, 125 matches) that is exact, but in `qubes-core-agent-windows` (`src/qubes-rpc-services/file-receiver/unpack.c:42,207`) QWT uses camelCase (`untrustedPathUtf8`, `untrustedHeader`, `g_untrustedName` -> `trustedPath`).
- **Proposed replacement text for the first sentence of `qubes-code-quality/SKILL.md` C2.3:**
  > Values read from a less trusted domain carry an `untrusted_` prefix (or `untrusted` camelCase in QWT C files like `file-receiver/unpack.c`) until they are validated.

### 3.3 `qubes-code-quality/SKILL.md` C4.4 (Packaging manifests)
- **What is missing:** C4.4 mentions only `rpm_spec/*.spec*`, `debian/*.install`, and `doc/manpages/*.rst`. In QWT repos, adding or removing a binary, DLL, header, PDB, or RPC service requires updating `.qubesbuilder` (`bin:`, `inc:`, `lib:`, `pdb:`), `vs2022/*.sln`/`.vcxproj`/`.filters`, and the matching WiX v4 `*.wxs` component group in `qubes-installer-qubes-os-windows-tools`.
- **Proposed addition to `qubes-code-quality/SKILL.md` C4.4 (after the `rpm_spec` sentence):**
  > In QWT repositories, keep `.qubesbuilder` (`bin:`, `inc:`, `lib:`, `pdb:`, exact filename case), `vs2022/*.sln`/`.vcxproj`/`.filters`, and the matching `vs2022/installer/*.wxs` component group in `qubes-installer-qubes-os-windows-tools` in sync when adding or removing artifacts.

### 3.4 `qubes-code-quality/references/repos.md` (Windows rows and Details section)
- **What is wrong or missing:**
  1. The Summary table lumps `qubes-core-agent-windows, qubes-gui-agent-windows` into one row stating `Line length: 80, CRLF` and `33-37 / 50-57; qrexec-agent:, gui-agent:`. In reality, line length is not enforced (`gui-agent` `.c` has 11.1% > 80, p95=98), C/H files are overwhelmingly LF, recent subjects are shorter (`22–33` median) and mostly unprefixed (`18–25%` prefixed since 2024-12-14), and 6 of the 8 Windows-support repos (`qubes-windows-utils`, `qubes-installer-qubes-os-windows-tools`, `qubes-vmm-xen-windows-pvdrivers`, `qubes-pecheck`, `qvm-create-windows-qube`, `qubes-windows-tools-cross`) are completely absent.
  2. The Details section repeats `"CRLF line endings, Hungarian notation"` and omits `qubes-windows-utils`, MSVC `/W4 /WX`, upstream-only PV driver policy, `qubes-pecheck`'s `make check` / Clang `-Weverything`, `qvm-create-windows-qube`'s `shellcheck` + `maintainers.asc`, and `qubes-windows-tools-cross`'s deprecation.
- **Proposed replacement text for `qubes-code-quality/references/repos.md` Summary rows and Details subsection:**
  Replace the single `qubes-core-agent-windows, qubes-gui-agent-windows` row and subsection with pointers to `references/repos/<repo>.md` for all 8 repositories, summarizing each repo's real build command (`build.cmd`, `make check`, `shellcheck`), real EOL (`LF` code / `CRLF` VS+WiX), real compiler gate (`/W4 /WX stdc17` vs `/W3` vs Clang `-Weverything`), and marking `qubes-windows-tools-cross` deprecated.

### 3.5 `qubes-description-quality/SKILL.md` Section 0, D1.6, D2.1, D2.2 (PR word baseline and R4.3 cherry-pick clause)
- **What is misleading or too rigid for this family:**
  1. **Baseline word count (Section 0 / D2.2):** The skill cites `"merged QubesOS PRs have a median of 190 visible words"` (which reflects broader/AI-assisted samples, not Windows maintainers). Across all 8 repositories in this family (101 PRs, 65 human merged), the overall human merged median is **8.0 visible words** (p75 **20.0**, p90 **58.4**; only 1/65 uses headings, 2/65 code blocks, 1/65 `<details>`): `windows-tools-cross` 2.0w, `windows-utils` 3.5w, `pvdrivers` 4.0w, `installer` 7.0w, `gui-agent` 9.5w, `core-agent` 10.0w, `qvm-create-windows-qube` 15.0w, `pecheck` 66.0w (n=1). While our PRs still require verification, proof link, folded `<details>` traces, `[kind:priority]` suffix, and AI disclosure, aiming for the 150–250 word ceiling inflates prose relative to repo norms; 50–120 visible words is the right target for bug fixes here.
  2. **R4.3 cherry-pick clause (D2.1 item 5 / D2.3):** `"a clause on whether 4.3 is affected and the change cherry-picks"` does not apply to single-branch repos (`qubes-pecheck` on `for-review`, `qvm-create-windows-qube` on `master` supporting R4.0–Rdevel) or to QWT repos whose `main`/`master` already builds for R4.3 (`r4.3/gitlab-host-qwt.yml`).
- **Proposed replacement text for `qubes-description-quality/SKILL.md` D1.6 and D2.1 item 5:**
  - Append to D1.6:
    > In ultra-terse repositories such as Qubes Windows Tools (maintainer merged medians 2–15 words, no headings), target 50–120 visible words for bug fixes rather than filling the 250-word limit, while keeping verification, proof link, folded `<details>` traces, and required disclosure.
  - Replace the cherry-pick clause in D2.1 item 5 with:
    > a clause on whether 4.3 is affected and whether a backport is needed (omit for single-branch repos such as `qvm-create-windows-qube` or `qubes-pecheck`, and note when `main`/`master` already targets 4.3 directly as in QWT),

### 3.6 `qubes-code-quality/SKILL.md` C5.1 & C5.2 (Commit prefixes, bodies, and clean history)
- **What needs nuance for this family:**
  1. `C5.1` recommends 2–8 line commit bodies and `component: summary` prefixes. In the 5 active QWT repos since 2024-12-14, prefixes are a minority (`7.1%–38.5%`) and `omeg`'s commits carry only `Signed-off-by:` with no prose body (`0–2` prose bodies per repo); `qubes-pecheck` uses 0% prefixes and 100% prose bodies; `qvm-create-windows-qube` uses 6.7% prefixes and 66.7% prose bodies.
  2. `C5.2` allows adding revisions on top after review, but in `qvm-create-windows-qube` [PR #101](https://github.com/QubesOS/qvm-create-windows-qube/pull/101), `marmarek` explicitly asked to force-push and drop a broken commit rather than adding a revert commit.
- **Proposed addition to `qubes-code-quality/SKILL.md` C5.1 (after the prefix sentence):**
  > In Qubes Windows Tools repos, recent commits favor short unprefixed imperative subjects (medians 22–33 chars, prefixed in only 7%–39% of commits since Dec 2024), while `qubes-pecheck` uses 0% prefixes and 100% explanatory bodies. Never leave a broken-commit plus revert-commit pair in PR history (`qvm-create-windows-qube#101`).

