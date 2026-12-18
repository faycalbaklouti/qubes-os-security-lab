# dom0 `zpool import` reads ZFS pools that qubes wrote to their own volumes

A plain listing in dom0 showed a ZFS pool that a halted qube had written to its own private volume. `zpool import -a` then imported the pool and mounted its filesystems where the pool said. One of them was mounted over `/usr/local/bin`, and the dom0 user's next `qvm-ls` ran a script from the pool. This held for a qube on the default LVM pool and for one on a ZFS pool.

Status: `sec:mid`, with the advisory [76-MEDIUM-OPTIN](../../advisories/02-outside-threat-model-worth-fixing/76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md). The audit reported it on 17 December 2026 as [QubesOS/qubes-issues#11424](https://github.com/QubesOS/qubes-issues/issues/11424) and sent a fix as [QubesOS/qubes-zfs#5](https://github.com/QubesOS/qubes-zfs/pull/5), whose runs are in [their own record](../QubesOS__qubes-zfs__zpool-import-qube-volumes/README.md).

These are the runs of the second lab, an independent verification on 14 December 2026, on Qubes OS 4.3.2 with the packages as shipped.

## Result

| Qube's storage and state | Run in dom0 | Seen | Log |
|---|---|---|---|
| default LVM pool, halted | `sudo zpool import`, as the dom0 user | the pool `evil` listed on `qubes_dom0-vm--test--vm--private` | [10-issue-repro.log][l1], lines 23 to 31 |
| the same qube | `sudo zpool import -a`, then `qvm-ls` | the pool imported from that volume, `evil/bin` mounted over `/usr/local/bin`, and the marker line of the script | the same log, lines 32 to 43 |
| ZFS pool, halted | `zpool import`, as root | the pool `guestpool` listed on `zd16`. The ZFS debug log shows the kernel loading it, and the libblkid cache holds 202 entries for ZFS volumes | [08-f02-import.log][l2], part A, lines 10 to 38 |
| the same qube | `zpool import -a` as root, then `qvm-ls` as the dom0 user | the pool imported together with the pool on the separate disk, two of its filesystems mounted, one of them over `/usr/local/bin`, and the marker line | the same log, part B, lines 40 to 64 |
| default LVM pool, running | `zpool import`, as root | the pool `lvmpool` listed on the qube's `-snap` volume | [08b-f02-lvm.log][l3], lines 5 to 26 |
| the same qube after shutdown | `zpool import`, as root | `lvmpool` listed on the private volume, which stays active | the same log, lines 27 to 44 |

Only the first two qubes went through the import and the `qvm-ls` step. For the third, the runs show the listing and nothing more.

In part B the mounted filesystem allowed setuid programs, device files and execution. For root and for the dom0 user, the login shell resolved `qvm-ls` to the script in `/usr/local/bin`, but root didn't run it. After the two pools were exported, `/usr/local/bin` was no longer a mount point, and the cache file held no entry for them (lines 65 to 70). An export doesn't undo anything that ran from a pool.

## Controls

| Check | Seen | Log |
|---|---|---|
| `zpool import -d /dev/disk/by-id`, with the prepared ZFS volume present | only the pool on the separate disk listed. With `-a` added, only that pool imported, and `/usr/local/bin` not a mount point | [08-f02-import.log][l2], part C, lines 72 to 84 |
| the same search after the LVM run | `no pools available to import`, while a plain `zpool import` still lists the qube's pool | [10-issue-repro.log][l1], lines 45 to 48 |
| a listing of `/dev/disk/by-id` | no entry whose name or link target matched `vm--`, or `zd` followed by a digit, with 66 active qube volumes on LVM and 202 ZFS volumes | [09a-byid.log][l4], and [04-setup.log][l5], line 77 |
| three boots with the prepared ZFS volume present | only dom0's own pools imported, `/usr/local/bin` not a mount point, and no libblkid cache file | boots 2 to 4 in [the helper record][l6] |

The check of `/dev/disk/by-id` matched text in an `ls -l` listing of the directory ([09a-byid.sh](scripts/09a-byid.sh)). It didn't follow each link to its device.

## What it looks like

Part B of [08-f02-import.log](logs/08-f02-import.log), the qube on the ZFS pool:

```text
=== B. stock: the administrator imports the external pool with -a: # zpool import -a
rc=0
extpool	ONLINE
guestpool	ONLINE
zp	ONLINE
[...]
--- what dom0 now has mounted from the qube's pool:
TARGET         SOURCE        FSTYPE OPTIONS
/guestpool     guestpool     zfs    rw,relatime,xattr,noacl,casesensitive
/usr/local/bin guestpool/bin zfs    rw,relatime,xattr,noacl,casesensitive
[...]
root login shell resolves qvm-ls to: /usr/local/bin/qvm-ls
user login shell resolves qvm-ls to: /usr/local/bin/qvm-ls
--- the dom0 user then runs qvm-ls:
PROOF: this qvm-ls was supplied by qube untrusted-zfs through its private volume
```

The plain listing in part A already made the kernel load the pool:

```text
1797258178   ffff888034b6b040 spa.c:7590:spa_tryimport(): spa_tryimport: importing guestpool
1797258178   ffff888034b6b040 spa_misc.c:431:spa_load_note(): spa_load(guestpool, config trusted): LOADING
1797258178   ffff888034b6b040 vdev.c:186:vdev_dbgmsg(): disk vdev '/dev/zd16': best uberblock found for spa guestpool, txg=21 seq=0
1797258178   ffff888034b6b040 spa_misc.c:431:spa_load_note(): spa_load(guestpool, config untrusted): using uberblock with txg=21
```

## Setup

| | |
|---|---|
| System | Qubes OS 4.3.2 in a KVM virtual machine, with KSM on at the host |
| dom0 update | `qubes-dom0-update --enablerepo=qubes-dom0-security-testing`, which brought kernel 6.18.66-2.qubes.fc41 ([dom0-update.log](logs/dom0-update.log)) |
| ZFS | `zfs` and `zfs-dkms` 2.4.4-1.fc41 from `qubes-dom0-current` ([dom0-zfs-install.log](logs/dom0-zfs-install.log)). `zfs-dracut` is not installed |
| Other versions | Xen 4.19.6-7, `qubes-core-dom0` 4.3.53-1, `qubes-core-dom0-linux` 4.3.26-1, `systemd-udev` 256.17-1, `lvm2` 2.03.25-4, `util-linux` 2.40.4-1 ([04-setup.log](logs/04-setup.log), lines 14 to 28) |
| ZFS units | as the package preset leaves them: `zfs-import-cache.service` enabled, `zfs-import-scan.service` disabled (the same log, lines 41 to 48) |

dom0 has its own ZFS pool `zp` on a second virtual disk, and a storage pool for qubes under `zp/qubes`. Two test qubes live on it, with 200 small stand-in volumes laid out like the private volumes of qubes ([04-setup.log](logs/04-setup.log), lines 60 to 75).

The test pools are images that dom0 built and handed to a qube over qrexec. Root in the qube then wrote the image to its private volume, `/dev/xvdb`. This stands in for a compromised qube, which could build the image itself.

- `evil`: lines 10 to 21 of [10-issue-repro.log](logs/10-issue-repro.log) show it built on a loop device in dom0, written by the qube, and deleted in dom0. Its child filesystem `evil/bin` has `/usr/local/bin` as its mount point (line 14). That holds one script named `qvm-ls`, which prints a marker line and then runs the real `/usr/bin/qvm-ls` (line 15).
- `guestpool`: [05-plant.log](logs/05-plant.log) shows the image in dom0 and in the qube, with the same hash, and the qube writing it. Part B of [08-f02-import.log](logs/08-f02-import.log) shows its two filesystems mounted, the child `guestpool/bin` over `/usr/local/bin`.
- `lvmpool`: [08b-f02-lvm.log](logs/08b-f02-lvm.log) records only that the qube wrote it (line 4) and the listings. The log doesn't show how it was built, and no part of it was mounted.

`extpool` is a pool on a third virtual disk with a serial number, and it plays the backup pool that the user wants to import.

The steps of [10-issue-repro.log](logs/10-issue-repro.log) ran in a login shell of the dom0 user, so the trace shows `sudo` in front of each ZFS command. The other logs come from scripts that ran as root, and those scripts ran `qvm-ls` as the dom0 user.

## Earlier tries

Three earlier tries of the step-by-step run failed for reasons unrelated to the finding. One matters for reading the logs. In the second try the image was still in `/tmp` of dom0, and `zpool import` found the pool there through the path stored in its label. That run says nothing about the qube's volume ([log](logs/10-issue-repro-try2-confounded-label-path.log)). The final run deletes the copy in dom0 before the listing.

<details>
<summary>The first and the third try</summary>

- First try: the new qube didn't start (`libxenlight failed to create new domain`). Later runs create it without a net qube. [Log](logs/10-issue-repro-try1-vif-failure.log).
- Third try: the pool was built on a plain file. It was listed on the qube's volume, but as `UNAVAIL`, and could not be imported from there. [Log](logs/10-issue-repro-try3-file-vdev.log).

</details>

## Not covered

- A fix. None was tested here.
- A trigger without the user running `zpool import`. The unit `zfs-import-scan.service` was not run at boot.
- An import by name, a setuid program in the pool, and root running the script.
- A boot with a prepared volume of a qube on the LVM pool, and a boot after an import of the qube's pool without an export. Before each tested boot, the qube's pool was not in the cache file of dom0.
- The option `-s`, and `-d` with a directory that holds qube volumes.
- Real hardware, and ZFS 2.4.5 from the testing repository. Nothing here depends on timing or memory accounting.

## Names in these files

The test qubes, pools and disks had names with an internal prefix. These files use role names instead:

| In these files | What it is |
|---|---|
| `untrusted-zfs`, `untrusted-label` | the two test qubes on the ZFS pool |
| `att1`, `att2` | short names of `untrusted-label` and `untrusted-zfs` in the headings of `05-plant.log` |
| `untrusted-lvm` | the test qube on the LVM pool |
| `standin-d001` to `standin-d200` | the stand-in volumes |
| `guestpool`, `lvmpool` | the pools the qubes wrote |
| `ZDISK`, `EXTDISK` | the serials of the two extra disks |
| `/root/test` | the working directory in dom0 |
| `test-vm`, `evil` | the names the step-by-step run really used |
| `F01`, `F02` | findings 01 and 02, in headings |
| `zz-data` | a second pool of dom0, imported before boot 3 ([11-twopool-prep.log][l7]) |

The marker text in the logs lost the same prefix. The first line of most logs names the run, the boot, the kernel, the environment and the KSM state of the host, and the name of the environment was shortened there. Nothing else in the logs is changed.

Six logs say less in their first line. In three of them, the first line names the run and the boot: the check of `/dev/disk/by-id`, the log of the usbguard drop-in and the journal count of the export cycle. In the two package transcripts, it names the boot and the kernel. The throttle log starts with an answer of QEMU instead. It comes from the host that ran the virtual machine and holds the answers of QEMU to the throttle commands. The other logs of that host are left out, because they carry its name.

## Files

- [dom0-update.log](logs/dom0-update.log) and [dom0-zfs-install.log](logs/dom0-zfs-install.log): the package transcripts
- [04-setup.log](logs/04-setup.log): the setup
- [05-plant.log](logs/05-plant.log): the image hashes and the writes from inside the qubes
- [08-f02-import.log](logs/08-f02-import.log) and [08b-f02-lvm.log](logs/08b-f02-lvm.log): the import runs
- [09a-byid.log](logs/09a-byid.log) and [09a-byid.sh](scripts/09a-byid.sh): the check of `/dev/disk/by-id`
- [10-issue-repro.log](logs/10-issue-repro.log): the step-by-step run, with its three earlier tries in the same folder

The scripts that installed ZFS, set up the pools and qubes, built and wrote the test pools and ran the imports are not published. Running them changes dom0, and two of them create a pool on a whole disk. `05-plant.log` also records the second test qube, `untrusted-label`, which the helper record uses. The three boot logs are in [the helper record](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md), with the scripts that wrote them.

[l1]: logs/10-issue-repro.log
[l2]: logs/08-f02-import.log
[l3]: logs/08b-f02-lvm.log
[l4]: logs/09a-byid.log
[l5]: logs/04-setup.log
[l6]: ../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md#search-for-a-failure-at-the-default-timeout
[l7]: ../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/11-twopool-prep.log

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
