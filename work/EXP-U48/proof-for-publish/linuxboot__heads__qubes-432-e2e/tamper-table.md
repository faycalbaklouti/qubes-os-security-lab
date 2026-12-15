# Heads tamper cases on an installed Qubes OS 4.3.2 (QEMU + swtpm, stock Heads `ca3541e`)

Every change was made offline on the stopped VM's disk (qemu-nbd on the KVM host), as someone holding the disk
would. After each case the signed `/boot` (state A) and the LUKS header were restored byte for byte before the
next case. The TOTP code stayed valid in every case: it attests the firmware, which was never changed.

| # | Change made to the disk | Reaction Heads should show | Observed on stock `ca3541e` | Screenshot |
|---|---|---|---|---|
| 1 | `grub2/grub.cfg`: one comment line appended | Hash mismatch naming the file; no boot until the owner re-signs | "ERROR: Boot Hash Mismatch: `./grub2/grub.cfg` ... This could indicate a compromise!" | `tamper-grubcfg` |
| 2 | Xen command line in `grub.cfg`: `smt=off` changed to `smt=on` | Same as 1 | Same as 1 (`./grub2/grub.cfg`) | `tamper-xen-cmdline` |
| 3 | `xen-4.19.6.gz`: one byte appended | Hash mismatch naming the file | "`./xen-4.19.6.gz` ... This could indicate a compromise!" | `tamper-xen-binary` |
| 4 | `vmlinuz-6.18.64-1...`: one byte appended | Hash mismatch naming the file | "`./vmlinuz-6.18.64-1.qubes.fc41.x86_64` ... This could indicate a compromise!" | `tamper-dom0-kernel` |
| 5 | `initramfs-6.18.64-1...img`: 512 zero bytes appended | Hash mismatch naming the file | "`./initramfs-6.18.64-1.qubes.fc41.x86_64.img` ... This could indicate a compromise!" | `tamper-initramfs` |
| 5b | Same as 5, plus an unsigned `/boot/kexec_package_trigger_post.txt` (two lines of text) | The same warning: text from an unsigned file should not soften it | Warning softened: "failed the verification process AFTER package updates ran ... This is likely due to package triggers in dracut. You will need to update your checksums for all files in /boot." The line "This could indicate a compromise!" is gone. Known upstream: linuxboot/heads#1600 (open since 2024-02-01) | `tamper-initramfs-plus-trigger` |
| 6 | New file `extra-file.cfg` added to `/boot` | New file flagged | "`(new) ./extra-file.cfg` ... This could indicate a compromise!" | `tamper-added-file` |
| 7 | LUKS2 header changed offline (`cryptsetup config --label`, needs no passphrase) | TPM Disk Unlock Key not released; warning before any passphrase prompt | "WARNING: Encrypted disk keys have changed since the TPM Disk Unlock Key was sealed. If you did not make this change, the disk may be compromised" then "ERROR: Failed to prepare TPM Disk Unlock Key for boot"; no passphrase prompt shown | `tamper-luks-header` |
| 8 | Second disk with a look-alike `/boot` (same base install, never signed) attached before the real disk | Refuse or warn | Heads mounted the look-alike `/boot` (QEMU cannot persist `CONFIG_BOOT_DEV`, see note). Default boot: "ERROR: Missing File! One of the files containing integrity information for /boot is missing! ... Otherwise this could indicate a compromise". The highlighted default button is "Yes" (create the missing files), which leads to signing the foreign `/boot` once the owner enters the card PIN | `tamper-second-disk-*` |
| 9 | Old signed `/boot` (state A) played back after the owner re-signed (state B) | Rollback detected through the TPM counter; no boot | `/boot/kexec.sig` and all file hashes pass ("OK Boot file checksums verified against signed boot hashes"), then `verify_rollback_counter` reads TPM counter `1e825c3` and halts with "ERROR: Invalid TPM counter state. Please reset TPM through the Heads menu: Options -> TPM/TOTP/HOTP Options -> Reset the TPM"; blocks boot before DUK unseal and before kexec (enforced even with `CONFIG_BOOT_REQ_ROLLBACK=n` because `kexec_rollback.txt` is inside the signed bundle) | `058-tamper-replay-old-boot.png` |

Note on case 8: on real hardware the boot device chosen in the GUI is stored in the ROM's user config, so a second
disk is only mounted if it takes over that device name (for example on SATA when the attacker's disk enumerates
first) or if no boot device was saved. QEMU boards cannot reflash, so this run always mounts the first disk.
