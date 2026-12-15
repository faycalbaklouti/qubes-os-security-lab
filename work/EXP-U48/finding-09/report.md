# finding-09 (method 4): crafted initrd inside an unsigned ISO overwrites /bin/lock_chip.sh during Heads' GUI compatibility check (duplicate of linuxboot/heads#2280)

Status: duplicate of https://github.com/linuxboot/heads/issues/2280 (open; already proven from the recovery shell in tracker `proofs/linuxboot__heads__2280` SEC4). This lane closes the remaining question from sub-a5 and confirms the overwrite through the unmodified graphical USB-boot flow on stock `ca3541e`. Nothing new to file.

## Live GUI run (stock Heads `ca3541e`, QEMU 8.2.4 + swtpm 0.8.2, KSM on at L0)

1. USB stick (`make_cpio_usb.py`) holding `live-unsigned.iso` (SHA-256 `e1bb7c38...`), whose `boot/initrd.img` is a gzipped newc cpio archive containing `../../bin/lock_chip.sh`.
2. In the Heads GUI: `Options -> Boot Options -> USB boot` -> select `/media/live-unsigned.iso` (`060-cpio-usb-boot-list.png`) -> `UNSIGNED ISO WARNING` -> Yes (`061-cpio-unsigned-iso-warning.png`) -> `USB boot readiness check` -> `Verify ISO compatibility (recommended)` (`062-cpio-after-boot-unsigned.png`).
3. `kexec-iso-init.sh` calls `unpack_initramfs.sh /boot/boot/initrd.img /tmp/tmp.djhChF`. BusyBox 1.36.1 `cpio -i -d` follows `../../` out of the scratch directory and overwrites `/bin/lock_chip.sh` before the ISO is ever booted (here the ISO was never booted because the test kernel lacked a display driver and Heads returned to the ISO list).
4. Exiting to recovery shell confirms `/bin/lock_chip.sh` is now the 91-byte attacker script (`sha256sum`: `b23f7cd8dad014025dd2ff9faff07da32ac939f5c3c5e232dd7b1d29f2ada1f5`, `067-cpio-recovery-shell-lock_chip.png`), while `/tmp/tmp.djhChF` was already cleaned up.
5. Note: returning from the USB-boot flow caused `ERROR: TOTP Generation Failed!` (`066-cpio-after-back-totp.png`), so the owner sees a warning before any subsequent boot in that session.
