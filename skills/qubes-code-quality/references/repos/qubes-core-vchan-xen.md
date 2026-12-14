# qubes-core-vchan-xen

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | C |
| Test | `make all && make -C test`; `test/node` and `test/node-select` for a manual run |
| Lint | none (C `-Werror`) |
| Reuse | the existing vchan API; keep the Windows build working |
| Fixtures | `test/` programs |

## 1. What it is

`libvchan` (vchan-xen) is the Qubes wrapper around Xen's `libxenvchan`: shared-memory rings plus event channels, set up through xenstore, that carry qrexec, QubesDB and GUI traffic between qubes. It exposes a generic API (`vchan/libvchan.h`) so that programs can link the socket implementation (qubes-core-vchan-socket) instead for tests ([#47](https://github.com/QubesOS/qubes-core-vchan-xen/pull/47)). A separate Windows implementation lives in `windows/`. Version 4.2.8 at the commit read (`866285a`, 28 Nov 2026).

## 2. Code style

- C only. Linux library in `vchan/` (`init.c` connection setup and xenstore watches, `io.c` read/write/wait, `libvchan.h` public API, `libvchan_private.h`), stubdomain build (`vchan/Makefile.stubdom`), manual test programs in `test/` (`node.c`, `node-select.c`), Windows DLL in `windows/src/` with Visual Studio 2022 projects.
- Formatting is mixed: 566 space-indented and 177 tab-indented lines in the Linux code (the `test/` programs use tabs), and 8 of 19 files under `windows/` are CRLF in the index (`git ls-files --eol windows`). Keep the indentation and line endings of the file you edit; never convert a file.
- Function brace on the same line in most definitions (21 vs 10), e.g. `vchan/init.c:47`; lines p95 74, max 95 (Linux), keep to 80.
- Errors: functions return `NULL` or a negative value, with a one-line `fprintf(stderr, ...)` or `perror()` (`vchan/init.c:80-214`, `vchan/io.c:114-162`). Reviewers ask what each return value means and whether `errno` is set ([#31](https://github.com/QubesOS/qubes-core-vchan-xen/pull/31)).
- Input checks at the API boundary: peer domain ID and port are range-checked before use (`vchan/init.c:80-85`), and xenstore values are parsed with `parse_domid()` (`vchan/init.c:33`). The xenstore `domid` entry comes from dom0 and is trusted ([#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34)).
- Xen API differences are chosen at build time from the `xencontrol` version: `vchan/Makefile.linux:31-35` adds defines for Xen 4.18 and 4.22. Prefer this over runtime probing ("Runtime detection probably isn't worth it", [#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48)).
- Warnings are errors: `-Wall -Wextra -Werror` in `vchan/Makefile.linux:26`, `vchan/Makefile.stubdom:31` and `test/Makefile:3`. A flag the distribution already sets (`_FORTIFY_SOURCE`) breaks the build ([#30](https://github.com/QubesOS/qubes-core-vchan-xen/pull/30)).
- Use string functions for strings: `snprintf()` with a checked return beats hand-made `memcpy()` length math ([#24](https://github.com/QubesOS/qubes-core-vchan-xen/pull/24)).
- Prefer the error branch inside `if` and the successful `return` at the end, even with one more `goto` label ([#23](https://github.com/QubesOS/qubes-core-vchan-xen/pull/23)).

## 3. Tests and CI

- `.gitlab-ci.yml` includes only the shared r4.3 and devel templates: package builds (host fc41; Fedora, Debian, Arch, Ubuntu VMs), reproducibility, and the Windows build (`gitlab-host-qwt.yml`). No unit tests or linters run.
- Locally: `make all` (runs `make -C vchan -f Makefile.linux`, needs Xen development headers), then `make -C test`; `test/node` and `test/node-select` are client/server programs for a manual run between two qubes.
- Behaviour is tested by using it: qrexec and QubesDB depend on it, and openQA runs the system tests. marmarek's test advice for connection logic: "doing qrexec and pausing the other VM while qrexec prompt is visible" ([#42](https://github.com/QubesOS/qubes-core-vchan-xen/pull/42)).
- A change to watch or wakeup logic is checked for CPU use in dom0 too: an early version of [#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48) made every `qrexec-daemon` spin when any VM shut down.

## 4. Packaging

- `rpm_spec/libvchan.spec.in`, `debian/` (with `debian-quilt` and `series-debian-vm.conf`), `archlinux/PKGBUILD.in`, `build-deps.list`; Windows DLL, import library and header are listed in `.qubesbuilder`.
- The library has a versioned soname; changing it forces a rebuild of every linked package ([#32](https://github.com/QubesOS/qubes-core-vchan-xen/pull/32)).
- `version` (4.2.8) and `debian/changelog` change only in Marek's `version X.Y.Z` commits (4 of 4 since Dec 2024). Don't bump them in a PR.
- A new build-time tool goes into the Debian `Build-Depends` too (`pkg-config`, [#41](https://github.com/QubesOS/qubes-core-vchan-xen/pull/41)).

## 5. Commits

Window 2024-12-14..`866285a`: 32 non-merge commits, 4 version bumps; 3 commits from an AI-assisted account are excluded, leaving 25.
- Subjects: median 31, p90 50 chars. 76% use `component: lowercase summary`, mostly `windows:` (14) and `ci:`; others are short capitalized sentences ("Support changed libxenctrl API in Xen 4.18.0").
- Bodies: Rafał Wojdyła's 21 commits carry only `Signed-off-by:`; only 3 of 25 have prose. Marek's fixes explain cause and effect in 2-4 lines ([#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34), [#39](https://github.com/QubesOS/qubes-core-vchan-xen/pull/39)).
- Issue references: `Fixes QubesOS/qubes-issues#N` (2 of 25).
- Landing: since 2024 PR commits go onto `main` unchanged (no merge commits; marmarek merges), so every commit must build and make sense alone.

## 6. PR descriptions

Merged PRs by human authors created since 2023 (n=13; all PRs are in the dataset).
- Visible words: median 7, p75 25, p90 37. 31% empty; no headings or folds; 15% bullets; 23% link a qubes-issue; none mentions testing.
- Titles equal the commit subject in 7 of 13. Multi-commit Windows PRs list commits as bullets ([#44](https://github.com/QubesOS/qubes-core-vchan-xen/pull/44)); build dependencies are one `Requires <url>` line ([#43](https://github.com/QubesOS/qubes-core-vchan-xen/pull/43)).
- Examples: [#41](https://github.com/QubesOS/qubes-core-vchan-xen/pull/41) is the commit text plus `Fixes QubesOS/qubes-issues#9746` (21 words). [#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34) states impact in one sentence: "It isn't a security issue, since 'domid' xenstore entry comes from a trusted dom0". [#39](https://github.com/QubesOS/qubes-core-vchan-xen/pull/39) explains an upstream API change and the Makefile version check in 37 words.
- Closed without merge (10): CI-trigger and WIP branches, and a hardening flag that broke the build ([#30](https://github.com/QubesOS/qubes-core-vchan-xen/pull/30)).
- Counterexamples: our and AI-marked PRs (n=3): median 297 visible words, two with bullet lists.

## 7. What reviewers ask for

44 maintainer comments on other people's PRs (marmarek 22, DemiMarie 19).
- Use the Xen mechanism that scales: "I'd prefer to use `@releaseDomain/<domid>` where available", with a build-time switch ([#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48)).
- Correct xenstore watch semantics: a watch fires once on registration, so check the path between waits ([#42](https://github.com/QubesOS/qubes-core-vchan-xen/pull/42)).
- Clear API contracts: meaning of return values, `errno` (`EAGAIN`), object lifetime, and a Windows-usable variant ([#31](https://github.com/QubesOS/qubes-core-vchan-xen/pull/31)).
- Keep code simple and conventional: `snprintf()` for strings ([#24](https://github.com/QubesOS/qubes-core-vchan-xen/pull/24)); poll only the needed events, "please keep only `POLLIN`" ([#23](https://github.com/QubesOS/qubes-core-vchan-xen/pull/23)).
- CI must build: missing includes are pointed out with the CI log ([#25](https://github.com/QubesOS/qubes-core-vchan-xen/pull/25)).
- Describe the design accurately: the wrapper's purpose was missing from a README ([#47](https://github.com/QubesOS/qubes-core-vchan-xen/pull/47)).
- Link the issue in the body: "Please add: Fixes https://github.com/QubesOS/qubes-issues/issues/7878" ([#26](https://github.com/QubesOS/qubes-core-vchan-xen/pull/26)).

## 8. Avoid

- Converting tabs/spaces or CRLF/LF in an existing file; reformatting untouched lines.
- Runtime feature probes where the Xen version at build time decides ([#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48)); compiler flags that clash with distribution defaults ([#30](https://github.com/QubesOS/qubes-core-vchan-xen/pull/30)).
- Changing the soname or public structs without a reason stated in the PR ([#32](https://github.com/QubesOS/qubes-core-vchan-xen/pull/32)).
- Version bumps in PRs; long descriptions (repo p90: 37 words).

## 9. Sources

- Commit read: `866285adb878` (main, 28 Nov 2026); CI templates QubesOS/qubes-continuous-integration `47b178b`.

