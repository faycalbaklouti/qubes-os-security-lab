# EXP-U42 finding 01: fresh R4.3.2 UEFI installs boot through a GRUB stub without `--root-dev-only`

Internal lane report (written by ai-gateway/gemini/gemini-4-neon as refusal fallback). Not for publication as is: any tracker note, proof README or patch made from it must be written by the Fable/Opus writer lane.

Verdict: CONFIRMED live (nested KVM, OVMF). Kind/priority proposal: `bug:low` (hardening regression, no boundary break on a default install). Route: tracker note (non-security rule). Duplicate check: none found (see end).

## What happens

1. During the package transaction, `grub2-common-2.06-8` `%posttrans common` (qubes-grub2 release4.3) finds no ESP `grub.cfg`, runs `grub2-mkconfig`, keeps that output as `EFI/qubes/grub.cfg.rpmsave`, then writes a stub with `search --no-floppy --root-dev-only --fs-uuid --set=dev ${BOOT_UUID}` to `grub.cfg.stb` and `mv`s it to `EFI/qubes/grub.cfg` (spec text in `tmp/prior/batch3_0.txt` lines 60-101).
2. After the transaction, anaconda `EFIGRUB.write_config()` overwrites `EFI/qubes/grub.cfg` with its own stub, which has no `--root-dev-only`. Source: `pyanaconda/modules/storage/bootloader/efi.py` lines 180-204 in `anaconda-core-41.35-3.fc41` from the signed ISO (no Qubes patch touches this method; `qubes-anaconda` main `388f85b` = v41.35-4 ships the same method):
   - `fd.write("search --no-floppy --fs-uuid --set=dev %s\n" % fs_uuid)`
   - `fd.write("set prefix=($dev)%s\n" % grub_dir)` where `grub_dir` is `grub2-mkrelpath` output including its trailing newline, hence the blank line in the written stub
   - `fd.write("export $prefix\n")`, `fd.write("configfile $prefix/grub.cfg\n")`
3. The installed ESP (offline inventory of the fresh install, `tmp/05-offline-inventory.txt`): `EFI/qubes/grub.cfg` 144 bytes, 13:20, sha256 `4fc445bbdaa99121a6ed28e5d4d6c2e0c896762f9847a3589aaac059fe27f3a5` (anaconda's stub, with the blank line); `EFI/qubes/grub.cfg.rpmsave` 7701 bytes, 13:19, sha256 `922c5056622c93a9c617d2ddb6ab6c360109b77acf514f168b68c47c4cc0b301` (grub2-mkconfig output from step 1).
4. The stub heals itself only at the next grub2-common transaction: `%posttrans` treats an ESP `grub.cfg` as "already unified" only if it contains both `configfile` and `root-dev-only` (or `source`). The R4.3 dom0 repositories carry nothing newer than the ISO's 2.06-8 (yum.qubes-os.org listings of r4.3 `current`, `current-testing`, `security-testing`, read 2026-12-14), so a fresh R4.3.2 UEFI install keeps anaconda's stub. Installs from earlier R4.3 ISOs (grub2 2.06-5/-6/-7) would have received the Qubes stub at their first grub2 update (inferred from the `%posttrans` logic, not tested).

## Live test (wave 5, sections 15A to 15C)

Environment: KVM host `aws` (Ubuntu, host boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`, KSM on at L0), QEMU q35, OVMF 2024.02 (Ubuntu build, Secure Boot off, S3 disabled), R4.3.2 installed from the signed ISO on an emulated NVMe disk in UEFI mode, snapshot `u42-ready2` (Xen 4.19.5, kernel 6.18.51-1, grub2 2.06-8). NVRAM `Boot0005 "Qubes OS"` -> `\EFI\qubes\grubx64.efi`.

Duplicate-UUID disk: 35 MiB GPT image, one ext4 partition created with `mke2fs -U 05d5e15e-8fac-445b-9830-5307c9c2d963` (the /boot UUID of the install), containing `/grub2/grub.cfg` that prints `U42_CVE_2023_4001_DUP_UUID_GRUBCFG_HIJACKED`, `root=$root prefix=$prefix`, then `halt`. Attached read-only (`snapshot=on`). Script: `poc/wave5-v2.sh`; log: `poc/wave5.log`; serial logs: `poc/15*-com1.log`.

| Run | ESP stub | Extra disk | Serial result |
|---|---|---|---|
| 15A-1 | as installed (anaconda) | USB stick (xHCI added after NVMe) | `U42_CVE_2023_4001_DUP_UUID_GRUBCFG_HIJACKED` / `root=hd1,gpt1 prefix=(hd0,gpt1)/grub2` |
| 15A-2 | as installed | USB stick (xHCI added before NVMe) | same marker, same `root`/`prefix` |
| 15B | as installed | SATA disk (AHCI port 0) | same marker, same `root`/`prefix` |
| 15C-1a | `--root-dev-only` added (Qubes stub text) | USB stick (after NVMe) | `Duplicated media UUID found, rebooting ...` |
| 15C-1b | `--root-dev-only` | USB stick (before NVMe) | `Duplicated media UUID found, rebooting ...` |
| 15C-2 | `--root-dev-only` | SATA disk | marker printed (the 0361 rework only checks USB devices) |
| 15C-3a | `--root-dev-only` | USB stick, no partition table, no filesystem | normal boot (`Loading Xen 4.19.5 ...`) |
| 15C-3b | `--root-dev-only` | USB stick, GPT, unformatted partition | normal boot |

In every run GRUB named the extra disk `hd0` and the NVMe disk `hd1` (`root=hd1,gpt1` is the ESP GRUB was started from), so the stub's search met the extra disk first, whatever the PCI order.

## Threat model and priority

- Attacker: someone with short physical access who can plug in a USB stick or attach a disk, and who knows the /boot filesystem UUID.
- Default install: no GRUB password, so anyone at the keyboard can already edit the menu entry or open the GRUB shell; /boot and the ESP are unencrypted and GRUB is not signed (no Secure Boot claim). The duplicate-UUID path adds nothing there.
- Installs with a GRUB password and a locked firmware boot order: this is the CVE-2023-4001 bypass that qubes-grub2 meant to close with `--root-dev-only` (patches 0348/0361 on release4.3), and it is open on fresh R4.3.2 UEFI installs. Even with `--root-dev-only`, a SATA or NVMe duplicate is not blocked (upstream Fedora design in 0361, kept for RAID setups).
- No demonstrated isolation break on a default install, so `bug`, not `sec`; priority low pending the skeptical judge.

## Related: 0279 missing on release4.3

`qubes-grub2` release4.3 (2.06-8) carries 0361 but not `0279-cmd-search-Fix-a-possible-NULL-ptr-dereference.patch` (present on main, 2.12-58). In 0361's `iterate_device()`, `get_device_uuid()` leaves `quid_name` NULL for a USB device without a filesystem, and `grub_strcmp(quid_name, ctx->key)` then reads address 0. Runs 15C-3a/3b reach that path on OVMF and boot normally: OVMF does not trap reads of address 0, so the test neither confirms nor rules out an effect on firmware that does. The path is reachable only when the stub has `--root-dev-only`, so a fix for this finding should come with the 0279 backport.

## Fix direction (for the writer lane; no submitted patch exists)

Either make anaconda's stub match the qubes-grub2 stub (add `--root-dev-only`), or let qubes-grub2 own the stub (skip `EFIGRUB.write_config()` in qubes-anaconda, or rerun the `%posttrans` stub logic after the bootloader step). Backport 0279 to qubes-grub2 release4.3 in the same change. The effect of `--root-dev-only` is what runs 15C-1a/1b/2 show.

## Duplicate check (2026-12-14)

`/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE/{items,held,done,claimed}`, tracker `proofs/`, and GitHub search (`repo:QubesOS/qubes-issues root-dev-only`, `repo:QubesOS/qubes-issues CVE-2023-4001`, `repo:QubesOS/qubes-anaconda root-dev-only`, `repo:QubesOS/qubes-grub2 0279`): no item about this. The root-dev-only search hits are unrelated (qubes-issues#11407 LVM devices file, #11320, #11318, #11372, #10829). Upstream rhinstaller/anaconda was not searched.
