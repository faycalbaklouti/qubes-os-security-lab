# Inter-qube communication family: shared norms, differences, and corrections to the general skills

Repositories: qubes-core-qrexec, qubes-core-qubesdb, qubes-core-vchan-xen, qubes-core-vchan-socket, qubes-gui-common, qubes-linux-utils, qubes-notification-proxy, qubes-rpm-oxide. Per-repository guides are in `repos/<repo>.md`; this file covers what they share and what the installed skills `qubes-code-quality` and `qubes-description-quality` get wrong or miss for them.

Data: the default branch of each repository (commits listed in each guide's section 9), the shared CI templates (QubesOS/qubes-continuous-integration `47b178b`), `git log --since=2024-12-14 --no-merges` (all history where the window is thin), and the PR dataset collected on 14 Dec 2026 (every PR of each repository; qrexec capped at the 200 most recently updated). Norms exclude bots, our own account, hippalectryon-0 and PRs that carry an AI marker (`Assisted-by:`, `LLM-assisted`, `Written with AI assistance`); those appear only as counterexamples. Numbers are in `data/`.

## 1 What holds across the family

### 1.1 One maintainer decides, a few people review
marmarek wrote 701 of the 842 maintainer review comments in the dataset (qrexec 367 of 426, linux-utils 201 of 224, qubesdb 50 of 57). DemiMarie reviews C and Rust API design (vchan-xen, notification-proxy, linux-utils), HW42 and ben-grande qrexec policy and tools, piotrbartman string validation in linux-utils, marmarta GUI and UX. Maintainer comments are short: median 21 words, p90 70.

### 1.2 Releases belong to the maintainer
All 53 changes to `version` since Dec 2024 are Marek's `version X.Y.Z` commits, which also update `debian/changelog`; RPM `%changelog` is generated from git (`@CHANGELOG@` in every spec). PRs that bumped the version were told to undo it in 4 PRs ("Do not bump version in random PR.", [linux-utils#98]); a needed bump or `shlibs` change is stated in the PR description instead ([linux-utils#75], [qrexec#217]).

### 1.3 Every PR commit lands in history
Merges are `Merge remote-tracking branch 'origin/pr/N'` commits (qrexec 25, qubesdb 10, linux-utils 10 since Dec 2024), and vchan-xen PRs have been fast-forwarded since 2024. So the PR title never enters git history (the `[kind:priority]` tag is harmless here), and each commit must build and read as final. Squashing back-and-forth commits before merge was requested in 8 PRs ("please squash the commits together (avoid broken state in the git history)", [linux-utils#152]); moving unrelated changes or code movement into their own commits in 5 ([qrexec#213]).

### 1.4 Commit messages
| Repository | Commits (norm) | Subject median / p90 | Prefixed | Body with prose |
|---|---|---|---|---|
| qubes-core-qrexec | 122 | 42 / 57 | 25% | 79 of 122, median 3 lines |
| qubes-core-qubesdb | 24 | 35 / 59 | 54% | 6 of 24 (Windows commits carry only Signed-off-by) |
| qubes-core-vchan-xen | 25 | 31 / 50 | 76% | 3 of 25 (same) |
| qubes-core-vchan-socket (all-time) | 42 | 30 / 51 | 5% | 9 of 42 |
| qubes-gui-common | 7 | 47 / 55 | 100% | 5 of 7 (mostly a bare issue line) |
| qubes-linux-utils | 41 | 46 / 58 | 34% | 32 of 41, median 3 lines |
| qubes-notification-proxy | 26 | 39 / 50 | 23% | 21 of 26, median 3 lines |
| qubes-rpm-oxide (all-time) | 176 | 35 / 48 | 7% | 158 of 176, median 1 line |

Shared habits: imperative subjects, no trailing period, at most about 60 characters; after a `component:` prefix the summary is lowercase (81 of 91 prefixed subjects); without a prefix it is a capitalized sentence. Bodies are 1-4 wrapped lines on cause and effect. References are `Fixes QubesOS/qubes-issues#N`, a bare `QubesOS/qubes-issues#N` line for related work, `Fixes: <sha> "<subject>"` for a regression (qrexec `f0124b2`), or ben-grande's `For: <url>`. Only Rafał Wojdyła (Windows) adds `Signed-off-by`. No maintainer or contributor commit in the window carries an AI marker or `Co-authored-by`; the only such trailers are `Co-authored-by: sisyphus-dev-ai` on our own two merged commits (qubesdb `671215b`, linux-utils `3272160`), which are now in upstream history.

### 1.5 PR descriptions are the commit message
| Repository | Merged human PRs (since 2023) | Visible words median / p75 / p90 | Body = commit message (single-commit PRs) |
|---|---|---|---|
| qubes-core-qrexec | 127 | 19 / 50 / 90 | 52 of 79 |
| qubes-linux-utils | 53 | 21 / 47 / 105 | 22 of 31 |
| qubes-core-qubesdb | 21 | 9 / 29 / 53 | 10 of 16 |
| qubes-notification-proxy | 15 | 29 / 42 / 65 | 8 of 9 |
| qubes-core-vchan-xen | 13 | 7 / 25 / 37 | 2 of 5 |
| qubes-gui-common (all-time) | 19 | 6 / 10 / 18 | n/a |
| qubes-rpm-oxide (all-time) | 17 | 35 / 100 / 110 | n/a |
| qubes-core-vchan-socket (all-time) | 1 | 18 | 1 of 1 |

Pooled: 240 merged human PRs since 2023, median 18 visible words, p75 45, p90 89; 6 exceed 150 words and 2 exceed 250. None uses `<details>`; 5 of 240 use headings (4 in qrexec, 1 in notification-proxy); bullets mostly list the commits of a multi-commit PR. Titles equal the commit subject (71 of 79 single-commit qrexec PRs, 30 of 31 in linux-utils). Test notes are rare and one line ("Tested briefly.", [linux-utils#140]) or a short command with its output ([notification-proxy#15]). Our own 16 PRs in these repositories have a median of 400 visible words; the two that were merged had 103 and 168.

### 1.6 Code
- `untrusted_` naming and validate-then-copy are universal: qrexec-daemon's `/* sanitize start */ ... /* sanitize end */` blocks, QubesDB's `verify_hdr()`, linux-utils' `qrexec-lib`, imgconverter's `del untrusted_*`, notification-proxy and rpm-oxide in Rust.
- Shared validators exist and are reused across languages: `libqubes-pure` (`qubes_pure_*`, linux-utils `qrexec-lib/pure.h`) is called over FFI by notification-proxy (`src/lib.rs:285-297`). A second copy of an existing check was a rejection reason ([qrexec#115]).
- Every C Makefile builds with `-Werror`; none has a formatter config. Follow the file: indentation is 4 spaces in most files but vchan-xen and vchan-socket mix tabs and spaces, and some `windows/` files are CRLF.
- Compatibility comes up in 42 maintainer comments on 25 PRs: mixed old and new daemon/agent during an update ([qrexec#182], [qrexec#141]), protocol versions (`QREXEC_PROTOCOL_VERSION`, `QUBES_GUID_PROTOCOL_VERSION_MINOR` plus `QUBES_GUID_MIN_*`), library ABI ([linux-utils#152], [vchan-xen#32]), public Python API ([qrexec#223]), socket names during upgrade ([qubesdb#72]), and the release a change targets.

### 1.7 Tests and CI
Only qrexec runs lint (black `-l80` and pylint). qrexec and linux-utils run unit tests in GitLab CI; the Rust repositories run `cargo test` inside the RPM, Debian and Arch package builds; qubesdb, vchan-xen and gui-common only build (vchan-xen and qubesdb also for Windows); vchan-socket has no live CI and is exercised by qrexec's. openQA runs for qrexec and for PRs that maintainers schedule (`openQArun TEST=...`). Build or lint failures were pointed out in 19 PRs ("This fails to build, see CI logs.", [notification-proxy#20]); tests were asked for in at least 12 (qrexec#83, #123, #135, #170, #182; linux-utils#87, #113, #136, #152; qubesdb#81; rpm-oxide#14, #23).

### 1.8 Why PRs were closed without merge
CI-trigger or conflict branches by maintainers; work the maintainer had already done ([linux-utils#18], [linux-utils#55]); abandoned after review ([linux-utils#86]); not applicable to supported releases ([linux-utils#101]); a change that broke a working peer ([qrexec#98]); a duplicated check ([qrexec#115]); no stated use case or reason ([qubesdb#54], [qrexec#247]); a design the maintainer declined ([linux-utils#112]).

### 1.9 AI-assisted submissions in the data
Six of seven AI-marked PRs were merged. Most are short: starius' four qubesdb PRs (68-89 visible words, plain paragraphs, an `Assisted-by:` line) and marmarek's own linux-utils#154 (77 words, "Disclaimer: LLM-assisted"); one qrexec PR of 339 words that names Claude Code was merged too (qrexec#235). Disclosure did not block merging. Our account's PRs are the long outliers (section 1.5).

## 2 Where the repositories differ
| Repository | Language | Lint / format in CI | Tests in CI | Special rules |
|---|---|---|---|---|
| qubes-core-qrexec | C + Python | black `-l80`, pylint | `./run-tests`, vim tests, fuzz | protocol negotiation, SELinux, public Python API |
| qubes-core-qubesdb | C | none | build only (incl. Windows) | `_WIN32` branches, SELinux, `verify_*` helpers |
| qubes-core-vchan-xen | C | none | build only (incl. Windows) | Xen version switches at build time, soname |
| qubes-core-vchan-socket | C + Python tests | none (no CI) | none here; qrexec's CI | must mirror vchan-xen semantics |
| qubes-gui-common | C headers | none | build only | protocol version recipe, consumers merged together |
| qubes-linux-utils | C, Python, shell | none | imgconverter, `qrexec-lib check`, gptfixer | `libqubes-pure` ABI, boot variants, per-VM cost |
| qubes-notification-proxy | Rust | none (not rustfmt-clean) | `cargo test` in package builds | distro-packaged crates, Arch lockfile |
| qubes-rpm-oxide | Rust | none (rustfmt-clean) | `cargo test` in package builds | oldest supported dom0, corpus tests |

## 3 Corrections to the installed skills

**F1. `qubes-description-quality` section 0 (baseline): wrong for this family.** It says merged QubesOS PRs have a median of 190 visible words. Here the median is 18 (n=240, section 1.5). Replacement for the sentence:
> Our own numbers [FA]: merged PRs in the repositories FA sampled have a median of 190 visible words. In the inter-qube repositories (qrexec, QubesDB, vchan, gui-common, linux-utils, notification-proxy, rpm-oxide) the 240 merged PRs by human authors since 2023 have a median of 18 visible words (p90 89) and no folds (`qubes-code-quality/references/repos/FAMILY.md`).

**F2. D2.2 budgets: too loose.** A 150-word target and 250-word limit are above the p90 of every repository here (18-110). Add after the budget table:
> Repository budget: the visible text stays at or below the repository's p90 for merged human PRs, from `references/repos/<repo>.md` section 6 of `qubes-code-quality` (gui-common 20, vchan-xen 40, qubesdb 55, notification-proxy 65, qrexec 90, linux-utils 105, rpm-oxide 110; vchan-socket uses qrexec's). Where that is lower than the table, it wins. A `sec` item may add its grounds paragraph (D4.1, at most 70 words) on top; folds (D2.6) never count.

**F3. D2.1 shape: partly too strict.** "Plain paragraphs, no headings" is confirmed (0-3% headings). But separate what-breaks, cause-and-fix and verification paragraphs don't fit the budget, and maintainers' bodies start from the cause, often naming a function ("local_pid is not set yet there, so waitpid() waited for any child.", [qrexec#248]). Replacement for items 1 and 3:
> 1-3. What breaks, cause and fix: in repositories whose PR bodies repeat the commit message (qrexec, linux-utils, qubesdb, notification-proxy), use the commit message body here. Its first sentence states the effect; a function or variable name is fine when the effect is internal to the component. A multi-commit PR may list its commits as bullets (qubesdb#74, vchan-xen#44, notification-proxy#18).

**F4. D2.8: confirmed, and should be the default.** Replace "may be" with:
> For a one-commit PR, the description is the commit message plus one verification sentence, and the PR title is the commit subject plus the `[kind:priority]` tag (qrexec: 52 of 79 single-commit PR bodies repeat the commit message and 71 of 79 titles equal the subject).

**F5. D6 row 12 (titles): wrong for PRs here.** "Symptom-not-fix title" fits issues (D3.3) but not PRs in this family, whose titles are the imperative commit subject ("Increase default connection timeout to 10s", [qrexec#225]). Replacement for the start of row 12:
> Title valid: for an issue, a symptom-not-fix title (D3.3); for a PR, the main commit's subject in the repository's prefix and casing style; then for both the `[<kind>:<priority>]` suffix...

**F6. D2.6 folds: missing calibration (the user's decision to keep folds stands).** Add:
> No human PR in the inter-qube repositories uses `<details>` (0 of 240), so ours are the only folds a maintainer sees there: place them after the verification sentence and before the `Fixes` and disclosure lines, keep the visible text within the repository budget, and keep each `<summary>` to one line.

**F7. D2.1 item 4 (verification) and D2.3: too loose for this family.** Test notes appear in 0-29% of merged PRs and are one line. Replacement for item 4's budget:
> Verification: one sentence (at most 30 words) with where it ran, the before and after result and the proof link; a short command with its decisive output is acceptable in notification-proxy style (notification-proxy#15, #17).

**F8. `qubes-code-quality` C2.2: incomplete for repositories without lint.** Add:
> In the inter-qube family only qubes-core-qrexec has a lint job (black `-l80` with Fedora's current black, pylint with `.pylintrc`). Elsewhere the package build is the check: every C Makefile uses `-Werror`, and Rust tests run in RPM `%check`, Debian `dh_auto_test` and Arch `check()`. Don't run black, clang-format or `cargo fmt` over files that aren't already formatted that way (linux-utils `imgconverter/`, vchan-socket `tests/`, notification-proxy); format only the lines you add, in the file's style.

**F9. C2.3: confirmed; missing the shared helpers.** Add:
> Reuse the existing validators: `libqubes-pure` (`qubes_pure_validate_file_name_v2`, `qubes_pure_validate_symbolic_link_v2`, `qubes_pure_string_safe_for_display`, `qubes_pure_sanitize_string_safe_for_display`, `qubes_pure_is_valid_qube_name`, `qubes_pure_parse_nonneg_ll`), also from Rust over FFI; qrexec-daemon's `sanitize_message_from_agent()`, `validate_request_id()`, `validate_service_name()` and `sanitize_name()` between `/* sanitize start */` and `/* sanitize end */`; qrexec's `sanitize_domain_name()` and `sanitize_service_name()`; QubesDB's `verify_hdr()`, `verify_path()` and `verify_data()`. In Python, `del` the `untrusted_` variable after copying the checked value. A second copy of an existing check is a rejection reason (qrexec#115).

**F10. C2.6: "Windows code keeps its CRLF endings" is too broad; asserts and ABI are missing.** In vchan-xen, 8 files under `windows/` are CRLF and 10 are LF (`git ls-files --eol`), and the Linux code mixes tab- and space-indented files. Replacement for that sentence, plus additions:
> Keep each file's line endings and indentation as they are (QWT repositories and some files under qubes-core-vchan-xen `windows/` are CRLF, others LF; vchan-xen and vchan-socket mix tab- and space-indented files); new Linux C code uses 4 spaces, no tabs, no trailing spaces (linux-utils#152). Warnings are fatal (`-Werror` in every Makefile). `assert()` marks impossible states only, never input validation, and nothing works around `NDEBUG` (linux-utils#119). An exported library function keeps its signature: add a `_v2` or `_ext` function and keep the old one as a wrapper (linux-utils#152).

**F11. C1.4 must-keep-working list: missing the family's usual cases.** Add:
> In the inter-qube repositories the list includes: an old agent with a new daemon and the reverse during an update (qrexec#182, #141), SELinux enforcing and disabled (qubesdb#42, #72), the "simple" initramfs variant and Debian/Arch boot hooks (linux-utils#146, #116), the Windows build (qubesdb, vchan-xen, gui-common), preloaded disposables and qubes without a GUI (notification-proxy#13), and CPU use of every `qrexec-daemon` in dom0 (vchan-xen#48).

**F12. C4.4: keep-in-sync list incomplete.** Add after the spec/debian/manpage sentence:
> Also keep in step: SELinux policy (`selinux/` in qrexec, qubesdb, linux-utils), Debian `shlibs` for new exported symbols (linux-utils `caf6beb`), `archlinux/Cargo.lock` for new crates because Arch builds use `--locked` (notification-proxy `0d64d92`, rpm-oxide#30), and the Windows build for shared sources and headers. New crates must already be packaged in Fedora, Debian and Arch.

**F13. C5.1: confirmed, with additions.** The 60-character cap and 2-8 line bodies match (subject p90 48-59). Add:
> After a `component:` prefix the summary starts lowercase (81 of 91 prefixed subjects in the inter-qube family); prefix use is per repository, from 7% (rpm-oxide) to 76% (vchan-xen). A regression fix may cite the commit it fixes as `Fixes: <sha> "<subject>"` (qrexec `f0124b2`).

**F14. C5.2 and REVIEW-RULES.md step 2: wrong for this family.** "One revision on top, no force-push unless asked" leaves fixup commits in history, because these repositories keep every PR commit (section 1.3); maintainers asked to squash in 8 PRs. Replacement:
> In repositories merged as `origin/pr/N` merge commits or fast-forward (the inter-qube family), every PR commit lands in history. Push a review revision on top while the review is open; once the maintainer approves it or asks, squash it into the commit it corrects and force-push ("please squash the commits together (avoid broken state in the git history)", linux-utils#152). Code movement and behaviour changes stay separate commits (qrexec#213).

**F15. C4.3 tests-first split: compatible, with one condition.** Not requested in this family, but not contradicted. Add:
> Each commit must build and pass on its own (linux-utils#152), so the tests-first commit holds only tests that pass on `main`.

**F16. D5.1 replies: confirmed.** The 80-word limit matches maintainers' own comments (median 21, p90 70 words, n=842).

**F17. `references/repos.md` rows: update three, add five.** Replacement rows for the summary table:
> | qubes-core-qrexec | `xvfb-run ./run-tests` (pytest plus C socket tests; `USE_ASAN=1` for ASan/UBSan), `env TERM=dumb ./run-vim-tests`, `make -C fuzz test` | lint: black `-l80` + pylint on `qrexec/`; C `-Werror` | 80 | `qrexec/tests/{policy,tools,socket}/`, `fuzz/` | 42 / 57 (since Dec 2024); 25% prefixed (`tests:`, `rpm:`, `policy:`, `daemon:`, `qrexec-agent:`) |
> | qubes-core-qubesdb | builds only (host, VMs, Windows) | none; C `-Werror` | 80 (C) | `fuzz/` (libFuzzer target) | 35 / 59; 54% prefixed (`windows:`, `ci:`, `client:`, `daemon:`) |
> | qubes-linux-utils | unittest on `imgconverter`, `make -C qrexec-lib check NO_REBUILD_TABLE=1` (also RPM `%check`), `gptfixer/test.sh` | none; C `-Werror`; `imgconverter` not black-formatted | 80 | `qrexec-lib/validator-test.c`, `imgconverter/qubesimgconverter/test.py`, `gptfixer/` | 46 / 58 (since Dec 2024); 34% prefixed (`initramfs:`, `rpm:`, `tests:`, `debian:`) |
> | qubes-core-vchan-xen | builds only (host, VMs, Windows) | none; C `-Werror` | 80; mixed tabs/spaces, some CRLF in `windows/` | `test/` (manual programs) | 31 / 50; 76% prefixed (`windows:`, `ci:`) |
> | qubes-core-vchan-socket | no CI; `./run-tests`; exercised by qrexec CI | none; C `-Werror` | 80 | `tests/` (cffi) | 30 / 51 (all-time); capitalized sentences |
> | qubes-gui-common | builds only | none (headers) | 80 | none; test with gui-daemon and gui-agent | 47 / 55; `gui-protocol:`, `ci:` |
> | qubes-notification-proxy | builds only; `cargo test` in RPM, Debian and Arch builds | none (not rustfmt-clean) | 100 | `src/lib.rs` `#[cfg(test)]` | 39 / 50; 23% prefixed (`archlinux:`, `debian:`) |
> | qubes-rpm-oxide | builds only (r4.2, r4.3); `cargo test --all-features` in package builds | rustfmt-clean, no CI job | 100 | `#[cfg(test)]`, `rpm-writer/tests/`, `data/` | 35 / 48 (all-time); capitalized sentences |

Checked claims in `references/repos.md` that hold: plain `make -C fuzz` fails to link in qubesdb and the clang/libFuzzer command builds; linux-utils' check needs `LDFLAGS=--coverage` whenever `CFLAGS` has `--coverage` (`undefined reference to __gcov_merge_add` otherwise); `caf6beb` adjusts the Debian dependency generator for `libqubes-pure0`; qrexec's CI commands are as listed (verified at `af10573`).

[linux-utils#18]: https://github.com/QubesOS/qubes-linux-utils/pull/18
[linux-utils#55]: https://github.com/QubesOS/qubes-linux-utils/pull/55
[linux-utils#75]: https://github.com/QubesOS/qubes-linux-utils/pull/75
[linux-utils#86]: https://github.com/QubesOS/qubes-linux-utils/pull/86
[linux-utils#98]: https://github.com/QubesOS/qubes-linux-utils/pull/98
[linux-utils#101]: https://github.com/QubesOS/qubes-linux-utils/pull/101
[linux-utils#112]: https://github.com/QubesOS/qubes-linux-utils/pull/112
[linux-utils#140]: https://github.com/QubesOS/qubes-linux-utils/pull/140
[linux-utils#152]: https://github.com/QubesOS/qubes-linux-utils/pull/152
[notification-proxy#15]: https://github.com/QubesOS/qubes-notification-proxy/pull/15
[notification-proxy#20]: https://github.com/QubesOS/qubes-notification-proxy/pull/20
[qrexec#98]: https://github.com/QubesOS/qubes-core-qrexec/pull/98
[qrexec#115]: https://github.com/QubesOS/qubes-core-qrexec/pull/115
[qrexec#141]: https://github.com/QubesOS/qubes-core-qrexec/pull/141
[qrexec#182]: https://github.com/QubesOS/qubes-core-qrexec/pull/182
[qrexec#213]: https://github.com/QubesOS/qubes-core-qrexec/pull/213
[qrexec#217]: https://github.com/QubesOS/qubes-core-qrexec/pull/217
[qrexec#223]: https://github.com/QubesOS/qubes-core-qrexec/pull/223
[qrexec#225]: https://github.com/QubesOS/qubes-core-qrexec/pull/225
[qrexec#247]: https://github.com/QubesOS/qubes-core-qrexec/pull/247
[qrexec#248]: https://github.com/QubesOS/qubes-core-qrexec/pull/248
[qubesdb#54]: https://github.com/QubesOS/qubes-core-qubesdb/pull/54
[qubesdb#72]: https://github.com/QubesOS/qubes-core-qubesdb/pull/72
[vchan-xen#32]: https://github.com/QubesOS/qubes-core-vchan-xen/pull/32
