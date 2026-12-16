An attacker who can modify a Qubes 4 backup in storage or transit can alter files restored with the "Emergency backup recovery (v4)" page. They don't need the passphrase. The page says these backups are "encrypted and integrity-protected", and `qvm-backup-restore` uses a part only after `scrypt` has verified it.  I showed that a flipped bit in the last part of `private.img` reaches the full restored image. `scrypt` reports an error, but step 8 exits with status 0. Only this manual procedure is affected. It's rarely used because it's for recovery without a Qubes system.

`scrypt` outputs decrypted data before checking the part at its end. Steps 6 and 8 pipe that output straight into `gzip` and `tar`. Both steps now decrypt each part to a temporary file created by `mktemp`. They extract the data only if `scrypt` succeeds. They remove the file afterwards. The temporary directory needs 100 MiB for one decrypted part.

<details><summary><strong>Testing and verification</strong></summary>

In a Debian 13 container without Qubes tools, I restored three backups of one test qube made on Qubes OS 4.3.2 (gzip, bzip2 and uncompressed). With one bit flipped in one part, the original commands extracted changed data in 53 of 56 runs and the new commands in none. Step 8 now stops at the failing part, leaving only earlier parts' unchanged bytes; reverting the change brought back the changed byte and exit status 0. Untouched backups yield the same image and `qubes.xml` as before, and the documentation builds with the Read the Docs settings without warnings. I only tried flipped bits, not a targeted change, and only GNU tar; the full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md.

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L276-L299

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L301-L321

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L33-L274

</details>

<details><summary>Summary of all 56 modified runs</summary>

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
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/20-flips-compressed.txt
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/21-flips-uncompressed.txt
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/30-step6.txt

</details>

Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2 backups, with nothing checked by hand.
