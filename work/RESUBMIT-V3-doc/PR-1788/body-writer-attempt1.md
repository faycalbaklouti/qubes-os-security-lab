Anyone who can change a Qubes 4 backup file while it is stored or in transit can get changed data into the `qubes.xml` or `private.img` restored with the "Emergency backup recovery (v4)" page. They don't need the passphrase, yet the page says these backups are "encrypted and integrity-protected". I flipped one bit in the last part of `private.img`, and the restored image contained the changed byte while step 8 still exited with status 0.

This only affects owners who restore by hand with this page on a system without Qubes tools, so it is rarely used. `scrypt` does print an error line.

The cause is that `scrypt` writes out the decrypted data first and checks the part only when it reaches its end. Steps 6 and 8 pipe that output straight into `gzip` and `tar`. With this change, both steps extract each part only after `scrypt` has verified it, which is the order `qvm-backup-restore` uses. `scrypt` decrypts the part to a temporary file from `mktemp`. `gzip` and `tar` read that file only if `scrypt` succeeded, and the file is removed afterwards. The temporary directory needs room for one decrypted part (100 MiB).

<details><summary><strong>Testing and verification</strong></summary>

I made three backups of one test qube with `qvm-backup` on Qubes OS 4.3.2 (default gzip, `--no-compress`, `--compress-filter bzip2`) and restored them in a Debian 13 container without Qubes tools, using commands generated from the page's code blocks. Each modified run flipped one bit of one part: the page's commands put changed data into the restored files in 53 of 56 runs, the changed commands in none, and with the change reverted the changed byte and exit status 0came back. With the change, a part that fails stops step 8 after the earlier parts are extracted, so the image is shorter but has no changed byte. The untouched backups restore to the same image and `qubes.xml` as with the page's commands in all three modes, and the documentation builds the way Read the Docs builds it, with 0 warnings. I didn't test tar implementations other than GNU tar or a targeted change, and the proof is at PROOF_URL.

</details>

<details><summary>Page as written: step 8 on a compressed backup with one bit of its last part flipped</summary>

```
[step 8] the commands of /data/cmds/page/gz/step8.sh:
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ; files inside it:
```

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L276-L299

</details>

<details><summary>With this change: the same backup</summary>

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L301-L321

</details>

<details><summary>Normal use with this change: the three untouched backups</summary>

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L33-L274

</details>

<details><summary>All 56 modified runs, the summary lines</summary>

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

Logs:
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/20-flips-compressed.txt
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/21-flips-uncompressed.txt
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/30-step6.txt

</details>
