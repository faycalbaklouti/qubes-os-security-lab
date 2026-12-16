# Heads booting an installed Qubes OS 4.3.2: owner setup, tamper cases, a kernel update and the ISO check

On its QEMU board with TPM 2.0, Heads booted an installed Qubes OS 4.3.2 and unlocked the disk with a TPM-sealed key. Heads stopped boot with a warning for every offline `/boot` change, a changed LUKS header and a replayed older signed `/boot`. Two warnings can mislead the owner. An unsigned trigger file turns the hash mismatch warning into a package-update notice ([advisory 09][adv09]), and the dialog for a `/boot` without integrity files highlights Yes. The ISO compatibility check let a crafted initrd overwrite `/bin/lock_chip.sh`, the bug this tracker reported as [linuxboot/heads#2280][i2280].

The [14 December 2026 audit notes][audit] list every finding and its outcome.

## Setup

| Part | Version |
|---|---|
| Heads | [`linuxboot/heads`][heads] at `ca3541e7732a` (`Heads-v0.2.1-3340-gca3541e`), board `qemu-coreboot-fbwhiptail-tpm2`, built in the CI container `tlaurion/heads-dev-env@sha256:96f8f91c...` |
| ROMs | stock `a77e2cf9...`, the same file as the stock ROM of the [#2280 proof][p2280]; with the owner's key injected `a288cfef...` ([`logs/roms.sha256`](logs/roms.sha256)) |
| Virtual machine | QEMU 8.2.4 (q35, KVM), swtpm 0.8.2 as a TPM 2.0, and QEMU's emulated CanoKey as the owner's GPG card |
| Qubes OS | an installed 4.3.2 image with an unencrypted `/boot` and LUKS2 with LVM, Xen 4.19.6, dom0 kernel 6.18.64-1 and later 6.18.66-2 |

The KVM host had kernel samepage merging (KSM) on. None of these results depend on timing or memory.

## Owner setup and normal boot

The owner key came from an OEM Factory Reset of the CanoKey (screenshots [002](shots/002-oem-reset-confirm.png) and [007](shots/007-oem-after-secrets.png)), and its public key went into the ROM. Heads sealed a TOTP secret to PCRs 0 to 4 and 7 ([009](shots/009-totp-generate-step1.png), [014](shots/014-main-menu-after-totp.png)). It then sealed a TPM Disk Unlock Key to PCRs 0 to 7, with the hash of the LUKS header in PCR 6 ([023](shots/023-duk-sealed.png)).

After a cold boot Heads showed the TOTP code and asked for the Disk Unlock Key passphrase ([031](shots/031-duk-passphrase-prompt.png)). It booted Xen and the dom0 kernel with kexec. dom0 unlocked its disk with the key from Heads, without its own passphrase prompt, and reached the login screen ([033](shots/033-dom0-booted-vga.png), [`logs/dom0-after-heads-boot.txt`](logs/dom0-after-heads-boot.txt), [`logs/dom0-cryptsetup-journal.txt`](logs/dom0-cryptsetup-journal.txt)).

Two unpublished screenshots show the test PINs and TOTP QR code.

## Tamper cases

Each case simulated physical disk access with the VM stopped. Between cases, the signed `/boot` and LUKS header were restored byte for byte. TOTP stayed valid throughout because the firmware never changed. Log lines refer to [`logs/heads-serial-no-trace.log`](logs/heads-serial-no-trace.log).

| # | Change to the disk | What Heads did | Record |
|---|---|---|---|
| 1 | one comment line added to `grub2/grub.cfg` | "ERROR: Boot Hash Mismatch" naming the file, with "This could indicate a compromise!" | [034](shots/034-tamper-grubcfg.png), line 8394 |
| 2 | `smt=off` changed to `smt=on` on the Xen line of `grub.cfg` | the same as case 1 | [035](shots/035-tamper-xen-cmdline.png) |
| 3 | one byte added to `xen-4.19.6.gz` | Boot Hash Mismatch naming the file | [036](shots/036-tamper-xen-binary.png) |
| 4 | one byte added to the dom0 kernel | Boot Hash Mismatch naming the file | [037](shots/037-tamper-dom0-kernel.png) |
| 5 | 512 zero bytes added to the dom0 initramfs | Boot Hash Mismatch naming the file | [038](shots/038-tamper-initramfs.png) |
| 5b | case 5 plus an unsigned two-line `/boot/kexec_package_trigger_post.txt` | "failed the verification process AFTER package updates ran ... This is likely due to package triggers", without the compromise line | [039](shots/039-tamper-initramfs-plus-trigger.png), line 13123 |
| 6 | a new file `extra-file.cfg` in `/boot` | Boot Hash Mismatch listing `(new) ./extra-file.cfg` | [040](shots/040-tamper-added-file.png) |
| 7 | label of the LUKS2 header changed, which needs no passphrase | "Encrypted disk keys have changed since the TPM Disk Unlock Key was sealed", then "Failed to prepare TPM Disk Unlock Key for boot", before any passphrase prompt | [041](shots/041-tamper-luks-header.png), lines 15049 to 15055 |
| 8 | a second disk with an unsigned copy of the same `/boot`, attached before the real disk | Heads mounted the copy and showed "ERROR: Missing File!" with Yes highlighted, which creates and signs the missing files after the card PIN | [043](shots/043-tamper-second-disk-default-boot.png), line 16010 |
| 9 | the older signed `/boot` played back after the owner had re-signed | file hashes and signature passed, then "Invalid TPM counter state" stopped the boot before the disk key was unsealed | [058](shots/058-tamper-replay-old-boot.png), lines 28478 to 28481 |

In case 9 Heads checked the rollback counter despite `CONFIG_BOOT_REQ_ROLLBACK=n`. The counter file `kexec_rollback.txt` is part of the signed set, so removing it breaks the signature. [`logs/state-A-sums.txt`](logs/state-A-sums.txt) and [`logs/state-B-sums.txt`](logs/state-B-sums.txt) hold the hashes of the signed files of both states.

In case 8 Heads mounted the first disk because QEMU boards can't store the chosen boot device in the ROM. With a stored boot device, the second disk would need to take its name. This wasn't tested.

## Kernel update and re-signing

In dom0 the signed kernel package 6.18.66-2 was installed from a local disk image ([log](logs/dom0-kernel-update.txt)). The same step changed `smt=off` to `smt=on` on the Xen line of the GRUB configuration. On the next boot Heads listed seven changed or new files ([045](shots/045-resign-after-kernel-update-dialog.png), lines 21922 to 21928). A kernel update alone changes the same files. Heads lists no content differences, so the extra change is hidden. Its boot confirmation shows the dom0 kernel command line but not the Xen one ([053](shots/053-resign-confirm-new-entry.png)).

The owner re-signed through "Investigate discrepancies" and "Update checksums now". Signing succeeded (lines 22069 to 22083). Less than a second later Heads redrew the Boot Hash Mismatch dialog with the same seven files (line 22092, [050](shots/050-resign-after-pin.png)). After the next boot dom0 ran 6.18.66-2 with `smt=on` on the Xen command line, and the TPM disk key still unsealed ([057](shots/057-dom0-61866-booted-real.png), [`logs/dom0-after-kernel-update-resign.txt`](logs/dom0-after-kernel-update-resign.txt)).

## ISO compatibility check

A USB disk held an unsigned ISO whose initrd had an entry that leaves the directory it is unpacked into. After the UNSIGNED ISO WARNING at line 29525, the recommended "Verify ISO compatibility" unpacked that initrd into `/tmp/tmp.djhChF` (line 29542). In the recovery shell afterwards, `/bin/lock_chip.sh` was a 91-byte marker script from the initrd, and the temporary directory was gone ([067](shots/067-cpio-recovery-shell-lock_chip.png)). The run showed only the overwrite.

This is the cpio part of [linuxboot/heads#2280][i2280]. Its [proof folder][p2280] contains the reproduction and tested patches.

## Other observations

In the Heads-booted dom0, `fwupdtool hwids` reports the BIOS version `Heads-v0.2.1-3340-gca3541e` and an empty family ([log](logs/dom0-heads-hwids.txt)). The fwupd Heads updater reads this output. The [fwupd runs][pfw] used a fixed copy of such output because that lab boots SeaBIOS.

## How to reproduce

1. `scripts/build_heads.sh` builds the stock ROM in the CI container.
2. `scripts/hvm.sh` creates a disk overlay on the Qubes OS 4.3.2 image and starts the virtual machine through `scripts/run_in_ctr.sh`, which runs swtpm and QEMU with the ROM.
3. `scripts/hq.py` types keys, reads the serial console and takes the screenshots over QMP.
4. `scripts/nbd.sh` opens the disk of the stopped machine. `scripts/tamper.sh` saves and restores the signed state and applies one case at a time: grubcfg, xencmd, xen, kernel, initramfs, initramfs-trigger, newfile and luks-label.

Test host paths appear as `<lab-workdir>` and `<lab-images>`.

## Files

| Path | What it holds |
|---|---|
| [`logs/heads-serial-no-trace.log`][serial] | serial console and debug output from every Heads boot (29,668 lines) |
| `logs/dom0-*.txt` | commands and output in dom0 after each boot |
| [`logs/roms.sha256`](logs/roms.sha256), `logs/state-*-sums.txt` | hashes of both ROMs and of the signed `/boot` states |
| [`shots/`](shots/) | 30 full-screen captures of the virtual machine display |
| [`scripts/`](scripts/) | build, start, drive and tamper scripts |

## Not tested

- Hardware: SPI flash protection, a physical GPG card or security key, a hardware TPM, and boards that store the boot device.
- A flash write after the `lock_chip.sh` overwrite.
- Heads builds other than `ca3541e`.

[adv09]: ../../advisories/04-community-projects/09-LOW-heads-unsigned-trigger-file-softens-tamper-warning.md
[audit]: ../../docs/audits/exp-u48-2026-12-14.md
[heads]: https://github.com/linuxboot/heads/tree/ca3541e7732ad35e13051deec83ab9b9541d0553
[i2280]: https://github.com/linuxboot/heads/issues/2280
[p2280]: ../linuxboot__heads__2280/README.md
[pfw]: ../fwupd__fwupd__update-heads-e2e/README.md
[serial]: logs/heads-serial-no-trace.log

Models used: runs by Claude Opus 5.5 except tamper case 9 by Gemini 4 Neon, verification by Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
