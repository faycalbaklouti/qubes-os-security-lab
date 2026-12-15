# EXP-U3-ver: verification of EXP-U3 findings 01 and 02

| # | Verdict | Tag | Queue item | Proof |
|---|---|---|---|---|
| 01 `90-xen-efi.install` + efibootmgr 18 | CONFIRMED end to end; patch correct; not fixed on `main` f2120f69f8; no duplicate issue/PR | `[bug:low]`, PR-only on QubesOS/qubes-core-admin-linux | `JUDGE-QUEUE/items/EXP-U3-ver-xen-efi-install-pr.json` | tracker `06e42d4` proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18 |
| 02 fwupd `contrib/qubes` `_jcat_verification()` | CONFIRMED with stock libjcat 0.2.6 (F44) and 0.2.5 (F41); unfixed on fwupd `main` 0d72377836; no duplicate; not shipped in R4.3.2 | `[bug:low]`, issue-only on fwupd/fwupd | `JUDGE-QUEUE/items/EXP-U3-ver-fwupd-jcat-issue.json` | tracker `4754696` proofs/fwupd__fwupd__contrib-qubes-jcat-unsigned |

## 01 details
- OVMF VM on the KVM host (QEMU q35, AHCI, port 22937), Fedora 41 dom0 under Qubes `xen.efi` 4.19.6 (xen-hypervisor-4.19.6-5.fc41), real FAT32 ESP on a second disk, `efibootmgr -c` entry, real `xen.cfg`. Firmware booted `xen.efi` directly (`BootCurrent: 000A`).
- Before (shipped 4.3.26 plugin): `dnf install kernel` exit 0, xen.cfg unchanged, `EFI_DIR='/boot/efiBoot000A* Qubes OS<TAB>HD(...)//EFI/qubes/xen.efi'`, `exit 0`. Remove: nothing removed.
- After (patched): `dnf reinstall kernel-core` adds `[6.17.10]` as default and copies files; reboot via firmware -> Xen -> dom0 6.17.10; `dnf remove` old kernel drops section + files; reboot fine.
- Matrix on the same NVRAM: efibootmgr 16 + efivar 37 and efibootmgr 16 + efivar 38 print `File(...)` (both versions work); efibootmgr 18 + efivar 39 prints `/\EFI\...` (only patched works). So the format change came with efibootmgr 18 (R4.2 fc37 has efibootmgr-18-2).
- Custom dir `\EFI\QubesOS\xen.efi` with `-u "placeholder /mapbs /noexitboot"` (booted): shipped fails (hex load options appended to the path), patched updates the right xen.cfg; old efibootmgr format works with both.
- GRUB regression (BootCurrent = Fedora shim): identical results with leftover xen.cfg; nothing touched on an ESP without EFI/qubes.
- Maintainer view: patch is minimal and correct. Upper-case `XEN.EFI` and paths with spaces behave as before (pre-existing). Affected population is small: R4.1+ installers use GRUB, and the R4.0->R4.1 dist-upgrade `--setup-efi-grub` stage rewrites the entry to grubx64.efi. The PR asks whether direct xen.efi boot is still supported.
- Cleanup: VM stopped, all disk images, NVRAM, keys and RPMs deleted on the KVM host; F44 container image removed.

## 02 details
- Upstream main `_jcat_verification()` unchanged since 8be1000587 (May 2026) apart from lint; Qubes patch 0011 (QubesOS/qubes-fwupd#11, marmarek) was never upstreamed; marmarek voiced distrust of jcat-tool in fwupd#8821 but nobody reported the missing signature requirement.
- libjcat 0.2.6 (F44): B (sha256-only) exit 0 / ACCEPTED; D and E (signature redirected to another genuine file) exit 0 / ACCEPTED; genuine LVFS metadata REJECTED even with ignore_postquantum (PQ blob fails with [-50], workaround only skips [-89]).
- libjcat 0.2.5 (F41): B ACCEPTED; D/E and genuine REJECTED because gnutls under Fedora 41's DEFAULT policy fails the classic LVFS signature (passes with GNUTLS_SYSTEM_PRIORITY_FILE=/dev/null).
- Shipped R4.3.2 check (fwupd-qubes-dom0-2.0.16-3, patch 0011): genuine ACCEPTED, forged + genuine p7b REJECTED, forged + self-made "LVFS CA" p7b REJECTED.
- Impact bound unchanged from EXP-U3: daemon requires signature on refresh (fu-engine.c REQUIRE_CHECKSUM|REQUIRE_SIGNATURE); update-heads not tested.
