# qubes-doc: the emergency restore steps extract backup data before scrypt has verified it

Steps 6 and 8 of `user/how-to-guides/backup-emergency-restore-v4.rst` pipe `scrypt dec` straight into `gzip -d | tar -xv`. scrypt checks a part only after it has written all of it, so the data of a modified part is extracted before the error is reported. If the modified part is the last or only one, the command even exits with status 0. Checked with real Qubes OS 4.3.2 backups on a system without Qubes tools, against qubes-doc `main` at `43dfee9c` (9 Dec 2026).

## On what grounds this is a security item

The attacker is anyone who can change the backup file while it is stored or in transit: the qube, drive or server that holds it. They don't need the passphrase. The boundary is backup integrity. The page says backups are "encrypted and integrity-protected", and the official restore tool checks every part before it uses it.

The precondition is that the owner restores with this manual procedure, which is meant for when no Qubes system is available. Then either the modified part is the last one, or they carry on with the partial image after tar's error.

What was shown: one flipped bit in the backup file gives one changed byte in the extracted `private.img`, with exit status 0 when the bit is in the last part. What was not shown: a targeted change. The bit is flipped without seeing the plaintext, and nothing was done with the changed image.

## Environment

- Backups made with `qvm-backup` on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `scrypt-1.3.3-1.fc41`), KSM off. The test qube's private volume holds a text file, 24 MB of base64 text and 110 MiB of random data.
- Two backups of it: one with the defaults (encrypted, compressed), one with `--no-compress`. Each has two data parts: `private.img.000.enc` (100 MiB) and `private.img.001.enc`.
- Restore in a Debian 13 container with the distribution's packages (`scrypt 1.3.3-1`, `gzip 1.13`, `tar 1.35`, `xmlstarlet 1.6.1`), no Qubes tools, no network.
- `scripts/page-steps.sh` holds the commands of steps 1 to 8 as the page has them. Step 2 reads the passphrase from a file instead of the keyboard. For the uncompressed backup the same commands run without `gzip -d`. Step 9 (mount) is replaced by reading the three test files out of the image with `debugfs`.
- `scripts/flip.py` flips one bit of one part inside the backup file. It reads only the outer tar structure, which is plain, and uses no passphrase. Positions were picked at random. Each flip was undone after its run, and both backups had their original sha256 at the end.

## Result

| Backup | Page as written | Patched steps |
|---|---|---|
| untouched, compressed | `vm11/private.img`, exit 0. The three files match their sha256 in the qube. | `All parts verified`, then the same image (sha256 `10ea9719...` both times) |
| one bit flipped in the first of the two parts: 16 runs compressed, 8 uncompressed | Every run wrote a partial `private.img` holding the changed byte. Then tar ended with `Unexpected EOF in archive`, exit 2. | scrypt's error, exit 1, nothing extracted |
| one bit flipped in the last part: 8 runs compressed, 8 uncompressed | Every run wrote the complete `private.img` with one byte changed. Exit 0. | scrypt's error, exit 1, nothing extracted |
| one bit flipped in `qubes.xml.000.enc` (step 6) | `qubes.xml` written, exit 0. The file no longer parses. | exit 1, no `qubes.xml` |
| patch reverted, same modified backup | as in the "page as written" column | |

The exit status depends on the part because of the `|| break` in the page's loop. It stops at the failed part, so later parts are never sent and gzip and tar see a stream that ends early. After the last part there is nothing left to miss.

Page as written, bit flipped in the last part of the compressed backup (`logs/33-f02c-lastpart.txt`, section C1):

```
[step 8, page] find vm11/ -name 'private.img.*.enc' | sort -V | while read f_enc; do f_dec=${f_enc%.enc}; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; done | gzip -d | tar -xv
vm11/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm11/private.img
differs from the untouched restore in 1 byte(s); files inside it:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
048811a33ec11c6d8e66bddb22418c85d9c136355b3a1671efb1b6e413921770  text.b64
eeaab7524014b74e20a4d403110f116a85b26eb4778cd2b899af88d294835ef0  random.bin
```

In the qube, `random.bin` had sha256 `fc0383de...`. The other two files are unchanged. For the uncompressed backup the only sign on screen is scrypt's line.

Patched step 8 on the same file:

```
scrypt: Input is not valid scrypt-encrypted block
[step 8 first command exit status 1]
[step 8: second command not run, as the patched page says]
    no vm11/private.img was written
```

## The official tool checks first

`qubesadmin/backup/restore.py` in `python3-qubesadmin-4.3.36`, `_verify_and_decrypt()`: each part is decrypted to a file. If scrypt's exit status is not 0 the output is deleted and the restore stops. Only a part that passed is queued for extraction. The patch gives the manual steps the same order.

## What has to keep working with the patch, and does

- An untouched backup with several parts restores to the same image as with the page's steps.
- Step 3 (the header check) and step 7 are unchanged.
- The second command of step 8 is the page's own, so large qubes still extract without extra disk space. The first command decrypts every part once more, so the step takes about twice as long.

## Not tested

- A backup whose last part holds highly compressible data. A flipped bit there may make gzip stop early, and tar would then end with an error after a partial write.
- Other compression programs (`--compress-filter`).
- `root.img` parts of templates and standalones. The commands are the same.

## Files

- `logs/f02a-backup.txt`: the two backups being made.
- `logs/32-f02b-restore.txt`: untouched backups, flips in the first part, patched and reverted steps, step 6.
- `logs/33-f02c-lastpart.txt`: flips in the last part, patched and reverted steps.
- `logs/trials/`: the full output of every single run.
- `scripts/`: `82-f02a-baremetal.sh`, `page-steps.sh`, `flip.py`, `32-f02b-restore.sh`, `33-f02c-lastpart.sh`.
- `patch/v2-emergency-restore-verify-first.patch`: the change as it would be submitted (unsigned). Its diff is the same as `patch/first-version.patch` (same `git patch-id`); only the commit message was corrected, which used to say the pipeline always exits with status 0.
