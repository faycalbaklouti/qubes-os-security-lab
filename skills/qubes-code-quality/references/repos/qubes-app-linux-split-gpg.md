# qubes-app-linux-split-gpg

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python, C |
| Test | integration tests `tests/splitgpg/tests.py` in a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v splitgpg.tests/TC_00_Direct_<template>`; build `make -C src` (`-Werror`) |
| Lint | none in CI |
| Reuse | `validate_fd_argument()`, `sanitize_string_from_vm()`, `parse_options()`; a new gpg option is three lines in the tables of `src/gpg-common.h` |
| Fixtures | `TC_00_Direct` tests that run the client in the frontend qube (`self.frontend.run(...)`) |

Read at `main` 7cf73390709f (2026-12-07). Data: 124 PRs (Aug 2015 to Dec 2026), 48 non-merge commits since 2024-12-14. Norm sets leave out version bumps, bots, our account and AI or agent-style submissions (see the family guide, "Who defines the norm").

## 1. What it is

Split GPG (v1): `qubes-gpg-client` in an app qube passes a gpg command line over qrexec (`qubes.Gpg`) to `gpg-server` in the key-holding qube, which runs `gpg2` only with an allow-listed set of options and file descriptors; `qubes.GpgImportKey` imports public keys. Two small C programs, a bash wrapper that maps mail-client command lines onto the client, and dom0 integration tests. New features go to split-gpg2; marmarek on [#79](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/79): probably "not worth investing too much time" here because of split-gpg2.

## 2. Code style

- Layout: `src/` C (`gpg-client.c`, `gpg-server.c`, `gpg-common.[ch]` option parser, `gpg-list-options.c`, `multiplex.[ch]`), `gpg-client-wrapper` (bash), `qubes.Gpg.service` and `qubes.GpgImportKey.service` (sh), `qubes-gpg.sh` (profile.d), `doc/*.rst` manpages, `tests/` (Python, dom0).
- C formatting: 4-space indent, no tabs (0 tab-indented C lines), `if (x)` spacing, K&R braces on statements. Function braces appear both ways (`gpg-common.c:39` same line, `:69-72` own line): follow the function you edit. 44 of 1,756 C lines exceed 79 columns, so keep new lines within 80 and don't reflow old ones.
- Errors: `err(1, ...)`, `errx(1, ...)`, or `perror()` then `exit(1)`. `abort()` and `assert()` only for states that can't happen (`gpg-common.c:56`). Messages are plain ASCII (marmarek on [#50](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/50): "Please avoid using non-ASCII characters in the error messages").
- Input from the client qube carries the `untrusted_` prefix (148 identifiers) until checked where it enters: `validate_fd_argument()` (`gpg-common.c:39`), `sanitize_string_from_vm()` (`:230`, every argv must be printable UTF-8), `parse_options()` (`:250`, getopt against allow-lists). The server prints no getopt errors (`opterr = 0`, `:318`) to keep error paths out of the attack surface. Reuse these; don't add a second parser.
- A new gpg option is three lines in `src/gpg-common.h`: the enum (`:20`), `gpg_allowed_options[]` (`:124`) and `gpg_long_options[]` (`:255`), each in alphabetical order with the right has_arg (`90d24ae87b`, `ea0f9ee344`). marmarek sent people there twice ([#4](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/4); [#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107): "Maybe simply add it to allowed options in `src/gpg-common.h` instead?"). Sub-options of `--list-options`, `--verify-options` and `--export-options` live in the `struct listopt` tables inside `parse_options()`.
- The tables in a header break the general "no code in headers" rule, but they are this repo's design. Extend them; don't move them.
- `gpg-client-wrapper` is bash: one `case "$1" in` arm per option with `shift` or `shift 2`. Keep arguments in arrays (`origargs=( "$@" )`, `:9`; marmarek on [#17](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/17): "Use array, otherwise options with spaces will be broken").
- Readability beats defensive cleverness. On [#111](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/111) marmarek objected to "too much pointer arithmetic" and asked for array indices. On [#50](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/50): "this level of asserting everything is harmful".
- Tests are Python, black-formatted at 80 columns since `b51385a655` ("Format integration tests with black"; 30 lines have drifted since, against 187 at `-l88`); `tests/test_thunderbird.py` and `test_evolution.py` are not. Use `assertEqual` (old `assertEquals` calls were replaced repo-wide).

## 3. Tests and CI

- `.gitlab-ci.yml` includes only the shared r4.3 templates: package builds for dom0 (host-fc41) and Fedora, Debian, Ubuntu and Arch VM templates, plus install and reproducible-build jobs. No lint or unit-test job.
- Build: `make -C src` with `CFLAGS+=-Wall -Wextra -Werror -O -g -fPIC -pthread` (`src/Makefile:1`), so any new warning breaks the build. `make -C doc manpages` needs pandoc.
- Integration tests: `tests/splitgpg/tests.py` (`TC_00_Direct` 14 tests, `TC_10_Thunderbird` 3, `TC_20_Evolution` 3, each run per template), registered through the `qubes.tests.extra.for_template` entry point (`tests/setup.py`). They ship in `qubes-gpg-split-dom0` and `qubes-gpg-split-tests`. openQA runs them on PRs: 59 of 124 PRs carry a qubesos-bot "OpenQA test summary" comment.
- Local run, only in a disposable test dom0 (the suite creates and removes `test-inst-*` qubes): `sudo -E python3 -m qubes.tests.run -v splitgpg.tests/TC_00_Direct_<template>`. The argument is a name prefix (`qubes/tests/run.py` epilog); `--list` prints the names.
- What a fix adds: a `TC_00_Direct` test that runs the client inside the frontend qube (`self.frontend.run(...)`). marmarek on [#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90): "You need to run it in some VM (frontend one?), see other tests". `test_080_option_parser` checks every allowed option against `gpg --dump-options`, so a wrong has_arg fails it. Changed error texts need its expected strings updated ([#78](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/78), [#81](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/81)).

## 4. Packaging

- RPM: `rpm_spec/gpg-split.spec.in` (VM: `qubes-gpg-split` plus `qubes-gpg-split-tests`) and `rpm_spec/gpg-split-dom0.spec.in` (`qubes-gpg-split-dom0`, the test module). Debian: `debian/control` (`qubes-gpg-split`, `qubes-gpg-split-tests`) with `*.install` lists. Arch: `archlinux/PKGBUILD.in`. Builder v2 reads `.qubesbuilder`.
- A new installed file goes into the `Makefile` install target and into `debian/qubes-gpg-split.install`; the RPM `%files` and the PKGBUILD must agree. marmarek on [#88](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/88): "If you remove this bcond, please cleanup its usage in the spec too."
- `version` and `debian/changelog` change only in the maintainer's `version X.Y.Z` commits (34 of 34 such commits since 2022 are marmarek's). The Debian changelog lists commit subjects, and the RPM changelog is generated (`@CHANGELOG@`). A PR never bumps either.
- `main` serves all supported releases (no release branches besides an old `master`).

## 5. Commits

| Measure (norm, n=31 since 2024-12-14) | Value |
|---|---|
| Subject length median / p90 | 43 / 59 chars (2 over 60) |
| Prefixed `component: summary` | 68% (`tests:` 19, `ci:` 1, `qubes-gpg.sh:` 1) |
| Case after a prefix / without one | lowercase 20 of 21 / capitalised 9 of 10 |
| Ends with a period | 0 |
| Has a body / body lines (median) | 81% / 3 |

- Examples: `Allow --no-armor option`, `Fix OOB write in process_in`, `tests: fix setting up IMAP on Whonix`, `qubes-gpg.sh: default QUBES_GPG_DOMAIN to @default when unconfigured`.
- The body says why in prose wrapped at 72. A security-relevant fix states the impact precisely and credits the reporter with `Reported-by:` (`9502b1cf28`). Issue lines: `Fixes QubesOS/qubes-issues#N` for a full fix (`6d97051769`), a bare `QubesOS/qubes-issues#N` for related work.
- One logical change per commit; refactors go in a separate commit after the fix (alyssais, [#54](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/54): fix first, then "Make fd path replacement length check clearer"). marmarek on [#80](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/80): "This new feature is not mentioned in the commit message."
- Committers: marmarek 36 of 48, Simon Gaiser 4, Kunal Mehta 2, Frédéric Pierret 1, Demi Marie Obenour 1. All merges are marmarek's `Merge remote-tracking branch 'origin/pr/N'`, so PR commits land as they are.

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 111 | 17 / 32 |
| maintainers and team | 79 | 11 / 23 |
| other humans | 32 | 30 / 59 |
| created since 2024-12-14 | 17 | 23 / 42 |

- 16% of merged bodies are empty, 0.9% use headings, 1.8% bullets, no `<details>` folds and no code blocks. 32% reference an issue (often only in the commit). 59% have one commit.
- A typical body is the commit message, or one or two plain sentences on why. Test notes are rare (4%); openQA results come from the bot, not the author.
- Examples: [#123](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/123) (HW42): the commit message as body, ending "we got very lucky and while a dangerous error it turns out to not be a (exploitable) vulnerability". [#112](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/112) (legoktm): "This is d657ab7 but for the Debian package", then context below a `----` line. [#54](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/54) (alyssais): before/after command output, and it says plainly why it's not a security issue.
- Closed unmerged (9): [#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107) patched the wrapper when the allow-list was the right layer (redone as [#108](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/108)); [#79](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/79) rested on a wrong diagnosis; [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/12) and [#13](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/13) renamed the Arch package against the name used everywhere else; [#14](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/14) and [#16](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/16) were superseded by maintainer commits.

## 7. What reviewers ask for

- Fix it at the owning layer: allowed options go in `gpg-common.h`, not wrapper special cases ([#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107), [#4](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/4)).
- Mixed client and server versions must keep working ([#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90): "This will break if somebody upgrades server but not the client"). Tightening that brings little gets dropped.
- Tests that go red: update `test_080_option_parser` when messages change ([#78](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/78)), run commands in a VM ([#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90)), and fix tests that openQA shows failing ([#81](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/81), [#82](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/82)).
- Readable C: indices over pointer arithmetic, and asserts only where they mean something ([#111](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/111), [#50](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/50)).
- Portability: `/bin/true`, not `/usr/bin/true` ([#68](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/68), "not every system have merged /usr"); bash arrays ([#17](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/17)); the build environment's CFLAGS ([#39](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/39)).
- Commit hygiene: describe every behaviour change in the commit message ([#80](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/80)), rebase on conflicts ([#70](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/70)), sign commits ([#36](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/36)), and put follow-ups in a separate PR so they don't block this one ([#43](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/43)).
- Rejection signals: a change outside the allow-list design, a protocol tightening without user value, or a cause the maintainer can show is wrong ([#79](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/79)).

## 8. Avoid

- Wrapper-level workarounds for something the C allow-list should decide; ignoring an option that changes gpg's output semantics (marmarek on [#61](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/61) about `--utf8-strings`).
- Non-ASCII in messages, asserts that restate getopt, and pointer arithmetic across buffers.
- Breaking old-client/new-server combinations, or the reverse.
- Version bumps, `debian/changelog` edits, and reformatting untouched C or the non-black test files.
- New features here when split-gpg2 is the place for them.

## 9. Sources

- Code: `main` 7cf73390709f; files cited above with line numbers at that commit.
- Commits: `git log --since=2024-12-14 --no-merges` (data/commits-qubes-app-linux-split-gpg.json, data/commit-stats-norm.json).
- PRs: the PR dataset collected on 14 Dec 2026 (prs/qubes-app-linux-split-gpg.jsonl, 124 PRs); per-PR rows in data/prs-qubes-app-linux-split-gpg.csv; openQA bot counts in data/openqa-bot-usage.json.
- Qubes coding style: https://doc.qubes-os.org/en/latest/developer/code/coding-style.html
