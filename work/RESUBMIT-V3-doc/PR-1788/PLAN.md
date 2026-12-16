# Plan: QubesOS/qubes-doc#1788 to the 15 Dec standard

Author: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. Facts: `FACTS.md` (written after this round), decision: `DECISION.md`.

## Problem

Steps 6 and 8 of the v4 emergency restore page pipe `scrypt dec` into `gzip` and `tar`, and `scrypt` checks a part only after writing out its data, so data from a modified backup reaches the restored files; with a modified last part, step 8 exits 0 with the complete image. The open PR decrypts each part to a file from `mktemp` and passes it on only if `scrypt` succeeded. Its code meets the rules, but its body (351 visible words, testing narration in the visible text, folds with the full logs, about 57,000 characters, the older `Models used:` line) doesn't meet the 15 Dec text rules.

## Code

- A. Keep commit `714f8ec8` (tree `3f3e1257`, 6 insertions, 2 deletions). Written by Claude Fable 5.2, tested on 14 Dec with backups made on Qubes OS 4.3.2 (page, change, revert, untouched backups in three compression modes, dash and bash), shape-reviewed (ship). No push and no new CI run.
- B. Rewrite it, for example as "decrypt every part to `/dev/null` first, then extract". It doubles the time of step 8 (4.9 s against 2.5 s per part, proof `logs/design/timing-bare-metal.out`) and was the shape of the earlier head that was replaced. Nobody asked for a change.

Choice: A, with a new removal-only shape round on the same tree (`RESUBMIT-V3-doc-PR-1788-shape`).

## Text

- 1. Keep the posted body and replace only its last two lines with the one-sentence disclosure. It still mixes testing into the visible text and folds the full logs, which the 15 Dec rules forbid.
- 2. A new short body from `FACTS.md`: what breaks and the security grounds in the first paragraph, the cause and the change in two or three sentences, one limit, the bold "Testing and verification" fold (three to five sentences with the proof link), one plain fold with the decisive lines, then the disclosure sentence.
- 3. One or two sentences and no fold. Too short for a `sec` item, which must state its four grounds and carry the testing fold.

Maintainers' preference: short bodies that say what the page now says and why (doc-style.md section 9; unman, #1701 and #1696). Reviewers read the preview and try the steps (#1631, #1302). So option 2, as short as the grounds allow.

Visible: the problem (sentence 1 without code names: the page's restore steps extract backup data before it is verified); the grounds (anyone who can change the stored backup file, without the passphrase, gets changed data into the restored `qubes.xml` and `private.img`; the page calls Qubes 4 backups integrity-protected; precondition: a manual restore with this page, which is rare, and `scrypt` does print an error line; shown with backups made on Qubes OS 4.3.2: 53 of 56 single-bit flips reached the restored files with the page's commands, none with the change); the change (decrypt each part to a temporary file and pass it on only if `scrypt` succeeds, as `qvm-backup-restore` does); one limit that changes behaviour for users: the temporary directory has to hold one decrypted part (100 MiB).

Testing fold: backups made with `qvm-backup` on Qubes OS 4.3.2, restored in a Debian 13 container without Qubes tools, commands generated from the page at `main`, at the commit and at a revert; untouched gzip, uncompressed and bzip2 backups restore to the same image and `qubes.xml`; not tested: tar other than GNU tar, `root.img` parts; the proof link.

Decisive-lines fold: step 8 on the same modified backup, page as written against the change (`logs/10-restore.txt` lines 285-292 and 310-321): exit 0 with the full image and one changed byte, against exit 2 with a shorter image and no changed byte.

Left out: the `r4.3` branch, the history of the pipe (ef940956), the design checks (symlinks, timing), the unconfirmed lead about steps 1 and 7, how it was found, model names.

Last line: `Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests with backups made on Qubes OS 4.3.2, with nothing checked by hand.`

Title: unchanged, `Emergency restore v4: extract only verified parts [sec:low]`.

## Choice

Code A and text 2, decided after council round 1 (`COUNCIL/RESUBMIT-V3-doc-PR-1788/round-1/RESPONSES.md`), with these changes to the plan above:

- Visible "what was shown" is one observation (a flipped bit in the last part ends up in the complete restored image, and step 8 still exits 0); the release and the 53 of 56 count go into the testing fold.
- The lead names the consequence first; the grounds say "or" and "without knowing the passphrase"; the change reads "both steps now extract each part only after `scrypt` has verified it"; the comparison with `qvm-backup-restore` is about the order only.
- One visible limit, with its number: room for one decrypted part (100 MiB, the part size of `qvm-backup`). The incomplete image after a failed later part goes into the testing fold. No claim of a non-zero status for every failure.
- Folds: one plain fold per run below the bold testing fold (page as written, with this change, normal use with the untouched backups, the summary lines of all 56 modified runs); no fold for the docs build (the PR's Read the Docs check succeeded on `714f8ec8`) and none for the revert (one sentence in the testing fold, the lines on the proof page).
- The proof README is republished: its header names the signed commit `714f8ec8` (same tree and message as the tested `8fd757e1`), and its stale model line gives way to the disclosure sentence; the pipeline adds the per-step model table. The body links it as `PROOF_URL`.
- Disclosure: `Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on backups made by Qubes OS 4.3.2; no one checked the results by hand.`
