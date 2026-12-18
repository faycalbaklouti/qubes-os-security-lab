Anyone who prepares a USB stick can run shell commands as root in the Heads initrd when the user selects "Boot from USB" with that stick attached, a normal step when installing an OS. A validly signed ISO does the same after renaming because the detached signature covers the contents, not the file name. Heads treats boot media as untrusted, yet commands from it run in the firmware's own environment before `lock_chip.sh` locks the flash and before `tpmr.sh kexec_finalize` runs. In QEMU, a menu title in the stick's boot config ran a command as root. A renamed signed ISO passed the signature check, and its file name ran a command as root. An ISO initramfs entry replaced `/bin/lock_chip.sh` during extraction. This requires user approval to boot an unsigned ISO. With Restricted Boot, Heads still offers to boot an unsigned ISO.

Stock and patched `qemu-coreboot-fbwhiptail-tpm2` ROMs built from `ca3541e7` (`Heads-v0.2.1-3340-gca3541e`) and booted in QEMU 8.2.2 with `swtpm` 0.7.3 (TPM 2.0) confirm all three problems below. The patched ROM blocks them and still boots a normal signed ISO.

1. `kexec-parse-boot.sh:123`, `kexec-parse-bls.sh:53,59,81`, `kexec-boot.sh:195`, `_build_final_cmdline()` (`initrd/etc/functions.sh:3722-3723`) and `kexec-iso-init.sh:1021,1030` pass menu titles, kernel arguments, `default_kernelopts` or ISO file names from the media into `eval` or unescaped `sed`.
2. `unpack_initramfs.sh` (called at `kexec-iso-init.sh:296` while probing an ISO) extracts the ISO's initramfs with BusyBox 1.36.1 `cpio -i -d`. That `cpio` has no `strip_unsafe_prefix()` and extracts over Heads' older `SOURCE_DATE_EPOCH=0` files, so a `../../bin/lock_chip.sh` entry replaces the live `/bin/lock_chip.sh`.
3. `kexec-iso-init.sh:115-139` doesn't check `CONFIG_RESTRICTED_BOOT=y`, so it still offers to boot an unsigned ISO behind the `UNSIGNED ISO WARNING` prompt.

When `CONFIG_HAVE_GPG_KEY_BACKUP=y`, `/tmp/secret/gpg_pin` is also still cached at that point.

| QEMU scenario | Stock ROM | Patched ROM (`01` + `02`) |
|---|---|---|
| `Boot from USB` in the `fbwhiptail` GUI, `$(id>...)` in a USB `grub.cfg` title and `linux` line | runs as `uid=0(root)` while the menu is built | no marker files, title shown literally |
| `$(id>...)` in BLS `title`/`options`; `@` in `default_kernelopts` | runs as `uid=0(root)`; `@` makes `sed` abort | parsed literally, `EXIT=0` |
| Signed ISO renamed to `Qubes$(id>pwn_iso_marker).iso` (+ `.sig`) | `gpgv.sh` passes, `eval kexec` runs the command as `root` | `gpgv.sh` passes, `kexec -d -l` without `eval`, no marker |
| ISO initramfs with `../../bin/lock_chip.sh` | `/bin/lock_chip.sh` overwritten | `unpack_initramfs.sh` refuses (`UNPACK_RC=1`), file unchanged |
| Unsigned ISO with `CONFIG_RESTRICTED_BOOT=y` | `UNSIGNED ISO WARNING` prompt, boot offered | exits with `Unsigned ISO boot not allowed with Restricted Boot.` |
| Normal signed ISO, `kexec -e` | boots `Linux 6.1.8-Heads`, drops the quotes in `acpi_osi="!Windows 2020"` | boots `Linux 6.1.8-Heads`, quotes kept |

Key lines from the QEMU serial console:

```text
# Stock ROM (ca3541e7)
cat /tmp/pwn_gui_usb_title       -> uid=0(root) gid=0(root)
cat /tmp/pwn_iso_marker          -> uid=0(root) gid=0(root)    (gpgv.sh exit 0)
sha256sum /bin/lock_chip.sh      -> f95488c0... before, 4ccd10db... after (echo PWNED_BY_CPIO_TRAVERSAL)
kexec-iso-init.sh (RESTRICTED=y) -> whiptail --title UNSIGNED ISO WARNING (STILL_RUNNING_AT_PROMPT=yes)

# Patched ROM (ca3541e7 + 01-heads.patch + 02-heads.patch)
ls /tmp/pwn_gui_* /tmp/pwn_iso_marker -> No such file or directory
unpack_initramfs.sh              -> !!! ERROR: Refusing initramfs archive with '..' path traversal !!! (UNPACK_RC=1)
/bin/busybox cpio -i -d          -> cpio: removing leading '../../' from member names (/bin/lock_chip.sh stays f95488c0...)
kexec-iso-init.sh (RESTRICTED=y) -> !!! ERROR: Unsigned ISO boot not allowed with Restricted Boot. !!! (rc=1)
kexec-boot.sh (clean-signed.iso) -> [    0.000000] Command line: console=ttyS0 console=ttyS0 acpi_osi="!Windows 2020" console=tty systemd.zram=0 debug
```

The same USB menu on both ROMs (1024x768 QEMU framebuffer). On the stock ROM the `$(...)` in entry 2 has already run, so it's gone from the title. The patched ROM shows it as plain text:

| Stock ROM | Patched ROM |
|---|---|
| ![Stock Heads fbwhiptail USB boot menu](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-stock/heads-stock-02-usb-scan.png) | ![Patched Heads fbwhiptail USB boot menu](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-patched/heads-patched-02-usb-scan.png) |

### Patches (anonymous RFC)

Heads maintainer tlaurion is working on a fix in draft PR #2295. The QEMU results cover the two RFC patches below, not #2295.

Heads requires a real-name `Signed-off-by:` and this account contributes anonymously, so the two tested patches are attached here without one. They stay here as a reference.

- [01-heads.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/patches/01-heads.patch) replaces `eval`, unescaped `sed` and `xargs` with `set --`, literal substitution and quoting. It works with `CONFIG_BASH=y` and with BusyBox `ash`.
- [02-heads.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/patches/02-heads.patch) strips `../` in BusyBox 1.36.1 `get_header_cpio.c`, adds a `..` guard on the raw headers in `unpack_initramfs.sh`, and adds the `CONFIG_RESTRICTED_BOOT=y` check to `kexec-iso-init.sh`.

Regression checks: parser output and `kexec` arguments for 13 real boot entries (Qubes R4.3.2 ISO, installed Qubes R4.3, Ubuntu, isolinux, Fedora 41 BLS) are byte-identical to upstream under `bash` and BusyBox `ash`. `tests/iso-test/iso-boot-test.sh` passes 49/49 against `Qubes-R4.3.2-x86_64.iso`.

Not tested: physical SPI-flash boards (ThinkPad, Librem, NovaCustom, MSI), hardware TPM chips, and physical USB security tokens (HOTP, GPG smartcard key backup). Build logs, ROM SHA-256 sums, QEMU harnesses and serial logs: [proofs/linuxboot__heads__2280](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/README.md).

[collapsed: Trace 1: fbwhiptail "Boot from USB" on stock and patched ROMs]

[collapsed: Trace 2: initrd scripts in QEMU (GRUB, BLS, renamed signed ISO, cpio, Restricted Boot)]

[collapsed: Trace 3: regression (normal signed ISO boot in QEMU, cross-shell parser, iso-boot-test.sh)]

Written with AI assistance: AI models found these bugs, ran the QEMU tests and wrote the two RFC patches and this report, and no person re-ran the tests by hand.
