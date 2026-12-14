# qubes-linux-utils

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | C, Shell, Python |
| Test | `python3 -m coverage run -m unittest discover -v imgconverter -p test.py`; `make -C qrexec-lib check NO_REBUILD_TABLE=1`; `gptfixer/test.sh` |
| Lint | none (C `-Werror`) |
| Reuse | libqubes-pure: `qubes_pure_validate_file_name_v2()`, `qubes_pure_validate_symbolic_link_v2()`, `qubes_pure_string_safe_for_display()`, `qubes_pure_is_valid_qube_name()`, `qubes_pure_parse_nonneg_ll()`; a changed public function gets a `_v2`/`_ext` sibling, the old one stays as a wrapper |
| Fixtures | `qrexec-lib/validator-test.c`; `imgconverter/qubesimgconverter/test.py`; `gptfixer/test.sh` |

## 1. What it is

A grab-bag of low-level pieces shared by dom0 and Linux qubes: the file-copy library behind `qvm-copy` (`libqubes-rpc-filecopy`), the validation library `libqubes-pure` used across Qubes (file names, symlinks, display-safe strings, qube names, integers), the icon and image converter `qubesimgconverter`, udev rules and scripts for block and USB devices, VM initramfs support (dracut, initramfs-tools, Arch initcpio), `gptfixer`, `meminfo-writer` (runs in every qube) and the Xen block script replacement. Version 4.4.0 at the commit read (`3272160`, 9 Dec 2026).

## 2. Code style

- Languages: C in `qrexec-lib/`, `gptfixer/`, `qmemman/`, `not-script/`; Python in `imgconverter/`; POSIX shell and bash in `udev/`, `dracut/`, `initramfs-tools/`, `archlinux/`.
- C indentation is 4 spaces, with no tabs and no trailing spaces (asked in [#152](https://github.com/QubesOS/qubes-linux-utils/pull/152)); 3378 space-indented vs 192 tab lines, `if (` with a space. Lines run long in places (p95 84, 299 over 80); keep new lines to 80.
- Public API in `qrexec-lib/pure.h`: return type on its own line with `QUBES_PURE_PUBLIC`, Doxygen comments with `\param[in]` and `\return` (`pure.h:90-119`). Inside `.c` files `//` comments are common (310 vs 131 `/* */`).
- Warnings are errors: `qrexec-lib/Makefile:2` (`-Wall -Wextra -Werror -Wmissing-declarations -Wmissing-prototypes`), linked with `-Wl,--no-undefined`. `libqubes-pure` objects build with `-fvisibility=hidden`, so only `QUBES_PURE_PUBLIC` symbols are exported.
- ABI is fixed: "Changing parameters of an existing public function is not an option." Add a new function (`_v2` or `_ext`) and keep the old one as a wrapper ([#152](https://github.com/QubesOS/qubes-linux-utils/pull/152); `qubes_pure_validate_file_name()` and `_v2()` at `pure.h:104` and `:118`).
- Untrusted input carries the `untrusted_` prefix until validated (`validate_utime_nsec(uint32_t untrusted_nsec)`, `qrexec-lib/unpack.c:123`; `sanitize_remote_filename()`, `pack.c:55`). Rename a value when you transform it (`untrusted_first_lowercase`, [#98](https://github.com/QubesOS/qubes-linux-utils/pull/98)).
- Reuse the validators instead of writing new ones, here and in other repos: `qubes_pure_validate_file_name_v2()` (`pure.h:118`), `qubes_pure_validate_symbolic_link_v2()` (:153), `qubes_pure_string_safe_for_display()` (:199), `qubes_pure_sanitize_string_safe_for_display()` (:211), `qubes_pure_is_valid_qube_name()` (:267), `qubes_pure_parse_nonneg_ll()` (:287). Use the named constants they define (`QUBE_NAME_OK`, [#98](https://github.com/QubesOS/qubes-linux-utils/pull/98)).
- `assert()` is for impossible states only; real error cases get error checks, and code must not work around `NDEBUG` ([#119](https://github.com/QubesOS/qubes-linux-utils/pull/119)). Don't assert what libc guarantees ([#87](https://github.com/QubesOS/qubes-linux-utils/pull/87)).
- Python (`imgconverter`) is not black-formatted and uses single quotes (114 vs 1); follow the file. Untrusted image data: bounded `readline(maxhdrlen)`, regex check, then `del untrusted_header` (`imgconverter/qubesimgconverter/__init__.py:193-220`).
- Code that runs in every qube must stay cheap: `meminfo-writer` runs at least 10 times a second ([#86](https://github.com/QubesOS/qubes-linux-utils/pull/86)); a new long-running Python daemon per qube was questioned for its 18 MB ([#144](https://github.com/QubesOS/qubes-linux-utils/pull/144)).

## 3. Tests and CI

- `checks:tests` in `.gitlab-ci.yml` (docker runner): `python3 -m coverage run -m unittest discover -v imgconverter -p test.py`, then `export CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage` and `make -C qrexec-lib check NO_REBUILD_TABLE=1`, then `gptfixer/test.sh`; gcov and Codecov afterwards. The shared r4.3 templates add package builds for host and all VM distributions.
- Locally without coverage: `make -C qrexec-lib check NO_REBUILD_TABLE=1` (needs ICU, `pkg-config icu-uc`). Keep `LDFLAGS=--coverage` whenever `CFLAGS` has `--coverage`, or the link fails under `-Wl,--no-undefined`.
- The RPM build runs the same check in `%check` (`rpm_spec/qubes-utils.spec.in:104-105`) and checks the Unicode table on one pinned Fedora release (:106-107); a table change can fail there ([#97](https://github.com/QubesOS/qubes-linux-utils/pull/97)).
- Layout: `qrexec-lib/validator-test.c` (C asserts; refuses to build without them, :11-12), `imgconverter/qubesimgconverter/test.py` (unittest, numbered `test_NN_*`), `gptfixer/test.sh` comparing against `test.sh.stdout` and `test.sh.stderr` (`test.sh update` regenerates them).
- A validator change adds tests both ways: allowed with the flag and refused without it ([#113](https://github.com/QubesOS/qubes-linux-utils/pull/113)), plus edge cases such as an invalid multi-byte sequence mid-string ([#136](https://github.com/QubesOS/qubes-linux-utils/pull/136)). Don't duplicate existing tests ([#113](https://github.com/QubesOS/qubes-linux-utils/pull/113)).
- Initramfs, grub and udev changes are checked in each boot variant and distribution: the "simple" variant (kernel and initramfs from dom0) runs no udev ([#146](https://github.com/QubesOS/qubes-linux-utils/pull/146)); a grub snippet that worked in dom0 broke `update-grub` in Debian qubes ([#116](https://github.com/QubesOS/qubes-linux-utils/pull/116)). Debian (`initramfs-tools/`) and Arch (`archlinux/PKGBUILD-initcpio-*.sh`) carry their own hooks.

## 4. Packaging

- `rpm_spec/qubes-utils.spec.in` and `rpm_spec/qubes-kernel-vm-support.spec.in`, `debian/` (including `libqubes-pure0.shlibs`, `libqubes-rpc-filecopy2.shlibs`), `archlinux/PKGBUILD.in` with install hooks.
- `version` (4.4.0) and `debian/changelog` change only in Marek's `version X.Y.Z` commits (14 of 14 since Dec 2024). "Do not bump version in random PR." ([#98](https://github.com/QubesOS/qubes-linux-utils/pull/98)); a needed bump or `shlibs` change is stated in the PR description instead ([#75](https://github.com/QubesOS/qubes-linux-utils/pull/75)).
- A new exported `libqubes-pure` function needs the Debian dependency generator adjusted (`debian/libqubes-pure0.shlibs`, commit `caf6beb`).
- Put files where the owning package handles them: a systemd preset belongs in core-agent-linux, which applies presets on update ([#144](https://github.com/QubesOS/qubes-linux-utils/pull/144)); don't duplicate packaging logic across packages ([#129](https://github.com/QubesOS/qubes-linux-utils/pull/129)).

## 5. Commits

Window 2024-12-14..`3272160`: 59 non-merge commits, 14 version bumps; 4 commits from our account and an AI-assisted account are excluded, leaving 41.
- Subjects: median 46, p90 58 chars. 20 of 41 are capitalized sentences ("Calculate modules.img size dynamically", `524361f`); 14 use `component: lowercase summary` (`initramfs:`, `rpm:`, `tests:`, `debian:`, `udev:`, `meminfo-writer:`, `libqubes-pure:`, `gptfixer/test.sh:`); 7 start lowercase without a prefix. No trailing periods.
- Bodies: 32 of 41 have prose, median 3 lines (p90 8): cause, then change ("After unmounting /proc, mount can't find /proc/mounts anymore", `7ff92c5`). 82% wrap at 72. Honest scope notes are welcome: `d57ebc0` says the change weakens in-VM isolation a bit but not cross-VM isolation.
- References: a bare `QubesOS/qubes-issues#N` line (7), `Fixes QubesOS/qubes-issues#N` (2), `Fixes: <sha> "<subject>"` for regressions (1), `For: <url>` (ben-grande). `Signed-off-by` appears only from one contributor.
- Granularity: 10 `origin/pr/N` merges, median 1 commit per branch, 82% single-commit. "please squash the commits together (avoid broken state in the git history)" ([#152](https://github.com/QubesOS/qubes-linux-utils/pull/152)).
- Authors (all commits): Marek 34, Piotr Bartman-Szwarc 5, Ali Mirjamali 3, Akshat Lakhera 2, Ben Grande 2, Saswat Padhi 2.

## 6. PR descriptions

Merged PRs by human authors created since 2023 (n=53, AI-marked and our own excluded).
- Visible words: median 21, p75 47, p90 105 (since Dec 2024: n=25, median 26). 9% empty; no headings or folds; 6% bullets; 40% link a qubes-issue, 15% a `Fixes` line, 15% mention testing.
- The body is the commit message in 22 of 31 single-commit PRs; 30 of 31 titles equal the commit subject. Median 10 days to merge; 8 of 53 had changes requested.
- Examples: [#141](https://github.com/QubesOS/qubes-linux-utils/pull/141) is one sentence, "Do not hardcode it at 768M, Linux 7.2 doesn't fit anymore." [#138](https://github.com/QubesOS/qubes-linux-utils/pull/138) explains an XSA side effect and its isolation trade-off in 69 words. [#134](https://github.com/QubesOS/qubes-linux-utils/pull/134) gives the breakage in one sentence and links the issue for details. [#140](https://github.com/QubesOS/qubes-linux-utils/pull/140) ends with `---` and "Tested briefly."
- Closed without merge (19 human PRs): already fixed or done by the maintainer ([#18](https://github.com/QubesOS/qubes-linux-utils/pull/18), [#55](https://github.com/QubesOS/qubes-linux-utils/pull/55)), abandoned ([#86](https://github.com/QubesOS/qubes-linux-utils/pull/86)), not relevant to supported releases ([#101](https://github.com/QubesOS/qubes-linux-utils/pull/101)), a design the maintainer declined ([#112](https://github.com/QubesOS/qubes-linux-utils/pull/112)).
- Counterexamples: our and AI-marked PRs (n=9): median 151 visible words, a third with headings, two thirds with bullets.

## 7. What reviewers ask for

224 maintainer comments on other people's PRs (marmarek 201, DemiMarie 18, piotrbartman 2).
- ABI and naming: new function plus wrapper, flags type named generally (`QubesStringValidationFlags`, [#152](https://github.com/QubesOS/qubes-linux-utils/pull/152)).
- Tests for validators, both directions and edge cases ([#113](https://github.com/QubesOS/qubes-linux-utils/pull/113), [#136](https://github.com/QubesOS/qubes-linux-utils/pull/136)); "it requires some unit tests" before merge ([#87](https://github.com/QubesOS/qubes-linux-utils/pull/87)).
- Squash back-and-forth and `fixup!` commits; keep each commit to one change ([#80](https://github.com/QubesOS/qubes-linux-utils/pull/80), [#89](https://github.com/QubesOS/qubes-linux-utils/pull/89), [#119](https://github.com/QubesOS/qubes-linux-utils/pull/119)).
- Comments for non-obvious parameters and numbers ([#89](https://github.com/QubesOS/qubes-linux-utils/pull/89), [#150](https://github.com/QubesOS/qubes-linux-utils/pull/150)); better docstrings on external API ([#150](https://github.com/QubesOS/qubes-linux-utils/pull/150)).
- Use defined constants and existing helpers instead of copies ([#89](https://github.com/QubesOS/qubes-linux-utils/pull/89), [#98](https://github.com/QubesOS/qubes-linux-utils/pull/98)); one way of doing a thing, not a third ([#150](https://github.com/QubesOS/qubes-linux-utils/pull/150)).
- Correct layer: xenstore cleanup is the toolstack's job ([#89](https://github.com/QubesOS/qubes-linux-utils/pull/89)); presets go to core-agent-linux ([#144](https://github.com/QubesOS/qubes-linux-utils/pull/144)).
- Behaviour changes are named and justified: a deviation from upstream Xen block-script behaviour is "a risky change" ([#89](https://github.com/QubesOS/qubes-linux-utils/pull/89)).
- Performance and memory in every qube ([#86](https://github.com/QubesOS/qubes-linux-utils/pull/86), [#144](https://github.com/QubesOS/qubes-linux-utils/pull/144)).
- Clear user-facing errors, for example for `EILSEQ` ([#113](https://github.com/QubesOS/qubes-linux-utils/pull/113)).
- Commit message matches the change ([#99](https://github.com/QubesOS/qubes-linux-utils/pull/99), [#109](https://github.com/QubesOS/qubes-linux-utils/pull/109)).

## 8. Avoid

- Changing the signature or semantics of an exported `libqubes-pure` or `libqubes-rpc-filecopy` function ([#152](https://github.com/QubesOS/qubes-linux-utils/pull/152)).
- New validation code where a `qubes_pure_*` helper fits; tabs or trailing spaces in C ([#152](https://github.com/QubesOS/qubes-linux-utils/pull/152)).
- Asserts as error handling, or tricks to keep asserts under `NDEBUG` ([#119](https://github.com/QubesOS/qubes-linux-utils/pull/119)).
- Bumping `version` or editing `debian/changelog` in a PR ([#98](https://github.com/QubesOS/qubes-linux-utils/pull/98), [#75](https://github.com/QubesOS/qubes-linux-utils/pull/75)).
- Changes tested in one boot variant or one distribution only ([#146](https://github.com/QubesOS/qubes-linux-utils/pull/146), [#116](https://github.com/QubesOS/qubes-linux-utils/pull/116)).

## 9. Sources

- Commit read: `3272160ced6a` (main, 9 Dec 2026); CI templates QubesOS/qubes-continuous-integration `47b178b`.

