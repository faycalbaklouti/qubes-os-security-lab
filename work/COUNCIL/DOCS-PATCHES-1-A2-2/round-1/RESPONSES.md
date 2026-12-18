# DOCS-PATCHES-1-A2-2, round 1: answers (author Claude Opus 5.5)

Pages: the eight first-pass evidence pages in `patches/` (core-agent-admin-client, gui-agent, gui-daemon, qrexec, qubesdb-linux-utils, split-gpg, stubdom-virt, u2f-usb).

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 33 cuts. The cuts were applied by hand to the page sources, except where a cut drops a fact the brief requires to keep or breaks a rule of the description skill. Verbatim log blocks were not touched.

`git diff --shortstat` against the base commit, before this round: 8 files changed, 766 insertions(+), 423 deletions(-); after the answers below: 8 files changed, 758 insertions(+), 423 deletions(-). The answers changed wording inside lines, so the line counts barely move; the text is shorter where cuts removed repeated sentences, and a few sentences were added where the reader asked for missing context.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | core-agent lead "The three hardening patches fix ..." | applied with a change: the lead keeps "the first versions", because the point of each of these pages is that its results are for earlier versions (the reader's own answer 2); it no longer starts with "This page records" |
| 2 | "The second review ... changed two patches, so most results cover versions no longer in this folder." | applied with a change: "The second review pass on 30 November 2026 changed two of them, so most results below cover versions that are no longer in this folder." |
| 3 | "Neither changed nor retested in the second pass." | applied |
| 4 | DELETE "These were not changed:" | applied |
| 5 | gui-agent lead starting with the patch name | applied with a change: "The first-pass patch for the GUI agent of Linux qubes hardens how the agent reads ...", then "It is `qubes-gui-agent-linux.patch`.", so the first sentence names no code |
| 6 | "was neither changed nor retested in the second review on 30 November 2026" | applied (here and on the qubesdb, u2f-usb pages), with "review pass" kept as the name of that step |
| 7 | "The lab host ran the Ubuntu cloud kernel 7.0.0-1018 on x86_64, with" | applied |
| 8 | DELETE "Every other case is the same in both runs." | applied: "compiles out only the three cases" says it |
| 9 | positive controls sentence | applied with a change: keeps that the cases passing before the fix are the positive controls |
| 10 | gui-daemon lead | applied with a change: keeps "tested here for findings F1 to F8" |
| 11 | "The repaired patch has 15 commits. See the second-pass evidence." | applied |
| 12 | "9 passed in both runs." | applied |
| 13 | "`icon-receiver` passes `py_compile`, and `git status` is clean after the patched run." | applied |
| 14 | qrexec lead | applied with a change: keeps "first-pass"; the appositive is shortened to "the Qubes RPC system between qubes" |
| 15 | DELETE "See F3 for its pull request." | applied: the status section names the pull request for F3 and F7 |
| 16 | "The patched run had 0 sanitizer reports, 7 more passing tests and the same 5 failures as `main`:" | applied |
| 17 | qubesdb lead | applied with a change: keeps "the first versions"; split in two sentences so that the first one names no code |
| 18 | "was neither changed nor retested in the second pass" | applied |
| 19 | "Its limits applied jointly to writes from a qube and dom0" | applied |
| 20 | "The warning is the same in both runs." | applied |
| 21 | split-gpg lead | applied with a change: keeps "the first versions" and the three tool names in a second sentence |
| 22 | "The lab host used" | applied |
| 23 | "Both builds had 0 warnings after the fix." | applied |
| 24 | test_009 sentences | applied with a change: keeps "a skip that predates this change" |
| 25 | stubdom lead | applied with a change: keeps "the first versions" |
| 26 | DELETE "The fixes:" (three times) | applied |
| 27 | "The baseline ran the committed tests copied into a `git worktree` of unmodified `main`." | applied |
| 28 | "Two hardening suggestions from the report were out of scope:" | applied with a change: "... were out of scope and were not done:" keeps that they were not done |
| 29 | "The changes cover build-time patch queues and the stubdomain rootfs." | applied: the lead says they were tested on source trees and in harnesses |
| 30 | u2f lead | applied with a change: keeps "the first versions"; the repository names move to the next sentence |
| 31 | "were neither changed nor retested in the second review on 30 November 2026" | applied, as 6 |
| 32 | "The remaining failures and skips predate the change and are unrelated to it:" | applied |
| 33 | "Missing libvirt development headers prevented a pip build of `libvirt-python`." | applied |

## Reader

- Answer 5, "check the Split GPG introduction against the signer test's stub GPG": fixed. The lead said the tests ran "with real GnuPG", which is true for split-gpg but not for the gpg-sign test, which uses a stub gpg. The lead now only says the tests ran on the lab host, not on a running Qubes OS system.
- Answer 5, "missing sentence breaks between test names and results": fixed. The finding paragraphs built from the old table cells lacked a full stop after a closing parenthesis ("controls) Before the fix:"). All such breaks now end with a full stop (9 on the gui-agent page, 4 on qrexec, 2 on qubesdb).
- Answer 5, "reconcile the GUI agent's seven icon test cases with its eight passes": both numbers are in the base page (finding 9h: "7 pytest cases in `test_icon_sender.py`", result "8 passed"). This lane cannot rerun the suite, so both stay as recorded, and SUMMARY.md lists the mismatch as unverified.
- Answer 5, linked pull requests and "current upstream": the status sections name a pull request only where its title and commits match the fix, and otherwise say "related". The `git am` checks are dated by the second review pass (30 November 2026), and the pages keep that date.
- Answer 6, skimmed sentences: kept. They are facts of the record (clean working trees, patch sizes, the secret scan, the sha256 match after the revert, hunk header changes), and the brief requires every fact to stay. "The new tests ran against the unpatched code." and "The runs used the committed trees." say what each group of folded runs is.
- Answer 7: tracker pages have no Testing and verification fold.
