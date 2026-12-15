# finding-05 (design limit): after a dom0 kernel update, Heads cannot show what changed, and never shows Xen's command line

Status: design limit, described plainly; tracker note. No security boundary is crossed: a compromised dom0 already
owns the system under the Qubes threat model. Heads protects against changes made while the machine is off.

## What was done (stock Heads `ca3541e`, QEMU + swtpm, installed Qubes OS 4.3.2)

1. In dom0, installed `kernel-6.18.66-2.qubes.fc41` + `kernel-modules` (signature-checked RPMs, offline `dnf install`).
   `/boot` gained five new files and a regenerated `grub.cfg`.
2. As a stand-in for malware in dom0, also changed `smt=off` to `smt=on` on all four Xen lines of `grub.cfg`.
3. Rebooted into Heads, Default boot.

## What Heads showed

- "ERROR: Boot Hash Mismatch": `./grub2/grubenv`, `./grub2/grub.cfg`, `(new)` System.map, config, initramfs, symvers,
  vmlinuz for 6.18.66-2. "This could indicate a compromise!" The same list a clean kernel update produces.
- "Investigate discrepancies" -> "Show mismatch details": the same file list. Heads stores hashes, not earlier
  contents, so it cannot say what changed inside `grub.cfg`.
- After "Update checksums now" (card PIN), re-selecting the default entry: the confirmation lists the dom0 kernel,
  initramfs and dom0 command line. Xen's command line is never shown: `parse_option()` in
  `initrd/bin/kexec-select-boot.sh` ignores field 3 (the hypervisor and its options) for `xen` entries.
- Booted: `uname -r` = `6.18.66-2.qubes.fc41.x86_64`, `xl info` `xen_commandline` contains `smt=on`; LUKS opened by
  the TPM Disk Unlock Key (`systemd-cryptsetup attach ... /secret.key`).

## What a compromised dom0 can get signed

Anything under `/boot` that it changes together with a real update: Xen options (here SMT on; the same path works for
other `xen` options in `grub.cfg`), the initramfs, or the kernel. The owner sees the same file list as for a clean
update and re-signs. Small improvement within Heads' design: print the Xen line (field 3) in `confirm_menu_option()`,
so at least the hypervisor options are visible before "make default".
