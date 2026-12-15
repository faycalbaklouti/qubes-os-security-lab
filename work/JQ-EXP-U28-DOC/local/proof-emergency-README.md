# qubes-doc: the emergency restore steps extract backup data before scrypt has verified it

Steps 6 and 8 of `user/how-to-guides/backup-emergency-restore-v4.rst` pipe `scrypt dec` straight into `gzip -d | tar -xv`. scrypt checks a part only after it has output all of it, so the data of a modified part is already extracted when scrypt reports the error. When the modified part is the last one, the command also exits with status 0. The pull request checks every part first, the way `qvm-backup-restore` does, and extracts only after that.

## On what grounds this is a security item

The attacker is anyone who can change the backup file while it is stored or in transit: the qube, drive or server that holds it. They don't need the passphrase. The boundary is backup integrity: the page says Qubes 4 backups are "encrypted and integrity-protected", and `qvm-backup-restore` decrypts each part to a file, deletes the output and stops if scrypt fails, and uses a part only after it passed (`_verify_and_decrypt()` in `qubesadmin/backup/restore.py`).

The precondition is that the owner restores with this manual procedure, which is meant for when no Qubes system is available, so it is rarely used; scrypt also prints an error line. What was shown: single flipped bits, made without the passphrase, ended up in the extracted `private.img` or `qubes.xml`. Nothing was done with the modified files, and no targeted change was tried.

## Result

Backups of a test qube (`vault`) made with `qvm-backup` on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`, `scrypt-1.3.3`, KSM off): one with the defaults (encrypted, compressed) and one with `--no-compress`, each with two data parts (`private.img.000.enc` of 100 MiB and `private.img.001.enc`). The qube's private volume held a text file, 24 MB of base64 text and 110 MiB of random data. They were restored with the page's commands in a Debian 13 container (scrypt 1.3.3-1, gzip 1.13, tar 1.35, xmlstarlet 1.6.1-4) with no network and no Qubes tools; for the uncompressed backup the same commands ran without `gzip -d`, as the page's note on compression says. Each run flipped one bit of one part at a random position, using only the plain outer tar structure (`scripts/flip.py`, no passphrase), and undid the flip afterwards. qubes-doc `main` at `43dfee9c`.

| Backup | Page as written | With the change |
|---|---|---|
| untouched, compressed and uncompressed | restored, exit 0 | `All parts verified`, the same image (sha256 `97b0ae40...`) |
| one bit flipped in the last part: 8 compressed and 8 uncompressed runs | the complete `private.img` with changed data, exit 0, in 16 of 16 | verification failed, nothing extracted, in 16 of 16 |
| one bit flipped in the first part: 16 compressed and 8 uncompressed runs | a partial `private.img` holding the changed data, then `tar: Unexpected EOF in archive`, exit 2, in 24 of 24 | verification failed, nothing extracted, in 24 of 24 |
| one bit flipped in `qubes.xml.000.enc` (step 6): 16 runs | a changed `qubes.xml` written and exit 0 in 15 of 16 (8 of them still parse as XML); in the other run gzip rejected the data | no `qubes.xml`, exit 1, in 16 of 16 |

In total, the page's steps extracted modified data in 55 of 56 runs; with the change, in none.

The exit status of step 8 depends on the part because of the page's `|| break`: it stops at the failed part, so gzip and tar see a stream that ends early. After the last part there is nothing left to miss. A flipped bit changed 1 byte of the image in 39 of the 40 step 8 runs and 3 bytes in one.

The changed verification command was also run by `dash` and by `bash`. On the modified backup it exits 1 without printing `All parts verified`; on the untouched backup it prints it; with a mistyped path (`vm999/`) it prints `find`'s error and exits 1, so a wrong path cannot pass as verified.

## What has to keep working with the change, and does

- An untouched backup with two parts restores to the same image as with the page's steps, compressed and uncompressed.
- Steps 1 to 5 and 7 are unchanged. The extraction command in step 8 is the page's own, so large qubes still extract without extra disk space. The verification decrypts every part once more, so step 8 takes about twice as long.
- The documentation builds with Sphinx 8.1.3 and warnings as errors, as Read the Docs builds this repository, with 0 warnings on `main` and with the change (`logs/sphinx-build.txt`, built from an unsigned commit with the same tree, `02c796b8`, as the pull request's signed commit).

## Not tested

- A last part holding highly compressible data. There a flipped bit may make gzip stop early, so the page's command would end with an error after a partial write instead of exit 0. In this test qube the last part held random data, which gzip stores uncompressed.
- Other compression programs (`--compress-filter`), and `root.img` parts of templates and standalones (the commands are the same).

## Files

- `logs/backups.txt`: the two backups being made in dom0.
- `logs/restore.txt`: the untouched restores, the 40 step 8 runs (one line each, page as written, then with the change), the full output of one run as written, changed and reverted, and the `dash`/`bash` check.
- `logs/step6.txt`: the 16 runs for `qubes.xml`.
- `logs/trials/`: the full output of every single run.
- `logs/sphinx-build.txt`: the strict documentation build.
- `scripts/`: `31-backups.sh` (dom0, started by `run-with-lock.sh` under the test host's shared lock), `40-restore.sh` and `41-step6.sh` (restore host), `page-steps.sh` (the page's commands, as written and as changed), `step6.sh`, `verify-cmd.sh`, `flip.py`, `Containerfile`.
- `patch/`: the change.
