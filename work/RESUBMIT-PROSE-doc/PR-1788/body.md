The "Emergency backup recovery (v4)" page can leave you with modified data in the restored files even though the integrity check fails. With one bit flipped in the last part of `private.img`, the step 8 pipeline prints errors, but it writes the complete image and exits with status 0:

```
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
```

An attacker who can modify the backup file in storage or in transit can change the restored data without knowing the passphrase. So the integrity protection of Qubes 4 backups doesn't hold for the emergency procedure on this page. `qvm-backup-restore` doesn't have this problem, because it verifies each part before extracting it. I tested the commands from the page on backups made by Qubes OS 4.3.2, flipping one bit per run. They extracted modified data in 53 of 56 runs. I didn't try a targeted change.

Steps 6 and 8 pipe the output of scrypt into gzip and tar. But scrypt checks a part only after writing out all of its data. Both steps now decrypt to a temporary file and pass it on only if scrypt succeeds. A failed part then stops the extraction. Only verified parts have been extracted by then, so the image may be incomplete. Each step needs temporary space for one decrypted part (up to 100 MiB in these tests).

I restored the backups in a Debian 13 container without Qubes tools. With the new commands, none of the 56 runs extracted modified data. The step 8 pipeline exited with status 2 in all 40 runs with a modified `private.img` part. That status comes from tar. I tested only GNU tar. Untouched gzip, bzip2 and uncompressed backups restored to the same image and `qubes.xml` as before. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md

`r4.3` has the same file, and the commit applies there unchanged.

<details><summary>The commands of steps 6 and 8: from the page, with this change, and with the change reverted</summary>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/00-commands.txt

```
page as written: qubes-doc main 43dfee9c459220c6460312505deecd9e7cc1e681 (tree 1e5be77f64ace3737fb938df8cf8c14c66dc07dc)
with this change: commit 8fd757e103c1065026e206fa4858e3090180e784 (tree 3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83), parent 43dfee9c459220c6460312505deecd9e7cc1e681
change reverted: git revert of that commit, 8455631b0ed3ab42112d8d8a33b2d47596d73dac (tree 1e5be77f64ace3737fb938df8cf8c14c66dc07dc): the same tree as main
backup directory of the test qube in these backups: vm20/ (the page's example says vm123/)

The commands under test are taken from the page's own code blocks at each commit (scripts/page-commands.py):
the prompt and the example output are dropped, vm123/ becomes vm20/, and an echo of the exit status follows each command.
--- page, step 6 (sha256 66ee5fd118d981e3):
    echo "$backup_id!qubes.xml.000!$backup_pass" |\
    scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv
    echo "[step 6 exit status $?]"
--- page, step 8 (sha256 5a5e5e880d54e17c):
    find vm20/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
    f_dec=${f_enc%.enc}; \
    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
    done | gzip -d | tar -xv
    echo "[step 8 exit status $?]"
--- changed, step 6 (sha256 44cbc7eeadc87eb9):
    tmp=$(mktemp)
    echo "[step 6 command 1 exit status $?]"
    echo "$backup_id!qubes.xml.000!$backup_pass" |\
    scrypt dec -P qubes.xml.000.enc "$tmp" && gzip -d < "$tmp" | tar -xv
    echo "[step 6 exit status $?]"
    rm "$tmp"
    echo "[step 6 command 3 exit status $?]"
--- changed, step 8 (sha256 246bc623825d7fc3):
    tmp=$(mktemp)
    echo "[step 8 command 1 exit status $?]"
    find vm20/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
    f_dec=${f_enc%.enc}; \
    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc "$tmp" && cat "$tmp" || break; \
    done | gzip -d | tar -xv
    echo "[step 8 exit status $?]"
    rm "$tmp"
    echo "[step 8 command 3 exit status $?]"
--- reverted, step 6 (sha256 66ee5fd118d981e3):
    echo "$backup_id!qubes.xml.000!$backup_pass" |\
    scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv
    echo "[step 6 exit status $?]"
--- reverted, step 8 (sha256 5a5e5e880d54e17c):
    find vm20/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
    f_dec=${f_enc%.enc}; \
    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
    done | gzip -d | tar -xv
    echo "[step 8 exit status $?]"
--- for the backup made with --no-compress, 'gzip -d' is taken out, e.g. changed step 6 and step 8:
    scrypt dec -P qubes.xml.000.enc "$tmp" && tar -xv < "$tmp"
    done | tar -xv
--- for the backup made with --compress-filter bzip2, 'gzip -d' becomes 'bzip2 -d', as the page's note says, e.g. changed step 6 and step 8:
    scrypt dec -P qubes.xml.000.enc "$tmp" && bzip2 -d < "$tmp" | tar -xv
    done | bzip2 -d | tar -xv
page and reverted commands identical: yes
```

</details>

<details><summary>Page as written: a bit flipped in the last part ends up in the complete private.img, and the step 8 pipeline exits with status 0</summary>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L276-L299

```
######## Full output: page as written, compressed backup with one bit of the last part flipped
member=vm20/private.img.001.enc data_start=104900096 size=29007859 offset_in_member=2251674 bit=1 absolute=107151770
[step 5] backup_id=20261214T143416-339444
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/page/gz/step8.sh:
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ; files inside it:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
589181c9a9d2bfb8a580a0df4df472a3955708075ef5819215c3132c9114a3f5  random.bin
files in the qube when it was backed up:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
```

</details>

<details><summary>With this change: the step 8 pipeline exits with status 2 and extracts no modified data</summary>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L301-L321

```
######## Full output: with this change, the same modified backup
[step 5] backup_id=20261214T143416-339444
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/changed/gz/step8.sh:
[step 8 command 1 exit status 0]
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: unexpected end of file
tar: Unexpected EOF in archive
tar: Unexpected EOF in archive
tar: Error is not recoverable: exiting now
[step 8 exit status 2]
[step 8 command 3 exit status 0]
    -rw------- 1 root root 254120960 Dec 14 16:29 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ
```

</details>

<details><summary>Change reverted: the step 8 pipeline again writes the complete image with one modified byte and exits with status 0</summary>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L323-L338

```
######## Full output: change reverted (git revert of the commit), the same modified backup
[step 5] backup_id=20261214T143416-339444
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/reverted/gz/step8.sh:
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ
```

</details>

<details><summary>All 56 runs with a modified backup, two lines each: page as written and with this change</summary>

Raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/20-flips-compressed.txt and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/21-flips-uncompressed.txt (step 8), https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/30-step6.txt (step 6)

```
# logs/20-flips-compressed.txt
######## One bit flipped in the first of the two parts (private.img.000.enc): 16 runs on the compressed backup
run  1  bit 1 of byte 18034159   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 86604648 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  2  bit 2 of byte 7590292    page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  3  bit 3 of byte 31939167   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  4  bit 4 of byte 31681934   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  5  bit 5 of byte 83604546   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  6  bit 6 of byte 77016927   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  7  bit 7 of byte 43464193   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  8  bit 0 of byte 30428041   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  9  bit 1 of byte 62143891   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 10  bit 2 of byte 76692454   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 11  bit 3 of byte 60717451   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 12  bit 4 of byte 63695894   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 13  bit 5 of byte 34763627   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 14  bit 6 of byte 14338379   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 15  bit 7 of byte 28048962   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run 16  bit 0 of byte 48522861   page as written: exit 2, private.img written, 254120960 of 2147483648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
summary: 16 runs; page as written: changed data in private.img in 16, exit 0 in 0; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 16, a shortened private.img without a changed byte in 0

######## One bit flipped in the last part (private.img.001.enc): 8 runs on the compressed backup
run  1  bit 1 of byte 2251674    page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  2  bit 2 of byte 25631708   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  3  bit 3 of byte 3045435    page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  4  bit 4 of byte 13318067   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  5  bit 5 of byte 14576705   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  6  bit 6 of byte 290269     page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  7  bit 7 of byte 16977855   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  8  bit 0 of byte 9363875    page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
summary: 8 runs; page as written: changed data in private.img in 8, exit 0 in 8; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 0, a shortened private.img without a changed byte in 8
c/qubes-2026-12-14T143416 back to its original bytes: yes
[[FLIPS-c-END 2026-12-14T16:37:24Z]]

# logs/21-flips-uncompressed.txt
######## One bit flipped in the first of the two parts: 8 runs on the uncompressed backup (commands without gzip -d)
run  1  bit 1 of byte 78001014   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  2  bit 2 of byte 19887298   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  3  bit 3 of byte 95871144   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  4  bit 4 of byte 2621841    page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  5  bit 5 of byte 79366490   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  6  bit 6 of byte 95386451   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  7  bit 7 of byte 33082344   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
run  8  bit 0 of byte 17518224   page as written: exit 2, private.img written, 248013312 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: exit 2, no private.img | scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
summary: 8 runs; page as written: changed data in private.img in 8, exit 0 in 0; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 8, a shortened private.img without a changed byte in 0

######## One bit flipped in the last part: 8 runs on the uncompressed backup (commands without gzip -d)
run  1  bit 1 of byte 26758755   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  2  bit 2 of byte 27316199   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  3  bit 3 of byte 2124593    page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  4  bit 4 of byte 8984493    page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  5  bit 5 of byte 12253568   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  6  bit 6 of byte 28846172   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  7  bit 7 of byte 34273748   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
run  8  bit 0 of byte 12575013   page as written: exit 0, private.img written, 2147483648 of 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: exit 2, private.img written, 248013312 of 2147483648 bytes, 0 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
summary: 8 runs; page as written: changed data in private.img in 8, exit 0 in 8; with this change: changed data in private.img in 0, exit 0 in 0, no private.img in 0, a shortened private.img without a changed byte in 8
n/qubes-2026-12-14T143429 back to its original bytes: yes
[[FLIPS-n-END 2026-12-14T16:35:20Z]]

# logs/30-step6.txt
the copy starts with the backup's original bytes: yes

######## Step 6 (qubes.xml): 16 runs, each with one bit of qubes.xml.000.enc flipped in a copy of the compressed backup
qubes.xml of the untouched backup: sha256 6be71019efd9a6bf62d12b2e58eb0b0da8f347047eb978c02eaedb798bd871ea
run  1  bit 1 of byte 4173   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  2  bit 2 of byte 4107   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  3  bit 3 of byte 2141   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  4  bit 4 of byte 812    page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  5  bit 5 of byte 452    page as written: exit 2, no qubes.xml | gzip: invalid compressed data--format violated;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
                             with this change: exit 1, no qubes.xml
run  6  bit 6 of byte 3544   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  7  bit 7 of byte 944    page as written: exit 2, no qubes.xml | gzip: invalid compressed data--format violated;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
                             with this change: exit 1, no qubes.xml
run  8  bit 0 of byte 3703   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  9  bit 1 of byte 4328   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 10  bit 2 of byte 1300   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 11  bit 3 of byte 1869   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 12  bit 4 of byte 2451   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 13  bit 5 of byte 5323   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 14  bit 6 of byte 3556   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 15  bit 7 of byte 2874   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 16  bit 0 of byte 2173   page as written: exit 2, no qubes.xml | gzip: invalid compressed data--format violated;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
                             with this change: exit 1, no qubes.xml
summary: 16 runs; page as written wrote qubes.xml in 13 and exited 0 in 13; with this change qubes.xml was written in 0 and the command exited 0 in 0
the copy is back to the backup's original bytes: yes
[[STEP6-END 2026-12-14T16:36:04Z]]
```

</details>

<details><summary>Normal use: untouched backups in three compression modes, dash and bash, a wrong passphrase, a mistyped directory</summary>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L2-L274 and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/10-restore.txt#L340-L418

```
# logs/10-restore.txt, lines 2-274
######## Environment
restore host: boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636, 2026-12-14T16:25:59Z
restore system: container Debian GNU/Linux 13 (trixie), no network, no Qubes tools; scrypt 1.3.3-1, xmlstarlet 1.6.1-4, dash 0.5.12-12, bash 5.2.37-2+b10, bzip2 1.0.8-6; gzip 1.13; tar (GNU tar) 1.35
qvm-backup-restore: not installed
backup files (made by qvm-backup on Qubes OS 4.3.2):
190eada684e67c89230e1c0711739269fdf3e2a26ac424a33fc65604317782c3  c/qubes-2026-12-14T143416
820b4b5ec1253f6cc39412785b85198be6c8f25480d38da037316b10daca3aba  n/qubes-2026-12-14T143429
59e24aa3fd904ffaf5d2f654494f38a56a9860ab535d1b27e92cb51d7c9c78dd  b/qubes-2026-12-14T143440
files in the qube when it was backed up:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
members of c/qubes-2026-12-14T143416:
    120 backup-header
    248 backup-header.hmac
    5476 qubes.xml.000.enc
    104857728 vm20/private.img.000.enc
    29007859 vm20/private.img.001.enc
members of n/qubes-2026-12-14T143429:
    121 backup-header
    249 backup-header.hmac
    102528 qubes.xml.000.enc
    104857728 vm20/private.img.000.enc
    35223680 vm20/private.img.001.enc
members of b/qubes-2026-12-14T143440:
    121 backup-header
    249 backup-header.hmac
    5415 qubes.xml.000.enc
    104857728 vm20/private.img.000.enc
    29469407 vm20/private.img.001.enc

######## Untouched backup c/qubes-2026-12-14T143416, page as written (steps 1 to 8, commands cmds/page/gz)
[step 1] tar -i -xvf qubes-2026-12-14T143416 backup-header backup-header.hmac qubes.xml.000.enc
backup-header
backup-header.hmac
qubes.xml.000.enc
[step 3] verify backup-header
Files backup-header and backup-header.verified are identical
[step 3 exit status 0]
[step 4] cat backup-header
version=4
encrypted=True
compressed=True
compression-filter=gzip
hmac-algorithm=scrypt
backup-id=20261214T143416-339444
[step 5] backup_id=20261214T143416-339444
[step 6] the commands of /data/cmds/page/gz/step6.sh:
qubes.xml
[step 6 exit status 0]
qubes.xml written, sha256 6be71019efd9a6bf62d12b2e58eb0b0da8f347047eb978c02eaedb798bd871ea
qubes.xml parses
files left in /tmp after step 6: 0
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/page/gz/step8.sh:
vm20/private.img
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
--- files inside the restored private.img (read with debugfs, no mount):
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728

######## Untouched backup c/qubes-2026-12-14T143416, with this change (steps 1 to 8, commands cmds/changed/gz)
[step 1] tar -i -xvf qubes-2026-12-14T143416 backup-header backup-header.hmac qubes.xml.000.enc
backup-header
backup-header.hmac
qubes.xml.000.enc
[step 3] verify backup-header
Files backup-header and backup-header.verified are identical
[step 3 exit status 0]
[step 4] cat backup-header
version=4
encrypted=True
compressed=True
compression-filter=gzip
hmac-algorithm=scrypt
backup-id=20261214T143416-339444
[step 5] backup_id=20261214T143416-339444
[step 6] the commands of /data/cmds/changed/gz/step6.sh:
[step 6 command 1 exit status 0]
qubes.xml
[step 6 exit status 0]
[step 6 command 3 exit status 0]
qubes.xml written, sha256 6be71019efd9a6bf62d12b2e58eb0b0da8f347047eb978c02eaedb798bd871ea
qubes.xml parses
files left in /tmp after step 6: 0
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/changed/gz/step8.sh:
[step 8 command 1 exit status 0]
vm20/private.img
[step 8 exit status 0]
[step 8 command 3 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
--- files inside the restored private.img:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
qubes.xml identical to the one extracted by the page as written: yes

######## Untouched backup n/qubes-2026-12-14T143429, page as written (steps 1 to 8, commands cmds/page/nogz)
[step 1] tar -i -xvf qubes-2026-12-14T143429 backup-header backup-header.hmac qubes.xml.000.enc
backup-header
backup-header.hmac
qubes.xml.000.enc
[step 3] verify backup-header
Files backup-header and backup-header.verified are identical
[step 3 exit status 0]
[step 4] cat backup-header
version=4
encrypted=True
compressed=False
compression-filter=gzip
hmac-algorithm=scrypt
backup-id=20261214T143428-339444
[step 5] backup_id=20261214T143428-339444
[step 6] the commands of /data/cmds/page/nogz/step6.sh:
qubes.xml
[step 6 exit status 0]
qubes.xml written, sha256 0b17ce5d43ddf6db9d2021df414f48a66f02bc2d639db0d05d78c904510509ff
qubes.xml parses
files left in /tmp after step 6: 0
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143429 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/page/nogz/step8.sh:
vm20/private.img
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
--- files inside the restored private.img (read with debugfs, no mount):
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728

######## Untouched backup n/qubes-2026-12-14T143429, with this change (steps 1 to 8, commands cmds/changed/nogz)
[step 1] tar -i -xvf qubes-2026-12-14T143429 backup-header backup-header.hmac qubes.xml.000.enc
backup-header
backup-header.hmac
qubes.xml.000.enc
[step 3] verify backup-header
Files backup-header and backup-header.verified are identical
[step 3 exit status 0]
[step 4] cat backup-header
version=4
encrypted=True
compressed=False
compression-filter=gzip
hmac-algorithm=scrypt
backup-id=20261214T143428-339444
[step 5] backup_id=20261214T143428-339444
[step 6] the commands of /data/cmds/changed/nogz/step6.sh:
[step 6 command 1 exit status 0]
qubes.xml
[step 6 exit status 0]
[step 6 command 3 exit status 0]
qubes.xml written, sha256 0b17ce5d43ddf6db9d2021df414f48a66f02bc2d639db0d05d78c904510509ff
qubes.xml parses
files left in /tmp after step 6: 0
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143429 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/changed/nogz/step8.sh:
[step 8 command 1 exit status 0]
vm20/private.img
[step 8 exit status 0]
[step 8 command 3 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
--- files inside the restored private.img:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
qubes.xml identical to the one extracted by the page as written: yes

######## Untouched backup b/qubes-2026-12-14T143440, page as written (steps 1 to 8, commands cmds/page/bz2)
[step 1] tar -i -xvf qubes-2026-12-14T143440 backup-header backup-header.hmac qubes.xml.000.enc
backup-header
backup-header.hmac
qubes.xml.000.enc
[step 3] verify backup-header
Files backup-header and backup-header.verified are identical
[step 3 exit status 0]
[step 4] cat backup-header
version=4
encrypted=True
compressed=True
compression-filter=bzip2
hmac-algorithm=scrypt
backup-id=20261214T143439-339444
[step 5] backup_id=20261214T143439-339444
[step 6] the commands of /data/cmds/page/bz2/step6.sh:
qubes.xml
[step 6 exit status 0]
qubes.xml written, sha256 a8203817b79908fbaf2d071d08e5fabe48474d6fd552c528ff5a2511d75f3a12
qubes.xml parses
files left in /tmp after step 6: 0
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143440 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/page/bz2/step8.sh:
vm20/private.img
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
--- files inside the restored private.img (read with debugfs, no mount):
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728

######## Untouched backup b/qubes-2026-12-14T143440, with this change (steps 1 to 8, commands cmds/changed/bz2)
[step 1] tar -i -xvf qubes-2026-12-14T143440 backup-header backup-header.hmac qubes.xml.000.enc
backup-header
backup-header.hmac
qubes.xml.000.enc
[step 3] verify backup-header
Files backup-header and backup-header.verified are identical
[step 3 exit status 0]
[step 4] cat backup-header
version=4
encrypted=True
compressed=True
compression-filter=bzip2
hmac-algorithm=scrypt
backup-id=20261214T143439-339444
[step 5] backup_id=20261214T143439-339444
[step 6] the commands of /data/cmds/changed/bz2/step6.sh:
[step 6 command 1 exit status 0]
qubes.xml
[step 6 exit status 0]
[step 6 command 3 exit status 0]
qubes.xml written, sha256 a8203817b79908fbaf2d071d08e5fabe48474d6fd552c528ff5a2511d75f3a12
qubes.xml parses
files left in /tmp after step 6: 0
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143440 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/changed/bz2/step8.sh:
[step 8 command 1 exit status 0]
vm20/private.img
[step 8 exit status 0]
[step 8 command 3 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm20/private.img
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
--- files inside the restored private.img:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
34f70e59e7ece37a19a80bdf14041329312a10672d1a6430d087d189251c8b95  text.b64
c6132364352e5a7b85a21175efbce0287bbcc59b993604f14f0ff5e34acea403  random.bin
sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
qubes.xml identical to the one extracted by the page as written: yes

# logs/10-restore.txt, lines 340-418
######## The changed step 8 commands typed into dash and into bash: the same modified backup, then the untouched backup
--- dash, modified backup:
[step 8 command 1 exit status 0]
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: unexpected end of file
tar: Unexpected EOF in archive
tar: Unexpected EOF in archive
tar: Error is not recoverable: exiting now
[step 8 exit status 2]
[step 8 command 3 exit status 0]
files left in /tmp: 0
    private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ
--- bash, modified backup:
[step 8 command 1 exit status 0]
vm20/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: unexpected end of file
tar: Unexpected EOF in archive
tar: Unexpected EOF in archive
tar: Error is not recoverable: exiting now
[step 8 exit status 2]
[step 8 command 3 exit status 0]
files left in /tmp: 0
    private.img written, 254120960 of 2147483648 bytes, 0 byte(s) differ
--- dash, untouched backup:
[step 8 command 1 exit status 0]
vm20/private.img
[step 8 exit status 0]
[step 8 command 3 exit status 0]
files left in /tmp: 0
    sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)
--- bash, untouched backup:
[step 8 command 1 exit status 0]
vm20/private.img
[step 8 exit status 0]
[step 8 command 3 exit status 0]
files left in /tmp: 0
    sha256 of the restored private.img: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728   (page as written: f44528ba294107aaf3670e45024faacb5f89958fcb0a166916b993db3e277728)

######## With this change: a wrong passphrase (untouched compressed backup, steps 5 to 8)
[step 5] backup_id=20261214T143416-339444
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/changed/gz/step8.sh:
[step 8 command 1 exit status 0]
scrypt: Passphrase is incorrect

gzip: stdin: unexpected end of file
[step 8 exit status 2]
tar: This does not look like a tar archive
tar: Exiting with failure status due to previous errors
[step 8 command 3 exit status 0]
    no vm20/private.img was written
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0

######## With this change: a mistyped directory in step 8 (vm999/ instead of vm20/)
[step 5] backup_id=20261214T143416-339444
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm20/
[step 7] tar -i -xvf qubes-2026-12-14T143416 vm20/
    vm20/private.img.000.enc
    vm20/private.img.001.enc
[step 8] the commands of /data/cmds/changed/wrongdir/step8.sh:
[step 8 command 1 exit status 0]
find: 'vm999/': No such file or directory

gzip: stdin: unexpected end of file
tar: This does not look like a tar archive
tar: Exiting with failure status due to previous errors
[step 8 exit status 2]
[step 8 command 3 exit status 0]
    no vm20/private.img was written
files left in /tmp after step 8: 0; files in vm20/ besides the encrypted parts and private.img: 0
```

</details>

<details><summary>Documentation build: 0 warnings on main and with this change</summary>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/logs/sphinx-build.txt

```
Read the Docs builds this repository with Python 3.13, the pinned requirements.txt and warnings as errors (.readthedocs.yaml: fail_on_warning).
The same two commands, in a docker.io/library/python:3.13 container, 2026-12-14T16:17:18Z:
    python -m pip install --exists-action=w --no-cache-dir -r requirements.txt
    python -m sphinx -T -W --keep-going -b html -d <out>/doctrees -D language=en . <out>/html
Python 3.13.18
pip install exit 0
sphinx-build 8.1.3
qubes-doc main (43dfee9c, tree 1e5be77f): sphinx -W exit 0, WARNING/ERROR lines: 0, html pages: 205
this change (8fd757e1, tree 3f3e1257): sphinx -W exit 0, WARNING/ERROR lines: 0, html pages: 205
last lines of the build log of this change:
    build succeeded.
    
    The HTML pages are in <out>/html.
sphinx-lint 1.1.0 on user/how-to-guides/backup-emergency-restore-v4.rst: main: No problems found. This change: No problems found.
code blocks on the built restore page: 16 on main, 16 with this change. Steps 6 and 8 in the built HTML of this change:
    [user@restore ~]$ tmp=$(mktemp)
    [user@restore ~]$ echo "$backup_id!qubes.xml.000!$backup_pass" |\
        scrypt dec -P qubes.xml.000.enc "$tmp" && gzip -d < "$tmp" | tar -xv
    qubes.xml
    [user@restore ~]$ rm "$tmp"

    [user@restore ~]$ tmp=$(mktemp)
    [user@restore ~]$ find vm123/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
        f_dec=${f_enc%.enc}; \
        echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc "$tmp" && cat "$tmp" || break; \
        done | gzip -d | tar -xv
    vm123/private.img
    [user@restore ~]$ rm "$tmp"

```

</details>

<details><summary>r4.3: the page is the same file as on main, and the patch applies</summary>

The patch file is the one in the proof folder: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/patch/0001-Emergency-restore-v4-extract-only-verified-parts.patch

```
2026-12-14T21:06:55Z, git 2.43.0, a shallow clone of https://github.com/QubesOS/qubes-doc with main and r4.3
$ git ls-remote https://github.com/QubesOS/qubes-doc refs/heads/main refs/heads/r4.3
43dfee9c459220c6460312505deecd9e7cc1e681	refs/heads/main
0219967991adef715ce80705383c21a396e56d75	refs/heads/r4.3
$ git rev-parse origin/main:user/how-to-guides/backup-emergency-restore-v4.rst origin/r4.3:user/how-to-guides/backup-emergency-restore-v4.rst
f8f1763e9c2663e29f40e6c4a41e0a6e62d43ecb
f8f1763e9c2663e29f40e6c4a41e0a6e62d43ecb
$ git checkout -q --detach origin/r4.3 && git apply --check 0001-Emergency-restore-v4-extract-only-verified-parts.patch && echo 'applies on r4.3'
applies on r4.3
$ git apply 0001-Emergency-restore-v4-extract-only-verified-parts.patch && git hash-object user/how-to-guides/backup-emergency-restore-v4.rst
7df7681c9778179c736f3c0b9dec489e5127c6af
$ grep '^index' 0001-Emergency-restore-v4-extract-only-verified-parts.patch
index f8f1763e..7df7681c 100644
$ git diff --shortstat
 1 file changed, 6 insertions(+), 2 deletions(-)
```

</details>

Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
