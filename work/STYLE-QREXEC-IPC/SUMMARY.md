# STYLE-QREXEC-IPC: summary

All eight repositories have a guide in `repos/`, built from their code, CI configuration, git history and the full PR and review dataset. `FAMILY.md` lists the shared norms and 17 points (F1-F17) where the installed skills `qubes-code-quality` and `qubes-description-quality` are wrong, missing something, or too loose for these repositories, each with evidence and exact replacement text. No data was missing.

## Coverage
| Repository | Guide | Commit read | Commits analysed | PR dataset |
|---|---|---|---|---|
| qubes-core-qrexec | `repos/qubes-core-qrexec.md` | `af10573` (2026-12-07) | 136 since 2024-12-14 | 200 PRs (cap; created 2019-01..2026-12), 426 maintainer comments |
| qubes-core-qubesdb | `repos/qubes-core-qubesdb.md` | `ec6e829` (2026-12-08) | 46 since 2024-12-14 | 87 PRs (all), 57 comments |
| qubes-core-vchan-xen | `repos/qubes-core-vchan-xen.md` | `866285a` (2026-11-28) | 32 since 2024-12-14 | 49 PRs (all), 44 comments |
| qubes-core-vchan-socket | `repos/qubes-core-vchan-socket.md` | `e1da6da` (2024-12-10) | 0 in window, so all 42 | 1 PR (all), no review comments |
| qubes-gui-common | `repos/qubes-gui-common.md` | `f8237f6` (2026-11-10) | 10 since 2024-12-14, plus all-time | 31 PRs (all), 26 comments |
| qubes-linux-utils | `repos/qubes-linux-utils.md` | `3272160` (2026-12-09) | 59 since 2024-12-14 | 156 PRs (all), 224 comments |
| qubes-notification-proxy | `repos/qubes-notification-proxy.md` | `b8c3dd9` (2026-11-10) | 39 since 2024-12-14 | 22 PRs (all), 32 comments |
| qubes-rpm-oxide | `repos/qubes-rpm-oxide.md` | `7d453a2` (2025-05-28) | 3 in window, so all 190 | 22 PRs (all), 33 comments |

PR data came from `STYLE-DATA-20261214/prs/<repo>.jsonl` on the lab host (all eight `.done` markers present by 12:14 UTC). The guides cite it as `prs/<repo>.jsonl`.

## Main findings
- PR descriptions here are the commit message. The 240 merged PRs by human authors since 2023 have a median of 18 visible words (p90 89), none uses `<details>`, and 52 of 79 single-commit qrexec PRs repeat the commit message word for word. Our own 16 PRs in these repositories have a median of 400 visible words. The skills' 150/250-word budget is far above every repository's p90 (18-110); F1-F7 replace it with per-repository limits.
- Only Marek bumps `version` and `debian/changelog` (53 of 53 since Dec 2024); maintainers rejected version bumps in 4 PRs.
- Every PR commit lands in history (`origin/pr/N` merges or fast-forward), and maintainers asked for squashing back-and-forth commits in 8 PRs. That contradicts the "one revision on top, no force-push" rule in `REVIEW-RULES.md` and skill C5.2 (F14).
- The most frequent review themes are compatibility during upgrades and across protocol or ABI versions (42 comments on 25 PRs), CI or lint failures (19 PRs), and missing tests (12+ PRs). Reasons for closing without merge were duplicated checks, broken peers, unclear use cases, and work the maintainer had already done.
- Untrusted input uses `untrusted_` names and validate-then-copy everywhere, and the validators are shared (`libqubes-pure`, qrexec-daemon's `sanitize_*`, QubesDB's `verify_*`); F9 adds them to skill C2.3.
- Only qrexec runs lint; C repositories rely on `-Werror` package builds, Rust repositories run `cargo test` inside the package builds, and vchan-socket has no live CI (F8, F17).
- The only `Co-authored-by` trailers in these repositories' recent history are `sisyphus-dev-ai` lines on our own two merged commits (qubesdb `671215b`, linux-utils `3272160`), which supports the user's decision to drop them.

## Checks run
- `black -l80 --check qrexec` passes on qrexec main (black 26.12); pylint 4.2 with qrexec's `.pylintrc` reports 3 messages. imgconverter (linux-utils) and vchan-socket's tests are not black-formatted.
- `cargo fmt --all -- --check`: rpm-oxide clean, notification-proxy 12 diff hunks.
- qubesdb fuzz target: plain `make -C fuzz` fails to link; the clang/libFuzzer command builds. linux-utils: `make -C qrexec-lib check NO_REBUILD_TABLE=1` passes; `CFLAGS=--coverage` without `LDFLAGS=--coverage` fails with `undefined reference to __gcov_merge_add`.
- Every guide has the nine required sections and stays under 110 lines; no quote reaches 20 words; no host names, IP addresses or internal IDs appear in the guides or FAMILY.md.

## Limits
- vchan-socket has one PR and no review comments, so its sections 6 and 7 point to its siblings. rpm-oxide and gui-common have few recent commits or PRs, so their numbers are all-time and say so.
- qrexec's dataset holds the 200 most recently updated PRs (from 2019), not its full history.
- AI-assisted PRs were detected from explicit markers in bodies and commits (`Assisted-by:`, `LLM-assisted`, `Claude Code`, `Written with AI assistance`) plus the two known accounts; unmarked AI-written PRs may remain in the norms.
- The issues part of the dataset was not used; the task covers code, commits and PRs.

## Submissions and duplicates
This lane prepared no PR, issue, comment, mail or judge item, and has no proof folders for publishing, so the duplicate check doesn't apply.

## Files
- `repos/<repo>.md` (8 guides), `FAMILY.md`, `SUMMARY.md`, `STATUS`.
- `data/`: `repo-summary.csv`, `commit-stats.json`, `commits/<repo>.csv`, `pr-stats.json`, `family-stats.json`, `maintainer-comments.jsonl`, `style-metrics.json`, `README.md` (method).
