# dom0's initramfs boots the root of a second disk: re-check with an initramfs built on dom0 (QubesOS/qubes-core-admin-linux#255)

The stock dom0 initramfs could boot the root of a second disk that carries an unencrypted volume group with the same name as dom0's. After the passphrase, that root was mounted as dom0's root while the LUKS container was open. A malicious qube that can write to such a disk can prepare it, and so can another OS on the disk ([QubesOS/qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407)). This record repeats the before and after boots of the [first record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md) ([current version](../QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md)) on 12 December 2026. The "after" initramfs is no longer a hand-made cpio overlay: dracut built it on a Qubes OS 4.3.2 dom0, with the patched `90qubes-udev/module-setup.sh`. It mounted dom0's encrypted root and ignored the second disk. The test disks were prepared outside the guest, not by a qube.

The patched module was a copy of `/usr/lib/dracut` used through `dracutbasedir=`, so the installed packages stayed untouched, with `rpm -V` clean. Its change is the three lines of the first version of [QubesOS/qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255), [shown in the build log](dom0-build.log). Since 15 December 2026 the pull request is one commit, `42fdf229`, which still copies the devices file into hostonly images, with other code, and adds a hook for no-hostonly images. The [record of that version](../QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md) tests it.

Raw logs: [`run_l01_jq15.out`](run_l01_jq15.out) has the disk setup and a summary of each boot, [`dom0-build.log`](dom0-build.log) the build of the image, and the [Files](#files) section lists the serial consoles.

## Result

| Run | initramfs and disks | Root mounted after the passphrase |
|---|---|---|
| A | stock, sda and sdb | dm-0: the unencrypted second disk, with the LUKS container open |
| B | patched, built on dom0, sda and sdb | dm-1: the encrypted primary disk |
| C | patched, built on dom0, sda only | dm-1: the encrypted primary disk |

The stock image is the one in `/boot`, with sha256 `92e263f5...`, and the patched one has sha256 `1cec9430...`. In run B the LVM scan rejected `sdb` before the unlock, with `Volume group "qubes_dom0" not found`. `lsinitrd` shows that the two images differ only in `etc/lvm/devices/system.devices` ([`dom0-build.log`](dom0-build.log)).

Run A, before, is lines 48 to 58 of [`run_l01_jq15.out`](run_l01_jq15.out), where `[...]` marks lines left out:

```text
=== CASE A-before-stock-two-disks SUMMARY (elapsed 24.0s, pass_sent=True) ===
   [    0.248623] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
[...]
   [   17.612245] EXT4-fs (dm-0): mounted filesystem 8634598d-ed5a-4967-9be8-8c2e3e2e9d00 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: control
```

Run B, after (lines 63 to 76 of the same file):

```text
=== CASE B-after-patched-two-disks SUMMARY (elapsed 24.0s, pass_sent=True) ===
   [    0.249154] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
[...]
   [    4.267280] dracut-initqueue[580]:   Volume group "qubes_dom0" not found
   [    4.273728] dracut-initqueue[580]:   Cannot process volume group qubes_dom0
[...]
   [   17.899231] EXT4-fs (dm-1): mounted filesystem 568e64e8-ed0b-4345-8a46-04876d4b59e9 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: ENCRYPTED_PRIMARY_DISK_MOUNTED ===
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: control
```

Run C is lines 81 to 92 of the same file.

## Environment

| Item | Version |
|---|---|
| dom0 | Qubes OS 4.3.2, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, kernel `6.18.66-2.qubes.fc41.x86_64`, Xen `4.19.6` |
| Boot test | the dom0's own `xen-4.19.6.gz`, `vmlinuz` and initramfs images, booted in QEMU 8.2.2 with KVM |

The dom0's real `/etc/lvm/devices/system.devices` has one entry, `IDTYPE=crypt_uuid` for its LUKS2 container. Disk `sda` is LUKS2 with the same UUID as the dom0's, and a PV with the same PVID as in `system.devices`, with VG `qubes_dom0` holding `root` and `swap`. Disk `sdb` is an unencrypted PV with a VG also named `qubes_dom0`, holding `root` and `swap`. Each root holds a tiny `/sbin/init` that prints which disk it is and lists `/dev/mapper`.

KSM is not relevant to this test, which doesn't depend on timing or memory.

## Files

| File | What it holds |
|---|---|
| [dom0-build.log](dom0-build.log) | the module diff, `rpm -V`, the dom0's `system.devices`, `lsinitrd` of the stock and patched images, and their hashes |
| [jq15-build.sh](jq15-build.sh) | how the patched image was built on dom0 |
| [run_l01_jq15.py](run_l01_jq15.py), [run_l01_jq15.out](run_l01_jq15.out) | the disk setup and boot driver, and its summary output |
| [serial-A-before-stock-two-disks.log](serial-A-before-stock-two-disks.log), [serial-B-after-patched-two-disks.log](serial-B-after-patched-two-disks.log), [serial-C-regression-patched-single-disk.log](serial-C-regression-patched-single-disk.log) | the full serial consoles, Xen and dom0 |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
