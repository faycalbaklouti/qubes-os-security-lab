An attacker who controls a backup can give a qube restored from it restore-only Admin API permissions in dom0, such as listing all qubes. This was shown on bare-metal Qubes OS 4.3.2: from a qube restored this way, `qrexec-client-vm dom0 admin.vm.List` listed all qubes. The backup lists the tags of its qubes in qubes.xml, and in a `--paranoid-mode` restore (opt-in, meant for untrusted backups) the restore disposable applies them to the restored qubes. A qube that gets backup-restore-mgmt this way keeps the permissions of 85-admin-backup-restore.policy, which the user never granted, until the next paranoid restore clears the tag.

finalize_tags() runs in dom0 after the restore disposable exits. It now also removes backup-restore-mgmt and backup-restore-storage from the restored qubes. It still reads each qube's tag list only once, so an ordinary restore makes the same Admin API calls as before. The cleanup has to happen in dom0. If the restore code filtered the tags instead, that would run inside the disposable, which paranoid mode treats as controlled by the backup.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with RPMs built from release4.3 (4.3.36), with and without the fix. Each time I restored a backup of two throwaway qubes with `qvm-backup-restore --paranoid-mode --auto-close`, and only one of them was tagged backup-restore-mgmt. Without the fix, the tagged qube kept the tag and could list all qubes through admin.vm.List. With the fix, no qube had the tag and the same call was refused. In every run the untagged qube got the same tags and was refused, and every restore finished with "-> Done.". test_060_finalize_tags fails on main and with the fix reverted, and passes on the branch. I didn't test main (4.4) on hardware, because its packages don't install on R4.3, and I didn't test a restore with a modified restore disposable. Proof: PROOF_URL

</details>

<details><summary>Before and after: admin.vm.List from the restored tagged qube</summary>

Without the fix, from the restored qube:
```
$ qrexec-client-vm dom0 admin.vm.List
dom0 class=AdminVM state=Running ...
```
With the fix:
```
$ qrexec-client-vm dom0 admin.vm.List
Request refused
```

</details>

Fixes QubesOS/qubes-issues#11358
Related to QubesOS/qubes-core-admin#1032

Written with AI assistance: AI models found the bug, wrote the fix, the test and this description, and ran the tests on a bare-metal Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.
