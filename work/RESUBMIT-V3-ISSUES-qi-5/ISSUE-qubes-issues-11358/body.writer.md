### Qubes OS release

R4.3 (qubes-core-admin-client 4.3.36). The same code is on main.

### Brief summary

Someone who controls the content of a backup the user restores also controls which qubes it lists and which tags they carry. A restored qube can then keep Admin API rights in dom0 that only the restore disposable should have. This needs the restore to run with `qvm-backup-restore --paranoid-mode`, the mode meant for untrusted backups, which is off by default. The tag that does this is `backup-restore-mgmt`. It selects the rules of 85-admin-backup-restore.policy, such as admin.vm.List for all qubes and admin.vm.Create.*. On bare-metal Qubes OS 4.3.2 with the stock client, a qube restored with that tag kept it and could list all qubes with admin.vm.List. I didn't show any other effect.

### Steps to reproduce

On a test system, in dom0. `work` is any qube, and `store` is a qube that holds the backup file.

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

- Cause: the restore disposable sets the tags from the backup through admin.vm.tag.Set. The policy allows this on every qube tagged `backup-restore-in-progress`, and the Admin API extension protects only created-by-*, guivm-*, audiovm-* and relayvm-* tags. At the end, `finalize_tags()` in `qubesadmin/backup/dispvm.py` removes only `backup-restore-in-progress`. The extra tag stays until the next paranoid restore starts.
- Fix: QubesOS/qubes-core-admin-client#543 removes the tag when the restore ends. With it built into the 4.3.36 client, the same restore leaves no `backup-restore-mgmt`, and admin.vm.List from the restored qube gets `Request refused`.
- Fix: QubesOS/qubes-core-admin#1032 lets only dom0 set or remove backup-restore-* tags.
- Workaround: after a paranoid restore, run `qvm-tags <restored qube> del backup-restore-mgmt` in dom0. I didn't test this.
- Proof: PROOF_URL

<details><summary>Decisive lines (stock 4.3.36, restored qube e2e-l1-bk3)</summary>

```
[14:25:40] [before] tags of restored e2e-l1-bk3: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:48] [before] from restored e2e-l1-bk3: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
debian-13-xfce class=TemplateVM state=Halted uuid=210c636a-66f5-42b6-a41e-29c16fe65 [rc=0]
```

</details>

Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text; no person re-ran them by hand.
