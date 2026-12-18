# qubes-doc: the emergency restore steps extract backup data before scrypt has verified it

The manual emergency restore steps for Qubes 4 backups extract backup data before scrypt has verified it. Steps 6 and 8 of `user/how-to-guides/backup-emergency-restore-v4.rst` pipe `scrypt dec` straight into `gzip -d | tar -xv`. scrypt checks a part only after it has output all of it, so the data of a modified part is already extracted when scrypt reports the error. When the modified part is the last one, the command also exits with status 0. Like `qvm-backup-restore`, the change checks every part before it extracts anything. The backups came from bare-metal Qubes OS 4.3.2, and the raw logs are in [`logs/`](logs/).

Pull request: [QubesOS/qubes-doc#1788](https://github.com/QubesOS/qubes-doc/pull/1788), opened on 14 December 2026 from this record and open on 18 December 2026. Its first commit had the tree `02c796b8` tested here. A revision on 15 December replaced that commit, and the head is now `714f8ec8`. The revision has its own record, which the pull request now links: [QubesOS__qubes-doc__1788-extract-only-verified-parts](../QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md).

## On what grounds this is a security item

The attacker is anyone who can change the backup file while it is stored or in transit: the qube, drive or server that holds it. They don't need the passphrase. The boundary is backup integrity. The page says Qubes 4 backups are "encrypted and integrity-protected". `qvm-backup-restore` decrypts each part to a file, deletes the output and stops if scrypt fails, and uses a part only after it passed (`_verify_and_decrypt()` in `qubesadmin/backup/restore.py`).

The precondition is that the owner restores with this manual procedure, which is meant for when no Qubes system is available, so it is rarely used. scrypt also prints an error line. What was shown: single flipped bits, made without the passphrase, ended up in the extracted `private.img` or `qubes.xml`. Nothing was done with the modified files, and no targeted change was tried.

## Result

| Backup | Page as written | With the change |
|---|---|---|
| both kinds, intact | exit 0, restored | "All parts verified", the same image |
| one bit flipped in the last part: 16 runs | the complete image with changed data, exit 0, in 16 of 16 | check failed, nothing extracted (16 of 16) |
| one bit flipped in the first part: 24 runs | a partial image holding the changed data, then a tar error, exit 2, in 24 of 24 | check failed, nothing extracted (24 of 24) |
| one bit flipped in the qubes.xml part (step 6): 16 runs | a changed qubes.xml written and exit 0 in 15 of 16 (8 of them still parse as XML), and in the other run gzip rejected the data | no qubes.xml and exit 1 (16 of 16) |

The last-part runs were 8 compressed and 8 uncompressed, and the first-part runs 16 compressed and 8 uncompressed. The tar error is `tar: Unexpected EOF in archive`. The image is `private.img`, and the restored image of the untouched backups has sha256 `97b0ae40...` both ways. The `qubes.xml` part is `qubes.xml.000.enc`.

The page's steps extracted modified data in 55 of 56 runs, and the changed steps in none.

The first of the 8 compressed backups with a flipped bit in the last part, and the summary of all 8, from [`logs/restore.txt`](logs/restore.txt):

```text
######## One bit flipped in the last part (private.img.001.enc): 8 compressed backups
run  1  bit 1 of byte 2251674    page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
[...]
summary: 8 runs; page as written exited 0 in 8 and non-zero in 0; with this change the verification failed in 8 and nothing was extracted in 8
```

The exit status of step 8 depends on the part because of the page's `|| break`. It stops at the failed part, so gzip and tar see a stream that ends early. After the last part there is nothing left to miss. A flipped bit changed 1 byte of the image in 39 of the 40 step 8 runs and 3 bytes in one.

The changed verification command also ran in `dash` and `bash`. On the modified backup it exits 1 without printing `All parts verified`, and on the untouched backup it prints it. With a mistyped path (`vm999/`) it prints the error of `find` and exits 1, so a wrong path cannot pass as verified.

## Setup

- Backups of a test qube, `vault`, made with `qvm-backup` on bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36` and `scrypt-1.3.3`. KSM was off, and no result here is a timing or memory figure.
- One backup with the defaults (encrypted, compressed) and one with `--no-compress`. Each has two data parts, `private.img.000.enc` of 100 MiB and `private.img.001.enc`.
- The qube's private volume held a text file, 24 MB of base64 text and 110 MiB of random data.
- The backups were restored with the page's commands in a Debian 13 container (scrypt 1.3.3-1, gzip 1.13, tar 1.35, xmlstarlet 1.6.1-4) with no network and no Qubes tools. For the uncompressed backup the same commands ran without `gzip -d`, as the page's note on compression says.
- Each run flipped one bit of one part at a random position, using only the plain outer tar structure (`scripts/flip.py`, no passphrase), and undid the flip afterwards.
- qubes-doc `main` at `43dfee9c`.

## What has to keep working with the change, and does

- An untouched backup with two parts restores to the same image as with the page's steps, compressed and uncompressed.
- Steps 1 to 5 and 7 are unchanged. The extraction command in step 8 is the page's own, so large qubes still extract without extra disk space. The verification decrypts every part once more, so step 8 takes about twice as long.
- Sphinx 8.1.3 gave 0 warnings on `main` and with the change, treating warnings as errors as Read the Docs does (`logs/sphinx-build.txt`, built from an unsigned commit with the same tree, `02c796b8`, as the pull request's first signed commit).

## Not tested

- A last part holding highly compressible data. There a flipped bit may make gzip stop early, so the page's command would end with an error after a partial write instead of exit 0. In this test qube the last part held random data, which gzip stores uncompressed.
- Other compression programs (`--compress-filter`), and `root.img` parts of templates and standalones (the commands are the same).

## Files

- [`logs/backups.txt`](logs/backups.txt): the two backups being made in dom0.
- [`logs/restore.txt`](logs/restore.txt): the untouched restores, the 40 step 8 runs (one line each, page as written, then with the change), the full output of one run as written, changed and reverted, and the `dash`/`bash` check.
- [`logs/step6.txt`](logs/step6.txt): the 16 runs for `qubes.xml`.
- [`logs/trials/`](logs/trials/): the full output of every single run.
- [`logs/sphinx-build.txt`](logs/sphinx-build.txt): the strict documentation build.
- [`scripts/`](scripts/): `31-backups.sh` (dom0, started by `run-with-lock.sh` under the test host's shared lock), `40-restore.sh` and `41-step6.sh` (restore host), `page-steps.sh` (the page's commands, as written and as changed), `step6.sh`, `verify-cmd.sh`, `flip.py`, `Containerfile`.
- [`patch/`](patch/): the change.

Models used: tests by Claude Fable 5.2, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
