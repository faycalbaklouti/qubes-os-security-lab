# EXP-U42 rerun: EXP-U3 finding 01 (`90-xen-efi.install` and efibootmgr 18) on a real R4.3.2 dom0

Internal lane report (ai-gateway/gemini/gemini-4-neon, refusal fallback). Already covered: EXP-U3 / EXP-U3-ver, held judge item `JUDGE-QUEUE/held/EXP-U3-ver-xen-efi-install-pr.md`. Do not file again. This run meets unblock condition 2 of that held item ("A real R4.3.2 dom0 run ... before: xen.cfg unchanged; after: new kernel added, boots, old one removed").

## Setup

KVM host `aws` (host boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`, KSM on at L0), QEMU q35, OVMF 2024.02 (Secure Boot off, S3 disabled). R4.3.2 installed from the signed ISO in UEFI mode on NVMe, snapshot `u42-ready2`. Packages: `qubes-core-dom0-linux{,-kernel-install}` 4.3.23-1 upgraded to the signed 4.3.26-1, `efibootmgr-18-7.fc41`, Xen 4.19.5 (the installed `xen-4.19.5.efi` copied to `\EFI\qubes\xen.efi`), running kernel 6.18.51-1, new kernel `kernel{,-modules}-6.18.66-2` (signed RPMs, `rpm -K` OK). `xen.cfg` written in `\EFI\qubes\` with the same Xen and dom0 options as the GRUB entry. NVRAM entry created with `efibootmgr -c -d /dev/nvme0n1 -p 1 -L "Qubes Direct Xen" -l '\EFI\qubes\xen.efi'`. Script `poc/wave4c-13.sh`, log `poc/wave4c-13.log`, serial logs `poc/13a/13b/13c-*-com1.log`.

## Results

| Arm | What ran | Result |
|---|---|---|
| before | firmware started `Boot0006 "Qubes Direct Xen"` (`BootCurrent: 0006`); `rpm -ivh kernel-modules kernel` 6.18.66-2 with the shipped 4.3.26-1 plugin | `bash -x` trace: `EFI_DIR='Boot0006* Qubes Direct Xen<TAB>HD(1,GPT,...)//EFI/qubes/xen.efi'`, then `[ ! -r '/boot/efiBoot0006* ...//EFI/qubes/xen.efi/xen.cfg' ]` and `exit 0`. `xen.cfg` still `default=6.18.51-1...` with no 6.18.66-2 section. Reboot: `uname -r` = `6.18.51-1.qubes.fc41.x86_64` |
| after | plugin patched with the EXP-U3-ver awk change (`match($0, /\\[^()\t]*\\xen\.efi/)`, `gsub("\\\\", "/", path)`); kernel 6.18.66-2 reinstalled | `xen.cfg` gains `[6.18.66-2.qubes.fc41.x86_64]` and `default=6.18.66-2...`; vmlinuz and initramfs copied to `\EFI\qubes\`. Reboot through the same NVRAM entry: `uname -r` = `6.18.66-2.qubes.fc41.x86_64`. `rpm -e kernel-6.18.51-1`: its section and files are gone from `xen.cfg` and the ESP |
| reverted | shipped plugin restored (`rpm -V qubes-core-dom0-linux-kernel-install` clean), `90-xen-efi.install add 6.18.51-1 ...` run by hand | `REVERTED_EXIT=0`, `grep -c '\[6.18.51-1' xen.cfg` = 0 (nothing added again) |

The EXP-U3-ver patch as queued (`EXP-U3-ver/0001-kernel-install-find-xen.efi-directory-wit*.patch`) has the correct `gsub("\\\\", "/", path)`. An earlier test script in this lane had typed `gsub("\\", ...)` (awk: `Trailing backslash`); that was a test-script mistake only, fixed in `wave4c-13.sh`.

## Note for the judge

The held item also needs unblock condition 1 (maintainer responses on our other qubes-core-admin-linux PRs) and condition 3 (re-check `main`). Nothing here changes those.
