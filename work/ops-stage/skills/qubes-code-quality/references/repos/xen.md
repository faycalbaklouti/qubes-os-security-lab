# xen

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | C |
| Test | `make -C tools/tests/<suite> run`; Xen's own GitLab CI (the Qubes branch `dev-qubes` is the patch queue of qubes-vmm-xen) |
| Lint | Xen `CODING_STYLE` and MISRA C (`docs/misra/rules.rst`); `./scripts/get_maintainer.pl -f <file>` for recipients |
| Reuse | `copy_from_guest()`, `guest_handle_okay()` and the existing hypercall helpers; fixes go to xen-devel |
| Fixtures | `tools/tests/` suites |

## 1. What it is

`QubesOS/xen` is Qubes OS's development fork of the upstream Xen Project hypervisor and toolstack (`xen/`, `tools/`, `stubdom/`, `docs/`, 3,361 tracked files). Its default branch `dev-qubes` (`119f9b8f47`, 2026-11-22) carries a 56-commit rebased Qubes patch queue (maintained by Marek Marczykowski-Górecki, Demi Marie Obenour, Simon Gaiser, and Val Packett) on top of upstream Xen staging (`ada7fa3491`). **Do not open PRs here for upstream Xen bugs or XSAs:** upstream hypervisor/toolstack fixes go to `xen-devel@lists.xenproject.org`, and Qubes' shipped Xen packages are built from patch queues in `QubesOS/qubes-vmm-xen`.

## 2. Code style

- **Hypervisor & low-level libs (`CODING_STYLE:1-209`, `xen/*`, `tools/libxc/*`):**
  - 4-space indentation, **no tabs** (`CODING_STYLE:36-38`); lines `< 80` chars (`CODING_STYLE:73`; do not split user-visible `printk()` strings).
  - Braces on their own lines (Allman/BSD style) except `do { ... } while`, `enum`/`struct`/`union` definitions, initializers, and compound literals; omit braces for single-statement blocks (`CODING_STYLE:82-115`).
  - Spaces inside control-statement parentheses: `if ( (wibble & wombat) == 42 )` (`CODING_STYLE:57-64`).
  - Only `/* ... */` C comments (no `//`), `snake_case` identifiers, hyphenated new filenames/options (`CODING_STYLE:119-165`), unique `XEN_*_H` / `<ARCH>_*_H` include guards (`CODING_STYLE:170-191`), `SPDX-License-Identifier` on new files (`CODING_STYLE:20-23`, note `xen/` is `GPL-2.0-only`, `tools/libs*`/`libxl`/`xl` are `LGPL-2.1`, `xen/include/public` is `MIT`, `CONTRIBUTING:12-20`).
  - Prefer basic C types and standard `stdint.h` types (`uint32_t`, not `u8`/`u16`, `CODING_STYLE:125-130`); follow MISRA C rules in `docs/misra/rules.rst` (document deviations per `docs/misra/documenting-violations.rst`).
- **libxl (`tools/libs/light/CODING_STYLE:1-60`):** Uses `gc` allocation macros (`GCNEW`, `GCSPRINTF`), `LOG`/`LOGE`/`LOGEV`, and fixed variable names (`int rc` for libxl errors, `int r` for syscalls/libxc, `bool ok`, `uint32_t domid`, `libxl__gc *gc`).
- **Error handling & guest input (`docs/process/coding-best-practices.pandoc:7-25`):** Prefer returning errors up the stack; use `domain_crash()` for misbehaving guests when recovery is impractical; reserve `BUG_ON()` for unrecoverable leak/escalation risks; **never use `ASSERT()` as runtime error handling** (compiled out in non-DEBUG builds). Validate guest pointers with `guest_handle_okay()` / `copy_from_guest()` (`xen/arch/*/include/asm/guest_access.h`).

## 3. Tests and CI

- **CI (`.gitlab-ci.yml:1-46`, `automation/gitlab-ci/{analyze,build,test}.yaml`):** Upstream Xen GitLab CI runs ECLAIR MISRA static analysis (`./automation/scripts/eclair`), Cppcheck (`xen/scripts/xen-analysis.py --run-cppcheck --cppcheck-misra`), multi-arch GCC/Clang + `randconfig` builds (`./automation/scripts/build`), and QEMU/hardware boot tests.
- **Unit/tool tests (`tools/tests/`):** Subsuites for `cpu-policy`, `domid`, `mem-claim`, `numa`, `paging-mempool`, `pdx`, `rangeset`, `resource`, `tsx`, `vpci`, `x86_emulator`, `xenstore`.
- **Exact local build and test commands:**
  ```sh
  make -C xen defconfig && make -j$(nproc) -C xen
  ./configure --prefix=/usr && make -j$(nproc) dist-tools
  make -C tools/tests/<suite> run
  ./scripts/get_maintainer.pl -f <changed-file>
  ```
- **Never run Linux's `scripts/checkpatch.pl` on Xen patches** (Xen uses 4 spaces and Allman braces, opposite to Linux style).

## 4. Packaging

None in this repository. Qubes OS packages Xen in `QubesOS/qubes-vmm-xen` by exporting patches from `dev-qubes` into RPM specs. Do not add RPM/Debian packaging files here.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `dev-qubes` (`n = 2,958`, 0 bot commits; Andrew Cooper 588, Jan Beulich 582, Roger Pau Monne 181; plus the top 56 Qubes-rebased commits, Marek 35, Demi 7, Simon Gaiser 5, Val Packett 1):

- **Subject length:** median 50.0 chars, p90 66.0 (Qubes 56-commit stack: median 47.5, p90 66.0, max 73; `docs/process/sending-patches.pandoc:30` sets max 80 chars, body wrapped at 75 chars at line 59).
- **Prefix and case:** 98.3% prefixed (`xen/arm:`, `xen/riscv:`, `x86:`, `CI:`, `xen:`, `tools/xenstored:`; Qubes stack 85.7% prefixed, led by `libxl:` 23/56). 60.1% lowercase after prefix; 0.2% trailing period.
- **Body and trailers:** 100% have bodies (median 8 lines; Qubes stack 98.2%, median 4 lines). Mandatory `Signed-off-by:` (3,188 tags; real name only, no pseudonym, **AI agents MUST NOT add `Signed-off-by:`**, `docs/process/sending-patches.pandoc:247-257`). Upstream trailers: `Reviewed-by:` (2,132), `Acked-by:` (1,514), `Fixes: <12-char-sha> ("subject")` (664), `Backport:` (optional), `Reported-by:` (176), and **`Assisted-by: AGENT_NAME:MODEL_VERSION` for AI contributions** (`docs/process/sending-patches.pandoc:198-235`, placed directly before the next human tag).

## 6. PR descriptions

Zero pull requests exist on `QubesOS/xen` (the PR export is empty, complete). Upstream Xen does not use GitHub PRs; patches go as plain-text `git format-patch` emails to `xen-devel@lists.xenproject.org` (with a cover letter <= 200 words above `---` for multi-patch series, per `qubes-description-quality` D5.4 and `docs/process/sending-patches.pandoc`).

## 7. What reviewers ask for

No GitHub review history exists in the PR export. Upstream `xen-devel` review norms (`CODING_STYLE`, `CONTRIBUTING`, `docs/process/sending-patches.pandoc`, `docs/misra/rules.rst`) require:

- Exact Xen C formatting (4 spaces, Allman braces, spaces inside `if ( ... )`, `< 80` chars, `/* ... */` comments only).
- Clean ECLAIR / Cppcheck MISRA checks, or documented deviations per `docs/misra/documenting-violations.rst`.
- Proper `Fixes: <12-char-sha> ("subject")` and real-name `Signed-off-by:` (or `[RFC PATCH]` without `Signed-off-by:` plus `Assisted-by:` for anonymous AI-assisted submissions), sent to `scripts/get_maintainer.pl` recipients.

## 8. Avoid

- Opening PRs on `QubesOS/xen` for upstream Xen bugs or XSAs (send plain-text `[RFC PATCH]` mail via `git format-patch` to `xen-devel@lists.xenproject.org` + `scripts/get_maintainer.pl` recipients, without an agent/pseudonym `Signed-off-by:`).
- Using tabs, K&R same-line braces, `//` comments, `u8`/`u32` Linux typedefs, or Linux `checkpatch.pl` in `xen/*` code.
- Using `ASSERT()` to validate untrusted guest input (`docs/process/coding-best-practices.pandoc:21-25`).
- Omitting `Assisted-by:` attribution when submitting AI-assisted patches to upstream Xen (`docs/process/sending-patches.pandoc:198-235`).

## 9. Sources

- Repository commit read: `QubesOS/xen` branch `dev-qubes` at `119f9b8f47` (2026-11-22; Qubes 56-commit stack atop upstream `ada7fa3491`).
- Computed data: `data/git_commits.json`, , PR dataset  (0 PRs, complete).
- Links: https://github.com/QubesOS/xen, https://xenbits.xen.org/docs/unstable/process/sending-patches.html
