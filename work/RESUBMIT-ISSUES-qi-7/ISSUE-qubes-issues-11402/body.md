### Qubes OS release

R4.3.2 (`qubes-core-admin-client` 4.3.36)

### Brief summary

A qube restored from a backup can come back without part of its data, for example with the default firewall rule instead of the rule in the backup. `qvm-backup-restore` prints the tar error for that archive, but it ends with `-> Done.` and exits 0, so scripts that check its exit status miss the failure.

### Steps to reproduce

Run these in an empty directory in dom0, with a copy of [craft545.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/62208869ab45a66dab3aa808c10ffb7f7e4495b7/proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py) in it.

1. Create a qube whose firewall has a single `drop` rule instead of the default rule, and back it up:

```
qvm-create --class AppVM --label red --prop netvm= test-qube
qvm-firewall test-qube add drop
qvm-firewall test-qube del --rule-no 0
printf 'test-passphrase' > pass
mkdir bk
qvm-backup --yes --passphrase-file pass "$PWD/bk" test-qube
```

2. Write a broken copy of the backup with the script. In that copy the `firewall.xml` archive of the qube isn't a tar file, and the script encrypts it with the same passphrase. The copy is `out/tar-error.bk`:

```
python3 craft545.py bk/qubes-* pass out
```

3. Restore the copy:

```
echo y | qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk; echo "[exit $?]"
```

4. List the firewall rules of the restored qube:

```
qvm-firewall --raw test-qube-1 list
```

### Expected behavior

The restore ends with an error and a non-zero exit code.

### Actual behavior

The restore reports both a firewall error and a tar error, then exits 0. The restored qube has the default rule instead of `action=drop`. An excerpt from my run, with the qube renamed and lines cut at `...`:

```
test-qube-1: Failed to set firewall
...
qubesadmin.backup.extract: ERROR: unable to extract files for /root/QubesIncoming/backup#restore/tmpgpa241cr/vm23/firewall.xml.000, tar output:
  tar: This does not look like a tar archive
...
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[exit 0]
$ qvm-firewall --raw test-qube-1 list
action=accept
```

### Additional information

The extraction worker only logs the tar error and goes on: [`cleanup_tar2()`](https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L529-L534) in 4.3.36, and `main` has the same branch. A unit test without the fix shows that the worker then exits with code 0 ([test log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11383/v2-regression-base.log#L258-L268)). Since QubesOS/qubes-core-admin-client#520, `main` fails a restore when the worker reports an error. 4.3.36 lacks that change, so it logs any extraction error and still ends with `-> Done.`

I used the backup passphrase to make the broken archive. A separate test of an uncompressed backup took the same path without it. There a qube whose private volume had lost its second chunk got the same extraction error, and the restore exited 0 with an empty private volume ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aa0b025e1ce3728b2f1efa4a5002fe2eeed6b34e/proofs/QubesOS__qubes-core-admin-client__545-truncated-chunks/README.md)). Removing a chunk from the outer archive needs no passphrase.

Fix: QubesOS/qubes-core-admin-client#545.

The [test record of this run](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/TRACKER_SHA/proofs/QubesOS__qubes-issues__11402) holds its script and full log.

<details><summary>Restoring the broken copy, then a repacked copy with the original contents (qube renamed test-qube, paths replaced, the list of other qubes cut)</summary>

This excerpt leaves out steps 4 and 5 of the run, the two `--verify-only` runs: `--verify-only` checks and decrypts the qube archives but doesn't unpack them, so it can't see this failure. The script removed the first restored qube before step 7, so the control restore uses the same name.

```
Qubes release 4.3.2 (R4.3)
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
scrypt-1.3.3-1.fc41.x86_64
rpm -V python3-qubesadmin qubes-core-admin-client: clean
== 1. a test qube with one firewall rule
$ qvm-create --class AppVM --label red --prop netvm= test-qube
[exit 0]
$ qvm-firewall test-qube add drop
[exit 0]
$ qvm-firewall test-qube del --rule-no 0
[exit 0]
$ qvm-firewall --raw test-qube list
action=drop
[exit 0]
== 2. back it up
$ qvm-backup --yes --passphrase-file pass /root/t/bk test-qube

Making a backup... 130.71%
Making a backup... 1700.00%
Making a backup... 1705.35%
Making a backup... 1800.00%------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
        test-qube |           VM |      4.0 KiB |
------------------+--------------+--------------+
      Total size: |                     4.0 KiB |
------------------+--------------+--------------+
VMs not selected for backup:
 ...
[exit 0]
backup file: qubes-2026-12-14T171202 51200 bytes
== 3. make copies: one unchanged, one whose firewall.xml archive is not a tar file (encrypted with the same passphrase)
$ python3 craft545.py /root/t/bk/qubes-2026-12-14T171202 pass out
outer members: ['backup-header', 'backup-header.hmac', 'qubes.xml.000.enc', 'vm23/private.img.000.enc', 'vm23/firewall.xml.000.enc']
backup-id 20261214T171201-142578 compression gzip
wrote out/missing-private.bk 10240
original scrypt params: logN=18 r=8 p=7
wrote out/scrypt-work.bk 20480
wrote out/tar-error.bk 20480
inner qubes.xml member: qubes.xml 68506
wrote out/big-xml.bk 61440
wrote out/repacked-honest.bk 20480
[exit 0]
== 6. restore the copy with the broken archive
$ echo y | timeout 300 qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring test-qube...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

------------+-------+----------------+-------+-------+
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
  test-qube | AppVM | fedora-44-xfce |     - |   red | <-- Will be renamed to 'test-qube-1'

test-qube-1: Failed to set firewall
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py", line 46, in handle_firewall_xml
    tree = lxml.etree.parse(stream)  # pylint: disable=no-member
  File "src/lxml/etree.pyx", line 3590, in lxml.etree.parse
  File "src/lxml/parser.pxi", line 1979, in lxml.etree._parseDocument
  File "src/lxml/parser.pxi", line 1999, in lxml.etree._parseFilelikeDocument
  File "src/lxml/parser.pxi", line 1893, in lxml.etree._parseDocFromFilelike
  File "src/lxml/parser.pxi", line 1224, in lxml.etree._BaseParser._parseDocFromFilelike
  File "src/lxml/parser.pxi", line 633, in lxml.etree._ParserContext._handleParseResultDoc
  File "src/lxml/parser.pxi", line 743, in lxml.etree._handleParseResult
  File "src/lxml/parser.pxi", line 672, in lxml.etree._raiseParseError
  File "<string>", line 1
lxml.etree.XMLSyntaxError: Document is empty, line 1, column 1
qubesadmin.backup.extract: ERROR: unable to extract files for /root/QubesIncoming/backup#restore/tmpgpa241cr/vm23/firewall.xml.000, tar output:
  tar: This does not look like a tar archive

  tar: Skipping to next header

  tar: vm23/firewall.xml: Not found in archive

  tar: Exiting with failure status due to previous errors

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[exit 0]
$ qvm-firewall --raw test-qube-1 list
action=accept
[exit 0]
== 7. control: restore the unchanged copy
$ echo y | timeout 300 qvm-backup-restore --passphrase-file pass --rename-conflicting out/repacked-honest.bk
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring test-qube...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

------------+-------+----------------+-------+-------+
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
  test-qube | AppVM | fedora-44-xfce |     - |   red | <-- Will be renamed to 'test-qube-1'

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[exit 0]
$ qvm-firewall --raw test-qube-1 list
action=drop
[exit 0]
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by Gemini 4 Neon and GPT 6.3 Astra, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
