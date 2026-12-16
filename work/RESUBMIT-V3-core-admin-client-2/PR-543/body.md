An attacker who controls a backup can give a restored qube restore-only Admin API permissions in dom0. This was shown on bare-metal Qubes OS 4.3.2, where the restored qube listed all qubes. In `--paranoid-mode` (opt-in for untrusted backups), the restore disposable applies tags from the backup's qubes.xml to restored qubes. With backup-restore-mgmt, the qube keeps permissions the user never granted under 85-admin-backup-restore.policy until the next paranoid restore clears the tag.

After the restore disposable exits, dom0 removes backup-restore-mgmt and backup-restore-storage from restored qubes. Filtering tags inside the disposable would be unsafe because paranoid mode treats it as controlled by the backup.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with RPMs built from release4.3 (4.3.36), with and without the fix. Each run restored two throwaway qubes with `qvm-backup-restore --paranoid-mode --auto-close`. Only one had backup-restore-mgmt. Without the fix, the tagged qube kept the tag and could list all qubes through admin.vm.List. With the fix, no qube had the tag and the same call was refused. In every run the untagged qube got the same tags and was refused, and every restore finished with "-> Done.". test_060_finalize_tags fails on main and with the fix reverted, and passes on the branch. I didn't test main (4.4) on hardware because its packages don't install on R4.3, or test a modified restore disposable. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__543-rework/README.md

</details>

<details><summary>Before and after: admin.vm.List from the restored tagged qube</summary>

Without the fix:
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
