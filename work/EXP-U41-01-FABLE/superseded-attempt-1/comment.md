A malicious backup restored in paranoid mode can set a feature that this PR turns into a PCI assignment. The restore disposable may set features and properties of the qubes it restores, but no policy rule lets it assign devices. The qvm-backup-restore manual also lists "PCI devices assignments" among what paranoid mode skips. Whoever controls the backup chooses those features, since the restore sets them as listed. A restored disposable template with `sriov-pool` set would then give each of its disposables a VF of host hardware that the user never assigned, and nothing else.

Today QubesOS/qubes-issues#9963 stops this: the restored template keeps `created-by-disp-backup-restore`, so creating its disposables fails with a `KeyError`. Once that bug is fixed, or the user removes the tag in dom0, the VF gets assigned. The `domain-create-on-disk` rework would behave the same, and a start-time pool for any qube would give the VF to the restored qube itself. The attack also needs VFs in dom0 with the vendor:device ID named in the backup.

I checked the policy half live on Qubes OS 4.3.2, from a qube carrying the restore disposable's tag:

```
admin.vm.feature.Set+sriov-pool: restore-mgmt -> restored: allowed to dom0
admin.vm.device.pci.Assign+dom0+00_02.0: restore-mgmt -> restored: denied: no matching rule found
```

In qubesd's unit test setup with a fake VF, a disposable of that template got the VF with this PR plus a fix for #9963, and none without this PR.

Changing `sriov-pool` should need the rights that assigning a PCI device to that qube needs. The simplest form is a dom0-only check, like the protected tags of #904, but it would also refuse a management qube that may assign devices. Test, logs and the check I used: TRACKER_PROOF_URL

Written with AI assistance (finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2).
