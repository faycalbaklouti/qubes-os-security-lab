# An SD card left in a PCI card reader can be booted as dom0's root

dom0 can boot the root file system of an SD card in a PCI reader instead of its own. The card needs an unencrypted volume group named `qubes_dom0`, and it must be in the slot at boot. dom0 starts the card's root after the user has typed the disk passphrase, so code from the card runs as the first process of dom0 with the encrypted disk unlocked. A malicious qube with the card attached gets write access to the whole card, because `qvm-block` attaches a card writable unless `--ro` is given. Two test runs showed the boot on Qubes OS 4.3.2 in QEMU/KVM, with a harmless test init on the card. Another test showed the write access.

None of this is an official Qubes Security Bulletin. The SD card is a second route to [QubesOS/qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407), which was opened on 12 December 2026 for a second internal disk and has covered the card since 14 December. Nobody has to open the computer or write to an internal disk for this route.

## On what grounds this is a security issue

| Ground | For this issue |
|---|---|
| Attacker | A compromised qube that the user attached a card to with `qvm-block`. |
| Boundary | From the contents of a card to dom0. dom0 runs `/sbin/init` from the card as PID 1 under Xen, while the LUKS volume of dom0 is already unlocked and readable. |
| Precondition | A PCI SD card reader, which dom0 handles by default. The initramfs that boots has the SD block driver. The image from the installer lacks it, but a rebuild adds it once a card has been used since boot, even after the card is removed. The no-hostonly image built in the tests had it too. The card is in the slot at boot, and the user types the disk passphrase. |
| What was shown | Two independent runs on Qubes OS 4.3.2 under QEMU/KVM with an emulated reader. A card with a harmless test init was booted as dom0's root, and the init read the LVM label inside the unlocked LUKS volume. |

No run booted a card that a qube had written, and real hardware was not tested. Because the whole chain was not shown, this advisory is in the hardening folder, although the route through a qube is within the Qubes security model.

Someone with physical access can put a prepared card into the slot too. But an attack through physical access alone is outside the Qubes security model, as most such attacks are. The route through a qube is rated medium (`sec:mid`), as #11407 is. That route needs a PCI reader, a card that the user attached to a compromised qube and then left in the slot, and a reboot.

## Impact

Code from the card ran as root in dom0, under Xen, with dom0's disk unlocked. The test init only printed what it could see, read the LVM label inside dom0's LUKS volume and powered the machine off:

```text
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[...]
[  193.648635] U32-HYPERVISOR: xen
[...]
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

`[...]` stands for lines that are left out, and `U32` is the tag of this audit's test programs. Code in that position controls dom0 for that boot, and with it every qube and the data on the unlocked disk. To stay unnoticed, it would also have to continue the boot. The test init didn't take over a qube and didn't continue the boot. In one test boot, the disk was already unlocked when LVM first scanned the card, and the boot stopped in the emergency shell.

An empty card slot at boot prevents this route. USB card readers are a different case: on a system with a USB qube they belong to sys-usb, so the card doesn't reach dom0's initramfs. If you boot the Anti Evil Maid entry, a later check in the initramfs should stop the boot, because the card's root is not on an encrypted device. That check runs only from the Anti Evil Maid entry. When a system with Anti Evil Maid boots another entry, it is affected like any other system. USB readers and Anti Evil Maid were only checked in the source, not tested.

## Am I affected?

Run both commands in dom0. The second one checks every initramfs in `/boot`, because the next boot can use a newer image than the running kernel.

```sh
lspci -nnk | grep -A3 -i "SD Host"
for img in /boot/initramfs-*.img; do
    echo "$img"
    sudo lsinitrd "$img" | grep -E "mmc_block|system\.devices"
done
```

On the test system the first command printed:

```text
00:05.0 SD Host controller [0805]: Red Hat, Inc. PCI SD Card Host Controller Interface [1b36:0007]
	Subsystem: Red Hat, Inc. Device [1af4:1100]
	Kernel driver in use: sdhci-pci
	Kernel modules: sdhci_pci
```

Look at the image of the kernel you boot, normally the newest. These checks are for the stock boot setup of Qubes OS 4.3.2. Your system can boot a card's root at the next boot if all three of these hold:

- The first command shows a reader with `Kernel driver in use: sdhci-pci`, so dom0 handles the reader.
- The second command doesn't list `etc/lvm/devices/system.devices` for that image, so LVM in that initramfs accepts any disk.
- The second command lists `mmc_block.ko` for that image, so that initramfs reads SD cards.

If only the first two hold, that image can't read a card yet. A rebuild adds the driver once a card has been used since boot, for example at a kernel update, and the system is exposed from then on. In the image from the installer, the second command found neither file. After a rebuild that followed the use of a card, it found `mmc_block.ko`, even when the slot was empty during the rebuild.

An attack also needs a card with a `qubes_dom0` volume group in the slot at boot. If you boot the Anti Evil Maid entry, its check should stop that boot, as above.

These commands don't cover the signed unified image. If `ls /boot/uki-xen-signed-*.efi` finds a file and you boot its GRUB entry, whose name contains "with Unified Xen", treat the system as exposed while dom0 handles the reader. Its initramfs is built with `dracut --no-hostonly`, as its [spec file](https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/vmm-xen-unified.spec.in#L47) shows. In the tests, a no-hostonly image built in dom0 had the SD block driver and no devices file, and it booted the card's root. The signed image itself was not booted.

Realtek readers use another driver, `rtsx_pci`, and their `lspci` line reads differently. They were not tested. For any reader you can insert a card and run `lsblk` in dom0: if it lists `mmcblk0`, dom0 handles the reader. Inserting a card loads the SD block driver, and a rebuild before the next reboot includes it, so add the devices file as below afterwards.

## Workaround

Take the card out before you shut down or reboot. Every test boot with an empty slot started dom0's own root. Of the two workarounds here, only this one applies to the signed unified image.

A second way is to add dom0's LVM devices file to the initramfs. This should keep the card out too, but no image built this way was booted. Before you run the commands:

- Check that `ls /etc/lvm/devices/system.devices` finds the file. Without it, only the first workaround applies.
- Take every card out of the slot. By the dracut source, if a card carries the LUKS UUID of dom0, the rebuild could leave dom0's `crypttab` entry out of the image.
- If `/etc/dracut.conf.d/lvm-devices.conf` already exists, add the line to it instead. The first command below replaces that file.

```sh
echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' |
    sudo tee /etc/dracut.conf.d/lvm-devices.conf
sudo dracut -f --regenerate-all
```

The first command adds the file `/etc/dracut.conf.d/lvm-devices.conf`. dracut reads it at every rebuild, so the images of later kernel updates get the devices file too. The second command rebuilds the initramfs images in `/boot`. Neither changes the initramfs inside the signed unified image. On a separate test install, the commands put the file into each of its three initramfs images, as the [proof folder](../../proofs/QubesOS__qubes-issues__11407-sd-card/README.md#workaround) shows. The boot tests used an image that got the same file through an earlier version of the fix below.

## Verify the image

This checks that each image contains the devices file. The check doesn't show which root boots.

```sh
for img in /boot/initramfs-*.img; do
    echo "$img"
    sudo lsinitrd "$img" | grep "system\.devices"
done
```

Each image must list `etc/lvm/devices/system.devices`. In the boot tests, an earlier version of the fix below put the same file into the image. Before the disk was unlocked, LVM in that image no longer found the `qubes_dom0` volume group on the card:

```text
[   43.129264] dom0 dracut-initqueue[611]:   Volume group "qubes_dom0" not found
```

After the unlock, dom0's own root started.

## Fix state on 15 December 2026, 13:08 UTC

| Item | State |
|---|---|
| Root cause: [qubes-issues#11407][issue] | Open, no replies yet. Its text has covered the SD card route since 14 December. |
| Fix: [qubes-core-admin-linux#255][pr] | Open. Its commit copies the devices file into hostonly images. The first run tested an earlier version of that commit, which copied the same file, and LVM ignored the card. The second run used a draft with the same hostonly copy, and LVM ignored the card too. |
| No-hostonly images, such as the signed unified image | A maintainer asked for this case on 13 December. Since 15 December the commit also adds a boot hook for these images. If the kernel command line names LUKS devices, the hook limits LVM to them. The hook was [tested][rec] with a second disk, not with a card. An earlier draft kept the card out in [one test boot][boot]. |

[issue]: https://github.com/QubesOS/qubes-issues/issues/11407
[pr]: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
[rec]: ../../proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md
[boot]: ../../proofs/QubesOS__qubes-issues__11407-sd-card/logs/run2/nohostonly-with-option-dom0-after-boot.txt

Another test kept the card out of the boot with a udev rule that stops udev in dom0 from probing what is on SD cards. The rule is an experiment, not a workaround: it breaks setups that keep `/boot` or a detached LUKS header on an SD card, and it was not sent upstream. The [audit notes](../../docs/audits/sd-card-readers-pcie-hot-add-and-firewire-in-dom0-2026-12-14.md) describe it.

## Evidence

The [proof folder](../../proofs/QubesOS__qubes-issues__11407-sd-card/README.md) has both runs: the serial consoles, the list of drivers in each initramfs, the scripts and the card builders. The [audit notes](../../docs/audits/sd-card-readers-pcie-hot-add-and-firewire-in-dom0-2026-12-14.md) list everything else that this audit checked around card readers and hot-plugged devices.

Not tested:

- real hardware and Realtek readers
- a card written by a qube and then booted
- Anti Evil Maid
- a boot with an initramfs from the workaround commands
- the signed unified image under UEFI or Secure Boot

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, workaround test by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
