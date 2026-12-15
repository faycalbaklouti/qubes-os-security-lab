# ZFS units and `cryptsetup.target` form an ordering cycle when dom0 boots

systemd found an ordering cycle at every tested boot of a dom0 with ZFS installed, and it dropped one job to break it. In three of the four boots it dropped `zfs-mount.service`, the job that mounts ZFS filesystems. In the other boot it dropped `cryptsetup.target`. The pools were imported in every boot.

Status: `bug:low`, kept in this tracker. The verdict is on the [audit page](../../docs/audits/exp-u49-2026-12-14.md).

## Result

| Boot | Lab | Job that systemd dropped | Seen after the boot | Log |
|---|---|---|---|---|
| 1 | first | `zfs-mount.service/start` | the mount unit inactive, and dom0's pool imported | [12b-post-reboot-1.log][l1], lines 28, 61 and 160 |
| 2 | second | `cryptsetup.target/start` | the mount unit active | [07-after-boot-2.log][l2], lines 2 and 7 |
| 3 | second | `zfs-mount.service/start` | the mount unit inactive, and `cryptsetup.target` active | [07-after-boot-3-twopool.log][l3], lines 2 and 7, and [12-f05-cycle.log][l4], line 43 |
| 4 | second | `zfs-mount.service/start` | the mount unit inactive, and `findmnt -t zfs` printed nothing | [07-after-boot-4-throttled.log][l5], lines 2 and 7, and [12b-usbguard-order.log][l6] |

In each boot log of the second lab, line 2 lists the unit states in the order that [07-after-boot.sh](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/scripts/07-after-boot.sh) asks for them, and `zfs-mount.service` is the third. In boot 4, `findmnt -t zfs` is the last command of [12b-usbguard-order.sh](scripts/12b-usbguard-order.sh), and the log ends without output from it. The logs don't show whether any dataset of these pools had a mount point, so a missed mount was not shown.

## The loop

systemd names every member of the loop in the journal of boot 3. Each unit waits for the next one, and the last one waits for the first.

| Unit | Waits for | Where the ordering comes from |
|---|---|---|
| `local-fs.target` | `zfs-mount.service` | unit file of OpenZFS |
| `zfs-mount.service` | `zfs-import.target` | unit file of OpenZFS |
| `zfs-import.target` | `zfs-import-cache.service` | unit file of OpenZFS |
| `zfs-import-cache.service` | `cryptsetup.target` | unit file of OpenZFS |
| `cryptsetup.target` | `systemd-ask-password-wall.path` | unit file of systemd |
| `systemd-ask-password-wall.path` | `usbguard.service` | drop-in of Qubes for usbguard |
| `usbguard.service` | `systemd-tmpfiles-setup.service` | not looked up |
| `systemd-tmpfiles-setup.service` | `systemd-confext.service` | not looked up |
| `systemd-confext.service` | `local-fs.target` | not looked up |

<details>
<summary>The journal lines of boot 3</summary>

```text
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found ordering cycle on zfs-mount.service/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on zfs-import.target/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on zfs-import-cache.service/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on cryptsetup.target/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on systemd-ask-password-wall.path/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on usbguard.service/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on systemd-tmpfiles-setup.service/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on systemd-confext.service/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Found dependency on local-fs.target/start
2026-12-14T14:41:06+00:00 dom0 systemd[1]: local-fs.target: Job zfs-mount.service/start deleted to break ordering cycle starting with local-fs.target/start
```

</details>

These lines are from [12-f05-cycle.log](logs/12-f05-cycle.log), lines 4 to 13. The same log prints the orderings of four of these units in lines 14 to 29.

The loop needs orderings from two projects. Four of them come from the unit files of OpenZFS at version 2.4.4. The one from Qubes is the drop-in `usbguard.service.d/30_qubes.conf` in `qubes-core-dom0-linux` ([12b-usbguard-order.log](logs/12b-usbguard-order.log), lines 5 to 11). In the repository it is `system-config/usbguard.service` of qubes-core-admin-linux, read at commit `f2120f69`.

## Setup

| | |
|---|---|
| System | second lab: Qubes OS 4.3.2 in a KVM virtual machine, with KSM on at the host |
| Packages | `systemd` 256.17-1, `usbguard` 1.1.3-2, `qubes-core-dom0-linux` 4.3.26-1 and `zfs` 2.4.4-1, all for fc41 ([12b-usbguard-order.log][l6], lines 11 to 13, and [12-f05-cycle.log][l4], lines 2 and 3) |
| Kernel and Xen | in [the setup of the import record][l7] |

dom0 has one encrypted volume, its root ([12-f05-cycle.log](logs/12-f05-cycle.log), line 42). Boots 3 and 4 also imported a second pool, and boot 4 ran with the pool disk throttled. Both are in [the helper record](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md#search-for-a-failure-at-the-default-timeout).

First lab: one boot of Qubes OS 4.3.2, with the same versions of ZFS and of `qubes-core-dom0-linux` ([12b-post-reboot-1.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log), line 57). That log doesn't name the `systemd` and `usbguard` packages.

## Affected systems

A dom0 with ZFS installed, which is opt-in. The tested systems have the encrypted root volume of a default install and no second encrypted disk.

## Not covered

- What a dropped `cryptsetup.target` does to a second encrypted disk. The tested systems have none, so this was not observed.
- A ZFS filesystem with a mount point that stays unmounted.
- A fix. None was written or tested.
- Real hardware. All four boots were on systems in KVM virtual machines, with KSM on at the host. The loop is a property of the unit files and doesn't depend on timing or memory.

## Names in these files

The second lab's files use the role names listed in [the import record](../QubesOS__qubes-issues__zpool-import-qube-volumes/README.md#names-in-these-files). The first lab's boot log uses the names listed in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md#names-in-these-files). Nothing else in the logs is changed.

## Files

| Path | Content |
|---|---|
| [`logs/`][l8] | the journal of the loop with the orderings (`12`), the usbguard drop-in and the mounts after boot 4 (`12b`) |
| [`scripts/`][l9] | the two scripts that wrote those logs, which only print state |

The three boot logs of the second lab are in [the helper record](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md), with the script that wrote them. The first lab's boot is in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md).

[l1]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log
[l2]: ../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-2.log
[l3]: ../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-3-twopool.log
[l4]: logs/12-f05-cycle.log
[l5]: ../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-4-throttled.log
[l6]: logs/12b-usbguard-order.log
[l7]: ../QubesOS__qubes-issues__zpool-import-qube-volumes/README.md#setup
[l8]: logs/
[l9]: scripts/

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
