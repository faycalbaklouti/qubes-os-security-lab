# Facts for the description of QubesOS/qubes-doc#1788

The pull request is open, has one commit (the diff you were given) and no review or comment. This text replaces its description completely. Title, unchanged: `Emergency restore v4: extract only verified parts [sec:low]`.

Placement: V = visible text, T = the bold "Testing and verification" fold, F = plain folds below it, X = leave out. Write the proof link as the literal text `PROOF_URL`; it is replaced with the address later.

## What breaks (V)

1. The manual emergency restore of a Qubes 4 backup, the "Emergency backup recovery (v4)" page, can put changed data from a modified backup into the files it restores (`qubes.xml` or `private.img`; leave these names out of the first sentence).
2. Who meets it: someone who restores a Qubes 4 backup by hand with this page, on a system without Qubes tools.

## Security grounds (V, before any code name)

3. Attacker: an attacker who can change the backup file where it is stored or in transit (the drive, server or qube that holds it). They don't need the passphrase.
4. Boundary: the integrity of the backup. The page says Qubes 4 backups are "encrypted and integrity-protected", and `qvm-backup-restore` uses a part only after `scrypt` has verified it.
5. Precondition: the owner restores with this manual procedure, which is meant for when no Qubes system is at hand, so it is rarely used. `scrypt` does print an error line.
6. What was shown (say "I showed" or "shown"): a flipped bit in the last part of `private.img` ends up in the complete restored image, and step 8 still exits with status 0.

## Cause and change (V)

7. Cause: `scrypt` writes out the decrypted data first and checks the part when it reaches its end, and steps 6 and 8 pipe that output straight into `gzip` and `tar`.
8. The change: both steps now extract each part only after `scrypt` has verified it, the order `qvm-backup-restore` uses. Each part is decrypted to a temporary file from `mktemp`, the extraction reads that file only if the decryption succeeded, and the file is removed afterwards.
9. The one limit for users: the temporary directory needs room for one decrypted part (100 MiB).
10. Don't claim that every failure now ends with a non-zero exit status.

## How to word it

- Say what the page now does; don't write "This PR" or "This change".
- Keep each sentence under 30 words, with at most two code names.
- The first sentence names no file, command, option or other code.

## Testing and verification (T, three to five plain sentences)

11. Where: three backups of one test qube, made with `qvm-backup` on Qubes OS 4.3.2 (default gzip, `--no-compress`, `--compress-filter bzip2`), restored in a Debian 13 container without Qubes tools. The commands were generated from the page's code blocks at main, at this commit and at a revert of it.
12. Before and after: each modified run flipped one bit of one part. The page's commands put changed data into the restored files in 53 of 56 runs; the changed commands in none. With the change reverted, the same modified backup again gave the complete image with a changed byte and exit status 0. No targeted change was tried.
13. With the change, a part that fails stops step 8; the parts before it are already extracted, so the image is shorter, without a changed byte.
14. Normal use: the untouched backups restore to the same image and the same `qubes.xml` as with the page's commands, in all three modes. The documentation builds the way Read the Docs builds it, with 0 warnings. Not tested: tar implementations other than GNU tar.
15. Proof link: `PROOF_URL`.

## Plain folds with the decisive lines (F, one per run, below the testing fold)

16. Quote each block exactly as given, and link the log under it.

Page as written: step 8 on a compressed backup with one bit of its last part flipped (log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L276-L299):

```
[step 8] the commands of /data/cmds/page/gz/step8.sh:
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ; files inside it:
```

With this change: the same backup (log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L301-L321):

```
[step 8] the commands of /data/cmds/changed/gz/step8.sh:
[step 8 command 1 exit status 0]
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: unexpected end of file
tar: Unexpected EOF in archive
tar: Unexpected EOF in archive
tar: Error is not recoverable: exiting now
[step 8 exit status 2]
private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ
```

Normal use with this change: the three untouched backups (log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L33-L274):

```
######## Untouched backup c/qubes-2026-12-14T143416, with this change (steps 1 to 8, commands cmds/changed/gz)
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
qubes.xml identical to the one extracted by the page as written: yes

######## Untouched backup n/qubes-2026-12-14T143429, with this change (steps 1 to 8, commands cmds/changed/nogz)
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
qubes.xml identical to the one extracted by the page as written: yes

######## Untouched backup b/qubes-2026-12-14T143440, with this change (steps 1 to 8, commands cmds/changed/bz2)
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
qubes.xml identical to the one extracted by the page as written: yes
```

All 56 modified runs, the summary lines (logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/20-flips-compressed.txt, https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/21-flips-uncompressed.txt, https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/30-step6.txt):

```
######## One bit flipped in the first of the two parts (private.img.000.enc): 16 runs on the compressed backup
summary: 16 runs; page as written: changed data in private.img in 16, exit 0 in 0; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 16, a shortened private.img without a changed byte in 0
######## One bit flipped in the last part (private.img.001.enc): 8 runs on the compressed backup
summary: 8 runs; page as written: changed data in private.img in 8, exit 0 in 8; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 0, a shortened private.img without a changed byte in 8

######## One bit flipped in the first of the two parts: 8 runs on the uncompressed backup (commands without gzip -d)
summary: 8 runs; page as written: changed data in private.img in 8, exit 0 in 0; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 8, a shortened private.img without a changed byte in 0
######## One bit flipped in the last part: 8 runs on the uncompressed backup (commands without gzip -d)
summary: 8 runs; page as written: changed data in private.img in 8, exit 0 in 8; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 0, a shortened private.img without a changed byte in 8

######## Step 6 (qubes.xml): 16 runs, each with one bit of qubes.xml.000.enc flipped in a copy of the compressed backup
summary: 16 runs; page as written wrote qubes.xml in 13 and exited 0 in 13; with this change qubes.xml was written in 0 and the command exited 0 in 0
```

## Reference lines

17. No issue exists for this, so there is no `Fixes` or `Related to` line.
18. Leave out the AI disclosure line; it is added after you.

## Leave out (X)

19. Steps 1 and 7, the history of the pipe, other forms that were considered (decrypting each part twice, a fixed file name), timings, earlier versions of this pull request, how the problem was found, the `r4.3` branch, package versions, and any model or tool name.
