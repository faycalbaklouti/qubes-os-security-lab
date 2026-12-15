# EXP-U42: A UEFI-booted install, and the xen.efi and unified-image paths

| Field | Value |
|---|---|
| Rank | 12 |
| Category | `unspecified-high` |
| Hosts | aws3 private lab `u42` |
| Effort | 7 to 9 hours |
| Depends on | nothing. Read `REV-255-UKI/` first |
| Coverage table rows | 55 |

## Why it matters

New machines boot through UEFI. The audit's installs and labs record no UEFI boot. EXP-U25 lists "UEFI" under "Not covered". EXP-U3 finding 01 (the `xen.efi` kernel-install plugin can't parse the output of efibootmgr 18) "used Qubes' `xen.efi` and the shipped plugin on a Fedora 41 dom0, not a full R4.3.2 dom0". `qubes-vmm-xen-unified`, which builds one image out of Xen, the kernel and the initramfs (`generate-boot-img.sh`, `25_unified_xen_linux`), has only a "no cross-boundary code" note in the coverage ledger. `qubes-pecheck` was patched in a harness (ledger e4). The boot-chain findings so far (EXP-U9 lead L-01: the initramfs ignores the LVM devices file; the `OEMDRV` finding) were shown on BIOS boots.

The attacker is someone with short physical access or a second disk, or an operating system that was on the machine before and left files on the EFI system partition. The boundary is disk and EFI partition contents to what runs before dom0's root is unlocked.

## Already covered (read first, don't repeat)

- EXP-U3, EXP-U3-ver, and the held pull request text `JUDGE-QUEUE/held/EXP-U3-ver-xen-efi-install-pr.md`.
- EXP-U9, EXP-U9-ver, proofs `QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices` and `QubesOS__qubes-anaconda__no-auto-oemdrv`.
- Proof `gnu-grub__grub__multiboot-xen-cmdline` (one GRUB patch was booted under OVMF), I3-e2e and EXP-U25 for how installs are driven.
- `REV-255-UKI/` (running): it reviews `qubes-core-admin-linux#255` against unified kernel images.

## Scope

`QubesOS/qubes-anaconda` (the Qubes patches that touch the boot loader on UEFI), `QubesOS/qubes-grub2`, `QubesOS/qubes-core-admin-linux` `system-config/kernel-xen-efi.install`, `kernel-grub2.install`, `kernel-remove-bls.install` and the dracut configuration, the `qubes-vmm-xen` spec (where `xen.efi` and `xen.cfg` are installed), `QubesOS/qubes-vmm-xen-unified` at `72758f9`, `QubesOS/qubes-pecheck` at `fce643c`, `QubesOS/qubes-sbsigntools`, and `/EFI/BOOT/grub.cfg` on the ISO.

## Method

1. Install R4.3.2 from the signed ISO in a nested VM with OVMF firmware and an emulated NVMe disk.
2. Describe the boot chain as installed: the layout of the EFI partition, which loader the firmware starts, whether Xen is loaded through multiboot2 or as `xen.efi`, what is signed and what is not, and the firmware boot entries. Compare it with a BIOS install.
3. Rerun on this install: EXP-U9 lead L-01 (a planted volume group named `qubes_dom0` on a second disk), the `OEMDRV` finding, EXP-U3 finding 01 during a real dom0 kernel update, and a kernel update end to end (the new entry boots).
4. The EFI partition as input. Put files there that another operating system could leave (an extra `grub.cfg`, a `xen.cfg`, a different default loader). What does the boot chain pick up? Does anything parse the unencrypted partition after dom0 is up (kernel-install plugins, firmware-update staging)?
5. The unified image: build it with `generate-boot-img.sh`, boot it under OVMF, and repeat with Secure Boot switched on in OVMF with test keys. Does `qubes-pecheck` accept and refuse what it should? Qubes does not claim Secure Boot support, so report facts and not a missing feature.

## Expected proof

The boot-chain description with file hashes. A before and after log for each rerun. Serial logs of every boot.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u42-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U42/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
