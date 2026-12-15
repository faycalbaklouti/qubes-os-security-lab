# A backup restored in paranoid mode can get a PCI device through `sriov-pool`

A malicious backup restored in paranoid mode can get a PCI device assigned to the disposables of a disposable template that it contains. This needs the open pull request QubesOS/qubes-core-admin#1013, tested here at its commit b4f3f4ce. The backup controls the features of the qubes in it. The pull request adds the feature `sriov-pool`. When a disposable template has it, dom0 assigns a matching SR-IOV virtual function (VF) to each new disposable of that template, if one is free. The disposable that runs the restore has no right to assign devices. The runs below showed this on Qubes OS 4.3.2 with the pull request installed, from the restore to the VF inside the disposable. The extension is new in the pull request: on 14 Dec 2026, neither `release4.3` at d092db8b nor `main` at a9419362 had it.

## Security grounds

- Attacker: whoever made a backup that the user restores with `qvm-backup-restore --paranoid-mode`. The [manual][manual] says this mode defends "against potentially compromised backup".
- What they control: the features, properties and data of the qubes in the backup. `qvm-backup-restore` tries to set [every feature that the backup lists][restore].
- Boundary: the restore disposable has no right to assign devices. [Its policy][policy] allows `admin.vm.feature.Set` and has no rule for device calls. The manual lists "PCI devices assignments" among the parts that this mode skips. With the pull request, [setting a feature is enough][sriov] to make dom0 assign a PCI device to the disposables of a disposable template from the backup.
- Precondition: dom0 has the extension from the pull request and a free VF with the vendor and device ID that the backup names. QubesOS/qubes-issues#9963 is fixed or worked around. The user creates a disposable from the restored disposable template. The user doesn't need to have set `sriov-pool` on any qube, because the backup brings it. Paranoid mode is opt-in, and the extension only assigns VFs that already exist in dom0: creating them is not part of it.
- Shown: four restores of the same backup on Qubes OS 4.3.2, one check that dom0 can still use the pool, and unit tests on five source trees.

[manual]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/doc/manpages/qvm-backup-restore.rst?plain=1#L95-L102
[restore]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L2143-L2148
[policy]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/85-admin-backup-restore.policy
[sriov]: https://github.com/QubesOS/qubes-core-admin/blob/b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828/qubes/ext/sriov.py#L172-L198
[policy43]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes-rpc-policy/85-admin-backup-restore.policy
[policymain]: https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes-rpc-policy/85-admin-backup-restore.policy
[startdaemon]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/etc/qvm-start-daemon.desktop
[adminext]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/admin.py#L59-L87

## Live runs

The test system is Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15 and Xen 4.19.6. The pull request is based on that version of qubes-core-dom0: its base commit is the tag v4.3.53. The system has an emulated Intel 82576 NIC, on which dom0 created two VFs ([01-vfs.log](live/01-vfs.log)).

The backup holds one disposable template, `pool-dvm`. The template has `sriov-pool` set to the ID of the VFs. It also has one of the two VFs assigned to it ([02-backup.log](live/02-backup.log)).

Each run restored the same backup in paranoid mode. Then it created a disposable from the restored disposable template with `admin.vm.CreateDisposable`, the call behind `qvm-run --dispvm`. All four runs checked which PCI devices were assigned to that disposable. The two runs that got a VF also started the disposable and looked for the VF inside it.

| qubes-core-dom0 files (the link is the run's log) | `sriov-pool` after the restore | New disposable |
|---|---|---|
| [4.3.53 as packaged](live/run-stock.log) | set | no PCI device assigned |
| [with the pull request](live/run-pr.log) (head b4f3f4ce) | set | a VF, assigned as `required`. The disposable started with it, and `lspci` inside listed it |
| [with the pull request and `fix-9963.diff`](live/run-pr-fix9963.log) | set | the same, without the workaround described below |
| [with the pull request and `dom0-only-check.diff`](live/run-pr-check.log) | not set, because qubesd refused the call | no PCI device assigned |

In every run the policy allowed the feature and refused the device assignment that the same backup listed:

```text
qrexec: admin.vm.feature.Set+sriov-pool: disp-backup-restore -> pool-dvm: allowed to dom0
qrexec: admin.vm.device.pci.Assign+dom0+00_03.0-00_10.2+_: disp-backup-restore -> pool-dvm: denied: no matching rule found
```

In the first, second and fourth runs, creating the disposable first failed with `KeyError: 'disp-backup-restore'`. That is QubesOS/qubes-issues#9963, and it happens with and without the pull request. Those runs then used the workaround from that issue, which replaces the tag `created-by-disp-backup-restore` with `created-by-dom0` in dom0. The third run used the fix for that issue instead and needed no workaround. [`fix-9963.diff`](fix-9963.diff) holds the two code hunks of the first commit of QubesOS/qubes-core-admin#1025, applied to the files of 4.3.53.

From the run with the pull request, after the workaround (some lines left out, column padding shortened):

```text
### 2026-12-14T20:36:38Z $ python3 /root/sriov-test/mkdisp.py pool-dvm
### exit=0
created disp4049

### 2026-12-14T20:36:39Z $ qvm-pci list --assignments | grep -F '*disp4049 ('
dom0:00_03.0-00_10.0  0x8086:0x10ca::p020000  *disp4049 (required)

2026-12-14T20:36:39+00:00 dom0 qubesd[27234]: INFO: vm.disp4049: Assigning SR-IOV virtual function 00_03.0-00_10.0
[...]
### 2026-12-14T20:37:30Z $ timeout 300 qvm-run --no-gui -p disp4049 lspci -nn
[...]
00:06.0 Ethernet controller [0200]: Intel Corporation 82576 Virtual Function [8086:10ca] (rev 01)
[...]
### Xen's PCI device list (xl debug-keys Q), the two VFs:
(XEN) 0000:01:10.2 - d0 - node -1
(XEN) 0000:01:10.0 - d17 - node -1  - MSIs < 39 40 41 >
domain IDs: disp4049=17, disp4049-dm=18
```

The last lines are the hypervisor's own list: Xen has the VF under domain 17, which is the disposable.

## The dom0-only check

[`dom0-only-check.diff`](dom0-only-check.diff) adds a permission handler to the extension of the pull request. The handler lets only dom0 set or remove `sriov-pool`. It has the name and message of the [handler for `PROHIBITED_FEATURES`][adminext] in `qubes/ext/admin.py`, and the dom0 exemption of the tag check next to it, which QubesOS/qubes-core-admin#904 extended.

With the check, qubesd refused the call of the restore disposable. The restored disposable template had no `sriov-pool`, and its disposable got no PCI device assigned. Setting the feature in dom0 with `qvm-features` still worked, and the next disposable got a VF ([run-dom0-sets-feature.log](live/run-dom0-sets-feature.log)).

The diff is a test aid, not a submitted patch. It shows one way to close the gap. That way has a cost: the check also refuses a management qube whose policy lets it assign devices.

## Unit tests

[`sriov_restore_chain.py`](unit/sriov_restore_chain.py) checks the same chain at the level of the Admin API, without hardware and without a restore. It uses the test classes of qubes-core-admin and a fake VF. It calls the Admin API handlers that set `sriov-pool` and `template_for_dispvms`, with the restore disposable as the caller. Then it creates a disposable from the qube that the restore disposable configured.

Test 000 uses a disposable template without the creator tag. Test 003 uses one that keeps the tag, as a restore in paranoid mode leaves it. Each test passes when the disposable has no PCI device assigned and fails when it has one. Test 003 was skipped on the two trees where creating the disposable raised `KeyError`.

| Tree (the link is its log) | Test 000 | Test 003 |
|---|---|---|
| [base of the pull request](unit/unit-base.log) (16d5a733, v4.3.53) | passes | skipped: `KeyError` |
| [base with `fix-9963.diff`](unit/unit-base-fix9963.log) | passes | passes |
| [head of the pull request](unit/unit-pr.log) (b4f3f4ce) | fails: VF assigned | skipped: `KeyError` |
| [head with `fix-9963.diff`](unit/unit-pr-fix9963.log) | fails: VF assigned | fails: VF assigned |
| [head with `fix-9963.diff` and `dom0-only-check.diff`](unit/unit-pr-fix9963-check.log) | passes | passes |

Tests 001 and 002 pass on all five trees. They check that dom0 can set and remove `sriov-pool`, and that the restore disposable can still set another feature.

## Running it

The unit tests need podman:

```sh
podman build -t localhost/qubes-core-admin-test:f41 -f unit/Containerfile unit
git clone -q https://github.com/QubesOS/qubes-core-admin work/core-admin
git -C work/core-admin fetch -q origin pull/1013/head
git clone -q --depth 1 -b v4.3.15 https://github.com/QubesOS/qubes-core-qrexec work/qrexec
bash unit/run-unit-tests.sh "$PWD/work"
```

The live runs need a Qubes OS 4.3 test system with SR-IOV VFs in dom0. Don't run them on a system you use: they replace files of qubes-core-dom0, restart qubesd, and delete any existing qubes named `pool-dvm` and `restore-store`.

First build the file sets from the clone above, on any machine:

```sh
bash live/make-payload.sh work/core-admin work
```

Then copy the scripts in `live/` to `/root/sriov-test` in dom0. The `payload` directory goes there too. The first script stops sys-net, sys-firewall, sys-whonix and sys-usb if they run, then creates the VFs on the emulated NIC of the test system. The scripts are written for that NIC, and its PCI addresses appear in `lib.sh` and in two log filters. This is the sequence of the runs above, as root in dom0:

```sh
cd /root/sriov-test
bash 01-vfs.sh
bash 02-backup.sh
bash 03-run.sh stock
bash 04-install.sh pr && bash 03-run.sh pr start
bash 04-install.sh pr-fix9963 && bash 03-run.sh pr-fix9963 start
bash 04-install.sh pr-check && bash 03-run.sh pr-check && bash 05-dom0-sets-feature.sh
bash 04-install.sh stock && bash 99-cleanup.sh
```

The last line put the packaged Python files and entry points back, removed the extension and removed the test qubes. Removing the two VFs failed with `Operation not permitted`, and they were still present when the cleanup finished ([99-cleanup.log](live/99-cleanup.log)).

## Limits

- The NIC is emulated (QEMU igb) and the test system runs nested under KVM. No physical SR-IOV device was used.
- For the pull request, the install script replaces `qubes/vm/dispvm.py`, adds the extension in `qubes/ext/sriov.py` and registers its entry point. With the fix for QubesOS/qubes-issues#9963 it also replaces `qubes/ext/admin.py` and `qubes/ext/gui.py`. No package was built. Before the first install, the three files that the script replaces had the same sha256 as in the base tree of the pull request ([install-pr.log](live/install-pr.log)). The other two install logs list their file hashes: [install-pr-fix9963.log](live/install-pr-fix9963.log) and [install-pr-check.log](live/install-pr-check.log).
- After the last run, `rpm -V` lists no `.py` file of qubes-core-dom0 ([install-stock.log](live/install-stock.log)). It still lists byte-code caches (`.pyc`) and the mode of `/var/run/qubes`. Some of those caches belong to modules that the scripts never replaced, such as `firewall` and `audio`.
- dom0 of the test system showed only the login screen, so `lib.sh` started the GUI daemon for the restore disposable. In a desktop session, [`qvm-start-daemon --all --watch`][startdaemon] starts it by itself.
- The live runs cover qubes-core-dom0 4.3.53 only. The policy file is the same [on `release4.3`][policy43] at 4.3.55. [On `main`][policymain] it has three more rules, all for `admin.vm.CreateInPool`.
- The backup was made with `qvm-backup` on the same system. The feature and the device assignment are ordinary settings of a qube, so the backup needed no editing. The backup listed a size of zero for the disposable template ([02-backup.log](live/02-backup.log)). These runs did not test running code from a backup.
- Preloaded disposables were not tested.
- The test results don't depend on timing or memory measurements. KSM was off in dom0: each of the six dom0 scripts logged `ksm_run=0` when it started. After the runs, the KVM host had KSM on ([kvm-host-ksm.log](live/kvm-host-ksm.log)).

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.

Written with AI assistance.
