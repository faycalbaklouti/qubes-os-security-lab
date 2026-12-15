# Plan: revision of QubesOS/qubes-doc#1788 (emergency restore v4, extract only verified parts)

Plan and patch author: Claude Fable 5.2. Base: qubes-doc main `43dfee9c`. PR head: `5a2771e9` (+16/-1), open since 14 Dec 12:13 UTC, no review or comment by anyone. Facts, links and test output: `context/EVIDENCE.md`. Revised after council round 1 (that round's input is kept in `council/RESUBMIT-doc-1788/round-1/inputs/`); the choice is at the end.

## Problem

Steps 6 and 8 pipe `scrypt dec` straight into `gzip -d | tar -xv`. `scrypt` checks a part only after writing out all of its data, so `tar` extracts data from a modified part before `scrypt` reports the error; when the modified part is the last one, the pipeline can still exit 0.

The PR head adds a second loop in front of step 8's loop (written by the reviewer model, committed by a judge session) and leaves the unverified pipe on the page behind a sentence.

## Owner

The place where decrypted data is handed to `gzip` and `tar`: the command of step 6 and the loop of step 8. The v2 and v3 pages have no `scrypt` pipeline (checked with `git grep "scrypt dec"`).

## Options (the same form in step 6 and step 8)

A. Keep the head (+16/-1): verify all parts first, then the page's unchanged loop.
   - Against: the loop twice, every part decrypted twice, a counter and a subshell for the extra command, safety left to the reader, reviewer-written code.

B. The page before October 2020: decrypt all parts to files, extract them with a second command.
   - Against: all decrypted parts on disk, two commands; qubes-doc#1052 removed this ("saves a lot of disk space and typing").

C. Round 1's choice: one loop, each part decrypted to its name without `.enc` next to the encrypted part, then `cat` and `rm`.
   - Against, found after round 1: that name is inside the directory step 7 extracts from the backup's outer tar, which nothing authenticates. A backup with one added symlink member made `scrypt` overwrite a file outside the backup directory with 100 MiB while the restore ended normally (`context/symlink-tests.out`). The loop also kept decrypting after `tar` had died.

D. One loop, no file: each part is decrypted twice, first to `/dev/null`, then into the pipe (+3/-0).
   - For: nothing is written anywhere; the page's lines stay as they are.
   - Against: one `scrypt` run takes the same time whatever the part's size (key derivation), so step 8 takes twice as long. Measured on idle bare metal with KSM off: 2.4 s per run, 4.9 s against 2.5 s per part, about 40 minutes more per 100 GiB. (Rounds 1 and 2 saw 5.1 s per run and "about 85 minutes", measured on a busy virtual machine; the ratio is the same.)

E. One loop, one private file (+6/-2): `tmp=$(mktemp)`, `scrypt dec -P $f_enc "$tmp" && cat "$tmp" || break`, `rm "$tmp"` after the pipeline; step 6 in the same form.
   - For: a part reaches `gzip` and `tar` only after `scrypt` succeeded; `mktemp` creates the file itself, so nothing extracted from the backup can already be there under its name; each part is decrypted once; one decrypted part on disk at a time; the loop stops when `cat` fails, as the page's loop stops today when `tar` dies; no file is left.
   - Against: three commands per step instead of one; the file is in `/tmp`, which must hold one part (100 MiB); when a later part fails, the parts before it are already extracted (genuine data, shortened image).

## What the maintainers would prefer

- `qvm-backup-restore` decrypts one part to a file, unlinks the output and stops if `scrypt` fails, feeds the verified file to `tar` with `cat` and removes it (qubes-core-admin-client `9bd168a0`, `restore.py` lines 1212-1256, 1584-1587, 603-613, 804-806). Its file lives in a directory the tool created, and the comment at lines 1571-1583 argues why the backup can't manipulate that name. The page has no such directory, hence `mktemp`.
- `ef940956` (qubes-doc#1052): "pipe them straight into decompression+extraction. This saves a lot of disk space and typing." E keeps the disk goal (one part) and most of the typing; D keeps both and doubles the time.
- Step 3 of the page already uses `scrypt dec -P <in> <out> && <use out>`.
- No added prose: "we prefer not to duplicate material" (unman, qubes-doc#1676); the page's line 202 already says what a failure means.

## Must keep working

Untouched backups restore to the same image and the same `qubes.xml` as with the page's commands (gzip, `--no-compress`, `--compress-filter bzip2`, two data parts); the page's note on other compression programs still applies to both commands; the step 8 commands work in bash and dash; no file is left in `/tmp`; a wrong passphrase and a mistyped directory fail without extracting; the Sphinx build passes with warnings as errors.

## Checks

1. Read the Docs' build (pip install of `requirements.txt`, `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html`, Python 3.13) on main and on the commit; `sphinx-lint` on the page; both code blocks read back from the HTML.
2. Backups made by `qvm-backup` on Qubes OS 4.3.2, restored in a Debian 13 container without Qubes tools. The commands are generated from the page's own code blocks at main, at the commit and at `git revert` of the commit. Untouched restores in three compression modes; one flipped bit per run in the first part (24 runs), the last part (16) and `qubes.xml.000.enc` (16), each with the page's commands and with the changed ones; bash and dash; wrong passphrase; mistyped directory; scrypt 1.2.1, the oldest version the page's commands support.
3. `git diff --shortstat` against main: before +16/-1, after +6/-2. `r4.3` has the same file and takes the patch.

## Revision mechanics

One unsigned commit on main `43dfee9c` (author and committer faycalbaklouti noreply) replaces `5a2771e9`; the judge re-reads the PR, signs, checks the tree hash and force-pushes with lease. Last review: `council.py --kind shape` on the exact tree by other model families. Commit subject and PR title change to "extract only verified parts", because parts are verified one by one. The PR text is written again from the final diff by the prose step, from `FACTS.md`, with new folds from check 2 and the `Models used:` line.

## Not in this change

Step 3 of the page writes `backup-header.verified` under a name that the same kind of modified backup can plant (shown for step 1's tar command in `context/symlink-tests.out`). That is a separate finding with its own proof to make; it is recorded in the lane's `TRACKER-NOTES.md` and reported to the orchestrator.

## Choice (after round 1)

E. All three critics chose C over A and B; GPT 6.3 Astra's blocking point on who owns the temporary file led to the test that rules C out, and to its own proposal, a `mktemp` file, which is E. Answers to every point: `council/RESUBMIT-doc-1788/round-1/RESPONSES.md`.

## After round 2 (patch)

E stays. All three critics chose E over D and found three commands per step the smallest form to ship; the round was clean. The page is unchanged since that round (tree `3f3e1257`); the commit message was reworded from the non-blocking points (commit `8fd757e1`). Answers: `council/RESUBMIT-doc-1788/round-2/RESPONSES.md`.
