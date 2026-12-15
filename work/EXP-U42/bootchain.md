# EXP-U42: R4.3.2 boot chain as installed on UEFI (facts, with hashes)

Internal lane notes (ai-gateway/gemini/gemini-4-neon, refusal fallback; the inventory itself was collected by anthropic/claude-opus-5-5 earlier in this lane). Sources: `tmp/05-offline-inventory.txt`, `tmp/05-live-u42.txt`, `tmp/05-bootchain-extra.txt`, `tmp/01-iso-efi-facts.txt`, `tmp/00-verify-iso.txt`, bare-metal comparison `tmp/prior/batch3_2.txt` (perf3bm), BIOS comparison `tmp/prior/batch2_2.txt` (aws4-lab-dom0).

## Install

- ISO `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, signature chain Qubes Master Signing Key `427F 11FD 0FAA 4B08 0123 F01C DDFA 1A3E 3687 9494` -> Qubes OS Release 4.3 Signing Key `F3FA 3F99 D628 1F7B 3A3E 5E87 1C3D 9B62 7F3F ADA4` (good signature, DIGESTS match).
- The ISO's UEFI path: El Torito UEFI image `images/efiboot.img` with an unsigned GRUB `EFI/BOOT/BOOTX64.EFI` (sha256 `929a9b96...`, `sbverify --list`: no signature table) and `EFI/BOOT/grub.cfg` (sha256 `e4ba24ad...`). Default entry "Test media and install"; a volume labelled `QUBES_OEM` switches the default to "OEM installation (with kickstart file)" (known, qubes-doc#1751). Xen is started by GRUB with `multiboot2 /images/pxeboot/xen.gz console=none`.
- Installed by kickstart on an emulated NVMe disk under OVMF (Secure Boot off, S3 disabled because of the PV dom0 E820 conflict, see below).

## Installed layout (UEFI, NVMe)

| Partition | Size | Content |
|---|---|---|
| nvme0n1p1 | 600 MiB, FAT, `umask=0077,shortname=winnt` | ESP mounted at `/boot/efi` |
| nvme0n1p2 | 1 GiB, ext4, GPT type "Linux extended boot" (XBOOTLDR) | `/boot`: `xen-4.19.5.gz`, `vmlinuz-6.18.51-1...`, initramfs, `grub2/grub.cfg`, `grub2/grubenv` |
| nvme0n1p3 | 58.4 GiB, LUKS2 (aes-xts-plain64, argon2id) | LVM VG `qubes_dom0`: thin pool `root-pool` with `root`, plus `swap` |

ESP files and sha256 (fresh install):

| File | sha256 | Origin |
|---|---|---|
| `EFI/BOOT/BOOTX64.EFI` | `b6cd9ebe53ba64bfa0c5665a94d921ee2c4207bbe7b944207120b7161bac62e8` | grub2-efi-x64-2.06-8 (same binary as `grubx64.efi`) |
| `EFI/qubes/grubx64.efi` | `b6cd9ebe53ba64bfa0c5665a94d921ee2c4207bbe7b944207120b7161bac62e8` | grub2-efi-x64-2.06-8, two "Red Hat Test Certificate" signatures |
| `EFI/qubes/grub.cfg` | `4fc445bbdaa99121a6ed28e5d4d6c2e0c896762f9847a3589aaac059fe27f3a5` | anaconda stub, no `--root-dev-only` (finding 01) |
| `EFI/qubes/grub.cfg.rpmsave` | `922c5056622c93a9c617d2ddb6ab6c360109b77acf514f168b68c47c4cc0b301` | grub2-common %posttrans (full grub2-mkconfig output) |
| `EFI/qubes/xen-4.19.5.efi` | `8df0d64ae8a8269b8b68877e79af4f68e0ee6fa1258874ae0d891cbcd9961488` | xen-hypervisor-4.19.5-2, unsigned, not stripped |
| `startup.nsh` | `a1db89f74701600fd372bab581a8777c1994407d1ea83c4c4c3a55a29fb8ef59` | grub2-efi-x64 (`\EFI\qubes\grubx64.efi`) |
| `EFI/fedora/` | empty directory | grub2-efi-x64 / efi-filesystem |

No `xen.cfg` and no `xen.efi` copy after install; the first xen-hypervisor update adds `EFI/qubes/xen.efi` (copy of `xen-<ver>.efi`, seen after the 4.19.6-7 update: both sha256 `f9a026b9e449a44cbc116f45fb374f78e2b2b681f1dd93fd73cb342f5092c531`).

Firmware entries after install: `Boot0005* Qubes OS HD(1,GPT,cd54e191-...,0x800,0x12c000)/\EFI\qubes\grubx64.efi`, `BootOrder: 0005,0000,0002,0004`.

Chain: firmware -> `\EFI\qubes\grubx64.efi` (unsigned for the firmware's purposes; no shim) -> ESP stub `search --fs-uuid <boot-uuid>` -> `/boot/grub2/grub.cfg` -> `multiboot2 /xen-4.19.5.gz` + `module2 /vmlinuz-...` + `module2 --nounzip /initramfs-...` (Xen is loaded through multiboot2 from ext4 `/boot`, not as `xen.efi`) -> dracut initramfs (hostonly, `/etc/lvm/devices/system.devices` not included: covered by qubes-issues#11407) -> LUKS prompt -> dom0.

Default Xen command line on this install: `placeholder console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off` (the installer default has `console=none`; the lab removed it to log Xen on COM1).

## Comparison

- Bare-metal UEFI R4.3.2 (perf3bm, read only): same ESP layout and files (`grubx64.efi`, `BOOTX64.EFI`, 144-byte stub without `--root-dev-only`, `grub.cfg.rpmsave`, `xen-4.19.6.efi` + `xen.efi`, empty `EFI/fedora`, `startup.nsh`), separate ext4 `/boot`, root on LUKS+LVM.
- BIOS R4.3.2 (aws4-lab-dom0, read only): no `/sys/firmware/efi`; `sda1` 1 MiB BIOS boot partition (GRUB core image), `sda2` 1 GiB ext4 `/boot` (XBOOTLDR type), `sda3` LUKS2 -> LVM `qubes_dom0`. Same `/boot/grub2/grub.cfg` style and multiboot2 Xen entries; no ESP stub, so the `--root-dev-only` question does not arise there.

## What is signed

Nothing in the installed chain is verified by the firmware: Qubes does not claim Secure Boot support and installs no shim; `grubx64.efi` carries Red Hat Test Certificate signatures that no firmware trusts; `xen-*.efi` is unsigned. Wave 6 records what happens when Secure Boot is switched on with test keys (see `SUMMARY.md`).

## OVMF S3 and the PV dom0 kernel

With S3 enabled, OVMF reports ACPI NVS at `0x800000-0x807fff`, `0x80b000-0x80bfff`, `0x810000-0x8fffff`; dom0 6.18.51-1 stops with `Xen hypervisor allocated kernel memory conflicts with E820 map` / `Hardware Dom0 halted` (wave 4a run 06, `poc/06-s3-on-618-e820-com1.log`). All other runs disable S3 (`-global ICH9-LPC.disable_s3=1`). Wave 7 run 18 repeated the S3 boot with the updated kernel 6.18.66-2: same halt (`poc`/`logs/serial/18-s3-on-61866-com1.log`).
