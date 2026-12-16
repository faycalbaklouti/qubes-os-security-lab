An attacker who can modify a Qubes 4 backup where it is stored or in transit can get changed data into the files restored with the "Emergency backup recovery (v4)" page. They don't need the passphrase. The page says these backups are "encrypted and integrity-protected", and `qvm-backup-restore` uses a part only after `scrypt` has verified it. The manual steps don't wait for that check. I showed that one flipped bit in the last part of `private.img` ends up in the complete restored image, and step 8 still exits with status 0. `scrypt` does print an error line. It only matters to owners who use this manual procedure, which is meant for when no Qubes system is at hand, so it is rarely used.

`scrypt` writes out the decrypted data first and checks the part when it reaches its end. Steps 6 and 8 pipe that output straight into `gzip` and `tar`. Both steps now extract each part only after `scrypt` has verified it, in the same order as `qvm-backup-restore`. Each part is decrypted to a temporary file from `mktemp`. The extraction reads that file only if the decryption succeeded, and the file is removed afterwards. The temporary directory needs room for one decrypted part, which is 100 MiB.

<details><summary><strong>Testing and verification</strong></summary>

I restored three backups of one test qube, made on Qubes OS 4.3.2 with gzip, with bzip2 and without compression, in a Debian 13 container without Qubes tools. With one bit of one part flipped, the page's commands put changed data into the restored files in 53 of 56 runs, and the new commands did so in none. With the change, a failing part stops step 8 after the parts before it, so the image is shorter and has no changed byte; with the change reverted, the changed byte and exit status 0 came back. The untouched backups restore to the same image and `qubes.xml` as with the page's commands, and the documentation builds the way Read the Docs builds it, with 0 warnings. I only tried flipped bits, not a targeted change, and only GNU tar; the full logs are at PROOF_URL.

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

Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on backups made by Qubes OS 4.3.2; no one checked the results by hand.
