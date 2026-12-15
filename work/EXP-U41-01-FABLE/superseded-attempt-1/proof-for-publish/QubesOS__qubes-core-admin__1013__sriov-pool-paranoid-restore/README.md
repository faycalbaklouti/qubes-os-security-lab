# qubes-core-admin#1013: a backup restored in paranoid mode can lead to a VF in disposables

A malicious backup restored in paranoid mode can set a feature that the open pull request QubesOS/qubes-core-admin#1013 turns into a PCI assignment. The pull request adds the `sriov-pool` feature: a disposable template with it gives each new disposable an SR-IOV virtual function (VF). Whoever controls the backup chooses the features of the restored qubes. The restore disposable may set features but has no rule that lets it assign devices. Today a second bug, QubesOS/qubes-issues#9963, stops every disposable of a paranoid-restored template before the VF is chosen. Once that bug is fixed or worked around, such a disposable gets the VF. What was shown, and on what, is listed below. Released Qubes OS isn't affected, because the extension exists only in the pull request.

## Why it is a security issue

- Attacker: whoever made a backup that the user restores with `--paranoid-mode`, the mode meant for backups the user doesn't trust. The restore code in qubes-core-admin-client sets every feature listed in the backup as it is ([restore.py](https://github.com/QubesOS/qubes-core-admin-client/blob/38dc70db332fe449164b5fe8bdd5420ca91ad342/qubesadmin/backup/restore.py#L2179-L2184)), so the backup only has to list `sriov-pool`. The restore disposable doesn't need to be compromised.
- Boundary: the restore disposable may set features and properties of the qubes it restores, but `85-admin-backup-restore.policy` has no rule that lets it assign devices. The `qvm-backup-restore` manual lists "PCI devices assignments" among what paranoid mode skips. With the pull request, the feature makes qubesd assign a VF, which the restore disposable couldn't do itself.
- Effect and limit: the disposable, whose content comes from the backup, gets direct access to a virtual function of host hardware that the user never assigned. It gains nothing else.
- Precondition: the pull request is merged, and dom0 has VFs with the vendor:device ID named in the backup. qubes-issues#9963 has to be fixed or worked around, and a disposable has to be created from the restored template.
- Shown: the policy decisions on a live Qubes OS 4.3.2 system, in Step 1. Step 2 shows the VF assignment, the #9963 failure and a dom0-only check in qubes-core-admin's unit test setup with a fake VF. No disposable got a real VF, and no full paranoid restore ran for this folder.

## Step 1: what the restore disposable may do (live Qubes OS 4.3.2)

`live-policy.sh` runs in dom0 and creates two throwaway qubes from the Debian 13 Xfce template. One gets `backup-restore-mgmt`, the tag of the paranoid restore disposable. The other gets `backup-restore-in-progress`, the tag of a qube being restored. The first qube then makes Admin API calls to the second with `qrexec-client-vm`, and the script removes both qubes at the end. The shared test system needed unique qube names, so the script added a random suffix. This folder shows the two qubes by role, as restore-mgmt and restored.

The system had qubes-core-dom0 4.3.53 and qubes-core-qrexec-dom0 4.3.15, with the policy file as shipped (sha256 6b899b5f...). The qrexec policy decisions, from the journal:

```
qrexec: admin.vm.feature.Set+sriov-pool: restore-mgmt -> restored: allowed to dom0
qrexec: admin.vm.property.Set+template_for_dispvms: restore-mgmt -> restored: allowed to dom0
qrexec: admin.vm.device.pci.Assign+dom0+00_02.0: restore-mgmt -> restored: denied: no matching rule found
qrexec: admin.vm.device.pci.Attach+dom0+00_02.0: restore-mgmt -> restored: denied: no matching rule found
qrexec: admin.vm.feature.Set+sriov-pool: restore-mgmt -> restored: denied: no matching rule found
```

The last line is the control. The script made the same feature call again after removing `backup-restore-mgmt` from the calling qube. After the calls, dom0 showed `sriov-pool=8086:10ca` and `template_for_dispvms=True` on the restored qube. Full output: `live-policy.log`.

## Step 2: what the pull request does with it (unit test setup)

`sriov_restore_chain.py` uses qubes-core-admin's own test classes. It calls the real qubesd handlers for setting a feature and a property, with the restore disposable as the caller. Then it creates a disposable from the restored qube with `DispVM.from_appvm()`. A fake sysfs offers one VF, `0000:00:03.1` (8086:10ca).

A paranoid restore leaves `created-by-disp-backup-restore` on every restored qube. Disposables copy their template's tags, and qubesd then looks up the creator, which is gone after the restore. That `KeyError` is qubes-issues#9963, which QubesOS/qubes-core-admin#1025 shows live on 4.3.2. Test 000 uses a template without that tag, as after removing it in dom0. Test 003 keeps the tag, as the restore leaves it. Both fail when the disposable gets a PCI device. Tests 001 and 002 check what has to keep working: dom0 can set and remove `sriov-pool`, and the restore disposable can still set other features.

`run-chain.sh` runs the tests in a Fedora 41 container on five trees:

| Tree | Template without the creator tag (test 000) | Template with the creator tag (test 003) |
|---|---|---|
| PR base 16d5a733 (release4.3) | no PCI device | creating the disposable fails: `KeyError: 'disp-backup-restore'` |
| PR head b4f3f4ce | `dom0:00_03.1 mode=required` | creating the disposable fails: `KeyError` |
| PR head with `fix-9963.diff` | `dom0:00_03.1 mode=required` | `dom0:00_03.1 mode=required` |
| the same with `dom0-only-check.diff` | `PermissionDenied`, no PCI device | `PermissionDenied`, no PCI device |
| the same with the check reverted | `dom0:00_03.1 mode=required` | `dom0:00_03.1 mode=required` |

Tests 001 and 002 pass on all five trees. `fix-9963.diff` is the first commit of #1025 (95f0680a, "ext: tolerate created-by-* tags for removed qubes"). Its `qubes/ext/gui.py` hunk needed applying by hand on this release4.3-based tree, as #1025 describes. `dom0-only-check.diff` adds a permission handler for feature Set and Remove to the extension. The handler rejects callers other than dom0, like the protected tags of QubesOS/qubes-core-admin#904. It would also refuse a GUI or management qube that the policy allows to assign devices. The diff tests one way to close the gap and isn't a submitted patch. Each tree has its own log (`chain-*.log`).

## Running it

Step 1: copy `live-policy.sh` to dom0 of a Qubes OS 4.3 test system with the Debian 13 Xfce template, and run it with bash. The script creates and removes its own qubes.

Step 2, with podman, from this folder (the `Containerfile` lists the test image's packages):

```
podman build -t localhost/qubes-core-admin-test:f41 -f Containerfile .
C=$PWD/work; mkdir -p $C/harness; cp sriov_restore_chain.py run-chain.sh $C/harness/
git clone -q https://github.com/QubesOS/qubes-core-admin $C/core-admin
git -C $C/core-admin fetch -q origin pull/1013/head
git -C $C/core-admin worktree add -q --detach $C/pr-base 16d5a7333423497c0dcfd4ced50a69e958b0743b
for t in pr-head pr-check pr-fix9963 pr-fix9963-check; do
  git -C $C/core-admin worktree add -q --detach $C/$t b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828
done
git -C $C/pr-check apply $PWD/dom0-only-check.diff
git -C $C/pr-fix9963 apply $PWD/fix-9963.diff
git -C $C/pr-fix9963-check apply $PWD/fix-9963.diff $PWD/dom0-only-check.diff
git clone -q --depth 1 -b release4.3 https://github.com/QubesOS/qubes-core-qrexec $C/qrexec
C=$C bash $C/harness/run-chain.sh
```

## Limits

- No disposable got a real VF. The pull request isn't packaged, and the test systems have no SR-IOV device.
- No full paranoid restore ran for this folder. Its restore disposable needs qubes-core-admin-client in the default disposable template, which the shared test systems don't have. That the restore sets every listed feature comes from the client code linked above. The live run in QubesOS/qubes-core-admin#1025 restored a disposable template with `--paranoid-mode` and shows it coming back with `template_for_dispvms` and the creator tag.
- The policy allows the restore disposable `admin.vm.feature.Set`, but not `admin.vm.feature.Remove`.
- The live system was Qubes OS 4.3.2 running nested under KVM, with KSM on at the host. Nothing here measures timing or memory.
- Its packages were 4.3.53. The policy file is byte-identical on release4.3 at 4.3.55, and main only adds rules that let the restore disposable create qubes in a given pool.
- The chain tests ran with qubes-core-qrexec release4.3 at 205db68a.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, tests and text by Claude Opus 5.5.

Written with AI assistance.
