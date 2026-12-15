# EXP-U42: what was audited, what held up, what was already covered

Internal lane notes. Turn of 14 Dec 2026 written by ai-gateway/gemini/gemini-4-neon (refusal fallback for anthropic/claude-opus-5-5); earlier parts of the lane by anthropic/claude-opus-5-5.

## Snapshots audited (`/srv/qubes-lab/repos` on aws, fetched every 6 h)

| Repository | Commit / version |
|---|---|
| QubesOS/qubes-anaconda | main `388f85b` (v41.35-4); ISO ships anaconda-core 41.35-3 (`e2a5faf`) |
| QubesOS/qubes-grub2 | release4.3 `00e34f1` (2.06-8, shipped); main `a5cc7a2` (2.12 line) |
| QubesOS/qubes-core-admin-linux | main `27643ac`; shipped 4.3.23-1, updated signed 4.3.26-1 |
| QubesOS/qubes-vmm-xen | release4.3 `9a0e6ec` (4.19.6-7); main `9b0525d` |
| QubesOS/qubes-vmm-xen-unified | main `72758f9` |
| QubesOS/qubes-pecheck | `fce643c` |
| QubesOS/qubes-sbsigntools | `44dcde7` (0.9.5-2) |
| QubesOS/qubes-builderv2 | main `12fc331` |
| ISO | Qubes-R4.3.2-x86_64.iso, sha256 `13bc750b...6726776`, signature chain verified |

## Held up (no finding)

1. **qubes-sbsigntools 0.9.5-2**: spec and its five patches read (sbkeysync return code, `--hash-only`, gnu-efi paths, no-git, OpenSSL 3). `sbsign`/`sbverify` signed and verified the R4.3.2 UKIs; a one-byte change makes `sbverify` fail (`Image fails hash check`). Warnings `gaps between PE/COFF sections?` come from the unstripped Xen image and do not affect the result.
2. **Qubes anaconda patches touching the boot loader**: 0004/0007/0045 (GRUB defaults and terminal fallback), 0009/0010 (Xen option filtering, `skip_grub`), 0016/0034/0042 (installer arguments carried over without `inst.*` or `resume=`), 0019 (no mounting of old partitions outside rescue mode), 0020 (`\EFI\qubes\grubx64.efi` directly, no shim), 0024/0044 (kernel list dedup), 0025 (kernel-install instead of grubby). The one problem found is in upstream code they don't touch (finding 01).
3. **Installed UEFI update path**: a signed update of Xen 4.19.5-2 -> 4.19.6-7, kernel 6.18.51-1 -> 6.18.66-2 and qubes-core-dom0-linux 4.3.23-1 -> 4.3.26-1 regenerated `/boot/grub2/grub.cfg`, left the ESP stub alone (`kernel-grub2.install` and the Xen `%post` skip an ESP `grub.cfg` that contains `configfile`) and booted the new entry (wave 4c section 12).
4. **Post-boot readers of the ESP** (wave 5 section 14A, foreign files planted on the ESP: `EFI/BOOT/grub.cfg`, `EFI/qubes/xen.cfg`, `loader/entries.srel`, `loader/entries/other-os.conf`, a fake `EFI/systemd/systemd-bootx64.efi`):
   - `systemd-boot-update.service` (`bootctl --no-variables --graceful update`): reports the fake systemd-boot, then exits 1 with `Failed to open "/boot/loader/entries.srel" for writing` (it treats the XBOOTLDR-typed `/boot` as `$BOOT`). Nothing is written to the ESP; the unit fails at every boot while the file is there.
   - xen-hypervisor and kernel `%post`: `sed` edits of any `EFI/qubes/xen.cfg` (`smt=off`, grant-table limits, `plymouth.ignore-serial-consoles`), plain text substitution only.
   - `90-xen-efi.install` on a GRUB-booted system: no xen.efi boot entry is current, so it uses `EFI/qubes`; when a `xen.cfg` exists there it copies the new kernel and initramfs (about 53 MB) to the ESP and appends a section built from the existing default section (here the planted one, options `console=none ...`). awk/sed only, no evaluation of file content.
   - `kernel-install` with `loader/entries.srel` = `type1`: no BLS entry or `$MACHINE_ID` directory left on the ESP after the kernel update.
   - `35_fwupd`: no menu entry without `/var/lib/fwupd/uefi_capsule.conf` and the fwupd efivar.
   - Anyone who can write these files can also replace `grubx64.efi` or `BOOTX64.EFI`, so none of this gives more control than ESP write access already does.
5. **Fallback boot path** (facts): started through `Boot0005` (`\EFI\qubes\grubx64.efi`), GRUB ignores `/EFI/BOOT/grub.cfg` (14B); started through the firmware's fallback `\EFI\BOOT\BOOTX64.EFI` (fresh NVRAM), GRUB runs `/EFI/BOOT/grub.cfg` first (`fw_path=(hd0,gpt1)//EFI/BOOT prefix=(hd0,gpt1)/EFI/qubes`, 14C). A `grub.cfg` left there by another system would run on fallback boots; not a boundary change (same writer could replace the binary).
6. **UEFI ISO**: `BOOTX64.EFI` unsigned (no Secure Boot claim); `QUBES_OEM` default switch is the visible, documented OEM feature (qubes-doc#1751).
7. **pecheck on real images**: all shipped EFI binaries and the R4.3.2 UKIs pass default mode; `--strict` rejects the Xen-based ones for the writable `.init` code section (a property of Xen's image, not a pecheck bug).

## Reruns of earlier findings on the UEFI install (already covered, not re-filed)

| Earlier finding | UEFI result | Covered by |
|---|---|---|
| EXP-U9 L-01 (initramfs activates any `qubes_dom0` VG) | confirmed: stock initramfs started PID 1 from an unencrypted second disk; with `system.devices` included the real root booted; reverted, the planted root again (wave 4a runs 07-09) | qubes-issues#11407, qubes-core-admin-linux#255 (REV-255-UKI) |
| EXP-U9 OEMDRV autoload | confirmed on the UEFI ISO default entry: `/ks.cfg` from an `OEMDRV` volume ran as uid 0 (`efi=yes`); a `NOTOEM` volume did not (wave 4b) | qubes-issues#11406, qubes-anaconda#43 |
| EXP-U3 finding 01 (`90-xen-efi.install` + efibootmgr 18) | confirmed on a real R4.3.2 dom0, 3 arms (wave 4c-13) | held judge item EXP-U3-ver-xen-efi-install-pr (this run meets its unblock condition 2) |
| `25_unified_xen_linux` chainload from ext4 | `Couldn't obtain the File System Protocol Interface` (16A) | upstream Xen 880e40b187aa (REV-255-UKI note) |
| qubes-pecheck ledger e4 bugs | not repeated | `/srv/qubes-lab/patches/qubes-pecheck.patch` |

## Not done

- Secure Boot with a real Qubes signing setup (none exists; snakeoil test keys only).
- A `--no-hostonly` UKI built exactly like the package (the lane used dom0's hostonly initramfs; REV-255-UKI covers the no-hostonly initramfs).
- Real `pesign` on a truncated image (finding 05).
- Firmware with NULL-pointer protection for the 0279 path (finding 01).
- Upstream anaconda (rhinstaller) search for the `--root-dev-only` stub.
