# qubes-core-qubesdb

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | C |
| Test | `make all`; fuzz target `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz db-daemon_fuzzer` |
| Lint | none (C `-Werror`) |
| Reuse | `verify_hdr()`, `verify_path()`, `verify_data()` in `daemon/db-cmds.c`; keep the `_WIN32` branches compiling |
| Fixtures | the libFuzzer target in `fuzz/` |

## 1. What it is

QubesDB is the small key-value store that dom0 uses to push per-qube configuration (IP addresses, features, device lists) into each qube. Every running qube has its own dom0-side `qubesdb-daemon` connected over vchan to the daemon inside the qube; local clients use `libqubesdb`, the `qubesdb-*` tools and the Python binding. The same daemon and client sources also build for Windows (Qubes Windows Tools). Version 4.3.4 at the commit read (`ec6e829`, 8 Dec 2026).

## 2. Code style

- C only, plus a CPython extension (`python/qubesdb.c`). Layout: `daemon/` (`db-daemon.c` main loop, `db-cmds.c` protocol handlers, `db-core.c` store, `buffer.c`), `client/` (`qdb-client.c` library, `qubesdb-cmd.c` multi-call tool), `include/` (`qubesdb.h` wire protocol, `qubesdb-client.h` API), `fuzz/`, `selinux/`, `windows/vs2022/` (project files only).
- Formatting: 4-space indent (2955 space-indented lines vs 92 tab lines), `if (` with a space, function brace mostly on the same line (80 vs 21). Lines: p95 75, p99 85; keep to 80. No formatter config; follow the file.
- Comments: Doxygen-style `/** ... @param ... @return */` above functions (`daemon/db-cmds.c:31-37`, `:91-95`), short `/* */` notes inside.
- Validators return `1` for OK and `0` for invalid (`verify_path()`, `daemon/db-cmds.c:38`; `verify_data()`, :80; `verify_hdr()`, :96).
- Untrusted input: messages from the other end of the vchan arrive as `untrusted_hdr` / `untrusted_data` and go through `verify_hdr()`, which allows each command only on the right interface, NUL-terminates and zero-pads the path, and checks `data_len` against `QDB_MAX_DATA` (`daemon/db-cmds.c:96-134`). Limits live in `include/qubesdb.h` (`QDB_MAX_DATA` 3072 at :93, `QDB_MAX_PATH` 64 at :94, `struct qdb_hdr` at :123). Reuse these and the error helpers (`discard_data_and_send_error`, [#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)) instead of new checks.
- Errors and logging: `fprintf(stderr, ...)` and `perror()` on Linux, `win_perror()` on Windows (`daemon/db-daemon.c:101-302`). Messages are one short line, sometimes prefixed `ERROR:` or `FATAL:` ("write attempted by read-only client", suggested in [#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)).
- Windows: 72 `_WIN32` conditionals across `daemon/`, `client/` and `include/`. A Linux-only change must keep the Windows branch compiling, and shared helpers must not assume POSIX.
- Warnings are errors: `client/Makefile:3` (`-Wall -Wextra -Werror`), `daemon/Makefile:2` (`-Wall -Werror`), `python/setup.py` (`-Werror`).
- Initialize at the declaration: "I'd prefer initializer at the declaration" over a separate `memset` ([#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86)).

## 3. Tests and CI

- `.gitlab-ci.yml` only includes the shared r4.3 templates: package builds for host fc41, Fedora/Debian/Arch/Ubuntu VMs, reproducibility checks, and the Windows build (`gitlab-host-qwt.yml`). There is no unit-test or lint job.
- Build locally with `make all` (needs `vchan` from qubes-core-vchan-xen or `vchan-socket`).
- Fuzz target (OSS-Fuzz style, `fuzz/db-daemon_fuzzer.c` with a seed corpus): `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz db-daemon_fuzzer` builds; plain `make -C fuzz` fails to link because the fuzzer has no `main()`, and the default target also needs `zip` (checked at `ec6e829`).
- Maintainers want tests running in CI when a PR adds them: "Can you make the tests run in CI too?" ([#81](https://github.com/QubesOS/qubes-core-qubesdb/pull/81), pointing at qubes-core-qrexec's CI).
- A daemon or client change is checked by building every target (CI) and running it in a qube; marmarek tests PRs in openQA and posts the failing journal ([#42](https://github.com/QubesOS/qubes-core-qubesdb/pull/42), [#53](https://github.com/QubesOS/qubes-core-qubesdb/pull/53)).

## 4. Packaging

- `rpm_spec/qubes-db{,-dom0,-vm}.spec.in`, `debian/` (plus `debian-quilt`, `series-debian-vm.conf`, `patches.debian` for Debian-only unit patches), `archlinux/PKGBUILD.in`; Windows binaries and headers listed in `.qubesbuilder`.
- `version` (4.3.4) and `debian/changelog` change only in Marek's `version X.Y.Z` commits (6 of 6 since Dec 2024); RPM `%changelog` is `@CHANGELOG@`. Don't touch them in a PR.
- New socket paths or files need the SELinux policy (`selinux/qubes-core-qubesdb.{te,fc}`) and the unit files updated, and must still work with SELinux off ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72), [#42](https://github.com/QubesOS/qubes-core-qubesdb/pull/42)).

## 5. Commits

Window 2024-12-14..`ec6e829`: 46 non-merge commits, 6 version bumps. Norms below exclude 16 commits from our account and from AI-assisted submissions (hippalectryon-0, starius), leaving 24.
- Subjects: median 35, p90 59 chars. 54% use `component: lowercase summary` (`windows:`, `ci:`, `client:`, `daemon:`, `python:`); the rest are capitalized sentences ("Allow restricting qubesdb write acccess on Linux", `d755337`). No trailing periods.
- Bodies: 6 of 24 have prose (median 4 lines, p90 9): what was wrong, then the change ("Look for the last '-', not the first one.", `caa0146`). Rafał Wojdyła's 13 commits (mostly `windows:` build work) carry only `Signed-off-by:`; nobody else signs off.
- Issue references in 4 of 24, as a bare `QubesOS/qubes-issues#N` or `Fixes QubesOS/qubes-issues#N`.
- Granularity: 10 `origin/pr/N` merges, median 1.5 commits per branch (half single-commit); a multi-commit PR splits by component ([#38](https://github.com/QubesOS/qubes-core-qubesdb/pull/38)).
- Authors (all commits): Rafał Wojdyła 13, Marek 12, Boris Nagaev 12 (AI-assisted, excluded), Aaron Rainbolt 2, Demi 2.

## 6. PR descriptions

Merged PRs by human authors created since 2023 (n=21, AI-marked and our own excluded).
- Visible words: median 9, p75 29, p90 53 (since Dec 2024: n=12, median 18, p90 53). 14% empty; 0% headings, 0% folds, 10% bullets; 38% link a qubes-issue, 14% a `Fixes` line; none mentions testing.
- The body is the commit message in 10 of 16 single-commit PRs, and 13 of 16 titles equal the commit subject. Windows PRs list their commits as bullets ([#74](https://github.com/QubesOS/qubes-core-qubesdb/pull/74)). Build-system dependencies are one line: `Requires https://github.com/QubesOS/qubes-builderv2/pull/210` ([#70](https://github.com/QubesOS/qubes-core-qubesdb/pull/70)).
- Examples: [#73](https://github.com/QubesOS/qubes-core-qubesdb/pull/73) is the three-line commit text (29 words); [#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72) gives the reason in two sentences and ends `Closes QubesOS/qubes-issues#10871.` (62 words). andrewdavidwong asks for `Closes QubesOS/qubes-issues#N` in the body so GitHub links the issue ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72), [#75](https://github.com/QubesOS/qubes-core-qubesdb/pull/75)).
- Closed without merge (12 human PRs): CI or dummy branches, work the maintainer was already doing ([#7](https://github.com/QubesOS/qubes-core-qubesdb/pull/7)), a tool with no clear use case ([#54](https://github.com/QubesOS/qubes-core-qubesdb/pull/54)), packaging that belongs in a shared rpm macro ([#34](https://github.com/QubesOS/qubes-core-qubesdb/pull/34)).
- Counterexamples: our and AI-marked PRs (n=10): median 96, p75 285 visible words.

## 7. What reviewers ask for

57 maintainer comments on other people's PRs (marmarek 50, HW42 3, DemiMarie 2).
- Use the existing helper and protocol rules: even a refused write must read its data and send `QDB_RESP_ERROR`; "Or, simply use `discard_data_and_send_error` here" ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)).
- Upgrade path: "Can you keep one of the sockets at old name?" so daemon and long-running clients survive an update; and which release it targets, R4.3 or R4.4+ ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)).
- History first: a missing response was intentional, "see 01789a8" ([#79](https://github.com/QubesOS/qubes-core-qubesdb/pull/79)).
- Use case before a new tool: "Why not simply `qubesdb-read` and look at its exit code?" ([#54](https://github.com/QubesOS/qubes-core-qubesdb/pull/54)).
- CI green on every build target before review ([#39](https://github.com/QubesOS/qubes-core-qubesdb/pull/39)); find the cause of a failure before a fix ([#42](https://github.com/QubesOS/qubes-core-qubesdb/pull/42)); "Have you tested if it works for you at all?" ([#53](https://github.com/QubesOS/qubes-core-qubesdb/pull/53)).
- Command-line parsing: don't rewrite `argc`/`argv`, use an index or `getopt_long` ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)); short options for new flags ([#57](https://github.com/QubesOS/qubes-core-qubesdb/pull/57)).
- Split unrelated changes into commits ([#38](https://github.com/QubesOS/qubes-core-qubesdb/pull/38)).
- Windows correctness: copying a client struct can desynchronize state ([#45](https://github.com/QubesOS/qubes-core-qubesdb/pull/45)).
- Accurate architecture in prose: one dom0 daemon per qube, no cross-qube sharing ([#83](https://github.com/QubesOS/qubes-core-qubesdb/pull/83)).

## 8. Avoid

- New ad-hoc validation where `verify_hdr()`, `verify_path()` and `verify_data()` apply; replies that break the request/response pairing ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)).
- Renaming sockets or paths without a compatibility path and SELinux update ([#72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72)).
- `memset` after declaration where an initializer works ([#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86)); code that compiles only on Linux.
- Version or changelog bumps; reformatting untouched lines.
- PR bodies longer than the commit message without a reason (repo p90: 53 words).

## 9. Sources

- Commit read: `ec6e82998c4a` (main, 8 Dec 2026); CI templates QubesOS/qubes-continuous-integration `47b178b`.

