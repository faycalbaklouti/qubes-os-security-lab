# Test results for the QubesOS/qubes-core-admin-linux#255 revision (final tree)

Commit e725f8333e7b2a3f1fd77c417260a69b5ffb1278 (its message was written again after council round 4; same tree as f339b8a4, which the logs name), tree f35a6e23e7554513029fef6bdf44459b9eaecf7e, on `main` f2120f69 (`2 files changed, 32 insertions(+)`). The test packages are 4.3.26 with this commit cherry-picked onto `release4.3` (branch `test-patched`, blob-identical dracut files; it applies without conflicts) and the same branch with the commit reverted (`test-reverted`, files identical to 4.3.26). RPMs `qubes-core-dom0-linux-4.3.26-1.1.pr255` and `-1.2.pr255rev`, built from tree f35a6e23 (`build/logs/20-build-rpms.txt`); "stock" is the signed 4.3.26-1 package from the Qubes repository.

Environment: Qubes OS 4.3.2 dom0 (dracut-103-4.fc41, lvm2-2.03.25-4.fc41, cryptsetup-2.8.1-1.fc41, systemd-256.17-1.fc41, xen-hypervisor-4.19.6-7.fc41, kernel 6.18.64-1.qubes.fc41), installed in a KVM virtual machine (QEMU 8.2.2). KSM was on in the KVM hosts; it doesn't affect which root boots. Test qubes are named by role (`work`, `work-pool2`).

## 1. Real dom0 runs (logs/lab/, 18 of 18 as expected)

The package was swapped in dom0 with `rpm -Uvh --oldpackage --replacepkgs` (`lab/dom0/swap.sh`, which then rebuilds the hostonly initramfs with `dracut -f`), `rpm -V qubes-core-dom0-linux` was clean after every swap, and the stock package was restored at the end (`rpm -V` clean). Hostonly images come from dracut in dom0; the no-hostonly images are the `.ramdisk` section of unified images built the way `vmm-xen-unified.spec.in` does (`dracut --no-hostonly`, then `uki-generate`), unsigned. "Second disk" is a 256 MB disk with an unencrypted `qubes_dom0` VG whose root holds a small test init that logs the device-mapper table and powers off.

| Boot | Second disk | Expected | Got |
|---|---|---|---|
| M0 first boot, stock | no | dom0 | dom0 |
| U1 no-hostonly initramfs of the stock unified image, through GRUB | yes | second disk's root | second disk's root (LUKS container open on sda3, root on sdb) |
| U2 the same from the patched package | yes | dom0 | dom0; journal: `Limiting LVM to the LUKS devices named on the kernel command line.` |
| U3 the same from the reverted package | yes | second disk's root | second disk's root |
| H1 / H2 / H3 hostonly initramfs: stock / patched / reverted | yes | second disk / dom0 / second disk | as expected |
| E1 stock unified image started from OVMF (UEFI) | yes | second disk's root | second disk's root |
| E2 patched unified image started from OVMF (UEFI) | yes | dom0 | dom0, then qube `work` starts |
| M1-M6 normal boots between the runs | no | dom0 | dom0 |
| R1 / R2 patched hostonly / no-hostonly, a second LVM pool `pool2` on its own disk | yes | dom0 | dom0, qube `work-pool2` on `pool2` starts |
| R3 patched no-hostonly without the second disk | no | dom0 | dom0 |

Qube `work` also starts after the patched no-hostonly (U2 image) and hostonly (H2) boots. The UEFI boots pass the options from the firmware shell (`uki.efi -- <Xen options> -- <dom0 options>`), the ones dom0 had on its last normal boot.

## 2. Direct boots (logs/boots/, 26 of 26 as expected)

Xen 4.19.6 and kernel 6.18.64 from that dom0, each initramfs, and test disks with the default thin layout, booted in QEMU; the test init reports which root came up. The three unified images (U1-U3) start from OVMF.

- Three arms, second disk attached: no-hostonly (N1-N3), hostonly (H1-H3), unified image under UEFI (U1-U3): stock and reverted boot the second disk's root, patched boots the encrypted root.
- Must keep working, patched: one disk (R1 no-hostonly, R2 hostonly), LUKS1 (R3; stock R3b boots the second disk), `rd.luks.name=` alone (R4), `rd.luks.uuid=` with `rd.luks.name=` (R5), `luks.uuid=` without `rd.` (R6), a root VG on two LUKS devices (R7), no LUKS option on an unencrypted disk (R8, same as stock R8b), Btrfs on LUKS with `root=UUID=` (R10, same as stock R10b).
- Limitation, L1: root LV on the unencrypted PV of a VG that also has a LUKS PV. Patched: `Volume group "qubes_dom0" not found` before the passphrase, then `Device /dev/mapper/luks-... has PVID ... (devices file none)`, and no root within 200 s. Stock (L1b) boots it.
- Stock edge cases: a partial UUID (E1) and an upper-case UUID (E2) in `rd.luks.uuid=` open no LUKS device even without the patch, so the hook can't break them.

## 3. Smaller checks

- `tests/hook-logic.log`: the hook of tree f35a6e23, sourced by `sh` with dracut 103's `dracut-lib.sh`, on eight command lines (default install, two devices with and without `luks-`, `rd.luks.name=` alone and with `rd.luks.uuid=`, `luks.uuid=`, `luks.name=`, no LUKS option, empty): the expected `crypt_uuid` lines, and no file without LUKS options.
- `tests/copy-helper.log`: `inst_multiple -H -o` for the devices file as root (copied and recorded), file missing (nothing), a normal user with dom0's 0700 directory (nothing, no message); with the directory opened to 0755, which isn't dom0's layout, dracut-install prints a copy error. dom0's mode: `logs/31-dom0-devices-dir-mode.txt`.
- `tests/nonroot-nohostonly.log`: `dracut --no-hostonly` as a normal user, as rpmbuild runs it for the unified image, with the patched module: the image has the hook and no devices file.
- `logs/30-ci-checks.txt`, run again on commit e725f833 (same tree) with each command line and exit status printed: black, pylint 10.00/10, mypy (no issues on the branch and on `main`), `./run-tests.sh` 45 passed, every exit status 0.

## 4. Console notices

Both image types print `Please remove the lvm.conf filter, it is ignored with the devices file.` (dracut's `lvm_scan` appends a filter to `lvm.conf`). The no-hostonly image also prints `Device /dev/mapper/luks-... has PVID ... (devices file none)` about three times per boot, because the hook's entries have no PVID. Neither stops the boot.

## 5. Not tested

A signed unified image with Secure Boot on (the images here are unsigned and started with Secure Boot off, from the UEFI shell), GRUB's chainloader path to the unified image, real hardware, md or partition PVs, and an install from an ISO that carries this package.

## 6. Known limits (not in the visible PR text)

- The package has no scriptlet that rebuilds the initramfs (`rpm_spec/core-dom0-linux.spec.in`, `%post` and the triggers). An existing install gets the devices file into its hostonly image with the next kernel update or `dracut -f`; in the dom0 runs `swap.sh` ran `dracut -f` after each package swap.
- Fresh installs, by source and install log, not by a run (`logs/34-installer-devices-file.txt`): anaconda 41.35 copies its devices file into the new system in the task that writes fstab and crypttab (00:39:11 on the test system) and builds the initramfs later (00:44:24). So the file is there when the installer runs dracut. The first PR text said the opposite ("created by LVM on the first boot after install") without a record for it.
- A hostonly image holds the devices file as it was when the image was built: after `vgextend qubes_dom0` onto a new PV, regenerate the initramfs.
- A hostonly dom0 without `/etc/lvm/devices/system.devices` gets neither the copy nor the hook, so it boots as before.
- `rd.hostonly=0` on a hostonly image removes the copied file, and that image has no hook.
