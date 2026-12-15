# QubesOS/qubes-doc#1788: decision

Decision: **rewrite**. Both hunks of the PR head are replaced. Step 6 and step 8 keep the page's commands and change one thing in each: `scrypt` decrypts to a temporary file made by `mktemp`, and the file is passed on only if `scrypt` succeeded. Diff against main `43dfee9c`: +16/-1 on the PR head, +6/-2 after. Final commit `8fd757e103c1065026e206fa4858e3090180e784`, tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`.

Written by Claude Fable 5.2 (lane RESUBMIT-CODE-doc), 14 Dec 2026. PR state read anonymously at 13:50 UTC: open, head `5a2771e9`, one commit, mergeable, no review, no comment, no label. Nobody but us has touched the thread.

## What the PR is for

Steps 6 and 8 of the v4 emergency restore page pipe `scrypt dec` straight into `gzip -d | tar -xv`. `scrypt` writes the decrypted data first and checks the part when it reaches its end, so data from a modified part is extracted before `scrypt` reports the error. When the modified part is the last one, the pipeline can still exit with status 0. Shown with backups made by Qubes OS 4.3.2.

## Owner note (qubes-code-quality C1.2)

1. Owner: the place where decrypted data is handed to `gzip` and `tar`, which is the command of step 6 and the loop of step 8.
2. What exists already: step 3 of the same page (`scrypt dec -P <in> <out> && <use out>`); `qvm-backup-restore`, which decrypts a part to a file, stops and unlinks it if `scrypt` fails, feeds the file to tar with `cat` and removes it (qubes-core-admin-client `9bd168a0`, `restore.py` lines 1212-1256, 603-613, 804-806).
3. Sibling places: the v2 and v3 pages have no `scrypt` pipeline; they check an HMAC with `openssl dgst` before they decrypt.
4. Places this patch changes: the command of step 6 and the loop of step 8, each with one line before and one after.

`scrypt dec` invocations on the page (C3.7): 3 on main (steps 3, 6, 8), 4 on the PR head (step 8 twice), 3 on the new head. `find ... | sort -V | while read` loops: 1 on main, 2 on the PR head, 1 on the new head.

## What is wrong with the PR head under the rules of 14 Dec

1. Step 8 does the same job in two places: a new loop decrypts every part to `/dev/null`, then the page's unchanged loop decrypts every part again. Marek on qubes-core-admin#999: "This now iterates 3 times over the rules, and duplicates some of the code".
2. The owner isn't changed. The command that hands unverified data to `gzip` and `tar` is still on the page; a sentence asks the reader not to run it unless the first command printed `All parts verified`.
3. The new command carries a counter, a brace group and a subshell that exist only to guard the extra command against a mistyped path.
4. Every part is decrypted twice. One `scrypt` run takes the same time whatever the part's size (2.4 s on idle bare metal with KSM off, `design-tests/timing-bare-metal.out`), so step 8 takes twice as long.
5. The verification command is the reviewer model's replacement hunk, token for token (`EXP-U28-DOC-GEMINI-REVIEW/VERDICT.md` section 2, compared with whitespace and line continuations normalised; 23 of 23 assistant messages of that lane are `gemini/gemini-4-neon`), and a judge session (Opus 5.5) committed it and wrote the two sentences around it. Since 14 Dec a Gemini model writes no submitted code, a judge session writes no revision, and a reviewer's own diff needs its own review, which it never had.
6. Step 6 of the head writes the decrypted part to `qubes.xml.000` in the working directory. That is a fixed name in a directory into which the page has just extracted members of the backup's outer tar, which nothing authenticates. Tested: a backup with one added symlink member under that name made the head's step 6 overwrite a file outside the backup while the step ended with status 0; the new step 6 left the file alone (`design-tests/step6-link-test.out`).

## What I wrote, and the form I gave up on the way

First form (in the plan of council round 1): one loop, each part decrypted to its name without `.enc` next to the encrypted part, then `cat` and `rm`. All three critics preferred it to the head. GPT 6.3 Astra's blocking point, that this name is not ours because step 7 fills the directory from the backup, made me test it: a backup with one added symlink member made `scrypt` overwrite a file outside the backup directory, and the restore still ended normally (`design-tests/symlink-tests.out`). The same form also went on decrypting after `tar` had died.

Final form:

```
tmp=$(mktemp)
find vm123/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
    f_dec=${f_enc%.enc}; \
    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc "$tmp" && cat "$tmp" || break; \
    done | gzip -d | tar -xv
rm "$tmp"
```

and for step 6 `scrypt dec -P qubes.xml.000.enc "$tmp" && gzip -d < "$tmp" | tar -xv` between the same two lines.

One reason per hunk (C0.1):

| Hunk | Why it is needed |
|---|---|
| `tmp=$(mktemp)` (both steps) | the decrypted part needs a place that the backup's outer tar can't have prepared; `mktemp` creates the file itself, under a name nobody knows in advance |
| `scrypt dec ... "$tmp" && gzip -d < "$tmp" \| tar -xv` (step 6) | `gzip` and `tar` see the part only after `scrypt` exited with 0 |
| `scrypt dec ... "$tmp" && cat "$tmp" \|\| break` (step 8) | the same for each data part; `\|\| break` now also covers `cat`, so the loop stops when `tar` is gone, as the page's loop does today |
| `rm "$tmp"` (both steps) | no decrypted data stays on disk, after success and after failure, without a failure branch inside the loop |

Not chosen: decrypting each part twice (first to `/dev/null`, then into the pipe). It needs no file and adds only three lines, but it doubles the time of the step for every user (4.9 s against 2.5 s per part on idle bare metal, about 40 minutes more per 100 GiB), and the head was criticised for exactly that cost. It is option D in PLAN.md and was put to the council.

## Left alone on purpose

No sentence is added to the page: the step headings ("Verify and decrypt ...") and the "If this pipeline fails" notes are true once the commands verify. The page's unquoted `$f_enc`, the prompt, step 3 and steps 1 and 7 are not touched. What steps 1, 3 and 7 do with a modified outer tar is its own finding: `TRACKER-NOTES.md`, item 1.

On the quotes: `"$tmp"` is quoted because an empty `$tmp` (when `mktemp` fails) would make `scrypt` write to its standard output again, which is the bug (`design-tests/mktemp-fails.out`). `$f_enc` stays as the page has had it since 2020: two critics of council round 2 suggested quoting it, a test showed the same outcome with and without the quotes for a file name with a space (`design-tests/name-with-space-test.out`), and in the review of the commit that wrote this loop the maintainers left quoting alone where it "shouldn't make any difference" (Marek, qubes-doc#1052). The answer is in round 2's `RESPONSES.md`, points G3 and N4.

## Must keep working (checked before and after, C1.5)

- An untouched backup restores to the same image and the same `qubes.xml` as with the page's commands: gzip, `--no-compress`, `--compress-filter bzip2`, two data parts.
- The page's note on substituting the compression program still applies to both commands.
- The step 8 commands work when typed into bash and into dash.
- Nothing is left in `/tmp` or in the backup directory.
- A wrong passphrase and a mistyped directory fail without writing anything.
- scrypt 1.2.1, the oldest version the page's `-P` commands support.
- The documentation builds the way Read the Docs builds it, and both steps render as three commands.
