### Qubes OS release

R4.3 (`qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`)

### Brief summary

An attacker who controls a backup can give restore-only rights in the Admin API of dom0 to a qube restored from that backup. These rights include listing all qubes and creating qubes. The backup only has to list the tag `backup-restore-mgmt` for that qube. The restore copies the tag. The next paranoid restore clears it.

I tested this on Qubes OS 4.3.2 with `--paranoid-mode`, which is off by default and is meant to defend against an untrusted backup. The restored qube kept the tag, and dom0 answered its `admin.vm.List` call. I didn't test creating a qube.

### Steps to reproduce

You need a backup that lists the tag `backup-restore-mgmt` for a test app qube `test-appvm`. In my test, I added the tag in dom0 before I backed up the qube. An attacker could produce the same backup. The backup was in the folder `/home/user/bk` of a qube `backup-qube`. The test qube must not exist when the restore starts, so that the restored qube gets its name. The global `management_dispvm` property must name a disposable template, such as `default-mgmt-dvm`.

With the passphrase in a file `pass`, run in dom0:

1. `qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d backup-qube /home/user/bk/<backup file>`
2. `qvm-run -p test-appvm 'qrexec-client-vm dom0 admin.vm.List'`

### Expected behavior

The restored qube doesn't have the tag, and dom0 refuses step 2. The rights of `backup-restore-mgmt` are meant for the disposable that runs a paranoid restore ([restore policy](https://github.com/QubesOS/qubes-core-admin/blob/v4.3.53/qubes-rpc-policy/85-admin-backup-restore.policy#L4-L12)).

### Actual behavior

The restored qube has the tag, and dom0 answers step 2. `[before]` marks the run with the stock client. The log keeps only the start of the reply:

```text
[14:25:40] [before] tags of restored test-appvm: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:40] [before] qubes with tag backup-restore-mgmt: test-appvm 
[14:25:48] [before] from restored test-appvm: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
debian-13-xfce class=TemplateVM state=Halted uuid=210c636a-66f5-42b6-a41e-29c16fe65 [rc=0]
```

### Additional information

QubesOS/qubes-core-admin-client#543 removes the tag when the restore ends. QubesOS/qubes-core-admin#1032 lets only dom0 add or remove `backup-restore-*` tags. The restore copies tags in [a loop in `restore.py`](https://github.com/QubesOS/qubes-core-admin-client/blob/v4.3.36/qubesadmin/backup/restore.py#L2150-L2164).

<details><summary>Stock client: paranoid restore, tags of the restored qube, admin.vm.List from it</summary>

I replaced the names of the test qubes with role names in this excerpt.

```text
[14:25:13] [before] management_dispvm: '' -> 'mgmt-dvm' (template mgmt-template)
[14:25:13] [before] qvm-backup-restore --paranoid-mode --auto-close -d backup-qube /home/user/bk/qubes-backup-2026-12-12T094930
       name |  type |       template | netvm | label |
------------+-------+----------------+-------+-------+
 test-appvm | AppVM | fedora-44-xfce |     - |   red |
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
[14:25:40] [before] exit=0
[14:25:40] [before] tags of restored test-appvm: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:40] [before] qubes with tag backup-restore-mgmt: test-appvm 
[14:25:48] [before] from restored test-appvm: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
debian-13-xfce class=TemplateVM state=Halted uuid=210c636a-66f5-42b6-a41e-29c16fe65 [rc=0]
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log

Record of the run: PROOF_URL

</details>

Models used: finding by unknown, later analysis by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
