# dom0's initramfs boots the root of a second disk (QubesOS/qubes-core-admin-linux#255, first record)

The stock dom0 initramfs could boot the root of a second disk that carries an unencrypted volume group with the same name as dom0's. After the user typed the passphrase of the real disk, the root of the second disk was mounted as dom0's root, with the LUKS container open. A malicious qube that can write to such a disk can prepare it, and so can another OS on the disk ([QubesOS/qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407)). In this record the Qubes OS 4.3.2 boot files, Xen 4.19.6 and the dom0 kernel with its stock hostonly initramfs, were booted under KVM with two test disks. The same initramfs with dom0's `/etc/lvm/devices/system.devices` added ignored the second disk and mounted the encrypted root. The test disks were prepared outside the guest, not by a qube.

This is the first record of [QubesOS/qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255), and [QubesOS/qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407) links to it. Its fix is commit `169fcb71c90d610febede6ceeb32b69d229a5fe8` on `main` `f2120f6`, [the patch in this folder](0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch). Applied to `f2120f69`, it gives the tree `7f32a55ab837ad54ce05279a415d083f38fd5b40` of the pull request's first commit, `696df560`, opened on 12 December 2026 with another commit message. The fix cherry-picks cleanly to `release4.3`.

Later records of the same fix: [a run with an initramfs built by dracut on dom0](../QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices-dom0-built/README.md), [a rerun on a UEFI install](#rerun-on-a-uefi-install-14-december-2026), and [the record of the no-hostonly (UKI) images](../QubesOS__qubes-core-admin-linux__255-uki/README.md). Since 15 December 2026 the pull request is one commit, `42fdf229`. It still copies the devices file into hostonly images, with other code, and adds a hook for no-hostonly images. The [record of that version](../QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md) tests it.

Raw logs: [`l01-kvm-boot.log`](l01-kvm-boot.log) has the disk setup and a summary of each boot, and the [Files](#files) section lists the full serial consoles.

## Result

The primary disk (`sda`) is a LUKS2 container that matches `rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e`. It holds an encrypted `qubes_dom0/root` (ext4 UUID `b4234e79-...`, with a PID 1 that prints `ENCRYPTED_PRIMARY_DISK_MOUNTED`) and `qubes_dom0/swap`. The second disk (`sdb`) is an unencrypted SCSI disk with a volume group also named `qubes_dom0`. Its `qubes_dom0/root` (ext4 UUID `1a192972-...`) has a PID 1 that prints `UNENCRYPTED_SECONDARY_DISK_MOUNTED`, and there is a `qubes_dom0/swap` too. The kernel command line had these options, plus console and logging options that the boot summaries below show:

```text
root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.qubes.hide_all_usb
```

| Run | Initramfs | Root after `switch_root` |
|---|---|---|
| 1, control | stock, `sda` only | encrypted primary |
| 2, before | stock, `sda` and `sdb` | unencrypted second disk |
| 3, after | stock plus the devices file, `sda` and `sdb` | encrypted primary |

In every run the test runner typed the real passphrase at the prompt, which unlocked `luks-40b2c296-...`. In run 2 the root came from `dm-0` (`1a192972-...`), with the unlocked `luks-40b2c296-...` open in `/dev/mapper`. In runs 1 and 3 it came from `dm-1` (`b4234e79-...`). In run 3 the LVM scan before the LUKS unlock (`lvm_scan`) rejected `sdb` with `Volume group "qubes_dom0" not found`, at line 673 of its serial log.

The "after" image of run 3 is the stock initramfs with an appended cpio archive that holds only `etc/lvm/devices/system.devices` ([`l01-kvm-boot.log`](l01-kvm-boot.log), line 24). [`system.devices.sample`](system.devices.sample) is that file. The [dom0-built record](../QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices-dom0-built/README.md) repeats the runs with an image that dracut built with the patched module.

Run 2, before (lines 60 to 68 of [`l01-kvm-boot.log`](l01-kvm-boot.log), without the line of the passphrase prompt):

```text
=== CASE 2-l01-stock-two-disks SUMMARY (elapsed 24.0s, pass_sent=True) ===
   [    0.259414] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
[...]
   [   17.751393] EXT4-fs (dm-0): mounted filesystem 1a192972-c9e0-451a-bce0-7772eb583ac9 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: control
```

Run 3, after (lines 73 to 81, without the same line):

```text
=== CASE 3-l01-fixed-two-disks-sysdev SUMMARY (elapsed 18.0s, pass_sent=True) ===
   [    0.249712] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
[...]
   [   11.166233] EXT4-fs (dm-1): mounted filesystem b4234e79-cb7b-4b43-968e-1bc3086f2756 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: ENCRYPTED_PRIMARY_DISK_MOUNTED ===
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: control
```

The log has a fourth boot, `4-l03-dom0-usb-without-auth-default`. It belongs to a separate check, which the [coverage list](../../docs/uncovered-territories-coverage-2026-12-12.md) records as not sent.

## The module in a container

[`dracut-module-test.log`](dracut-module-test.log) builds images with `dracut-103-4.fc41` in Fedora 41, with the stock and the patched `90qubes-udev/module-setup.sh`, and counts the entries in their `etc/lvm/devices/system.devices`:

| Module and mode | Entries |
|---|---|
| stock, `--hostonly` | 0 |
| patched, `--hostonly` | 1 |
| patched, `--no-hostonly` | 0 |
| patched, as a non-root user, with mode 0700 on /etc/lvm/devices | 0 |

The one entry is the exact `IDTYPE=crypt_uuid` entry of the allow-list. In the non-root run `dracut` exits 0. That row is the regression check for [QubesOS/qubes-issues#8206](https://github.com/QubesOS/qubes-issues/issues/8206).

## Rerun on a UEFI Install (14 December 2026)

A rerun on a dom0 installed from the R4.3.2 ISO in UEFI mode on an NVMe disk reproduced the before and after results above. A third boot with the stock module restored started the test disk again: [uefi-nvme-rerun/](uefi-nvme-rerun/README.md).

## Not covered

- A full multi-service dom0 reboot on physical hardware with two disks was not run. The runs booted the real Qubes OS 4.3.2 Xen 4.19.6, the dom0 kernel `6.18.66-2.qubes.fc41.x86_64` and the stock dom0 initramfs under KVM, through the LUKS unlock and `switch_root` into static PID 1 markers.

## Environment

- Boot files of a Qubes OS 4.3.2 dom0: Xen 4.19.6, Linux `6.18.66-2.qubes.fc41.x86_64`, and the stock encrypted hostonly `initramfs-6.18.66-2.qubes.fc41.x86_64.img`.
- Shipped dom0 packages: `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64`, `dracut-103-4.fc41.x86_64`, `lvm2-2.03.25-4.fc41.x86_64` and `cryptsetup-2.8.1-1.fc41.x86_64`.
- Repository base: QubesOS/qubes-core-admin-linux `main` at `f2120f6`.
- Virtualization: KVM with nested virtualization (`-machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx`).

KSM was on in the KVM host. This is a test of LVM and dracut filtering, so it makes no claim about timing or memory accounting.

## Files

| File | What it holds |
|---|---|
| [l01-kvm-boot.log](l01-kvm-boot.log) | the image setup and the boot summaries: the three boots of this record and a fourth boot of another check |
| [1-control-single-disk-serial.log](1-control-single-disk-serial.log) | serial console of the single-disk control boot |
| [2-before-stock-two-disks-serial.log](2-before-stock-two-disks-serial.log) | serial console of the stock boot with two disks: it mounts the unencrypted `sdb` after the unlock of `sda` |
| [3-after-fixed-two-disks-sysdev-serial.log](3-after-fixed-two-disks-sysdev-serial.log) | serial console of the boot with the devices file: it ignores `sdb` and mounts the encrypted `sda` |
| [dracut-module-test.log](dracut-module-test.log) | the module builds in Fedora 41: hostonly, no-hostonly and non-root |
| [system.devices.sample](system.devices.sample) | the devices file in the "after" image |
| [0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch](0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch) | the commit, against `main` |
| [uefi-nvme-rerun/](uefi-nvme-rerun/README.md) | the rerun on a UEFI install, 14 December 2026 |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
