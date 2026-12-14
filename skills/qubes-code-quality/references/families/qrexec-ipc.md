# Family: qrexec-ipc

Inter-qube communication family: shared norms, differences.

Repositories: qubes-core-qrexec, qubes-core-qubesdb, qubes-core-vchan-xen, qubes-core-vchan-socket, qubes-gui-common, qubes-linux-utils, qubes-notification-proxy, qubes-rpm-oxide. Per-repository guides are in `repos/<repo>.md`; this file covers what they share and what the installed skills `qubes-code-quality` and `qubes-description-quality` get wrong or miss for them.

Data: the default branch of each repository (commits listed in each guide's section 9), the shared CI templates (QubesOS/qubes-continuous-integration `47b178b`), `git log --since=2024-12-14 --no-merges` (all history where the window is thin), and the PR dataset collected on 14 Dec 2026 (every PR of each repository; qrexec capped at the 200 most recently updated). Norms exclude bots, our own account, hippalectryon-0 and PRs that carry an AI marker (`Assisted-by:`, `LLM-assisted`, `Written with AI assistance`); those appear only as counterexamples. Numbers are in the study data.

| Repository | Test | Guide |
|---|---|---|
| qubes-core-qrexec | `xvfb-run ./run-tests` (`USE_ASAN=1` for ASan/UBSan); `env TERM=dumb ./run-vim-tests`; `make -C fuzz test` | [repos/qubes-core-qrexec.md](../repos/qubes-core-qrexec.md) |
| qubes-core-qubesdb | `make all`; fuzz target `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz` | [repos/qubes-core-qubesdb.md](../repos/qubes-core-qubesdb.md) |
| qubes-core-vchan-socket | `./run-tests` (no working CI) | [repos/qubes-core-vchan-socket.md](../repos/qubes-core-vchan-socket.md) |
| qubes-core-vchan-xen | `make all && make -C test`; `test/node` and `test/node-select` for a manual run | [repos/qubes-core-vchan-xen.md](../repos/qubes-core-vchan-xen.md) |
| qubes-gui-common | none here; build and run the consumers (qubes-gui-daemon, qubes-gui-agent-linux, the Windows GUI agent) | [repos/qubes-gui-common.md](../repos/qubes-gui-common.md) |
| qubes-linux-utils | `python3 -m coverage run -m unittest discover -v imgconverter -p test.py`; `make -C qrexec-lib check NO_REBUILD_TABLE=1`; `gptfixer/test.sh` | [repos/qubes-linux-utils.md](../repos/qubes-linux-utils.md) |
| qubes-notification-proxy | `cargo test` (run in the RPM, Debian and Arch package builds) | [repos/qubes-notification-proxy.md](../repos/qubes-notification-proxy.md) |
| qubes-rpm-oxide | `cargo test --all-features --release` (run in the package builds) | [repos/qubes-rpm-oxide.md](../repos/qubes-rpm-oxide.md) |

## 1. What holds across the family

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

## 2. Where the repositories differ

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
