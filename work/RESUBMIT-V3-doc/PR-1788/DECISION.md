# QubesOS/qubes-doc#1788: decision

Decision: **keep the code and the commit; write a new body.** Queue kind `pr-keep`.

Written by Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026.

## State

- PR open, head `714f8ec8387bfdac9841c13996f960ca8f1db35d` (one commit, signed), base `main` `43dfee9c`, mergeable; no label, comment or review by anyone (snapshot 03:03Z, re-read before queueing).
- Tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`: the tree tested on 14 Dec (proof README, "tested tree") and reviewed in the shape round `COUNCIL/RESUBMIT-doc-1788/round-3` (ship).
- Diff against `main`: `1 file changed, 6 insertions(+), 2 deletions(-)`, before and after this lane.

## Why the code stays

1. It is the change I would write. Steps 6 and 8 of the v4 emergency restore page pipe `scrypt dec` into `gzip -d | tar -xv`; `scrypt` writes the data before it checks the part, so data from a modified part is extracted first. The commit makes each step decrypt to a file from `mktemp` and hand it to `gzip` and `tar` only if `scrypt` succeeded, then remove the file. That is the order `qvm-backup-restore` uses, and step 3 of the same page already uses `scrypt dec ... && <use the output>`.
2. Owner note (C1.2). Owner: the place where decrypted data is handed to `gzip` and `tar`, the command of step 6 and the loop of step 8. Existing form reused: step 3's `scrypt dec -P <in> <out> && ...`. Sibling places: the v2 and v3 pages check an HMAC before they decrypt and have no `scrypt` pipe. Places changed: the two commands, each with one line before (`tmp=$(mktemp)`) and one after (`rm "$tmp"`).
3. One place per idea (C3.7): `scrypt dec` invocations on the page: 3 on `main`, 3 on the head; `find ... | while read` loops: 1 and 1. The earlier head of this PR (two loops, every part decrypted twice) is gone since the 15 Dec push.
4. Who wrote it. Claude Fable 5.2, lane RESUBMIT-CODE-doc, in its own checkout from `main` (transcript `/srv/lanes/RESUBMIT-CODE-doc/out.jsonl` on aws2, records 31197, 57926, 97359, 105147; 279 of 279 assistant records `claude-fable-5-2`). The verification loop that a Gemini review lane wrote into the first head is not in this commit. No Gemini or GPT model wrote any line of it.
5. The 15 Dec rules for code. qubes-doc has no tests; its CI is the Read the Docs build with warnings as errors. The one commit builds with 0 warnings and both steps render as three commands (proof `logs/sphinx-build.txt`, tree `3f3e1257`), so there is nothing to split. The commit message passes `style-check --kind commit-msg` (0 failures, 0 warnings), has no trailer, and the identity is ours.
6. The tree is unchanged, so the end-to-end proof of 14 Dec (backups made on Qubes OS 4.3.2, restored without Qubes tools; page, change, revert; untouched backups in three compression modes) still holds and is not run again.

## What changes

Only the PR body: the one on the PR has 351 visible words, visible testing narration and folds with the full logs (about 57,000 characters, the pre-15 Dec form). The new body is written by `prose_writer.py` from `FACTS.md`, goes through one cut-only prose round, and ends with the one-sentence disclosure. The title stays `Emergency restore v4: extract only verified parts [sec:low]` (the commit subject plus the tag).

## Kind

`[sec:low]` stays. Grounds: anyone who can change the stored backup file (the drive, server or qube that holds it), without the passphrase, gets changed data into the `qubes.xml` and `private.img` that the manual procedure extracts, which defeats the integrity protection of the backup. Precondition: the owner restores by hand with this page, which is rare, and `scrypt` prints an error line. Shown on backups made by Qubes OS 4.3.2: single flipped bits reached the extracted files in 53 of 56 runs with the page's commands and in none with the change. Judged `sec:low` on 14 Dec by EXP-U28-ver (Claude Fable 5.2) and confirmed by EXP-U28-DOC-GEMINI-REVIEW (Gemini 4 Neon); nothing since changes the grounds.

## Left out

Steps 1 and 7 (the outer tar extracted before anything is verified) are an unconfirmed lead in RESUBMIT-CODE-doc's tracker notes, not part of this PR. The `r4.3` branch has the same file, but doc maintainers handle backports themselves (doc-style.md section 1), and that check isn't on the proof page, so the body doesn't mention it.
