# qubes-doc: the emergency restore steps extract backup data before scrypt has verified it

An attacker who can change a stored Qubes 4 backup file, without its passphrase, can get changed data into the files that the manual emergency restore extracts. That defeats the integrity protection of the backup. The owner has to restore by hand with the emergency procedure, which is rare. Shown on backups made by Qubes OS 4.3.2: single flipped bits ended up in the extracted `private.img` or `qubes.xml` in 53 of 56 runs with the page's commands, and in none with the change.

The cause is in steps 6 and 8 of `user/how-to-guides/backup-emergency-restore-v4.rst`. `scrypt`, the tool that decrypts a part, writes out the data first and checks the part when it reaches its end. Both steps pipe that output straight into `gzip` and `tar`. So data from a modified part is extracted before `scrypt` reports the error. When the modified part is the last one, the pipeline can still exit with status 0. QubesOS/qubes-doc#1788 makes both steps decrypt each part to a temporary file and use the file only if `scrypt` succeeds.

```
tested tree   3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83
commit        8fd757e103c1065026e206fa4858e3090180e784 (one commit, as tested)
on the PR     714f8ec8387bfdac9841c13996f960ca8f1db35d (the same tree and message, signed)
base          qubes-doc main 43dfee9c459220c6460312505deecd9e7cc1e681
```

## On what grounds this is a security item

The first paragraph has the grounds. These details belong to them.

The attacker is anyone who can change the backup file while it is stored or in transit: the drive, server or qube that holds it. The boundary is the integrity of the backup. The page says Qubes 4 backups are "encrypted and integrity-protected", and `qvm-backup-restore` uses a part only after `scrypt` has verified it.

The manual procedure is meant for when no Qubes system is available, so it is rarely used. `scrypt` also prints an error line when a part fails.

Nothing was done with the modified files, and no targeted change was tried.

## Result

The backups are three backups of one test qube, made with `qvm-backup` on Qubes OS 4.3.2 on bare metal. One uses the defaults (gzip), one `--no-compress`, one `--compress-filter bzip2`. Each has two data parts, and the first is 100 MiB long. The private volume of the qube held a text file, 24 MB of base64 text and 110 MiB of random data.

They were restored in a Debian 13 container with no network and no Qubes tools. The commands of steps 6 and 8 are generated from the page's own code blocks, for three trees: `main`, the commit, and a revert of the commit. The revert has the same tree as `main`. The generated commands are in `logs/00-commands.txt`. Each modified run flips one bit of one part at a random position, using only what anyone holding the file can read.

```
backup host   qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41, scrypt-1.3.3-1.fc41
              (from qubes-dom0-current), Xen 4.19.6
restore       scrypt 1.3.3-1, GNU tar 1.35, gzip 1.13, bzip2 1.0.8-6, dash 0.5.12-12, bash 5.2.37-2+b10
```

| Backup | Page as written | With the change |
|---|---|---|
| untouched: gzip, uncompressed, bzip2 | restored, exit 0 | the same `private.img` (sha256 `f44528ba...`) and the same `qubes.xml` in all three |
| one bit flipped in the first part: 16 gzip and 8 uncompressed runs | a partial `private.img` holding changed data, exit 2, in 24 of 24 | no `private.img`, exit 2, in 24 of 24 |
| one bit flipped in the last part: 8 gzip and 8 uncompressed runs | the complete `private.img` with changed data, exit 0, in 16 of 16 | a shortened `private.img` without a changed byte, exit 2, in 16 of 16 |
| one bit flipped in `qubes.xml.000.enc` (step 6): 16 runs | a changed `qubes.xml` written and exit 0 in 13 of 16 (2 of them still parse); in the other 3 gzip rejected the data | no `qubes.xml`, exit 1, in 16 of 16 |

In total, the page's steps extracted modified data in 53 of 56 runs. With the change, none did. With the change reverted, the same modified backup again gives the complete image with a changed byte and exit status 0 (`logs/10-restore.txt`).

With the change, a part that fails stops step 8, so the parts before it are already extracted. The image is then shortened, and every byte in it equals the untouched restore.

## What has to keep working with the change, and does

- Untouched backups restore to the same image and the same `qubes.xml` as with the page's steps. That holds for gzip, for an uncompressed backup, and for bzip2 with the substitution that the note on the page describes. The files inside the image have the checksums taken in the qube before the backup.
- The step 8 commands typed into `dash` and into `bash` give the same results, on the modified and on the untouched backup.
- A wrong passphrase gives `scrypt: Passphrase is incorrect`, exit 2 and no `private.img`. A mistyped directory gives an error from `find`, exit 2 and no `private.img`.
- No file is left in `/tmp` after step 6 or step 8, in any run, and nothing is added to the backup directory.
- scrypt 1.2.1, built from the upstream source, gives the same results (`logs/design/scrypt-1.2.1.out`). It is the oldest version that the commands on the page work with.
- The documentation builds the way Read the Docs builds it, with warnings as errors: 0 warnings on `main` and with the change. Both steps render as three commands (`logs/sphinx-build.txt`).

## Why the file comes from mktemp, and other choices

`logs/design/` holds the checks behind the form of the commands.

- A name next to the encrypted part, as the page used until 2020, lies in the directory that step 7 extracts from the backup. `scrypt` follows a link that is already there under that name (`symlink-tests.out`).
- A fixed name in the working directory can be prepared the same way. `step6-link-test.out` shows it for step 6 with the name `qubes.xml.000`, the form this pull request had before.
- The file from `mktemp` can't be prepared (`final-form-tests.out`).
- The quotes around `$tmp` matter. If `mktemp` fails, the quoted form makes `scrypt` stop with an error and nothing is extracted. Without the quotes, `scrypt` wrote to its output again and a modified part was extracted (`mktemp-fails.out`).
- Quotes around `$f_enc` change nothing: a file name with a space ends the step in the same way with and without them (`name-with-space-test.out`). The line keeps the form the page has had since 2020.
- Two `scrypt` runs per part, the first to `/dev/null`, need no file. But one run took 2.4 seconds for a part of any size, so step 8 would take twice as long: 4.9 seconds per part against 2.5. This timing is from an idle bare-metal Qubes OS 4.3.2 dom0 with KSM off (`timing-bare-metal.out`).
- The loop stops when `tar` is gone, as the loop on the page does (`consumer-test.out`).

## Not tested, and limits

- A failed last part that holds no file data. Such a part has only the bytes that end the tar archive, or only the checksum of gzip. `scrypt` prints its error, the image is complete and identical, and the pipeline exits 0. Seen with synthetic archives only (`logs/40-last-part-without-data.txt`).
- `/tmp` has to hold one decrypted part (100 MiB).
- Steps 1 and 7 are unchanged. They extract members of the backup file with `tar` before anything is verified, which is how the design checks could put a link in place. What else a modified archive can do there is a separate question that this change doesn't answer.
- Not tested: `root.img` parts of templates and standalones (the commands are the same), tar implementations other than GNU tar, and compression programs other than gzip and bzip2.

## Names in the log

The backups were made on a test host that other tests share, where the qube had a unique name. The logs show it as `vault`. The work directory in the timing script is renamed too. Nothing else in the logs was changed.

## Files

- `logs/00-commands.txt`: the commits and the generated commands for each of them.
- `logs/10-restore.txt`: the untouched restores in three compression modes, then the full output of one modified backup as written, changed and reverted. After that the `dash` and `bash` runs, the wrong passphrase and the mistyped directory.
- `logs/20-flips-compressed.txt`, `logs/21-flips-uncompressed.txt`: the 40 step 8 runs, two lines each.
- `logs/30-step6.txt`: the 16 runs for `qubes.xml`.
- `logs/40-last-part-without-data.txt`: the synthetic case above.
- `logs/trials/`: the full output of every single run.
- `logs/backups.txt`: the three backups being made in dom0.
- `logs/sphinx-build.txt`: the documentation build.
- `logs/design/`: the checks behind the form of the commands.
- `cmds/`: the page at each commit and the commands generated from it.
- `scripts/`: what ran. One script made the backups in dom0 (`backups.sh`). The numbered scripts ran on the restore host, started by `run-all.sh`. Two more ran inside the container. `design/` has the scripts of the design checks.
- `patch/`: the change.

Written with AI assistance: AI models did every step on this page, and no one checked the results by hand.

<!-- models: QubesOS/qubes-doc#1788 -->
## Models used for each step of QubesOS/qubes-doc#1788

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 (lane EXP-U28, session st_01a27016, 13-14 Dec, one model on the anthropic and ai-gateway-anthropic routes; RESUBMIT-ATTRIB/attribution.json, entry QubesOS/qubes-doc#1788, step finding) |
| verification | Claude Fable 5.2 (lane EXP-U28-ver, session st_01a27308, every assistant message claude-fable-5-2; attribution.json step verification); the restore runs on the proof page, with backups made on bare-metal Qubes OS 4.3.2 and restored in a Debian 13 container, on 14 Dec: Claude Fable 5.2 (lane RESUBMIT-CODE-doc, /srv/lanes/RESUBMIT-CODE-doc/out.jsonl on aws2, 279 of 279 assistant records claude-fable-5-2); before the first post the Claude Opus 5.5 judge JQ-EXP-U28-DOC also ran restores on other backups (JUDGE-QUEUE/done/EXP-U28-qubes-doc-emergency-restore-verify-first.md) |
| code | Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec): commit 8fd757e1 and its message, signed and pushed as 714f8ec8 with the same tree 3f3e1257; the page edits typed in its own checkout from main (out.jsonl records 31197, 57926, 97359, 105147). The first head's verification loop, written by Gemini 4 Neon in its review and committed by the Claude Opus 5.5 judge, is not in it. Kept unchanged by this lane. |
| review | Gemini 4 Neon: review of the first head (lane EXP-U28-DOC-GEMINI-REVIEW, 14 Dec, 23 of 23 messages gemini-4-neon); the verification loop it wrote is not in the current commit, Claude Opus 5.5: judge session JQ-EXP-U28-DOC, which opened the PR (14 Dec), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: council RESUBMIT-doc-1788 rounds 1 to 3 (plan, patch, shape with ship on tree 3f3e1257, 14 Dec), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5: council RESUBMIT-PROSE-doc-1788 rounds 1 to 4 on the previous description (15 Dec), which this one replaces, GPT 6.3 Astra: this lane's plan round 1, removal-only shape round 1 (ship, 0 blocking points) and cut-only prose rounds 1 and 2 with reader test (16 Dec; actual model gpt-6.3-astra in every round) |
| text | Claude Opus 5.5: the description, written by prose_writer.py in a clean context (16 Dec, third attempt kept, MODEL.txt claude-opus-5-5) and cut by the prose rounds, with 'who can modify' restored by this lane; fact sheet, plan, decision, the disclosure sentence and the two changed lines of the proof README by Claude Opus 5.5 in this lane (/srv/lanes/RESUBMIT-V3-doc/out.jsonl, every assistant record claude-opus-5-5 on the anthropic and ai-gateway-anthropic routes); the rest of the proof README by Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec). The earlier descriptions, by Claude Fable 5.2 and Claude Opus 5.5, are replaced completely. |
| kind judgement | sec:low by Claude Fable 5.2 (lane EXP-U28-ver, SUMMARY.md 'Kind and priority'), confirmed by Gemini 4 Neon (lane EXP-U28-DOC-GEMINI-REVIEW, VERDICT.md 'confirmed [sec:low]'); kept by Claude Opus 5.5 in this lane and by GPT 6.3 Astra in plan round 1 (16 Dec) |
<!-- /models: QubesOS/qubes-doc#1788 -->
