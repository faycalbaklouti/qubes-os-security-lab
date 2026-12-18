# Proof: `zpool import` in dom0 and ZFS pools that qubes write

A compromised qube can write a ZFS pool to its own volume. When the user runs `zpool import -a` in dom0, dom0 imports that pool and mounts its datasets where the pool says. In the runs below, a dataset mounted over `/usr/local/bin` made the dom0 user's next `qvm-ls` run a script from the qube. The problem needs ZFS installed in dom0, which is opt-in.

This folder holds the logs, scripts and builds behind the issue on QubesOS/qubes-issues and the fix for QubesOS/qubes-zfs. Nothing in it was checked by hand. The models that did each step are listed at the end.

## Am I affected?

You are affected if ZFS is installed in dom0 and you import pools without naming a directory, for example with `sudo zpool import -a`. Check in dom0:

```
rpm -q zfs
sudo zpool import
```

`rpm -q zfs` prints a version when ZFS is installed. `sudo zpool import` lists the pools that dom0 can see, without importing them. A pool listed on a qube's volume, such as `qubes_dom0-vm--<qube>--private`, is one that the qube can write. The listing alone already makes the dom0 kernel load that pool's configuration, as the ZFS debug log in `verification/logs/08-f02-import.log` shows (lines 25-29).

## Workaround

Search only the persistent device links. Qubes OS creates none for qube volumes (`verification/logs/09a-byid.log`).

```
sudo zpool import -d /dev/disk/by-id
sudo zpool import -d /dev/disk/by-id -a
```

With the test qubes halted, the first command listed the user's pools on a disk, a LUKS mapping and an LV, and none of the pools the qubes wrote (`logs/20-arm-1-stock.log`, section 1). The second imported only the user's pool in the verification run (`verification/logs/08-f02-import.log`, part C). Pools on zvols have no such links, so this search misses them. A pool in an image file can be imported with `sudo zpool import -d <directory of the file>`.

## Check the fix

```
grep -c -a DM_UDEV_DISABLE_DISK_RULES_FLAG /lib64/libzfs.so.7.0.0
```

With the fixed packages installed, this prints 1 (`logs/21-install-pr.log`). With zfs 2.4.5-1 from current-testing it prints 0 (`logs/20-arm-1-stock.log`). Once it prints 1, `sudo zpool import` no longer lists pools on qube volumes.

## What the fix does

The Qubes OS udev rules set `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` on qube volumes and on every loop device (`logs/12-flags-in-rules.log`). `zpool import` didn't look at that mark. In the default search, libblkid picks the block devices that hold a ZFS label. With `-d` or `-s`, every device in the scanned directories is a candidate. In both cases `zpool_open_func()` opens and reads each candidate.

With the fix, `zpool_open_func()` skips a block device before opening it when its udev entry has that flag set to 1. It also skips devices that udev hasn't processed yet and devices whose udev lookup fails (`patch/zfs-import-skip-udev-excluded-devices.patch`). Regular files aren't affected. In the default search, libblkid still probes block devices, qube volumes included, to find ZFS labels. The fix stops the label reading, the kernel load and the mount, not that probe.

## Results

Three arms ran on the same dom0 boot on 15 Dec 2026, each with the same script (`scripts/06-arm.sh`). Each section lists the pools with three searches and then imports them all with `zpool import -a`. The three searches are the default one, `-d /dev` and `-s`.

| Arm | Packages | Pools that qubes wrote, as listed | After `zpool import -a` |
|---|---|---|---|
| Before (`logs/20-arm-1-stock.log`) | zfs 2.4.5-1 from current-testing | all listed; for the halted qubes the kernel loaded them for the listing | a qube's dataset on `/usr/local/bin`, and `qvm-ls` ran the qube's script |
| With the fix (`logs/22-arm-2-patched.log`) | the PR branch, built with the repository's CI scripts | none listed, none loaded by the kernel for the listing | only the user's pools imported, and `qvm-ls` was the real one |
| Fix reverted (`logs/26-arm-3-reverted.log`) | `main`, built the same way | all listed again | as before the fix |

Section 1 of each arm has two halted qubes: `untrusted-lvm` on the default LVM pool and `untrusted-zfs` on a ZFS storage pool. Section 2 has three running qubes. The pool of `untrusted-lvm` is found through its snapshot LV. `untrusted-eph` wrote its pool to its encrypted volatile volume. `untrusted-file` uses a file-reflink pool, whose volumes are loop devices in dom0. Section 3 adds a new LV named `vm-*`, created while udev's queue was stopped, so that udev hadn't processed it.

The kernel-load check covers the halted qubes' listing in section 1. For the running qubes the logs record the listing and the import. For the unprocessed LV they record the listing only.

## Normal use with the fix

Section 4 of `logs/22-arm-2-patched.log` checks what must keep working:

- the user's pools on a whole disk, a LUKS mapping, an ordinary LV and a zvol outside the qube storage pool are listed and imported;
- a pool on a disk is imported from a cache file;
- a LUKS disk opened read-only is listed, and its pool imports read-only;
- a pool in a regular file is imported with `-d <dir>`;
- a qube on the ZFS storage pool starts and runs, and the pool stays healthy.

One thing changes on purpose. The same image file, attached as a loop device in dom0, is no longer listed, because the Qubes OS udev rules mark every loop device.

Two more checks ran with the fix. A disk that udev processed but that has no device links is still listed (`logs/23-nolinks-patched.log`). So is a LUKS mapping that `blockdev --setro` made read-only after it was opened (`logs/24-setro-patched.log`). At the end the repository packages were installed again, and `rpm -V` was clean (`logs/27-restore.log`). All eight steps of the final sequence ended with rc=0 (`logs/final2-seq.log`).

## The issue's step-by-step reproduction

The steps in the issue ran earlier on zfs 2.4.4-1 from qubes-dom0-current, as the dom0 user with `sudo`, in a nested Qubes OS 4.3.2 system of the same kind (`verification/`):

| Log | What it shows |
|---|---|
| `verification/logs/10-issue-repro.log` | the issue's steps: `test-vm`, halted, on the default LVM pool; `zpool import -a` mounted `evil/bin` over `/usr/local/bin`, and `qvm-ls` printed `this qvm-ls comes from test-vm` |
| `verification/logs/08-f02-import.log` | a halted qube on a ZFS storage pool: the listing makes the kernel load the qube's pool, and `zpool import -a` mounts it; part C is the workaround |
| `verification/logs/08b-f02-lvm.log` | a qube on the default LVM pool, running (its snapshot LV) and halted (its private LV stays active) |
| `verification/logs/09a-byid.log` | no `/dev/disk/by-id` link points at a qube LV or zvol |
| `verification/logs/07-after-boot-*.log` | in each boot, `zfs-import-cache.service` imported only the dom0 pools named in the cache file |

Three earlier tries of the reproducer failed for reasons unrelated to the bug and are kept for the record. In the first, sys-firewall couldn't attach a network device right after a slow boot (`10-issue-repro-try1-vif-failure.log`). In the second, a copy of the image left in dom0 was picked up through the device path stored in the label of the pool (`10-issue-repro-try2-confounded-label-path.log`). That is why the steps in the issue delete that copy. In the third, a pool built on a file instead of a block device was listed but couldn't be opened from the qube's volume (`10-issue-repro-try3-file-vdev.log`).

## Environment

Qubes OS 4.3.2 ran nested under KVM, with KSM on at the KVM host, as each log header says (`KSM=on-at-L0`). Nothing tested here depends on timing or memory accounting. The disks are QEMU's. dom0 had kernel 6.18.66-2, xen-hypervisor 4.19.6-7, qubes-core-dom0 4.3.53 and qubes-core-dom0-linux 4.3.26 (`logs/14-state.log`). dom0 was updated from the security-testing repository on 14 Dec 2026 (`logs/dom0/dom0-update.log`). zfs 2.4.5-1 then came from the current-testing repository (`logs/dom0/zfs-245.log`). The first line of each dom0 log has the boot_id and the kernel.

The qubes in the logs have role names, such as `untrusted-lvm` and `test-vm`.

## Builds

The PR branch and `main` were built for host-fc41 with the repository's CI scripts, using qubes-builderv2 12fc331 and qubes-continuous-integration 47b178b. `build/ci-build.sh` runs them. The PR's tree is 9ace9833c825f3f210bc1726018041f86e544196. The builds used commit 75034550, which has the same tree. Its message was reworded later. `patch/0001-Skip-qube-volumes-in-zpool-import.patch` holds the commit as it is sent, and its hash changes when it is signed. `main` is b6b27b0ea413. The patch applies as `Patch #0`, and no compiler warning names the patched file (`build/ci-build-pr.log`). The sha256 of every RPM that was installed is in `logs/final2-seq.log` and in the two install logs. Without libudev the patched file doesn't compile, so the check can't drop out of a build unnoticed (`build/cc-check.log`).

On 17 Dec 2026, the PR's first CI pipeline failed in its install job ([3215604896](https://gitlab.com/QubesOS/qubes-zfs/-/pipelines/3215604896)). The runner couldn't resolve the registry's download host while pulling the `host-fc41` image, so the install script never ran (`build/ci-2026-12-17/ci-jobs.txt`). Outside CI, the same script then installed that pipeline's packages in the same image (`build/ci-2026-12-17/install-ci-artifacts.log`). With that day's CI scripts and builder, the PR branch and `main` also built and installed. The script headers explain the differences from CI. The repro job, allowed to fail, also failed in the last pipeline on `main`. In both runs, only `python3-pyzfs` differed.

## Not covered

Real hardware wasn't tested, because the test system ran in a VM with QEMU disks. So NVMe, md and multipath devices weren't covered. Root on ZFS wasn't tested either: every pool in the tests was created for the tests, after dom0 was installed.

A device-mapper table reloaded read-only wasn't tested. The change event of such a reload carries `DISK_RO`. For that event, line 91 of the device-mapper rules sets the flag (`logs/13-dm-rules.log`). So `zpool import` would skip such a device. A mapping opened read-only, or made read-only afterwards, doesn't get the flag (`logs/09-readonly-dm.log` and `logs/24-setro-patched.log`).

## Files

- `logs/`: the dom0 logs of the three arms and the checks around them, numbered in the order they ran. `logs/dom0/` has the package updates.
- `scripts/`: the scripts that produced them. `06-arm.sh` runs an arm.
- `build/`: the CI build logs of the branch and `main`, the build script, and the compile check without libudev. `build/ci-2026-12-17/` holds the CI check scripts, excerpts from four CI job logs, and build and install logs.
- `patch/`: the OpenZFS patch that the PR adds, and the PR's commit as a patch.
- `verification/logs/` and `verification/scripts/`: the issue's reproduction and the runs listed above.

## Models

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification and the reproduction in the issue by Claude Opus 5.5, the first version of the patch by Claude Opus 5.5, the patch as sent, its builds and the compile check by Claude Fable 5.2, review of the patch by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, with a third critic set up as Claude Fable 5.2 in the first two rounds, which didn't record the answering model, test runs by Claude Opus 5.5, with one read of the build results by Claude Fable 5.1, the CI check of 17 December by Claude Opus 5.5, the issue text, the PR text, the commit message and this page by Claude Opus 5.5, review of the issue text by Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon, and review of the PR text by GPT 6.3 Astra and Gemini 4 Neon, with a third critic in one round that answered as Claude Opus 5.5, the same model as the author, and review of the CI check's text by GPT 6.3 Astra.

Written with AI assistance.
