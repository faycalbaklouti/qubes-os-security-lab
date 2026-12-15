# EXP-U25 covered and clean

Labs (nested, KSM on at L0, aws4): u25b = fresh R4.3.2 on Btrfs from the signed ISO (sha256 `13bc750b...6776`); u25u = R4.2.4 from the signed ISO (sha256 `f596adc4...fac8e`) upgraded in place with `qubes-dist-upgrade` 4.2.5; u25f = the shared fresh R4.3.2 LVM base image (`base-20261212.qcow2`, sha256 `79f1bb30...45bf`). Log names refer to `raw/logs/` in this lane dir.

## Setup A: fresh R4.3.2 on Btrfs

| Surface | Why it held | Evidence |
|---|---|---|
| udev probing of qube volumes (loop devices) | `00-qubes-ignore-devices.rules` line 5 sets `DM_UDEV_DISABLE_DISK_RULES_FLAG` and `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG` on every `loop*` device whatever its backing file; `99-qubes-block.rules` adds `UDISKS_IGNORE` for major 7. 20 udev events at qube start, none with `ID_FS_TYPE`. | `A-03c-start-observe.txt` |
| md, Btrfs, LVM auto-assembly from qube data | No `ID_FS_TYPE`, so `64-md-raid-assembly`, `64-btrfs`, `69-dm-lvm` never fire. `/proc/mdstat` empty, kernel knows only dom0's Btrfs device, no guest LV active: at qube start, while running, after a dom0 reboot with the qubes on autostart, and after a kernel install. | `A-03c`, `A-04c`, `A-05b` |
| Processes reading qube loops automatically | Audit watches on all loop nodes during qube start: only udev workers (locking), udisksd (loop ioctls), the Xen `qubes-block` hotplug script and `lsblk` from it; no lvm, blkid, mdadm or btrfs outside the test session. (Kernel installs are the exception, finding 04.) | `A-03c`, `A-04d` |
| Btrfs UUID collision with dom0's root | A qube's Btrfs header carrying dom0's root UUID is never registered with the kernel; `blkid -U`, `findfs` and `/dev/disk/by-uuid` still resolve dom0's real device; `btrfs filesystem show` lists only dom0's device. | `A-03c`, `A-04e` |
| Second file-reflink pool outside `/var/lib/qubes` (`/srv/u25pool`) | Same ignore flags; the export test matches `*/appvms/*/*.img*`, so the pool's volumes are not offered in `qvm-block`. | `A-06-restore-and-second-pool.txt` |
| dom0 initramfs | Modules `btrfs crypt dm qubes-pciback qubes-udev systemd-cryptsetup`, no lvm or mdraid module; qube volumes are plain files at boot. | `A-04c`, `A-05b` |
| GRUB config generation | `os-prober` not installed, `GRUB_DISABLE_OS_PROBER="true"`; `grub2-probe` (14 runs during the kernel install) opened no qube loop. | `A-01`, `A-04d` |
| `lvm2-monitor` at boot | Finishes before the first qube starts, so it never sees qube volumes. | `A-05b` |
| Loop partition parsing | `loop.max_part=0`; losetup shows `PARTSCAN 0` for every qube loop. | `A-01`, `A-03c` |

## Setup B: R4.2.4 upgraded to R4.3.2

| Surface | Result | Evidence |
|---|---|---|
| R4.2 lvm2 default filter (control) | `lvm2-2.03.09-6.fc37` rejects the encrypted volatile volume of sys-net; only the LUKS PV is used. | `B-03-4.2-lvm-control.txt` |
| udev on ephemeral volatile volumes and thin LVs after the upgrade | `DM_UDEV_DISABLE_DISK_RULES_FLAG=1`, no `ID_FS_TYPE`; md and Btrfs headers on `@crypt` devices not assembled or registered (only the manual `btrfs filesystem show` lists them). | `B-10-md-btrfs-on-upgraded.txt` |
| Repository files | Identical to the fresh install (gpgcheck, gpgkey, metalinks). | `B-08` vs `F-01` |
| qrexec policy | Effective `qubes.Input*`, `qubes.USB*`, `qubes.UpdatesProxy` and `admin.*` lines identical; `/etc/qubes-rpc/policy` holds only `include/` on both; `restore_rpmsave_policy` left no legacy policy behind. | `B-08`, `F-01` |
| usbguard | Both load `/etc/usbguard/qubes-usbguard.conf` through the same `usbguard.service` drop-in. | `B-09`, `F-03` |
| dracut config | Same files (`30-qubes.conf`, `qubes-disable-block-scan.conf`). | `B-08`, `F-01` |
| Firewall back end in carried-over sys-net and sys-firewall | nftables `qubes-firewall` (tables `ip qubes`, `ip qubes-firewall`), same as fresh; template fedora-41 upgraded to the R4.3 agent 4.3.45. | `B-08`, `F-01` |
| Service-qube properties and features | Same, apart from lab settings in the base image, template version and IP addresses. | comparison in `SUMMARY.md` |
| `xen_privcmd.unrestricted` on the upgraded dom0 command line | Comes from `/etc/default/grub.qubes-kernel-vm-support` (`qubes-kernel-vm-support`), present on both systems; the parameter only lifts a restriction for unprivileged domUs. | `B-09`, `F-03` |
| Upgrade helper scripts | `qubes-dist-upgrade-r4.3-pci.py` pins PCI device IDs, `-minimal-sys.py` sets service features, the template script only edits the template's own repo files (source, `main` 2e50777). | source |

## Optional item: policy for "sys-net holds USB" and disposable sys-usb

Source only (qubes-mgmt-salt-dom0-virtual-machines e0836d5): `qvm/usb-keyboard.sls` writes `qubes.InputKeyboard * {{ qvm:sys-usb:name }} dom0 allow`, so with sys-net as the USB qube the rule names sys-net, and a disposable sys-usb is still the named qube `sys-usb`. No wildcard source. Not installed live in this lane.

## Not covered

- An upgrade of an R4.2 Btrfs install (only the default LVM thin install was upgraded).
- UEFI boot, real hardware, Whonix qubes.
- Preloaded disposables: both labs had 14 GiB, below the 15 GB threshold, so stage 5 skipped it ("Preloading disposable qubes skipped (below 15GB RAM)").
- A full `qubes-dom0-update` of the Btrfs lab: two runs downloaded the packages but `qubes.ReceiveUpdates` failed with a qrexec vchan timeout in the nested lab; the kernel update was done with the signed `kernel-6.18.66-2` RPMs installed by rpm instead (their scriptlets run dracut and grub2-mkconfig as usual).
- The upgraded lab was not updated past what stages 1-4 installed (dom0 at R4.3.2 with qubes-core-dom0 4.3.53, kernel 6.18.64-1).
