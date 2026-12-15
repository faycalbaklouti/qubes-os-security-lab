# EXP-U48: Surfaces audited that held up cleanly

## 1. Heads (`linuxboot/heads` master `ca3541e7732ad35e13051deec83ab9b9541d0553`) booting installed Qubes OS 4.3.2
Environment: QEMU `8.2.4` (`q35`, KVM, `canokey`), `swtpm 0.8.2` (TPM 2.0), stock ROM (`a77e2cf9...`) and GPG-injected ROM (`a288cfef...`), Qubes OS 4.3.2 (`base-20261212.qcow2`, Xen `4.19.6`, dom0 kernels `6.18.64-1` and `6.18.66-2`), KSM on at L0.

- **Signed `/boot` integrity (`initrd/etc/gui_functions.sh:verify_global_hashes`, `initrd/etc/functions.sh:check_config`, `initrd/bin/kexec-sign-config.sh`)**:
  - Offline edits to `grub2/grub.cfg` (comment appended), Xen command line (`smt=off` -> `smt=on`), `xen-4.19.6.gz` (+1 byte), `vmlinuz-6.18.64-1` (+1 byte), and `initramfs-6.18.64-1` (+512 zero bytes) were each caught by `sha256sum -c` against signed `kexec_hashes.txt` and blocked with `ERROR: Boot Hash Mismatch` naming the exact file (`This could indicate a compromise!`).
  - Adding an unlisted file (`extra-file.cfg`) to `/boot` was caught via `print_tree` / `kexec_tree.txt` and flagged as `(new) ./extra-file.cfg`.
- **TPM rollback counter protection (`initrd/bin/kexec-select-boot.sh:87-102, 850-855`, `kexec-sign-config.sh:67-120`)**:
  - Playing back an older validly GPG-signed `/boot` (state A, valid `kexec.sig` and valid file hashes) after re-signing incremented TPM counter `1e825c3` (state B) was caught and blocked hard before DUK unseal and before kexec (`!!! ERROR: Invalid TPM counter state...`).
  - Note: even though `CONFIG_BOOT_REQ_ROLLBACK=n` in all 71 board configs that set it (including `qemu-coreboot-fbwhiptail-tpm2`), `verify_rollback_counter` still runs whenever `kexec_rollback.txt` is present in `/boot` and `CONFIG_IGNORE_ROLLBACK != y`, and deleting `kexec_rollback.txt` breaks `kexec.sig` (which signs all `kexec*.txt` files).
- **TPM Disk Unlock Key (DUK) sealing, PCR 6 LUKS header binding, and PCR 4 scrambling (`kexec-seal-key.sh`, `kexec-insert-key.sh`, `qubes-measure-luks.sh`, `kexec-unseal-key.sh`)**:
  - DUK sealed to TPM 2.0 NV `0x81000003` over PCRs `0,1,2,3,4,5,6,7`, where PCR 6 is extended with the SHA-256 of `/tmp/luksDump.txt` (`cryptsetup luksHeaderBackup /dev/sda3`).
  - Unsealing on clean boot passed `/secret.key` via appended cpio initrd (`/tmp/secret/initrd.cpio`) to Xen/dom0 (`systemd-cryptsetup attach ... /secret.key discard`), then extended PCR 4 with `'generic'` before kexec so the running OS cannot unseal the DUK again.
  - Modifying the LUKS2 header offline (`cryptsetup config --label EXP-U48-TAMPER`, which requires no passphrase) changed the header backup hash (`cfb745fd...` -> `42f282b0...`) and PCR 6 (`0x619E52E5...` -> `0x87738E3C...`). `kexec-insert-key.sh:46-48` detected the mismatch against signed `/boot/kexec_lukshdr_hash.txt` and aborted (`Encrypted disk keys have changed...`, `Failed to prepare TPM Disk Unlock Key for boot`) before showing any passphrase prompt. Restoring the exact LUKS header bytes made PCR 6 match and DUK unseal succeed again.
  - After a legitimate dom0 kernel update (`6.18.64-1` -> `6.18.66-2`), the existing DUK unsealed without requiring a reseal.
- **TOTP firmware attestation (`seal-totp.sh`, `unseal-totp.sh`)**:
  - Sealed to TPM 2.0 NV `0x81004d47` over PCRs `0,1,2,3,4,7` (excluding PCR 5 dynamic modules and PCR 6 LUKS headers). Unsealed cleanly on every cold boot with the unchanged GPG-injected ROM.

## 2. Shipped Qubes OS 4.3.2 `fwupd-qubes-dom0` (`update-heads` metadata verification)
Environment: nested Qubes OS 4.3.2 lab (`fwupd-qubes-dom0-2.0.16-3.fc41`, `fwupd-2.0.16-1.fc41`, `libjcat-0.2.5-1.fc41`, `openssl-3.2.6-2.fc41`, `gcab-1.6-7.fc41`, UpdateVM `fwupd-qubes-vm-2.0.16-3.fc44`, KSM on at L0).

- **`/usr/share/qubes-fwupd/src/fwupd_receive_updates.py` (`QubesOS/qubes-fwupd` patch `0011-qubes-replace-PGP-with-PKCS-7-verification.patch`)**:
  - Verified live across the UpdateVM -> dom0 `qvm-run` boundary using a local HTTPS stand-in for `https://fwupd.org/downloads/`:
    - Good signed metadata (case G): accepted, genuine ROM written.
    - Forged metadata with SHA-256-only `.jcat` (case F1): rejected (`Copying metadata signature failed!!`, no `.p7b` exported).
    - Forged metadata paired with the genuine `.p7b` from case G (case F2): rejected (`CMS_SignerInfo_verify_content:verification failure`).
    - Forged metadata signed by an untrusted attacker CA (case F3): rejected (`self-signed certificate in certificate chain`).
  - Also verified `QubesOS/qubes-fwupd` `main` (`6029cc32`, `2.0.16-4`) carries patch `0012-qubes-download-the-Heads-update-over-Tor-with-whonix.patch` (and upstream `fwupd/fwupd` merged it in `0d72377`).

## 3. Anti Evil Maid (`anti-evil-maid-4.2.1-1.fc41`, `tboot-1.11.2-7.fc41`, `tpm-extra-4.2.1-1`, `trousers-changer-4.2.2-1`)
Environment: nested Qubes OS 4.3.2 VM with `swtpm 0.8.2` (TPM 2.0), KSM on at L0, no Intel TXT.

- **Fail-closed PCR sanity check (`sbin/anti-evil-maid-seal`, `sbin/anti-evil-maid-lib-tpm2:listbadpcrs`)**:
  - Without Intel TXT / SMX (`txt-stat`: `senter_done: FALSE`), `tboot` fell back to an unmeasured Xen boot leaving PCRs 17, 18, and 19 at `0xFF...FF`.
  - `anti-evil-maid-unseal` correctly extended PCR 13 with the LUKS header hash (`be09b515...`) and did not claim a verified boot.
  - `anti-evil-maid-seal` refused to seal the secret (`PCR sanity check failed! Bad PCRs: 17, 18, 19`), preventing a false sense of protection when DRTM did not occur.
- **TPM 2.0 provisioning & install scripts (`anti-evil-maid-tpm-setup`, `anti-evil-maid-install`, `trousers-changer`)**:
  - Ran cleanly on TPM 2.0 (`tpm2_changeauth`, persistent SRK `0x81000001`, write-locked TPM ID NVRAM, policy-protected freshness NVRAM `0x454d`, GRUB `19_linux_xen_tboot` menu generation).
- **Not tested**: real Intel TXT / SENTER DRTM launch and SINIT ACM measurement (requires TXT-capable physical hardware).
