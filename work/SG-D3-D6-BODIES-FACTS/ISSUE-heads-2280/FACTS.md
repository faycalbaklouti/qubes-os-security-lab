# Facts for linuxboot/heads#2280 (checked 16 Dec 2026 on master 159aefd)

Context for the writer: this is a defensive bug report. The issue is already public, the maintainer confirmed it by writing a fix (draft PR #2295), and the text only describes the bug so it can be reviewed and verified; it contains no exploit. This text replaces the body of our own open issue #2280. The repository has no issue template; follow the examples' plain style. Title: "Crafted boot media can run commands as root in the Heads initrd before the flash is locked [sec:high]". The maintainer, tlaurion, opened draft PR #2295 "initrd: harden untrusted boot media parsing and extraction
(#2280)" on 15 Dec; its body says "Fixes the vulnerabilities reported in #2280" and "Draft until full QEMU ROM boot validation and the disclosure walkthrough on #2280". So the issue stays short, keeps the three problems numbered 1 to 3 as before (the PR refers to them), and points to #2295 as the fix. No comments on the issue yet.

- What the user sees: nothing unusual. Selecting "Boot from USB" on a stick whose grub.cfg has a crafted menu title runs that title's shell command as root while Heads builds the menu; on the stock ROM the menu then shows the title with the command already gone.
- Security grounds (why this is a security bug and not just a parser bug): an attacker who controls boot media the user plugs in or boots: a USB stick, or an ISO file on it (even a validly signed ISO, renamed, since the detached signature doesn't cover the file name). Heads treats that media as untrusted and checks ISO signatures before booting them. The command runs as root in the Heads initrd before `lock_chip.sh` locks the flash and before `tpmr.sh kexec_finalize` runs; with CONFIG_HAVE_GPG_KEY_BACKUP=y, /tmp/secret/gpg_pin is still cached at that point. Precondition: the user selects "Boot
  from USB" with that media attached (a normal step for installing an OS), or boots an ISO from it. Shown in QEMU 8.2.2 with a qemu-coreboot-fbwhiptail-tpm2 ROM built from ca3541e7 and swtpm 0.7.3 (TPM 2.0); not on physical boards.
- The three problems (keep this numbering):
  1. Menu titles, kernel arguments, BLS `default_kernelopts` and ISO file names from the media reach `eval` or an unescaped `sed` in kexec-parse-boot.sh, kexec-parse-bls.sh, kexec-boot.sh, _build_final_cmdline() in functions.sh and kexec-iso-init.sh.
  2. While probing an ISO, unpack_initramfs.sh extracts its initramfs with BusyBox 1.36.1 `cpio -i -d`, which doesn't strip `../`, so a `../../bin/lock_chip.sh` entry replaces the live /bin/lock_chip.sh.
  3. kexec-iso-init.sh doesn't check CONFIG_RESTRICTED_BOOT=y, so it still offers to boot an unsigned ISO behind the "UNSIGNED ISO WARNING" prompt.
- Cause permalink (one): https://github.com/linuxboot/heads/blob/159aefd6c561caef8d6bfe70affdc12f64f48aac/initrd/bin/kexec-parse-boot.sh#L119-L123 (the eval is still there on master 159aefd; kexec-iso-init.sh still has no CONFIG_RESTRICTED_BOOT check and unpack_initramfs.sh no `..` check; these files are unchanged since August).
- Steps a maintainer can follow (exactly what the test used): 1. In a folder `usb/`, put a kernel at boot/vmlinuz and this boot/grub/grub.cfg:
  menuentry 'Normal OS Entry' {
      linux /boot/vmlinuz console=ttyS0 ro
  }
  menuentry 'Crafted USB $(id>/tmp/pwn_gui_usb_title;tpm2_getcap properties-variable>/tmp/pwn_gui_tpm2)' {
      linux /boot/vmlinuz console=ttyS0 $(id>/tmp/pwn_gui_usb_append) ro
  }
  then `truncate -s 16M usb.img && mkfs.ext4 -q -F -L HEADS_USB_TEST -d usb usb.img`. 2. Boot the qemu-coreboot-fbwhiptail-tpm2 ROM in QEMU with that disk as USB storage and select "Boot from USB". 3. In the recovery shell, run `cat /tmp/pwn_gui_usb_title`.
- Expected: the file doesn't exist; the title is shown as text.
- Actual: `uid=0(root) gid=0(root)`.
- The only fold is a bold `<details><summary><strong>Testing and verification</strong></summary>` fold at the end. Inside it: one sentence on where it ran (QEMU, the ROM and swtpm versions above; not physical boards), the decisive lines below in a code block, the screenshot pair if used, and the proof page link. Our reference patches are not the fix, so mention their results in one sentence at most.
- Results per case (stock ROM vs our reference patches): USB grub.cfg title: runs as root on stock, shown literally with the patches. Renamed signed ISO `Qubes$(id>pwn_iso_marker).iso`: gpgv.sh passes on both; stock runs the command as root, patched passes the name to `kexec -d -l` without eval. ISO initramfs with `../../bin/lock_chip.sh`: stock overwrites /bin/lock_chip.sh (sha256 f95488c0... before, 4ccd10db... after), patched refuses (UNPACK_RC=1). Unsigned ISO with CONFIG_RESTRICTED_BOOT=y: stock shows the UNSIGNED ISO WARNING prompt, patched
  exits with "Unsigned ISO boot not allowed with Restricted Boot.". A normal signed ISO boots Linux 6.1.8-Heads on both.
- Decisive lines for one fold (QEMU serial console, stock ROM ca3541e7):
  cat /tmp/pwn_gui_usb_title       -> uid=0(root) gid=0(root)
  cat /tmp/pwn_iso_marker          -> uid=0(root) gid=0(root)    (gpgv.sh exit 0)
  sha256sum /bin/lock_chip.sh      -> f95488c0... before, 4ccd10db... after (the file from the ISO initramfs)
  kexec-iso-init.sh (RESTRICTED=y) -> whiptail --title UNSIGNED ISO WARNING (STILL_RUNNING_AT_PROMPT=yes)
- Screenshot pair (optional, the one example if used; both 1024x768 QEMU framebuffer, the same USB menu; on stock the `$(...)` in entry 2 already ran so it is gone from the title, the patched ROM shows it as text):
  stock: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-stock/heads-stock-02-usb-scan.png
  patched: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/heads-e2e/gui-usb-patched/heads-patched-02-usb-scan.png
- Fix: draft PR #2295 by the maintainer (still a draft, open). Our two tested patches (anonymous, no Signed-off-by) are on the proof page as a reference only; #2295 replaces them, so the body has no patch section and doesn't link the patch files.
- Workaround: until #2295 is merged, don't select "Boot from USB" or boot an ISO from media you don't trust, and check ISO file names for shell characters before booting them.
- Affected: master 159aefd (15 Dec 2026) and earlier; tested on ca3541e7 (Heads-v0.2.1-3340-gca3541e).
- Not tested: physical SPI-flash boards, hardware TPM chips and USB security tokens (HOTP, GPG smartcard key backup).
- Proof page (build logs, ROM SHA-256 sums, QEMU harnesses, serial logs, screenshots, the patches): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/60b85d4f914bf9e93cdc08725b8cc08bc005cf7d/proofs/linuxboot__heads__2280/README.md
- Disclosure sentence (last line, true): "Written with AI assistance: the AI found the bugs, ran the QEMU tests and wrote this text. No person re-ran the steps by hand."
