# Qubes OS 4.3.2 installed in UEFI mode: the boot chain, and the checks that found no new bug

The R4.3.2 installer sets up a GRUB boot chain on a UEFI disk, and four checks of that system found no new bug. They cover the signature of the ISO, an update of Xen and the kernel, foreign files on the EFI system partition (ESP), and the firmware fallback boot path. The problem with the GRUB stub has [its own folder](../QubesOS__qubes-anaconda__efi-stub-root-dev-only/README.md).

The other boot tests of the audit use this install and the helper scripts kept here. The [audit notes](../../docs/audits/exp-u42-2026-12-14.md) list them.

## The install

| Item | Value |
|---|---|
| ISO | `Qubes-R4.3.2-x86_64.iso`, signature and digest checked (below) |
| Install | kickstart (`scripts/ks-install.cfg`), UEFI, emulated NVMe disk, LUKS2 with LVM thin pool |
| dom0 as installed | Xen 4.19.5-2, kernel 6.18.51-1, `qubes-core-dom0-linux` 4.3.23-1, GRUB 2.06-8, `efibootmgr` 18-7, anaconda 41.35-3 |
| dom0 after the update | Xen 4.19.6-7, kernel 6.18.66-2, `qubes-core-dom0-linux` 4.3.26-1 |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), OVMF 2024.02, Secure Boot off, S3 disabled |

```text
gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [full]
DIGESTS=13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776
actual =13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776
SHA256_MATCH
```

The machine is a nested KVM guest, not bare metal. KSM was on at the KVM host (`logs/kvm-host-versions.txt`). Nothing here depends on timing or memory accounting. S3 is disabled because dom0 doesn't boot under OVMF with S3 on, which is recorded in [its own folder](../linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md).

## What is on the disk

The ESP is the first partition, mounted at `/boot/efi`. `/boot` is a separate ext4 partition, and everything else is in LUKS (`logs/05-bootchain-extra.txt`). The hashes come from the read of the disk right after the install (`logs/offline-inventory.txt`):

```text
b6cd9ebe53ba64bfa0c5665a94d921ee2c4207bbe7b944207120b7161bac62e8 ESP/EFI/BOOT/BOOTX64.EFI
4fc445bbdaa99121a6ed28e5d4d6c2e0c896762f9847a3589aaac059fe27f3a5 ESP/EFI/qubes/grub.cfg
922c5056622c93a9c617d2ddb6ab6c360109b77acf514f168b68c47c4cc0b301 ESP/EFI/qubes/grub.cfg.rpmsave
b6cd9ebe53ba64bfa0c5665a94d921ee2c4207bbe7b944207120b7161bac62e8 ESP/EFI/qubes/grubx64.efi
8df0d64ae8a8269b8b68877e79af4f68e0ee6fa1258874ae0d891cbcd9961488 ESP/EFI/qubes/xen-4.19.5.efi
a1db89f74701600fd372bab581a8777c1994407d1ea83c4c4c3a55a29fb8ef59 ESP/startup.nsh
```

The firmware has one entry for Qubes OS, `Boot0005* Qubes OS ... /\EFI\qubes\grubx64.efi` (`logs/05-live-u42.txt`). From there the chain is:

1. The firmware starts `grubx64.efi`. There is no shim: Qubes OS doesn't claim Secure Boot support, and its installer patch `0020` sets up `grubx64.efi` directly (section A3b of the source check).
2. GRUB reads the stub next to it on the ESP. The stub finds the `/boot` filesystem by its UUID and loads `/boot/grub2/grub.cfg`.
3. That menu loads Xen with `multiboot2 /xen-4.19.5.gz`, then the dom0 kernel and the initramfs as modules. The `xen-4.19.5.efi` on the ESP is not used by this path.
4. The initramfs asks for the LUKS passphrase and starts dom0.

## Checks that found no new bug

### The ISO

The signature chain is good: Qubes Master Signing Key, then the Release 4.3 Signing Key, then the signed digests, which match the file (`logs/00-verify-iso.txt`). The UEFI path of the ISO is an unsigned GRUB, and its menu starts Xen with `multiboot2` (`logs/01-iso-efi-facts.txt`). Its default entry is "Test media and install". A volume labeled `QUBES_OEM` switches the default to the entry "OEM installation (with kickstart file)".

### An update of Xen and the kernel

Signed packages from the Qubes repository were installed with `rpm`: Xen 4.19.5-2 to 4.19.6-7, kernel 6.18.51-1 to 6.18.66-2 (`logs/wave4c.log`, section 12):

```text
/mnt/rpms/kernel-6.18.66-2.qubes.fc41.x86_64.rpm: digests signatures OK
[...]
/mnt/rpms/xen-hypervisor-4.19.6-7.fc41.x86_64.rpm: digests signatures OK
[...]
=== AFTER REBOOT (NEW ENTRY BOOTED) ===
6.18.66-2.qubes.fc41.x86_64
xen_extra : .6
xen_version : 4.19.6
```

`/boot/grub2/grub.cfg` got the new entries. The ESP stub kept its hash. The kernel and Xen scripts regenerate the menu file on the ESP only when it doesn't contain the word `configfile` (sections D1 and D3 of the source check).

An awk typo invalidated the first attempt at another test in the second half of `logs/wave4c.log`. The repeat is in [the kernel-install folder](../QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/r4.3.2-dom0/README.md).

### Foreign files on the ESP

The ESP is an unencrypted FAT partition that other systems and tools can write. The test planted files there that a second operating system could leave behind, then ran the tools in dom0 that read the ESP (section 14A of [wave5.log](../QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log)).

| Planted file | Who read it | What happened |
|---|---|---|
| a fake `EFI/systemd/systemd-bootx64.efi`, `loader/entries.srel` | `bootctl --no-variables --graceful update`, then `bootctl status` | the update exited with code 1 after `Failed to open "/boot/loader/entries.srel" for writing`, and the planted files were unchanged afterwards. The status listed the fake loader. |
| `EFI/qubes/xen.cfg` with one foreign section | `%post` of `xen-hypervisor`, `%posttrans` of the kernel (sections D1 and D4 of the source check) | appended options to the `options=` and `kernel=` lines by text substitution |
| the same `xen.cfg` | kernel-install plugin `90-xen-efi.install` | copied the new kernel and initramfs to the ESP and added a section for it, built from the planted section |
| `loader/entries.srel`, `loader/entries/other-os.conf` | `kernel-install` | left no boot loader entry on the ESP |
| nothing planted | the GRUB script `35_fwupd` | no menu entry without the capsule file of fwupd |

None of these tools ran content from a planted file. Whoever can write the ESP can also replace `grubx64.efi`, so reading these files gives a writer no more than they already have. The unit `systemd-boot-update.service` runs the same command. Its unit file, read on the bare-metal install, is in `logs/bare-metal-esp-readers.txt`. Without a control run, it's unclear whether the planted files caused the failure. The state of that unit wasn't checked, and no boot with it was watched.

### The fallback boot path

With the planted `EFI/BOOT/grub.cfg` still in place, the machine was booted twice. The serial consoles, with the terminal control sequences removed (`logs/serial/14b-*.log`, `logs/serial/14c-*.log`):

```text
BdsDxe: starting Boot0005 "Qubes OS" from HD(1,GPT,CD54E191-1666-4A85-B524-115E5D409750,0x800,0x12C000)/\EFI\qubes\grubx64.efi
Welcome to GRUB!
[...]
Loading Xen 4.19.6 ...
```

```text
BdsDxe: starting Boot0001 "UEFI QEMU NVMe Ctrl u42nvme 1" from PciRoot(0x0)/Pci(0x2,0x0)/NVMe(0x1,00-00-00-00-00-00-00-00)
Welcome to GRUB!
U42_FOREIGN_EFI_BOOT_GRUB_CFG_EXECUTED fw_path=(hd0,gpt1)//EFI/BOOT prefix=(hd0,gpt1)/EFI/qubes
[...]
Loading Xen 4.19.6 ...
```

Started through its own firmware entry, GRUB ignores `EFI/BOOT/grub.cfg`. Started through the firmware fallback path `\EFI\BOOT\BOOTX64.EFI`, which a machine uses when its boot entries are lost, GRUB runs that file first. A `grub.cfg` left there by another system would run on such a boot. It is the same writer as above, so this is recorded as a fact and not as a finding.

### Code that was read

The Qubes patches to anaconda that touch the boot loader were read and gave no finding:

| Patches | Subject |
|---|---|
| `0004`, `0007`, `0045` | GRUB defaults and terminal |
| `0009`, `0010` | Xen options, `skip_grub` |
| `0016`, `0034`, `0042` | installer arguments carried into the installed system |
| `0019` | old partitions are not mounted |
| `0020` | `grubx64.efi` directly, no shim |
| `0024`, `0044` | kernel list |
| `0025` | kernel-install instead of grubby |

`qubes-sbsigntools` 0.9.5-2 and the three patches its spec applies were read too, with no finding (section H1 of the source check). This part is source reading only. The unified images of this audit were signed and checked with the `sbsign` and `sbverify` of the KVM host, not with the Qubes build.

## Other installs

A bare-metal Qubes OS 4.3.2 UEFI install has the same stub in `EFI/qubes/` ([bare-metal-esp-stub.log](../QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/bare-metal-esp-stub.log)). Only that directory was listed there.

A BIOS install of R4.3.2 has no EFI firmware interface, no EFI build of GRUB and no stub on an ESP (`logs/bios-install-excerpt.txt`). The excerpt keeps the first two lines and the `boot` and `rpm` sections, omitting the lab's disks and qubes.

## Source check

`scripts/source-check.sh` prints the upstream code that the pages of this audit cite, at pinned commits. `logs/source-check.log` is its output from 14 December 2026. The script needs only `curl`.

| Sections | Cover |
|---|---|
| A | the GRUB stub |
| B, C | the unified image |
| D | the Xen and kernel scripts |
| E | the signing service |
| F | `pecheck` |
| G | E820 handling in the kernel |
| H | `qubes-sbsigntools` |

`logs/verifier-source-reads.log` is an earlier read of the same code by the verifier. Its first check fails with `fatal: path ... does not exist`, because `qubes-anaconda` holds patches and not the anaconda tree. Sections A1 and A3 of the source check replace that check.

## Not tested

- Real hardware for any boot. The bare-metal machine was only read.
- Secure Boot with Qubes keys. Qubes OS has no such setup. Runs with test keys are in [their own folder](../QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/README.md).
- An update through `qubes-dom0-update`. The packages were copied in and installed with `rpm`.

## Files

| File | Content |
|---|---|
| `logs/00-verify-iso.txt`, `logs/01-iso-efi-facts.txt` | ISO signature and the EFI files on the ISO |
| `logs/kvm-host-versions.txt` | the KVM host: Ubuntu, OVMF and QEMU versions, KSM state |
| `logs/offline-inventory.txt` | the disk right after the install, read from outside |
| `logs/05-live-u42.txt`, `logs/05-bootchain-extra.txt` | the running dom0: versions, mounts, firmware entries |
| `logs/wave4c.log`, `scripts/wave4c.sh` | the update, then the first attempt of the kernel-install test |
| `logs/serial/` | serial console of the install, the first boots, the update and the two ESP boots |
| `logs/source-check.log`, `scripts/source-check.sh` | upstream code at pinned commits |
| `logs/verifier-source-reads.log` | the verifier's earlier read of the same code |
| `logs/bios-install-excerpt.txt`, `logs/bare-metal-esp-readers.txt` | the BIOS install excerpt; systemd units on a bare-metal install that touch the ESP |
| `scripts/u42-*.sh`, `scripts/u42-*.py` | start the virtual machine, type the passphrase, run commands in dom0 |
| `scripts/verify-iso.sh`, `scripts/iso-efi-facts.sh`, `scripts/ks-install.cfg` | ISO checks and the kickstart |

Marker strings and names that start with `U42` or `u42` are this audit's test names. Lab host names and directories are replaced in the logs (`<lab-host>`, `/lab`), and the lab's disk passphrase in the scripts and the kickstart is replaced by `<lab-passphrase>`.

Models used: test runs by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
