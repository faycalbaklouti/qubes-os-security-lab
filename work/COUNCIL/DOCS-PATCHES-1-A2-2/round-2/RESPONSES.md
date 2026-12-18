# DOCS-PATCHES-1-A2-2, round 2: answers (author Claude Opus 5.5)

Round 2 ran on the pages with the round-1 outcomes applied. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 50 cuts. As in round 1, a cut is applied unless it drops a fact the brief requires to keep or breaks a rule of the description skill. The answers to the reader added new wording, so round 3 reviews it.

`git diff --shortstat` against the base commit, before this round: 8 files changed, 758 insertions(+), 423 deletions(-); after the answers below: 8 files changed, 758 insertions(+), 423 deletions(-).

## Cuts

Applied as written (42): cuts 1, 2 (the heading "Patch status", used on all eight pages for consistency), 4, 5, 7 to 11, 13 to 15, 17 to 21, 23, 25 to 31, 33 to 38 and 40 to 50.

Rejected or replaced (8):

| # | Cut | Reason |
|---|---|---|
| 3 | "First-pass source reports:" | a fragment used as a label |
| 6 | "This matches dom0's restore code, ..." | a possessive on a domain name (W12); the current sentence avoids it |
| 12 | "New tests on unpatched code:" | a fragment used as a label |
| 16 | "Positive controls, including ..., pass in both runs." | rejected again, as in round 1: drops that the cases passing before the fix are exactly the positive controls |
| 22 | "Cork commands without a stream: [#200]." | a fragment used as a label; the sentence stays |
| 24 | "The paste is the newer clipboard operation." | drops "This is intended", the behaviour change the reader needs to know is deliberate |
| 39 | "Both runs skipped the existing test_009_genkey_with_pinentry as before." | "as before" is unclear; the current sentence says the skip predates the change |
| 32 | "See the [rebuilt patch and second-pass evidence](...)." | replaced by the answer to the reader about the QubesDB link, below |

## Reader

- Answer 5, "does the 30 November `git am` log support the claim that patches still apply to current upstream": fixed. The status sections now say "It still applied to upstream with `git am` on 30 November 2026" (gui-agent, qrexec, qubesdb-linux-utils, split-gpg, stubdom-virt, u2f-usb, and the Salt row of core-agent), instead of "still applies to current upstream". This lane didn't rerun `git am` on 18 December.
- Answer 5, GUI agent finding 9h (7 cases, 8 passed): both numbers are in the base page; SUMMARY.md lists the mismatch as unverified.
- Answer 5, "does the first QubesDB patch link point to the withdrawn version or its replacement": fixed. The page now says that the first version of the QubesDB patch was withdrawn, and that the file `qubes-core-qubesdb.patch` now holds the rebuilt patch, whose evidence is in the second-pass evidence.
- Answer 5, "does the virtualization page describe the right kernel patch": fixed. The status section now says that the page covers only the F2 and F9 changes of `qubes-linux-kernel.patch`, and that its netback and privcmd changes, which the second pass repaired and dropped, are described in WITHDRAWN.md.
- Answer 6, skimmed sentences: kept for the reasons of round 1 (facts of the record). "QubesDB shares configuration between dom0 and each qube." and the `qubes-linux-utils` sentence are the critic's own round-2 cut, applied as written.
- Answer 7: no Testing and verification fold on tracker pages.
