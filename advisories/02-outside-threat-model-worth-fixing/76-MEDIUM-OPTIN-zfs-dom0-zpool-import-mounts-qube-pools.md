# `zpool import -a` in dom0 imports and mounts a ZFS pool that a qube wrote to its own volume

A malicious qube can write a ZFS pool to its own private volume, and dom0 mounts that pool's filesystems when the user imports all ZFS pools with the default search. The pool decides where its filesystems are mounted. The tests showed this with a pool that chose `/usr/local/bin`, which the login shell of the dom0 user searches before `/usr/bin`. The user's next `qvm-ls` then ran a script from the qube.

This crosses the boundary between a qube and dom0. The attack needs ZFS installed in dom0, which is opt-in. It also needs the user to run `zpool import -a` in dom0 with the default search, which reads all block devices. The tests ran on Qubes OS 4.3.2 with the packages as shipped, with a halted qube on the default LVM pool and with a halted qube on a ZFS pool. For the test, dom0 built the pool image and handed it to the qube, and root in the qube wrote it to its own volume, as a compromised qube could do by itself. The script ran as the dom0 user.

Kind and priority: `sec:mid`.

## Impact

| What runs in dom0 | What the tests showed |
|---|---|
| `zpool import`, which only lists pools | The qube's pool is listed next to yours. To list it, the ZFS kernel module in dom0 loads the metadata of the pool from the qube's volume. |
| `zpool import -a` | The pool is imported, and its filesystems are mounted where the pool says. They allow setuid programs, device files and execution. |
| a command that dom0 looks up in `PATH` | If a mounted directory comes earlier in `PATH` than the directory of the real command, the file from the qube will run. In the test this was the dom0 user's `qvm-ls`. |

In every run, a command in dom0 started the import. For root, the login shell also resolved `qvm-ls` to the qube's script, but root didn't run it.

None of the four tested boots imported the qube's pool. In those boots, dom0 imported only its own pools, the ones in its cache file, and the boot unit that searches all devices is disabled by the package preset. The qube's pool was not in that cache file before any of those boots. A boot after the qube's pool was imported, and not exported, was not tested. The OpenZFS manual says that the pools in that file are imported when the system boots.

## Am I affected?

Run this in dom0:

```sh
rpm -q zfs
```

`package zfs is not installed` means you are not affected. If it prints a version, a qube can prepare its volume this way, and each `zpool import` with the default search will read it. That is a plain `zpool import`, with or without `-a` and with or without a pool name. By the OpenZFS source, the same holds for the option `-s`. It also holds for `-d` with a directory that holds qube volumes, such as `/dev`. Neither form was run.

If dom0 has already mounted the filesystems of a pool that a qube could have written, for example after `zpool import -a` with the default search, treat dom0 as possibly compromised. The pool decides where its filesystems are mounted, and a later command may have run a file from the qube with the rights of the dom0 user. A check run inside that dom0 can't rule this out. A reliable check would need a trusted environment, and neither such a check nor a recovery procedure was tested.

## Workaround

In dom0, tell `zpool import` where to look, and name the pool you want instead of using `-a`:

```sh
sudo zpool import -d /dev/disk/by-id
sudo zpool import -d /dev/disk/by-id <POOL_NAME>
```

Replace `<POOL_NAME>`, without the angle brackets, with the name that the first command shows for your pool.

In the second lab, this search didn't reach the qube's pool. With the prepared ZFS volume present, the first command listed only the pool on the lab's separate virtual disk. The same search with `-a` imported only that pool and left `/usr/local/bin` alone. After the run with the LVM qube, the search printed `no pools available to import`, while a plain `zpool import` still listed the qube's pool.

The second lab also listed that directory and searched the listing for `vm--` and for `zd` followed by a digit. No entry's name or link target matched, with 66 qube volumes on the LVM pool and 202 ZFS volumes present. The check matched text and didn't follow each link to its device.

The search relies on udev keeping qube volumes out of `/dev/disk/by-id`. When the udev helper for ZFS volumes was made to fail in the first lab, udev made a link there for a test volume in the pool for qubes ([helper record](../../proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md#what-the-first-lab-adds)).

Only the second lab ran these checks, with pools on whole virtual disks that have a serial number. This search won't find a pool on a device that has no link in `/dev/disk/by-id`. The manual page says that `-d` also takes a device path, which was not tested.

A plain `zpool import` "just to look" is not a safe check, because it is the first row of the impact table.

## Verify

Run this in dom0:

```sh
sudo zpool import -d /dev/disk/by-id
```

It should list only pools on your own disks, or print `no pools available to import`.

## Fix state

On 17 December 2026 the audit reported the problem as [QubesOS/qubes-issues#11424](https://github.com/QubesOS/qubes-issues/issues/11424) and sent a fix as [QubesOS/qubes-zfs#5](https://github.com/QubesOS/qubes-zfs/pull/5). In the runs with the fix, `zpool import` listed and imported none of the pools that the test qubes wrote ([test record](../../proofs/QubesOS__qubes-zfs__zpool-import-qube-volumes/README.md)). Neither the issue nor the pull request had a reply from a maintainer on 18 December 2026. The audit's earlier prototypes were not reviewed and are not published, as the [audit page](../../docs/audits/exp-u49-2026-12-14.md#corrections-to-the-first-report) explains.

The cause is in how OpenZFS searches for pools. Without a search directory or a cache file, OpenZFS 2.4.4 asks libblkid about every block device the kernel lists. It then reads the ZFS label of each device that libblkid reports as a ZFS member. That search is `zpool_find_import_blkid()`, and its source file is the same in 2.4.5, the version in `qubes-dom0-current-testing`. The search doesn't look at the udev properties that Qubes sets on qube volumes. Qubes OS packages OpenZFS without patches, so dom0 gets this default.

The Qubes security team handled the LVM form of this problem in [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt): "In affected systems, the LVM fails to ignore devices that are controlled by other qubes." That bulletin also covered storage setups that are not the default. Here the attack needs an optional package in dom0 and a command that the user runs.

## What was not shown

- A trigger without a command in dom0. The boot unit that searches all devices, `zfs-import-scan.service`, is disabled by the package preset. It runs only when the cache file is missing or empty, and it was not run at boot.
- A boot after `zpool import -a` without an export.
- Root running the qube's script.
- A setuid program in the pool. The mounted filesystems allowed one, and none was tried.
- A mount over a directory that already holds files, such as `/usr/bin`. The OpenZFS manual says that Linux allows such mounts by default.
- A flaw in the ZFS code that reads the pool. None was looked for.
- An import by name of a pool that only the qube has.
- A boot with a prepared volume of a qube on the LVM pool.
- Real hardware, and ZFS 2.4.5 from the testing repository. Both labs ran Qubes OS in KVM virtual machines, with KSM on at the host. Nothing here depends on timing or memory accounting.

## Evidence

The logs are in [the proof folder](../../proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/README.md), and the rest of the audit is on the [audit page](../../docs/audits/exp-u49-2026-12-14.md).

The tests covered these qubes:

| Qube | Listed | Imported and mounted, then its script ran |
|---|---|---|
| on the LVM pool, halted | yes | yes |
| on a ZFS pool, halted | yes | yes |
| on the LVM pool, running | yes, by its snapshot volume | not tried |
| on a ZFS pool, running | volatile volume: yes. Private volume: no | not tried |

The second lab ran the first three rows. The first lab ran the last row, and it also listed, imported and mounted the pool of a halted qube on a ZFS pool. The first lab didn't investigate why the pool on the private volume of the running qube wasn't listed. In the first lab, an import by name also read a qube's pool. The qube had named its pool like an exported pool of dom0, and `zpool import` of that name failed with `more than one matching pool` ([isolation record](../../proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md#claims-about-zpool-import-that-were-narrowed)).

This is a halted qube on the default LVM pool, from [10-issue-repro.log](../../proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log). The steps ran as the dom0 user, so the trace shows `sudo` before each ZFS command:

```text
+ sudo zpool import
  pool: evil
    id: 7590912662264909213
 state: ONLINE
action: The pool can be imported using its name or numeric identifier.
config:

	evil                                ONLINE
	  qubes_dom0-vm--test--vm--private  ONLINE
+ sudo zpool import -a
+ sudo zpool status evil
+ grep -A1 -E '^\s+evil '
	evil                                ONLINE       0     0     0
	  qubes_dom0-vm--test--vm--private  ONLINE       0     0     0
+ findmnt /usr/local/bin
TARGET         SOURCE   FSTYPE OPTIONS
/usr/local/bin evil/bin zfs    rw,relatime,xattr,noacl,casesensitive
+ qvm-ls --raw-list
+ head -1
this qvm-ls comes from test-vm
anon-whonix
```

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
