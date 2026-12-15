A malicious backup restored in paranoid mode can get a PCI device assigned to the disposables of a disposable template that it contains, with the current version of this PR. `qvm-backup-restore` tries to set every feature that it finds in a backup, so the backup can set `sriov-pool` on that disposable template. A new disposable of the template can then get a VF, if dom0 has a free one with the ID that the backup names. But the policy for the restore disposable allows no device call. The manual also lists "PCI devices assignments" among the parts that paranoid mode skips. Until QubesOS/qubes-issues#9963 is fixed or worked around, creating a disposable from the restored disposable template fails.

I tested this on Qubes OS 4.3.2 with the PR applied in dom0 and with two VFs of an emulated igb NIC. During the restore, the policy allowed the feature and refused the VF assignment that the backup also listed:

```
qrexec: admin.vm.feature.Set+sriov-pool: disp-backup-restore -> pool-dvm: allowed to dom0
qrexec: admin.vm.device.pci.Assign+dom0+00_03.0-00_10.2+_: disp-backup-restore -> pool-dvm: denied: no matching rule found
```

I used the workaround from QubesOS/qubes-issues#9963, which replaces the creator tag in dom0. A new disposable of the restored disposable template then got a VF assigned as `required`. `lspci` inside it listed the VF. Without this PR, the same restore and workaround gave a disposable with no PCI device assigned.

Should setting `sriov-pool` on a qube need the same permission as assigning a PCI device to it? In my test, a dom0-only check kept the restore from setting `sriov-pool`. Such a check would also refuse a management qube that may assign devices.

Scripts and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753b5cc6e70c566cfb47107871ec9c5e367/proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/README.md

Written with AI assistance (finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5).
