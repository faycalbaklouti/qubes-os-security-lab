# Finding 02: SeaBIOS `cbfs_run_payload()` executes CBFS secondary payloads (`img/*`) without TPM measurement, bypassing SRTM measured boot and AEM (`[sec:mid]`)

## Security grounds
An attacker with brief physical access to a Qubes OS system running coreboot + SeaBIOS with TPM 2.0 measured boot (with or without coreboot `VBOOT=y` + `CBFS_VERIFICATION=y`) who can write to the read-only `COREBOOT` CBFS flash region can add a `bootorder` file and an `img/*` secondary payload, execute arbitrary Ring-0 pre-OS code before the OS bootloader, chain back cleanly via `INT 18h` into normal HDD boot (GRUB -> Xen -> dom0), and leave all 24 TPM PCRs (`PCR 0..23`) bit-for-bit identical to the unmodified ROM. The boundary crossed is untrusted firmware flash to TPM SRTM PCRs (`PCR 0..7`) trusted by Qubes Anti Evil Maid (SRTM mode) and TPM attestation. Precondition: coreboot + SeaBIOS legacy boot with measured boot enabled on a system without hardware RO SPI write protection (such as ThinkPads/older Qubes laptops or unlocked SPI flash). Shown live on coreboot `main` (`f7f284cf`) + SeaBIOS `1.17.0` (`b52ca86e`) in both non-vboot (`cb-A5-chain` vs `cb-A1-stock`) and vboot RW_AB (`cb-B5-chain` vs `cb-B1-vboot-stock`) configurations, with all 24 PCRs (`PCR 0..23`) unchanged while `[U64] UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS` executed before Linux.

## Root cause
1. `coreboot` measures only CBFS files opened by coreboot itself (`fallback/romstage`, `fallback/postcar`, `fallback/ramstage`, `fallback/payload`). It never opens SeaBIOS-specific CBFS entries (`bootorder`, `img/*`).
2. `SeaBIOS` `boot_cbfs()` (`src/boot.c:947`) calls `cbfs_run_payload()` (`src/fw/coreboot.c:503`), which unpacks `SELF` segments and jumps directly to `PAYLOAD_SEGMENT_ENTRY` (`func()`) without invoking any TPM measurement function in `src/tcgbios.c`: unlike `boot_disk()` (`tpm_add_bcv()`), `boot_cdrom()` (`tpm_add_cdrom()`), and `callrom()` (`tpm_option_rom()`).
3. Even when `coreboot` boots with `CONFIG_VBOOT=y` + `CONFIG_CBFS_VERIFICATION=y` and selects verified `FW_MAIN_A`, SeaBIOS's `coreboot_cbfs_init()` still scans the RO `COREBOOT` CBFS area and executes `img/*` payloads found there without verifying CBFS hashes or extending any PCR.
4. A CBFS payload can drop from 32-bit flat protected mode to 16-bit real mode (`LIDT 0:0x3ff`, `SS=0`, `SP=0x7c00`) and invoke `INT 18h`, causing SeaBIOS `handle_18()` -> `do_boot(1)` -> `boot_disk(0x80)` to continue normal disk boot with zero observable PCR perturbation (`PCR 0..23` all match stock).

## Live proof and 3-arm prototype verification
Tested on QEMU 9.1.3 TCG + `swtpm 0.9.0` with coreboot `main` (`f7f284cf`) + SeaBIOS `1.17.0` (`b52ca86e`).
Payload: `probes/probe_cbfs_chain.S` (minimal 32-bit -> 16-bit real-mode trampoline printing `[U64] UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS` to COM1 and executing `INT 18h`), added as `img/probe` with `bootorder` containing `/rom@img/probe` followed by `/pci@i0cf8/*@1f,2/drive@0/disk@0`.

| Arm | Baseline run vs `img/probe` run | `img/probe` ran? | Booted OS? | PCR 4 baseline | PCR 4 with `img/probe` | PCR diffs (0..23) |
|---|---|---|---|---|---|---|
| Arm 1a: Stock coreboot+SeaBIOS (non-vboot) | `cb-A1-stock` vs `cb-A5-chain` | Yes | Yes | `fce7f1083082b16c...` | `fce7f1083082b16c...` | **None (`[]`)** |
| Arm 1b: Stock coreboot+SeaBIOS (vboot RW_AB Slot A) | `cb-B1-vboot-stock` vs `cb-B5-chain` | Yes | Yes | `fce7f1083082b16c...` | `fce7f1083082b16c...` | **None (`[]`)** |
| Arm 2: Prototype 10-line SeaBIOS fix (`tpm_add_cbfs_payload()` PCR 4 `EV_IPL`) | `sb-arm2-stock` vs `sb-arm2-imgprobe` | Yes | Yes | `fce7f1083082b16c...` | `f37a9120c14b876c...` | **`['PCR4', 'PCR10']`** |
| Arm 3: Reverted SeaBIOS | `sb-arm3-rev-stock` vs `sb-arm3-rev-imgprobe` | Yes | Yes | `fce7f1083082b16c...` | `fce7f1083082b16c...` | **None (`[]`)** |

## End-to-end Qubes OS R4.3.2 AEM verification
Verified live on Qubes OS R4.3.2 (`anti-evil-maid-4.2.1-1.fc41`, Xen `4.19.6-7.fc41`, kernel `6.18.64-1.qubes.fc41.x86_64`) sealed to SRTM PCRs `0..7 + 13` on KVM + `swtpm 0.7.3`:
- `AEM-A1-stock`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=False`, `PCR1=292ce72f87603e73`, `PCR2=f996262cc5c1df51`, `PCR4=a396afc7b063562e`.
- `AEM-A5-img-probe-chain`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=True`, `PCR1=292ce72f87603e73`, `PCR2=f996262cc5c1df51`, `PCR4=a396afc7b063562e`.
- `AEM-B1-vboot-stock`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=False`, `PCR1=9a3d63bb66690c07`, `PCR2=aee14817857f687a`, `PCR4=a396afc7b063562e`.
- `AEM-B5-vboot-img-probe`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=True`, `PCR1=9a3d63bb66690c07`, `PCR2=aee14817857f687a`, `PCR4=a396afc7b063562e`.
- `AEM-D1-sbfix-stock`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=False`, `PCR1=292ce72f87603e73`, `PCR2=8f7765004ae4811a`, `PCR4=a396afc7b063562e`.
- `AEM-D2-sbfix-imgprobe`: UNSEAL FAILED (detected); `tampblock=False`, `probe_ran=True`, `PCR1=292ce72f87603e73`, `PCR2=8f7765004ae4811a`, `PCR4=7ec10821b3714219`.

## Hardware vs QEMU differences
- Applies to real coreboot + SeaBIOS boards where RO CBFS is writable (e.g., flashed laptops without SPI `#WP` + hardware lock, or physical clip-on programmer access).
- Does **not** affect Dasharo UEFI builds (`CONFIG_PAYLOAD_EDK2=y`, such as NovaCustom laptops shipped with Dasharo UEFI) or Heads (`CONFIG_PAYLOAD_LINUX=y`), because neither runs SeaBIOS. Does affect legacy-boot coreboot + SeaBIOS deployments (the only coreboot payload that supports Qubes AEM legacy boot).

## Duplicate check
- Checked our submission tracker, advisories, proofs, and open queue. Not a duplicate. (Distinct from SeaBIOS Gerrit CL 96058, which concerns preserving coreboot's CBMEM TPM2 event log rather than measuring CBFS payloads in `cbfs_run_payload()`.)
- Patch specification is in `finding-02/PATCH-SPEC.md`.
