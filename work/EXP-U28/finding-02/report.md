# Finding 02: backup-emergency-restore-v4.rst extracts backup data before scrypt has verified it; a modified backup restores modified data and the pipeline exits 0

**Page:** `user/how-to-guides/backup-emergency-restore-v4.rst`, steps 6 and 8 (qubes-doc `main` at `43dfee9c`).
**Tested on:** Qubes OS 4.3.2 private nested lab `u28` (dom0 boot_id `621fb83e-456a-4082-86eb-0795952b0163`), a real `qvm-backup` of a test qube (compressed, encrypted; `qubes-core-admin-client-4.3.36`), and the page's commands run in dom0 with `scrypt-1.3.3-1.fc41`, `tar-1.35`, `gzip-1.13` (dom0 is a GNU/Linux system with the same tools the page asks for; `xmlstarlet` is not installed there, so step 7's XPath was run with python3 instead).

## What the page says

"In Qubes 4.X, backups are encrypted and integrity-protected with scrypt." Step 8: "Verify and decrypt the backed up data, decompress it, and extract it", with

    find vm123/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
        f_dec=${f_enc%.enc}; \
        echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
        done | gzip -d | tar -xv

and "If this pipeline fails, it is likely that the backup is corrupted or has been tampered with." Step 6 does the same for `qubes.xml`.

## What happens

`scrypt dec` streams the plaintext and checks the file's authentication tag only at the end. So the data of a modified part reaches `gzip` and `tar` before scrypt notices; tar writes the file, and the pipeline's exit status is tar's. One bit flipped in the encrypted `private.img` part of the backup file (no passphrase needed; the cipher is AES in CTR mode, so a flipped ciphertext bit flips the same plaintext bit):

| Run | What the user sees | Exit status | Restored `random.bin` (test file inside `private.img`) |
|---|---|---|---|
| page's steps, untouched backup | `vm27/private.img` | 0 | `b31e4170...` (same as in the qube) |
| page's steps, one bit flipped | `vm27/private.img`, `scrypt: Input is not valid scrypt-encrypted block`, `gzip: stdin: invalid compressed data--crc error` | **0** | `1ea0538c...` (the restored image differs from the original in exactly 1 byte, offset 145606357) |
| patched steps, untouched backup | `All parts verified`, then `vm27/private.img` | 0 | image `93a32d49...`, identical to the page's own result on the untouched backup |
| patched steps, one bit flipped | `scrypt: Input is not valid scrypt-encrypted block`, no `All parts verified`; the extracting command is not run | 1 | nothing extracted |
| patch reverted (page's step 8 again), one bit flipped | as in row 2 | 0 | image `3ecab502...` (modified) |

Step 6 behaves the same: with one bit flipped in `qubes.xml.000.enc`, the page's command prints scrypt and gzip errors, writes `qubes.xml` and exits 0; the patched command exits 1 and writes nothing.

The official tool does not have this problem: `qvm-backup-restore` decrypts each part to a file, waits for scrypt, deletes the output and stops if scrypt failed, and only then uses the part (`qubesadmin/backup/restore.py`, qubes-core-admin-client `1b6f690`, `logs/restore-tool-grep.txt`). Note that `scrypt dec` writing to a file also leaves the unverified output behind when the check fails (`out-file.test`, 8024763 bytes, exit 1), so a fix can't rely on scrypt deleting it.

## Who is affected

Attacker: anyone who can modify the backup file but doesn't know the passphrase: the qube or server that stores backups, a USB drive, cloud storage. Qubes backups are designed to be stored in such places because they are authenticated. Victim: a user who restores with this manual procedure (on a non-Qubes system, or when the Qubes tools are unavailable). Effect: the restored image contains attacker-chosen bit flips at attacker-chosen positions while the command succeeds; the only signs are two error lines in the tar output. With compression off there is no gzip check at all. Configuration: opt-in (emergency procedure).

## Fix

Patch `patch/0006-backup-v4-emergency-restore-verify-every-part-before.patch` (branch `u28-emergency-restore-verify-first`, commit `5a8933cb`, unsigned): in step 8, a first command checks every part with scrypt (output to `/dev/null`, no extra disk space; the loop runs in a subshell so `exit 1` can't close an interactive shell) and prints `All parts verified`; the existing extracting command follows, to be run only after that line. In step 6, decrypt `qubes.xml.000` to a file and decompress it only if scrypt succeeded. 8 insertions, 2 deletions. This follows the order `qvm-backup-restore` uses, and keeps the streaming extraction that qubes-doc #1052 introduced for large qubes. Sphinx build: no new warnings.

Must keep working: restoring an untouched backup with the page's steps (after-1 arm above, same image hash as the original procedure); a backup with several parts (regression arm in `poc/L7b-backup-fix.txt`, a 230 MB random file restored and compared with its sha256 in the qube).

## Evidence

- `poc/L7-backup.run.sh` + `poc/L7-backup.txt`: real backup, page steps on the untouched and the bit-flipped backup (before arm), and the scrypt output-file check.
- `poc/L7b-backup-fix.run.sh` + `poc/L7b-backup-fix.txt`: patched steps on untouched and bit-flipped backups (after arms), the page's step 8 again (revert arm), the `qubes.xml` part, and the multi-part regression.
- `poc/tamper2.py` (flips one bit of one member's ciphertext in a copy of the backup file; it uses the passphrase only to choose an offset inside the test file so the effect is easy to see), `poc/bp.py` (step 7's XPath in python3).
- Evidence tier: live Qubes OS 4.3.2 backup, real tools, three arms. The emergency procedure itself was run in dom0, not on a separate non-Qubes machine; the commands only use scrypt, gzip and tar.

## Duplicate check

qubes-issues: #4728 and #6113 (closed) are about other problems of this page; nothing about verification order. qubes-doc PRs #1052, #1279, #1302 (merged) shaped the current steps; open PR #1780 only re-indents these lines (a later PR needs a trivial rebase). Tracker at `33d4c83`: no file mentions this page.
