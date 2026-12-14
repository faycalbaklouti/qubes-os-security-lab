# qubes-pecheck

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C |
| Test | `make check` with GCC and with Clang (branch `for-review`) |
| Lint | the Makefile's `-Wall -Wextra -pedantic-errors`; Clang `-Weverything` |
| Reuse | `untrusted_` names for parsed fields; `LOG(...)` and `LOG_SECTION(...)`; helpers return `false` on rejection |
| Fixtures | the test data used by `make check` |

## 1. What it is

Standalone Linux C validator (`pecheck`) that checks Portable Executable (PE32/PE32+) binaries for UEFI Secure Boot compatibility and structural soundness. It parses untrusted DOS/NT/COFF headers, sections, symbol/string tables, and Authenticode `WIN_CERTIFICATE` signatures without undefined behavior, rejecting malformed, overlapping, or ambiguous images. Unlike the other Windows repos, it targets Linux toolchains (GCC/Clang) and currently lives on branch `for-review`.

## 2. Code style

- Languages and layout: C11/POSIX Linux C: `main.c`, `winpe.c`, `test.c`, local headers `winpe.h` and `winpe-private.h`, three vendored EDK2 headers (`Base.h`, `PeImage.h`, `WinCertificate.h`, BSD-2-Clause-Patent in `License.txt`), `Makefile`, and `TESTS.md`.
- Line endings: **LF** across all `.c` (3/3), `.h` (5/5), `Makefile`, and `TESTS.md`; only `License.txt` is CRLF.
- Formatting: **3-space indentation** in `main.c`, `winpe.c`, `test.c`, `winpe.h`, and `winpe-private.h` (0 tabs; exact levels 3, 6, 9, 12, 15). K&R opening braces on control statements (`if (...) {`, 134 K&R vs 12 Allman), Allman opening brace on function definitions (`main.c:11-12`, `winpe.c:106-107`). Line length is not hard-capped (`.c` p50=35, p90=81, p95=92, 10.2% > 80); break long `LOG(...)` calls across lines.
- Compiler flags (`Makefile:3-29`): mandatory `-fno-strict-aliasing -Werror=format -Werror=implicit-function-declaration -Werror=missing-prototypes -pedantic-errors -Wall -Wextra` and `-Wl,-z,relro,-z,now`. With `CC=clang`, adds `-fsanitize=undefined -fsanitize-minimal-runtime -fPIC -Weverything -O2` (with explicit `-Wno-*` disables); with `CC=gcc`, adds `-Winline -Wall -Wextra -fPIC`. Both GCC and Clang must build with zero warnings.
- Naming and types: `snake_case` functions and variables (`extract_struct_count`, `validate_image_base_and_alignment`, `signature_section_check`, `pe_parse`), `PascalCase` local structs (`struct PeBuffer`, `struct ParsedImage`), EDK2 uppercase typedefs (`EFI_IMAGE_*`, `WIN_CERTIFICATE`), fixed-width `<stdint.h>` types with `<inttypes.h>` `PRIu32`/`PRIx64` macros, heavy `const` qualifiers (`uint32_t const`), and `static_assert` for layout/ABI assumptions (`winpe.c:18-33,93,167`).
- Untrusted input validation: strictly prefix every parsed input field with `untrusted_` (`125` matches in `winpe.c`, e.g. `untrusted_pe_header`, `untrusted_size_of_headers`, `untrusted_signature_offset`, `winpe.c:446-955`), wrap checks in `/* sanitize ... start/end */` sections, and copy into trusted variables or `struct ParsedImage` only after bounds, alignment, and overflow validation. Always extract structs via `STRUCT_AT()` / `STRUCT_AT_COUNT()` / `extract_struct_count()` (`winpe.c:52-88`, using `__builtin_mul_overflow`, `__builtin_add_overflow`, `IS_POW2`, and alignment checks) and check alignment with `IS_ALIGNED`/`ADDRESS_IS_ALIGNED`.
- Error handling, logging, and comments: parser helpers return `bool` (`false` on rejection) and log diagnostics to `stderr` via `LOG(...)` (`winpe.h:42`) or `LOG_SECTION(...)` (`winpe.c:640`). `main.c` exits via BSD `err()`/`errx()`, loops on `EINTR`/`EAGAIN`/`EWOULDBLOCK` short reads (`main.c:73-81`), and checks `fflush(NULL) || ferror(stdout) || ferror(stderr)` (`main.c:85-86`). Use Doxygen `/** ... */` on helpers and `//` / `/* */` comments to prove why arithmetic cannot wrap or why a check matters (`winpe.c:210-214,686-699`).

## 3. Tests and CI

- CI: none configured yet (no `.gitlab-ci.yml` or `.github/workflows/`).
- Exact local build and test commands (all pass with zero warnings on `for-review@fce643c`):
  - `make all && make check` (default `cc`, builds `pecheck` and `test-winpe` and runs `./test-winpe`)
  - `CC=clang make all && CC=clang make check` (`-Weverything` plus minimal UBSan runtime)
  - `CC=gcc make all && CC=gcc make check`
- Test layout: `test.c` uses `assert(...)` directly (currently `test_dos_header()`); `TESTS.md` tracks the planned checklist of DOS, file header, optional header, alignment, section, and signature tests. New parser checks should add positive/negative cases in `test.c`. Note `Makefile:38` `clean` removes `winpe` instead of `pecheck`.

## 4. Packaging

- None yet: no `.qubesbuilder`, RPM spec, Debian packaging, `version` file, or release tags exist on `for-review`.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, branch `for-review`): 38 human commits (0 merges; 0 excluded). Sole author: Demi Marie Obenour (38/38; 130/130 all-time).
- Subject length: median 44.5, p90 60, max 73 chars (all 130: median 39, p90 55).
- Prefixes: **0/38 (0%)** (0/130 all-time). Always capitalized imperative sentences (38/38); 1 trailing period.
- Bodies and trailers: **38/38 (100%) have explanatory prose bodies** (1–5 lines explaining security/correctness rationale, e.g. `3e07e36`, `7fd01e2`; all 130: 93.8%). Zero `Signed-off-by:` or other trailers. No `Co-authored-by:` tool trailers.
- Signing and granularity: 38/38 (100%) OpenPGP-signed since 2024-12-14; median 1 file changed (p90 3).

## 6. PR descriptions

- Dataset (the PR export, 2 PRs: 1 human merged, 1 open review PR, 0 closed unmerged): the single merged PR has 66 visible words (0 headings, 0 bullets, 0 code blocks, 0 folds).
- Examples:
  - [PR #2](https://github.com/QubesOS/qubes-pecheck/pull/2) (66w, merged, DemiMarie): one plain paragraph stating which real binaries broke and what the new flags change (`"Previously, pecheck wrongly rejected valid xen.efi binaries, and even rejected Fedora's GRUB."`).
  - [PR #1](https://github.com/QubesOS/qubes-pecheck/pull/1) (51w outside fenced output, open review PR, marmarek): runs the tool on a real Qubes signed UKI and asks for clearer error vs info output.
- For our PRs: concise plain prose naming the real PE/UKI binaries tested, `[kind:priority]` title suffix, full `make check` / `CC=clang make check` output folded in `<details>`, and `Written with AI assistance.`.

## 7. What reviewers ask for

Review happens between `marmarek` and `DemiMarie` (including [PR #1](https://github.com/QubesOS/qubes-pecheck/pull/1), an open review branch).
- Test against real UEFI/Qubes binaries (`xen.efi`, Fedora GRUB, Qubes signed UKI) so strict checks do not break valid boot images: [PR #1](https://github.com/QubesOS/qubes-pecheck/pull/1), [PR #2](https://github.com/QubesOS/qubes-pecheck/pull/2).
- Distinguish actionable validation failures from informational output (`--verbose` vs errors): [PR #1](https://github.com/QubesOS/qubes-pecheck/pull/1) (`"make messages more clear whether it is some issue ... or is it only informative"`).
- Justify every rejection rule and security invariant in code comments (and handle short `read()` loops cleanly): [PR #1](https://github.com/QubesOS/qubes-pecheck/pull/1) (`"If there is a gap between the sections, the PE file hashing algorithm won't consider it."`, commits `d915c95`, `f96a5b6`, `fce643c`).

## 8. Avoid

- Using 4-space indentation, tabs, CRLF line endings, or PascalCase/Windows idioms (`qubes-pecheck` is 3-space LF Linux C).
- Raw pointer casts or unchecked offset arithmetic into the input buffer instead of `STRUCT_AT()` / `STRUCT_AT_COUNT()` and `__builtin_*_overflow`.
- Dropping the `untrusted_` prefix on unvalidated PE fields or adding code that warns under `CC=clang` (`-Weverything -pedantic-errors`) or trips minimal UBSan.
- Rejecting valid real-world `xen.efi`, GRUB, or Qubes UKI binaries by default without gating speculative checks behind `--strict`, leaving commit bodies empty, or editing vendored EDK2 headers unnecessarily.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-pecheck (read `for-review` at `fce643c018`, 2026-12-14).
- PR dataset:  (2 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #1, #2.
