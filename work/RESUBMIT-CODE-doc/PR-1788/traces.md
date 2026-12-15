<details><summary>Page as written: a bit flipped in the last part ends up in the complete private.img, and step 8 exits with status 0</summary>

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

<details><summary>With this change: the same backup stops at the modified part, exit status 2, no changed byte in what was extracted</summary>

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

<details><summary>Change reverted: the complete image with a changed byte and exit status 0 again</summary>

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

<details><summary>All 56 modified runs, two lines each: page as written and with this change</summary>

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
