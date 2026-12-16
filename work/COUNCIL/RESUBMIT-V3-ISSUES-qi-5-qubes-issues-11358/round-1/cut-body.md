### Qubes OS release

R4.3 (qubes-core-admin-client 4.3.36). The same code is on main.

### Brief summary

An attacker who controls a backup's contents can give a restored qube dom0 Admin API rights reserved for the restore disposable. The backup lists each qube's tags. `backup-restore-mgmt` selects rules in 85-admin-backup-restore.policy, including admin.vm.List for all qubes and admin.vm.Create.*. This requires `qvm-backup-restore --paranoid-mode`, intended for untrusted backups and off by default. On bare-metal Qubes OS 4.3.2 with the stock client, the restored qube kept the tag and listed all qubes with admin.vm.List. No other effect was shown.

### Steps to reproduce

Run in dom0 on a test system. `work` is any qube; `store` holds the backup.

1. `qvm-tags work add backup-restore-mgmt`
2. `qvm-backup -d store /home/user work`
3. `qvm-tags work del backup-restore-mgmt`
4. `qvm-backup-restore --paranoid-mode --auto-close -d store /home/user/<backup file>`
5. `qvm-tags <restored qube>`
6. `qvm-run -p <restored qube> 'qrexec-client-vm dom0 admin.vm.List'`

### Expected behavior

The restored qube has no backup-restore-* tag, and admin.vm.List from it gets `Request refused`.

### Actual behavior

The restored qube keeps `backup-restore-mgmt`, and admin.vm.List from it lists every qube.

### Additional information

- Cause: the restore disposable sets the tags from the backup through admin.vm.tag.Set. The policy allows this on every qube tagged `backup-restore-in-progress`, and the Admin API extension protects only created-by-*, guivm-*, audiovm-* and relayvm-* tags. `finalize_tags()` removes only backup-restore-in-progress. The extra tag stays until the next paranoid restore starts.
- Fix: QubesOS/qubes-core-admin-client#543 removes the tag when the restore ends. With this fix in client 4.3.36, the same restore leaves no `backup-restore-mgmt`, and the restored qube gets `Request refused` from admin.vm.List.
- Fix: QubesOS/qubes-core-admin#1032 lets only dom0 set or remove backup-restore-* tags.
- Workaround: after a paranoid restore, run `qvm-tags <restored qube> del backup-restore-mgmt` in dom0. Untested.
- Proof: PROOF_URL

<details><summary>Stock 4.3.36 (qube name replaced by restored-qube)</summary>

```
[14:25:40] [before] tags of restored restored-qube: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:48] [before] from restored restored-qube: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
debian-13-xfce class=TemplateVM state=Halted uuid=210c636a-66f5-42b6-a41e-29c16fe65 [rc=0]
```

</details>

Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text, with no step done by hand.
