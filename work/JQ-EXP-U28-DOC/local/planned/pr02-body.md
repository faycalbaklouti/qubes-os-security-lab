Following the emergency restore page, data from a modified backup is extracted before scrypt checks it, and when the last part was modified the command exits 0.

Security grounds: anyone who can modify the stored backup file (the drive, server or qube holding it) needs no passphrase to get changed data into the restored `private.img` or `qubes.xml`, defeating the backup's integrity protection, when the owner restores with this manual procedure. That procedure is rare, and scrypt does print an error. Shown: single flipped bits reached the extracted files.

This verifies every part before extracting, as `qvm-backup-restore` does. On backups made by Qubes OS 4.3.2, the page's steps extracted modified data in 55 of 56 runs, this change in none. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/879bed709a5cd1d03d871a42c836da701bf0d258/proofs/QubesOS__qubes-doc__emergency-restore-verify-first/README.md

<details><summary>Page as written: a bit flipped in the last part ends up in private.img, and the command exits 0</summary>

```
######## Full output: page as written, compressed backup with one bit of the last part flipped
member=vm12/private.img.001.enc data_start=104900096 size=29027489 offset_in_member=2251674 bit=1 absolute=107151770
[step 5] backup_id=20261214T114634-1773944
[step 7] tar -i -xvf qubes-2026-12-14T114635 vm12/
    vm12/private.img.000.enc
    vm12/private.img.001.enc
[step 8, page] find vm12/ -name 'private.img.*.enc' | sort -V | while read f_enc; do f_dec=${f_enc%.enc}; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; done | gzip -d | tar -xv
vm12/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm12/private.img
differs from the untouched restore in 1 byte(s); files inside it:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
132b50a6999d335f9aa34b1c134768e24c8867fe0a55f2d9608ceee233f05296  text.b64
1a624aa27b1373cbd3a103953c8daef6937b2781b45ab11855836f4df7bbef70  random.bin
files in the qube when it was backed up:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
132b50a6999d335f9aa34b1c134768e24c8867fe0a55f2d9608ceee233f05296  text.b64
05a0ff5f234c119f36d5b5e622e306eebcfcc2f3101cb3364fbfcdae3461c8cf  random.bin
```

</details>

<details><summary>With this change: the same backup is rejected before anything is extracted (bash and dash), and a mistyped path does not pass</summary>

```
######## Full output: with this change, the same modified backup
[step 5] backup_id=20261214T114634-1773944
[step 7] tar -i -xvf qubes-2026-12-14T114635 vm12/
    vm12/private.img.000.enc
    vm12/private.img.001.enc
[step 8, changed, first command] (find vm12/ -name 'private.img.*.enc' | sort -V | { n=0; while read f_enc; do f_dec=${f_enc%.enc}; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1; n=$((n+1)); done; [ "$n" -gt 0 ]; }) && echo "All parts verified"
scrypt: Input is not valid scrypt-encrypted block
[step 8 first command exit status 1]
[step 8: second command not run, as the changed page says]
    no vm12/private.img was written


######## The changed verification command alone, run by dash and by bash: modified backup, untouched backup, mistyped path
--- dash, the same modified backup (q2/vm12):
scrypt: Input is not valid scrypt-encrypted block
[exit status 1]
--- bash, the same modified backup (q2/vm12):
scrypt: Input is not valid scrypt-encrypted block
[exit status 1]
--- dash, the untouched backup:
All parts verified
[exit status 0]
--- dash, a mistyped path (vm999/):
find: 'vm999/': No such file or directory
[exit status 1]
--- bash, the untouched backup:
All parts verified
[exit status 0]
--- bash, a mistyped path (vm999/):
find: 'vm999/': No such file or directory
[exit status 1]
```

</details>

<details><summary>Change reverted: the page as written extracts the modified data again</summary>

```
######## Full output: change reverted, the page as written again on the same modified backup
[step 5] backup_id=20261214T114634-1773944
[step 7] tar -i -xvf qubes-2026-12-14T114635 vm12/
    vm12/private.img.000.enc
    vm12/private.img.001.enc
[step 8, page] find vm12/ -name 'private.img.*.enc' | sort -V | while read f_enc; do f_dec=${f_enc%.enc}; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; done | gzip -d | tar -xv
vm12/private.img
scrypt: Input is not valid scrypt-encrypted block

gzip: stdin: invalid compressed data--crc error
[step 8 exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm12/private.img
differs from the untouched restore in 1 byte(s)
```

</details>

<details><summary>With this change, untouched two-part backups restore to the same image</summary>

```
######## With this change, untouched compressed backup (steps 1 to 8)
[step 1] tar -i -xvf qubes-2026-12-14T114635 backup-header backup-header.hmac qubes.xml.000.enc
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
backup-id=20261214T114634-1773944
[step 5] backup_id=20261214T114634-1773944
[step 6, changed] echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc qubes.xml.000 && gzip -d < qubes.xml.000 | tar -xv
qubes.xml
[step 6 exit status 0]
-rw-rw---- 1 root 999 39443 Dec 14 11:46 qubes.xml
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm12/
[step 7] tar -i -xvf qubes-2026-12-14T114635 vm12/
    vm12/private.img.000.enc
    vm12/private.img.001.enc
[step 8, changed, first command] (find vm12/ -name 'private.img.*.enc' | sort -V | { n=0; while read f_enc; do f_dec=${f_enc%.enc}; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1; n=$((n+1)); done; [ "$n" -gt 0 ]; }) && echo "All parts verified"
All parts verified
[step 8 first command exit status 0]
[step 8, changed, second command (the page's own), run because the first printed All parts verified]
vm12/private.img
[step 8 second command exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm12/private.img
sha256 of the restored private.img: 97b0ae40e10f5e4cacd17c6638fc8ca1620503a397772474537c2369ab771d53   (page as written: 97b0ae40e10f5e4cacd17c6638fc8ca1620503a397772474537c2369ab771d53)
--- files inside the restored private.img:
00053a006097db5bc77e0dfe70697e43a94070866530ca64f2e5db3016a5521d  notes.txt
132b50a6999d335f9aa34b1c134768e24c8867fe0a55f2d9608ceee233f05296  text.b64
05a0ff5f234c119f36d5b5e622e306eebcfcc2f3101cb3364fbfcdae3461c8cf  random.bin

######## With this change without gzip -d, untouched uncompressed backup (steps 1 to 8)
[step 1] tar -i -xvf qubes-2026-12-14T114646 backup-header backup-header.hmac qubes.xml.000.enc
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
backup-id=20261214T114646-1773944
[step 5] backup_id=20261214T114646-1773944
[step 6, changed, without gzip -d] echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc qubes.xml.000 && tar -xv < qubes.xml.000
qubes.xml
[step 6 exit status 0]
-rw-rw---- 1 root 999 39507 Dec 14 11:46 qubes.xml
[step 7] xmlstarlet listing (qubes with a backup-path only)
vault vm12/
[step 7] tar -i -xvf qubes-2026-12-14T114646 vm12/
    vm12/private.img.000.enc
    vm12/private.img.001.enc
[step 8, changed, first command] (find vm12/ -name 'private.img.*.enc' | sort -V | { n=0; while read f_enc; do f_dec=${f_enc%.enc}; echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1; n=$((n+1)); done; [ "$n" -gt 0 ]; }) && echo "All parts verified"
All parts verified
[step 8 first command exit status 0]
[step 8, changed, second command (the page's own), run because the first printed All parts verified]
vm12/private.img
[step 8 second command exit status 0]
    -rw-r--r-- 1 root root 2147483648 Jan  1  1970 vm12/private.img
sha256 of the restored private.img: 97b0ae40e10f5e4cacd17c6638fc8ca1620503a397772474537c2369ab771d53   (page as written: 97b0ae40e10f5e4cacd17c6638fc8ca1620503a397772474537c2369ab771d53)
```

</details>

<details><summary>All 40 step 8 runs, one line each: page as written, then with this change</summary>

```
######## One bit flipped in the first of the two parts (private.img.000.enc): 16 compressed backups
run  1  bit 1 of byte 18034159   page as written: exit 2, private.img written, 254107648 bytes, 3 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  2  bit 2 of byte 7590292    page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  3  bit 3 of byte 31939167   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  4  bit 4 of byte 31681934   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  5  bit 5 of byte 83604546   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  6  bit 6 of byte 77016927   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  7  bit 7 of byte 43464193   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  8  bit 0 of byte 30428041   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  9  bit 1 of byte 62143891   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 10  bit 2 of byte 76692454   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 11  bit 3 of byte 60717451   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 12  bit 4 of byte 63695894   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 13  bit 5 of byte 34763627   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 14  bit 6 of byte 14338379   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 15  bit 7 of byte 28048962   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run 16  bit 0 of byte 48522861   page as written: exit 2, private.img written, 254107648 bytes, 1 byte(s) differ | gzip: unexpected end of file;scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
summary: 16 runs; page as written exited 0 in 0 and non-zero in 16; with this change the verification failed in 16 and nothing was extracted in 16

######## One bit flipped in the first of the two parts: 8 uncompressed backups (steps without gzip -d)
run  1  bit 1 of byte 78001014   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  2  bit 2 of byte 19887298   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  3  bit 3 of byte 95871144   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  4  bit 4 of byte 2621841    page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  5  bit 5 of byte 79366490   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  6  bit 6 of byte 95386451   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  7  bit 7 of byte 33082344   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  8  bit 0 of byte 17518224   page as written: exit 2, private.img written, 247918592 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;tar: Error is not recoverable: exiting now;tar: Unexpected EOF in archive;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
summary: 8 runs; page as written exited 0 in 0 and non-zero in 8; with this change the verification failed in 8 and nothing was extracted in 8

######## One bit flipped in the last part (private.img.001.enc): 8 compressed backups
run  1  bit 1 of byte 2251674    page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  2  bit 2 of byte 25631708   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  3  bit 3 of byte 3045435    page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  4  bit 4 of byte 13318067   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  5  bit 5 of byte 14576705   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  6  bit 6 of byte 290269     page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  7  bit 7 of byte 16977855   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  8  bit 0 of byte 9363875    page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
summary: 8 runs; page as written exited 0 in 8 and non-zero in 0; with this change the verification failed in 8 and nothing was extracted in 8

######## One bit flipped in the last part: 8 uncompressed backups (steps without gzip -d)
run  1  bit 1 of byte 26758755   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  2  bit 2 of byte 27316199   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  3  bit 3 of byte 2124593    page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  4  bit 4 of byte 8984493    page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  5  bit 5 of byte 12253568   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  6  bit 6 of byte 28846172   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  7  bit 7 of byte 34273748   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
run  8  bit 0 of byte 12575013   page as written: exit 0, private.img written, 2147483648 bytes, 1 byte(s) differ | scrypt: Input is not valid scrypt-encrypted block;
                                      with this change: verification exit 1, nothing extracted | scrypt: Input is not valid scrypt-encrypted block;
summary: 8 runs; page as written exited 0 in 8 and non-zero in 0; with this change the verification failed in 8 and nothing was extracted in 8
both backups back to their original bytes: yes
```

</details>

<details><summary>Step 6: 16 runs with one bit of qubes.xml.000.enc flipped, page as written, then with this change</summary>

```
the compressed backup starts with its original bytes
qubes.xml of the untouched backup: sha256 c4cb5eda007f4f80f43b94d0d10dcb6ab02b7746e28e5aafc71f49bcb9e2bffd
run  1  bit 1 of byte 2134   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  2  bit 2 of byte 3462   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  3  bit 3 of byte 1118   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  4  bit 4 of byte 454    page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  5  bit 5 of byte 274    page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  6  bit 6 of byte 1820   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  7  bit 7 of byte 2792   page as written: exit 2, no qubes.xml | gzip: invalid compressed data--format violated;scrypt: Input is not valid scrypt-encrypted block;tar: Exiting with failure status due to previous errors;tar: This does not look like a tar archive;
                             with this change: exit 1, no qubes.xml
run  8  bit 0 of byte 3365   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run  9  bit 1 of byte 3478   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;gzip: invalid compressed data--length error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 10  bit 2 of byte 698    page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 11  bit 3 of byte 982    page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 12  bit 4 of byte 1273   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 13  bit 5 of byte 3458   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 14  bit 6 of byte 1826   page as written: exit 0, qubes.xml does not parse (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 15  bit 7 of byte 3271   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
run 16  bit 0 of byte 1134   page as written: exit 0, qubes.xml parses (differs from the untouched qubes.xml)| gzip: invalid compressed data--crc error;scrypt: Input is not valid scrypt-encrypted block;
                             with this change: exit 1, no qubes.xml
summary: 16 runs; page as written wrote qubes.xml in 15 and exited 0 in 15; with this change qubes.xml was written in 0 and the command exited 0 in 0
the compressed backup is back to its original bytes
[[STEP6-END 2026-12-14T12:08:21Z]]
```

</details>

Written with AI assistance.
