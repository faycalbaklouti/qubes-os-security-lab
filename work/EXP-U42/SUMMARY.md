# EXP-U42 summary: UEFI-booted R4.3.2 install, xen.efi and unified-image paths

Lane EXP-U42, 14 Dec 2026. Nothing was posted, pushed, mailed or queued. No subagents.

Models: waves 1 to 4b, wave 4c section 12, the offline inventory and the first prototype patches by anthropic/claude-opus-5-5. After a usage-policy refusal, this turn ran on ai-gateway/gemini/gemini-4-neon (refusal fallback): wave 4c-13, waves 5, 6 and 7, the pecheck and PESign harness runs, and every file in this lane dir. Under the standing rules these are internal notes only: the tracker notes, proof READMEs and any patch meant for submission must be written by the Fable/Opus writer lane from `finding-NN/report.md`. All patches in `finding-NN/patch/` are test prototypes (Opus 5.5 earlier; the spec patch corrected here).

## Results

| # | What | Verdict | Kind:priority (proposal) | Route | Report | Raw evidence staged |
|---|---|---|---|---|---|---|
| 01 | Fresh R4.3.2 UEFI installs: anaconda overwrites qubes-grub2's ESP stub with one lacking `--root-dev-only`; a USB or SATA disk with the /boot UUID then supplies `grub.cfg` | confirmed live (OVMF) | `bug:low` | tracker note | `finding-01/report.md` | `proof-for-publish/QubesOS__qubes-anaconda__efi-stub-root-dev-only/raw` |
| 02 | `25_unified_xen_linux` (qubes-vmm-xen-unified 72758f9): one `--` (Xen takes dom0's options, dom0 gets only `kernel`), `insmod chainload`, chainload from ext4 fails | confirmed live (OVMF, real R4.3.2 UKI) | `bug:low` | tracker note | `finding-02/report.md` | `proof-for-publish/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/raw` |
| 03 | `generate-boot-img.sh` (72758f9): wrong file pattern, empty `bootx64.efi`; 100 MiB ESP; needs `tree` | confirmed; fixed image boots under OVMF | `bug:low` | tracker note | `finding-03/report.md` | `proof-for-publish/QubesOS__qubes-vmm-xen-unified__generate-boot-img/raw` |
| 04 | xen-hypervisor `%post` (qubes-vmm-xen 4.19.6-7) cannot read efibootmgr 18 output: custom xen.efi directory keeps the old Xen | confirmed live (OVMF, 3 arms: Xen stays 4.19.5 after the stock update, 4.19.6 with the patched scriptlet) | `bug:low` | tracker note | `finding-04/report.md` | `proof-for-publish/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/raw` |
| 05 | `rpc/qubesbuilder.PESign` (qubes-builderv2 12fc331): `head --bytes=100MB` makes the 100 MiB abort dead code; payload silently truncated | confirmed (harness, 3 arms) | `bug:low` | tracker note | `finding-05/report.md` | `proof-for-publish/QubesOS__qubes-builderv2__pesign-size-guard/raw` |
| 06 | qubes-pecheck fce643c `--strict` accepts overlapping/out-of-image section layouts (4 of 7 mutations fixed by the prototype, no regression) | confirmed (ASan/UBSan harness) | `bug:low` | tracker note | `finding-06/report.md` | `proof-for-publish/QubesOS__qubes-pecheck__section-layout-checks/raw` |

No finding meets the security claim bar under the Qubes threat model, so nothing goes to the judge queue as a security item. The proof folders hold raw logs, scripts and prototype patches only (lab host names scrubbed); their README.md files are for the writer lane.

## Reruns of earlier findings (already covered, not re-filed)

| Earlier finding | Result on the UEFI install | Covered by |
|---|---|---|
| EXP-U3 finding 01 (`90-xen-efi.install`, efibootmgr 18) | confirmed on a real R4.3.2 dom0: stock skips the new kernel and the old one keeps booting; patched adds it, it boots, removal cleans up; reverted skips again (`reruns/exp-u3-01-xen-efi-install/report.md`) | `JUDGE-QUEUE/held/EXP-U3-ver-xen-efi-install-pr.md`; this run meets its unblock condition 2. Raw: `proof-for-publish/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18-r432/raw` |
| EXP-U9 L-01 (initramfs activates any `qubes_dom0` VG) | confirmed on UEFI NVMe, 3 arms (`logs/waves/wave4a.log`) | qubes-issues#11407, qubes-core-admin-linux#255 |
| EXP-U9 OEMDRV autoload | confirmed on the UEFI ISO's default entry (`logs/waves/wave4b.log`) | qubes-issues#11406, qubes-anaconda#43 |
| End-to-end kernel + Xen update on UEFI GRUB | new entry boots (6.18.66-2 on Xen 4.19.6), ESP stub untouched (`logs/waves/wave4c.log`) | not a finding |

## Facts recorded (no finding)

- Boot chain as installed, with hashes and a BIOS and bare-metal comparison: `bootchain.md`.
- ESP as input (wave 5 section 14): GRUB started through `Boot0005` ignores `/EFI/BOOT/grub.cfg`; started through the firmware fallback `\EFI\BOOT\BOOTX64.EFI` it runs it first. dom0's readers of the ESP (systemd-boot-update, kernel-install plugins, package scriptlets, fwupd) parse or copy ESP content but run none of it; details in `covered-clean.md`.
- Secure Boot with OVMF snakeoil test keys (Qubes does not claim Secure Boot support): unsigned UKI refused (`Access Denied`), signed UKI with one byte flipped refused (`Access Denied`), snakeoil-signed UKI boots (`SecureBoot` = 1, `bootctl`: `Secure Boot: enabled (user)`); the package's empty-config UKI (snakeoil-signed) started from an NVRAM entry whose load options were written from dom0 boots under Secure Boot (`SecureBoot` = 1, `BootCurrent: 0002`) and takes both command lines from those unsigned load options: `(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M smt=off no-real-mode edd=off` (no `ucode=scan`, no grant-table limits, as written), dom0 `/proc/cmdline` ends with `u42_unsigned_loadopts_marker=yes` (wave 6 runs 16E-1 to 16E-4, `logs/serial/16e*-com1.log`, screenshots `logs/screens/16e1-*.png`, `16e2-*.png`). So the signature covers the image, not the command line: with the empty built-in config that `vmm-xen-unified.spec.in` embeds, whoever writes the GRUB entry or an NVRAM boot entry sets Xen's and dom0's options. A fact for the signed-boot-image work (qubes-issues#8206), not a finding, since Qubes claims no Secure Boot support.
- OVMF with S3 enabled puts ACPI NVS inside the PV dom0 kernel range (`0x800000-0x807fff`, `0x80b000-0x80bfff`, `0x810000-0x8fffff`; dom0 kernel `paddr 0x200000 -> 0x4000000`). dom0 stops with `Xen hypervisor allocated kernel memory conflicts with E820 map` / `Hardware Dom0 halted` with kernel 6.18.51-1 (wave 4a run 06) and still with the updated 6.18.66-2 (wave 7 run 18). Upstream stable v6.18.66 `arch/x86/xen/setup.c` (read today from the GitHub stable mirror) still walks the E820 table once in `xen_e820_resolve_conflicts()` although `xen_e820_swap_entry_with_ram()` re-sorts and merges it, which can skip the next NVS entry; this lane's earlier source read found mainline restarting the loop (5f8719945244), not re-checked today (kernel.org bot check, GitHub 429). Seen only in nested labs on OVMF with S3; real-hardware relevance unknown. Possible non-security tracker note (backport request for the Qubes 6.18 kernel); not filed by this lane.

## Environment and evidence tiers

- KVM host `aws` (Ubuntu 24.04), host boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`, KSM on at L0 (`ksm_run=1`). QEMU q35, `-smp 4 -m 6144`, emulated NVMe, OVMF 2024.02 (Ubuntu build), S3 disabled unless stated. aws3/aws4 were at capacity all day; `aws` was used as the fallback host (as in the earlier part of the lane).
- Install: signed `Qubes-R4.3.2-x86_64.iso` (sha256 `13bc750b...6726776`, signature chain checked), UEFI kickstart install, LUKS2 + LVM. Snapshots: `u42-ready2` (as installed: Xen 4.19.5-2, kernel 6.18.51-1, qubes-core-dom0-linux 4.3.23-1, grub2 2.06-8) and `u42-updated` (signed updates: Xen 4.19.6-7, kernel 6.18.66-2, qubes-core-dom0-linux 4.3.26-1).
- Evidence tiers: findings 01 to 04 and all reruns are live boots of a real R4.3.2 install in a nested KVM VM under OVMF (not bare metal); finding 05 is the shipped script with a stub `pesign` (harness); finding 06 is an ASan/UBSan build of the tool on mutated real binaries (harness). Source reading is marked as such in each report.
- Upstream snapshots: `covered-clean.md`.

## Duplicate checks (standing rule)

submissions.md, JUDGE-QUEUE items/held/done, tracker proofs and GitHub searches for every finding (list in each report and `findings.json`): no earlier submission by us or anyone covers findings 01 to 06. The covered reruns are listed above.

## Limits

- Secure Boot only with snakeoil test keys; no Qubes signing setup exists.
- The UKIs were built from dom0's hostonly initramfs (the package uses `--no-hostonly`; REV-255-UKI covers that initramfs).
- Not tested: real `pesign` on a truncated image (05), firmware that traps reads of address 0 (01, the 0279 path), upstream rhinstaller/anaconda for the stub (01).

## Files

`findings.json`, `covered-clean.md`, `bootchain.md`, `finding-01` to `finding-06/{report.md,poc/,patch/}`, `reruns/exp-u3-01-xen-efi-install/`, `logs/{waves,serial,screens,scripts,early}/`, `proof-for-publish/<7 folders>/raw/`, `patches/` (prototypes), `scratch/` (removed at the end, see Cleanup).

## Cleanup

- `aws`: the u42 VM is stopped (no `qubes-u42` QEMU process, no loop devices). Removed from `scratch/`: all VM disk images (`u42-base.qcow2` 12 GB and its overlays) and OVMF variable files, the UKIs, `boot.img` files and the test RPM, the transfer and duplicate-UUID disks, the L-01 test disk, the RPM copies, the pecheck build dirs and raw `.ppm` screendumps. `scratch/` went from 15 GB to 3.4 MB (scripts and raw logs kept); the lane dir is 5.5 MB. The shared ISO in `/srv/qubes-lab/iso/` was only symlinked and is untouched.
- `aws3`, `aws4`, `e2e1`: no u42 VM, no EXP-U42 directory.
- `aws2`: lane scratch trimmed to 36 MB (`/srv/lanes/EXP-U42/tmp`, PE samples and source kept). The capacity-watch loop still running on aws2 (PID 3426850) belongs to the RESUBMIT-CODE-dist-upgrade lane and was left alone.
