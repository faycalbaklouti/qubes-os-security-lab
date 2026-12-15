### Qubes OS release

R4.3.2 (`qubes-core-admin-client` 4.3.36)

### Brief summary

A restore reports success when one archive inside the backup can't be extracted. It prints the tar error, but it ends with `-> Done.` and exit code 0, so a script that checks the exit code can't tell. In my test the restored qube came back without its firewall rule.

### Steps to reproduce

1. In dom0, create a qube with one firewall rule and back it up:

```
qvm-create --class AppVM --label red --prop netvm= test-qube
qvm-firewall test-qube add drop
qvm-firewall test-qube del --rule-no 0
printf 'test-passphrase' > pass
mkdir bk
qvm-backup --yes --passphrase-file pass "$PWD/bk" test-qube
```

2. Make a copy of the backup in which the `firewall.xml` archive of the qube isn't a tar file, encrypted with the same passphrase. [craft545.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/62208869ab45a66dab3aa808c10ffb7f7e4495b7/proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py) writes it as `out/tar-error.bk`:

```
python3 craft545.py bk/qubes-* pass out
```

3. Restore the copy:

```
echo y | qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk; echo "[exit $?]"
```

### Expected behavior

The restore ends with an error and a non-zero exit code.

### Actual behavior

The restore prints two errors and then reports success. The restored qube has the default rule instead of `action=drop`:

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

The extraction worker logs the tar failure and goes on, and its exit code stays 0: [`cleanup_tar2()`](https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L529-L534) in 4.3.36. The restore fails only when the worker exits with an error.

`--verify-only` on the same file prints no error at all and exits 0 too.

Only someone with the backup passphrase can make such an archive, so I see no security impact. I made the broken archive by hand, and I don't know how often a real backup fails this way.

Fix: QubesOS/qubes-core-admin-client#545.

I ran this on R4.3.2 in KVM with the stock client. The steps are the commands of that run, with the test qube renamed and the paths replaced.

<details><summary>The whole run, with two control steps (qube renamed test-qube, paths replaced, the list of other qubes cut)</summary>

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
== 4. control: verify the unchanged copy
$ echo y | timeout 300 qvm-backup-restore --verify-only --passphrase-file pass out/repacked-honest.bk
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying test-qube...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

------------+-------+----------------+-------+-------+
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
  test-qube | AppVM | fedora-44-xfce |     - |   red |

qubesadmin.backup: -> Done.
[exit 0]
== 5. verify the copy with the broken archive
$ echo y | timeout 300 qvm-backup-restore --verify-only --passphrase-file pass out/tar-error.bk
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying test-qube...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

------------+-------+----------------+-------+-------+
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
  test-qube | AppVM | fedora-44-xfce |     - |   red |

qubesadmin.backup: -> Done.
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

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
