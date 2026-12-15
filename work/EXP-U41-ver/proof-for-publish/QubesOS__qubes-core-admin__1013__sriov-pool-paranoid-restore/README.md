# qubes-core-admin#1013: a backup restored in paranoid mode can give disposables a VF

A crafted backup restored in paranoid mode can give disposables a physical device once the open pull request QubesOS/qubes-core-admin#1013 is merged. With the pull request applied, such a backup can set the `sriov-pool` feature on a restored disposable template. Every disposable started from that template then gets an SR-IOV virtual function attached. The `qvm-backup-restore` manual says paranoid mode skips "PCI devices assignments" to defend against a compromised backup.

## Is it a security issue?

- Attacker: whoever controls the content of a backup that the user restores with `--paranoid-mode`, the mode meant for untrusted backups.
- Boundary: the restore disposable may set features and properties of the qubes it restores, but not assign devices (`admin.vm.device.*` is denied). `sriov-pool` turns a feature into a PCI assignment decided by dom0's extension.
- Precondition: #1013 merged, VFs enabled in dom0 with a vendor:device ID the attacker can guess, and the user starts a disposable from the restored template.
- Shown: both halves, on a live Qubes 4.3.2 dom0 for the policy and in qubes-core-admin's own unit test setup for the assignment. Not shown: the whole chain on one live system with a real VF, because #1013 isn't packaged and the lab has no SR-IOV device.

Released Qubes OS is not affected: the extension exists only in the pull request.

## Step 1: what the restore qube may do (live Qubes 4.3.2 dom0)

The script `live-policy.sh` creates two throwaway qubes. One gets `backup-restore-mgmt`, the tag of the paranoid restore disposable. The other gets the tag of a qube being restored. The first then makes Admin API calls to the second with qrexec-client-vm. qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, `85-admin-backup-restore.policy` as shipped (sha256 6b899b5f...).

    admin.vm.feature.Set+sriov-pool: test-mgmt -> test-restored: allowed to dom0
    admin.vm.property.Set+template_for_dispvms: test-mgmt -> test-restored: allowed to dom0
    admin.vm.device.pci.Assign+dom0+00_02.0: test-mgmt -> test-restored: denied: no matching rule found
    admin.vm.device.pci.Attach+dom0+00_02.0: test-mgmt -> test-restored: denied: no matching rule found

dom0 then showed `sriov-pool 8086:10ca` and `template_for_dispvms=True` on the restored qube. With the tag removed from the caller, the same feature call was denied. Full output: `live-policy-qubes-4.3.2.log`.

## Step 2: what the PR does with it (qubes-core-admin unit test setup)

The test `u41ver_sriov_chain.py` runs the real qubesd handlers for setting a feature and a property with the restore qube as caller, then creates a disposable from the restored qube with `DispVM.from_appvm()`. dom0 offers one fake VF (`0000:00:03.1`, 8086:10ca) through sysfs and a `device-get:pci` handler. `run-chain.sh` runs the same test on three trees in a Fedora 41 container:

| Tree | Restore qube sets `sriov-pool` | Disposable's PCI assignments |
|---|---|---|
| #1013 head b4f3f4ce | allowed | `dom0:00_03.1 mode=required` |
| release4.3 16d5a733 (no PR) | allowed | none |
| #1013 + dom0-only check | `PermissionDenied (only dom0 may change the sriov-pool feature)` | none |

dom0 itself can still set the feature on all three trees. Each tree has its own chain log.

## Files

The folder holds the policy script with its log, and the chain test with `run-chain.sh` and one log per tree. The throwaway qubes are named test-mgmt and test-restored in these files.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
