Anyone who prepares a USB stick can run shell commands as root in the Heads initrd when the user selects "Boot from USB" with that stick attached, a normal step when installing an OS. A validly signed ISO does the same after renaming because the detached signature covers the contents, not the file name. Heads treats boot media as untrusted, yet commands from it cross that boundary and run in the firmware's own environment before `lock_chip.sh` locks the flash and before `tpmr.sh kexec_finalize` runs. QEMU tests showed that a menu title in the stick's boot config ran a command as root. A renamed signed ISO passed the signature check, and its file name ran a command as root. An ISO initramfs entry replaced `/bin/lock_chip.sh` during extraction. This requires user approval to boot an unsigned ISO. With Restricted Boot, Heads still offers to boot an unsigned ISO.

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
| ![Stock Heads fbwhiptail USB boot menu](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-stock/heads-stock-02-usb-scan.png) | ![Patched Heads fbwhiptail USB boot menu](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-patched/heads-patched-02-usb-scan.png) |

### Patches (anonymous RFC)

Heads maintainer tlaurion is working on a fix in draft PR #2295. The QEMU results cover the two RFC patches below, not #2295.

Heads requires a real-name `Signed-off-by:` and this account contributes anonymously, so the two tested patches are attached here without one. They stay here as a reference.

- [01-heads.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/patches/01-heads.patch) replaces `eval`, unescaped `sed` and `xargs` with `set --`, literal substitution and quoting. It works with `CONFIG_BASH=y` and with BusyBox `ash`.
- [02-heads.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/patches/02-heads.patch) strips `../` in BusyBox 1.36.1 `get_header_cpio.c`, adds a `..` guard on the raw headers in `unpack_initramfs.sh`, and adds the `CONFIG_RESTRICTED_BOOT=y` check to `kexec-iso-init.sh`.

Regression checks: parser output and `kexec` arguments for 13 real boot entries (Qubes R4.3.2 ISO, installed Qubes R4.3, Ubuntu, isolinux, Fedora 41 BLS) are byte-identical to upstream under `bash` and BusyBox `ash`. `tests/iso-test/iso-boot-test.sh` passes 49/49 against `Qubes-R4.3.2-x86_64.iso`.

Not tested: physical SPI-flash boards (ThinkPad, Librem, NovaCustom, MSI), hardware TPM chips, and physical USB security tokens (HOTP, GPG smartcard key backup). Build logs, ROM SHA-256 sums, QEMU harnesses and serial logs: [proofs/linuxboot__heads__2280](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/README.md).

<details><summary>Trace 1: fbwhiptail "Boot from USB" on stock and patched ROMs</summary>

Full `qemu-coreboot-fbwhiptail-tpm2` boot, `Boot from USB` selected with QEMU `sendkey`, ext4 USB disk with `Crafted USB $(id>/tmp/pwn_gui_usb_title;tpm2_getcap properties-variable>/tmp/pwn_gui_tpm2)` in `/boot/grub/grub.cfg`:

```text
=== Stock ROM (heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e.rom) ===
bash-5.1# ls -la /tmp/pwn_gui_* /tmp/kexec_options.txt 2>&1 || true
-rw-r--r--    1 root     root           127 Dec 12 17:14 /tmp/kexec_options.txt
-rw-r--r--    1 root     root             0 Dec 12 17:14 /tmp/pwn_gui_tpm2
-rw-r--r--    1 root     root            23 Dec 12 17:14 /tmp/pwn_gui_usb_append
-rw-r--r--    1 root     root            23 Dec 12 17:14 /tmp/pwn_gui_usb_title
bash-5.1# cat /tmp/pwn_gui_usb_title
uid=0(root) gid=0(root)
bash-5.1# cat /tmp/pwn_gui_usb_append
uid=0(root) gid=0(root)
bash-5.1# cat /tmp/kexec_options.txt
Normal OS Entry|elf|kernel /boot/vmlinuz|append console=ttyS0 ro
Crafted USB |elf|kernel /boot/vmlinuz|append console=ttyS0 ro

=== Patched ROM (heads-qemu-coreboot-fbwhiptail-tpm2-202612110819-v0.2.1-3340-gca3541e-dirty.rom) ===
bash-5.1# ls -la /tmp/pwn_gui_* /tmp/kexec_options.txt 2>&1 || true
ls: /tmp/pwn_gui_*: No such file or directory
-rw-r--r--    1 root     root           235 Dec 12 17:15 /tmp/kexec_options.txt
bash-5.1# cat /tmp/kexec_options.txt
Normal OS Entry|elf|kernel /boot/vmlinuz|append console=ttyS0 ro
Crafted USB $(id>/tmp/pwn_gui_usb_title;tpm2_getcap properties-variable>/tmp/pwn_gui_tpm2)|elf|kernel /boot/vmlinuz|append console=ttyS0 $(id>/tmp/pwn_gui_usb_append) ro
```

</details>

<details><summary>Trace 2: initrd scripts in QEMU (GRUB, BLS, renamed signed ISO, cpio, Restricted Boot)</summary>

```text
=== Stock ROM (Heads-v0.2.1-3340-gca3541e, Linux 6.1.8-Heads, swtpm ownerAuthSet: 0) ===
[SEC1_GRUB_EVAL] kexec-parse-boot.sh /media/case1_grub_usb /media/case1_grub_usb/boot/grub/grub.cfg
Clean Linux|elf|kernel /boot/vmlinuz|append root=/dev/sda1 ro
Install OS |elf|kernel /boot/vmlinuz|append root=/dev/sda1 ro
TITLE_MARKER: uid=0(root) gid=0(root)
APPEND_MARKER: uid=0(root) gid=0(root)

[SEC2_BLS_EVAL_SED] kexec-parse-bls.sh /media/case2_bls_usb <cfg> /media/case2_bls_usb/boot/loader/entries
--- 2a: default_kernelopts with @ ---
sed: bad option in substitution expression
--- 2b: BLS title + options eval ---
Fedora |elf|kernel /boot/vmlinuz|append ro console=ttyS0
BLS_TITLE_MARKER: uid=0(root) gid=0(root)
BLS_OPT_MARKER: uid=0(root) gid=0(root)

[SEC3_RENAMED_SIGNED_ISO] RENAMED_ISO='/media/Qubes$(id>pwn_iso_marker).iso'
gpg: Good signature from "Heads QA Test Distro Key <heads-qa@example.invalid>" [unknown]
GPGV_EXIT=0
ISO_NAME_MARKER: uid=0(root) gid=0(root)

[SEC4_CPIO_TRAVERSAL] unpack_initramfs.sh /tmp/iso_mnt/boot/initrd.img "$UNPACK_DIR"
LOCK_CHIP_BEFORE: f95488c0770fdaef105d9ea0ad56540954a4b78f61b81133f926a364f84d8d46  /bin/lock_chip.sh
LOCK_CHIP_AFTER_UNPACK_INITRAMFS: 4ccd10db4eab4d56ef9d11d8e024e0c5e0a40a2d24a812dc5abbcd8dd2027be0  /bin/lock_chip.sh
#!/bin/bash
echo PWNED_BY_CPIO_TRAVERSAL

[SEC5_RESTRICTED_BOOT_ISO] CONFIG_RESTRICTED_BOOT=y kexec-iso-init.sh /media/hostile-cpio.iso hostile-cpio.iso /dev/sda
STILL_RUNNING_AT_PROMPT=yes

=== Patched ROM (Heads-v0.2.1-3340-gca3541e-dirty) ===
[SEC1_GRUB_EVAL]
Clean Linux|elf|kernel /boot/vmlinuz|append root=/dev/sda1 ro
Install OS $(id>/tmp/pwn_grub_title)|elf|kernel /boot/vmlinuz|append root=/dev/sda1 $(id>/tmp/pwn_grub_append) ro
EXIT=0  TITLE_MARKER: ABSENT  APPEND_MARKER: ABSENT

[SEC2_BLS_EVAL_SED]
--- 2a: default_kernelopts with @ ---
Fedora $(id>/tmp/pwn_bls_title)|elf|kernel /boot/vmlinuz|append ro console=ttyS0 param@val $(id>/tmp/pwn_bls_opt)
--- 2b: BLS title + options eval ---
Fedora $(id>/tmp/pwn_bls_title)|elf|kernel /boot/vmlinuz|append ro console=ttyS0 $(id>/tmp/pwn_bls_opt)
EXIT=0  BLS_TITLE_MARKER: ABSENT  BLS_OPT_MARKER: ABSENT

[SEC3_RENAMED_SIGNED_ISO]
GPGV_EXIT=0  ISO_NAME_MARKER: ABSENT

[SEC4_CPIO_TRAVERSAL]
UNPACK_RC=1
LOCK_CHIP_AFTER_UNPACK_INITRAMFS: f95488c0770fdaef105d9ea0ad56540954a4b78f61b81133f926a364f84d8d46  /bin/lock_chip.sh
DIRECT_BUSYBOX_CPIO_TEST: cpio: removing leading '../../' from member names
f95488c0770fdaef105d9ea0ad56540954a4b78f61b81133f926a364f84d8d46  /bin/lock_chip.sh

[SEC5_RESTRICTED_BOOT_ISO]
EXITED_IMMEDIATELY_RC=1  BOOT_NOT_MOUNTED
```

Stock VGA console after sections 3-5 (`eval kexec`, silent `initrd.img` traversal unpack, `UNSIGNED ISO WARNING` under `CONFIG_RESTRICTED_BOOT=y`):
![Stock Heads console Sections 3-5](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/matrix-stock/heads-stock-sec5.png)

Patched VGA console after sections 3-5 (direct `kexec -d -l` with quotes intact, `Refusing initramfs archive with '..' path traversal`, `Unsigned ISO boot not allowed with Restricted Boot.`):
![Patched Heads console Sections 3-5](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/matrix-patched/heads-patched-sec5.png)

</details>

<details><summary>Trace 3: regression (normal signed ISO boot in QEMU, cross-shell parser, iso-boot-test.sh)</summary>

```text
=== QEMU Section 6: Patched ROM clean-signed.iso -> gpgv.sh -> unpack_initramfs.sh -> kexec-boot.sh -> kexec -e ===
gpg: Good signature from "Heads QA Test Distro Key <heads-qa@example.invalid>" [unknown]
CLEAN_GPGV_EXIT=0
CLEAN_UNPACK_EXIT=0
-rw-r--r--    1 root     root            13 Dec 12 17:18 /tmp/tmp.KBlPfe/lib/modules/6.1.8/ext4.ko
CLEAN_ENTRY=Clean Qubes-style Boot|elf|kernel /boot/vmlinuz|initrd /boot/initrd.img|append console=ttyS0 acpi_osi="!Windows 2020" quiet
STARTING_REAL_KEXEC_BOOT
[    0.000000] Linux version 6.1.8-Heads (linux-qemu.config@linuxboot) (x86_64-linux-musl-gcc (GCC) 9.4.0, GNU ld (GNU Binutils) 2.44) #0 SMP 1970-00-00
[    0.000000] Command line: console=ttyS0 console=ttyS0 acpi_osi="!Windows 2020" console=tty systemd.zram=0 debug

=== Host cross-shell & tests/iso-test/iso-boot-test.sh regression ===
PASS: v2 (bash + BusyBox 1.36.1 applets) parser output and kexec argv across 13 entries (Qubes R4.3.2 ISO, Qubes R4.3 Xen, Ubuntu ISO, isolinux, Fedora 41 BLS) are byte-identical to upstream
PASS: v2 (BusyBox 1.36.1 ash + BusyBox 1.36.1 applets) parser output and kexec argv across 13 entries are byte-identical to upstream
PASS: tests/iso-test/iso-boot-test.sh against Qubes-R4.3.2-x86_64.iso (49/49 checks, all 6 entries [OK])
```

Full QEMU serial logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6fbc4c2d9a70cb4ca2b495673add3dbd4d8d346/proofs/linuxboot__heads__2280/heads-e2e/matrix_results.json
Cross-shell and `iso-boot-test.sh` logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/linuxboot__heads__issue-2280

</details>

Written with AI assistance: AI models found these bugs, ran the QEMU tests and wrote the two RFC patches and this report, and no person re-ran the tests by hand.
