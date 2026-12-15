# qubes-core-admin#1013: the two halves of the `sriov-pool` restore problem, and the checks behind advisory 67

The verification pass of the SR-IOV audit showed the two halves of this problem separately, with a live policy check and a unit test with a simulated VF. The live restores in the [parent folder](../README.md) later showed the whole chain. The attacker controls a backup that the user restores in paranoid mode, and with it the features of the restored qubes. The restore disposable may set those features, but it has no right to assign devices. With the open pull request [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/pull/1013), the feature `sriov-pool` names a PCI vendor and device ID. dom0 then assigns a free SR-IOV virtual function (VF) with that ID to each new disposable based on a qube that carries the feature. On a live Qubes OS 4.3.2 system, the restore policy allowed a test qube with the restore tag to set that feature. In unit tests with the pull request, a disposable then got a simulated VF. This folder also holds two read-only checks for [advisory 67](../../../advisories/02-outside-threat-model-worth-fixing/67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md).

## Step 1: what the restore disposable may do (live calls, Qubes OS 4.3.2)

[`live-policy.sh`](live-policy.sh) runs in dom0 and creates two throwaway qubes. The first, `test-mgmt`, gets `backup-restore-mgmt`, the tag of the restore disposable. The second, `test-restored`, gets `backup-restore-in-progress`, the tag of a qube being restored. The first qube then makes Admin API calls on the second. The system ran qubes-core-dom0 4.3.53-1, qubes-core-qrexec-dom0 4.3.15-1 and xen-hypervisor 4.19.6-7. Its restore policy was the shipped file (sha256 6b899b5f...). The policy daemon logged:

```text
qrexec: admin.vm.feature.Set+sriov-pool: test-mgmt -> test-restored: allowed to dom0
qrexec: admin.vm.property.Set+template_for_dispvms: test-mgmt -> test-restored: allowed to dom0
qrexec: admin.vm.device.pci.Assign+dom0+00_02.0: test-mgmt -> test-restored: denied: no matching rule found
qrexec: admin.vm.device.pci.Attach+dom0+00_02.0: test-mgmt -> test-restored: denied: no matching rule found
```

Afterwards dom0 listed `sriov-pool  8086:10ca` among the features of `test-restored`. The property read `template_for_dispvms=True`. As a control, the same feature call was refused once `test-mgmt` had lost its tag. The script set the tags by hand, so this step shows what the policy allows. It is not a restore.

The system ran nested under KVM. Its log header says that the outer host had KSM on. dom0 had KSM off when it was read later on the same boot, as the header of the self-check log below shows. KSM matters for timing and memory figures, not for policy decisions.

## Step 2: what the pull request does with it (unit tests)

[`sriov_pool_chain.py`](sriov_pool_chain.py) calls the real qubesd handlers that set a feature and a property, with the restore disposable as the caller. Then it creates a disposable based on the restored qube with `DispVM.from_appvm()`. dom0 offers one fake VF, 8086:10ca at `0000:00:03.1`, through a fake sysfs tree and a `device-get:pci` handler. [`run-chain.sh`](run-chain.sh) ran the test on three trees in a Fedora 41 container:

| Tree | Restore disposable sets `sriov-pool` | PCI assignments of the disposable |
|---|---|---|
| #1013 head b4f3f4ce | allowed | `dom0:00_03.1 mode=required` |
| release4.3 16d5a733, without the pull request | allowed | none |
| #1013 with `dom0-only-guard.diff` | `PermissionDenied` | none |

On all three trees dom0 itself could still set the feature. The third tree adds a handler that rejects `sriov-pool` changes from any caller other than dom0. That handler is a test prototype. The [parent folder](../README.md) has later live runs with a similar check, `dom0-only-check.diff`.

## Checks for advisory 67

Two read-only checks ran on the same Qubes OS 4.3.2 test system on 14 December 2026.

[`self-check-on-test-dom0.sh`](self-check-on-test-dom0.sh) runs the commands of the "Am I affected?" section of the advisory. The system has no build of the pull request. `ls` found no `sriov.py` in the extension directory and returned exit status 2, and it found the directory itself. For a feature that is not set, `qvm-features` printed no value and returned exit status 1. The loop printed nothing for 28 qubes. The output is in [`self-check-on-test-dom0.log`](self-check-on-test-dom0.log).

[`policy-deny-rule-check.py`](policy-deny-rule-check.py) gives the shipped restore policy to the qrexec policy parser, once as shipped and once with a deny line for `sriov-pool` placed first. It also evaluates the policy installed on the system. From [`policy-deny-rule-check.log`](policy-deny-rule-check.log):

```text
shipped policy    admin.vm.feature.Set+sriov-pool: AllowResolution (__main__[in-memory]:15)
deny line first   admin.vm.feature.Set+sriov-pool: AccessDenied: denied by policy __main__[in-memory]:1
deny line first   admin.vm.feature.Set+menu-items: AllowResolution (__main__[in-memory]:16)
installed policy  admin.vm.feature.Set+sriov-pool: AllowResolution (/etc/qubes/policy.d/85-admin-backup-restore.policy:15)
```

This is a parser check. No restore ran with such a rule installed.

## How the tests were run

These are the scripts used for the runs, with the substitutions listed below. They are a record, not a turnkey reproduction.

Step 1: [`live-policy.sh`](live-policy.sh) runs as root in dom0. It first shuts down and removes any qubes named `test-mgmt` and `test-restored`. Then it creates both from the `debian-13-xfce` template and removes them at the end. Run it only on a test system that has no qubes with those names. The script writes its log under `/root/sriov-verify`.

Step 2: [`run-chain.sh`](run-chain.sh) uses two directories, set at its top. The first, `T`, holds a qubes-core-admin clone named `qca`. The pull request must be fetched there as the ref `pr-1013`. A qubes-core-qrexec checkout named `qrexec` sits beside the clone, at commit af105736 in these runs. The second directory, `H`, holds the test file and the guard diff from this folder, and it receives the logs. The script removes and recreates its three worktrees beside the clone. It also needs a Fedora 41 container image with the test dependencies of qubes-core-admin, named `localhost/core-admin-test:f41`. The recipe of that image is not in this folder.

The two read-only checks run in dom0 as they are, as root.

## What this doesn't show

- The whole chain on one system. The [parent folder](../README.md) has it.
- A real paranoid restore: step 1 set the tags by hand.
- A real VF: step 2 used a fake one.
- A restore with the deny rule installed.

## Files

- [`live-policy.sh`](live-policy.sh), [`live-policy-qubes-4.3.2.log`](live-policy-qubes-4.3.2.log): step 1 script and its output
- [`sriov_pool_chain.py`](sriov_pool_chain.py), [`run-chain.sh`](run-chain.sh): step 2 test and runner
- [`chain-wt-pr.log`](chain-wt-pr.log), [`chain-wt-base.log`](chain-wt-base.log): step 2 output for the head of the pull request and for release4.3
- [`chain-wt-fix.log`](chain-wt-fix.log): step 2 output with the dom0-only check
- [`dom0-only-guard.diff`](dom0-only-guard.diff): the check used in the third tree
- [`self-check-on-test-dom0.sh`](self-check-on-test-dom0.sh), [`self-check-on-test-dom0.log`](self-check-on-test-dom0.log): the self-check commands from the advisory
- [`policy-deny-rule-check.py`](policy-deny-rule-check.py), [`policy-deny-rule-check.log`](policy-deny-rule-check.log): the parser check of the deny rule

Before publication the files of steps 1 and 2 changed in these ways only. The chain logs already had `build-host` in place of the name of the build host when this audit copied them. Internal work paths were replaced in both scripts, and two temporary file names in `live-policy.sh`. The chain test got neutral names for its file, its module and its class. Its output lines got a neutral prefix, and its comment line at the top another one. The chain logs carry the new names. The container image name was replaced in `run-chain.sh` and in the first line of each chain log. All other bytes are as recorded.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2, self-check and policy check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

Written with AI assistance.
