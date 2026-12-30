# Defensive fixes for the Heads boot chain

This directory has 8 patches for linuxboot/heads, one commit each. They fix 8 problems that a code audit found in the scripts that run in the Heads initramfs before the OS starts. None of it has been sent upstream. Heads has no test suite that runs on a host, so the directory `harnesses/` has programs that run the real scripts. For every patch the checks fail on the base commit and pass with the patches.

The worst problem is a chain of two. The boot menu scan runs `eval` on text from the boot configs. A config in `/boot/kexec_x` is in no signed or hashed list. Someone who can write to the disk plants one there. A menu title like `$(command)` then runs as root in the initramfs on a normal boot. The signature still verifies and the owner key is not needed. The harness shows both halves.

## What each patch fixes

| Patch | What breaks | Fix |
|---|---|---|
| 1 | `kexec_hashes.txt` and `kexec_tree.txt` skip every path that starts with `./kexec`, so a directory like `/boot/kexec_x` and its files are in no manifest. `kexec.sig` signs only the top-level `kexec*.txt` files | Skip only top-level `kexec*` entries in `print_tree`, `kexec-sign-config.sh` and `oem-factory-reset.sh` |
| 2 | `kexec-parse-boot.sh` and `kexec-parse-bls.sh` run `eval` on menu titles, kernel lines, append lines and `kernelopts` from `grubenv` to drop GRUB variables | Remove the variable references with `sed` in one function and leave the rest as data |
| 3 | `kexec-boot.sh` builds one command string and runs it with `eval`, so a `$(command)` in a kernel parameter or in the directory name of a signed ISO runs before the TPM is finalized and the flash is locked | Keep the arguments in the positional parameters and run `kexec` on them |
| 4 | A forced boot (`kexec-select-boot.sh -f`) hands over to the OS kernel with PCR4 not extended, so that kernel can unseal the TOTP and HOTP secret | Extend PCR4 before the forced boot, also with a Disk Unlock Key |
| 5 | With `CONFIG_RESTRICTED_BOOT=y`, an ISO file without `.sig` or `.asc` still gets the prompt to boot it unsigned | Die before the prompt |
| 6 | With `CONFIG_RESTRICTED_BOOT=y`, the `e` option of the boot confirmation still opens `vi` as root, which can change the kernel command line and overwrite initramfs files with `:w!` | Refuse to edit |
| 7 | `root-hashes-gui.sh` skips every file with `kexec` in its name in `bin boot lib sbin usr`, such as `/sbin/kexec` | Skip only top-level `kexec*` paths in `boot` |
| 8 | `initrd/mount-boot.sh` checks the signature with `gpg --verify` and then cuts the commands out of the file with `awk`, so text before the signed block runs as root | Require a valid signature from the trusted keyring first, then let `gpg --decrypt` write the signed text and run only that |

## Checks

Run `REPOS_ROOT=/path/to/repos ./verify.sh` as root. It needs a checkout of linuxboot/heads in the folder `heads` below that path. The script applies every patch with `git am` on the base commit. It checks the tree hash of `trees.json`, the one author and the absence of trailers. It also checks that every changed script still parses after each commit, with bash, and with dash and BusyBox ash when they parsed it before. Then it runs each harness on the base commit and on the patched tree. `verification.log` has the output of one run.

Each harness runs in a private mount namespace that looks like the initramfs. The scripts load the functions files of the checkout. The temporary, boot and etc folders are private copies. The BusyBox 1.36.1 applets come first in the search path. Only the hardware is replaced by stubs: the smartcard prompt, the TPM tool, kexec, mount and whiptail.

| Harness | Real script that runs | Patch | Checks | Failed before | Failed after |
|---|---|---|---|---|---|
| `h01_manifest.sh` | `kexec-sign-config.sh`, `check_config`, `verify_checksums` | 1 | 4 | 1 | 0 |
| `h02_parse_eval.sh` | `kexec-parse-boot.sh`, `kexec-parse-bls.sh`, `strip_grub_variables` | 2 | 8 | 6 | 0 |
| `h03_kexec_boot_eval.sh` | `kexec-boot.sh` | 3 | 9 | 6 | 0 |
| `h04_force_boot_pcr4.sh` | `kexec-select-boot.sh`, `kexec-boot.sh` | 4 | 3 | 2 | 0 |
| `h05_restricted_iso.sh` | `kexec-iso-init.sh` | 5 | 3 | 1 | 0 |
| `h06_restricted_edit.sh` | `confirm_menu_option` of `kexec-select-boot.sh` | 6 | 4 | 2 | 0 |
| `h07_root_hashes.sh` | `root-hashes-gui.sh -n` and `-c` | 7 | 4 | 1 | 0 |
| `h08_mount_boot.sh` | `initrd/mount-boot.sh` | 8 | 3 | 1 | 0 |

The checks that pass on both trees cover normal use. A signed boot folder still verifies. A normal entry gives the same kexec arguments. A signed ISO still boots under the restricted mode, and vi still opens without it. An unchanged root still passes, and commands in the signed block still run. A sector with an unsigned OpenPGP literal packet is refused. These are the decisive lines of the first and third harness.

```
before:
FAIL /boot/kexec_x/grub.cfg is not reported, the signed /boot still verifies
FAIL the append value ran as a command
FAIL the iso_path value ran as a command
after:
PASS /boot/kexec_x/grub.cfg is reported as a change
PASS the append value did not run
PASS the iso_path value did not run
```

## Earlier work and overlap

linuxboot/heads#2295 reports that the Basic local boot with `CONFIG_BASIC_USB_AUTOBOOT=y` does not extend PCR4 with `usb` before it checks USB storage. No patch here touches `usb-autoboot.sh`. `basic-autoboot.sh` also boots without a PCR4 extend. It sits next to that report, and the Basic mode has no TOTP or HOTP secret in the TPM. So patch 4 changes only the forced boot.

## What changes for users

- A directory below the boot folder that starts with kexec and holds files makes the tamper check fail until the owner signs the boot folder again.
- With `CONFIG_ROOT_CHECK_AT_BOOT=y`, the root hash list now has `/sbin/kexec` and similar files. The first check after the update reports them as new files and offers to update the hashes.
- With `CONFIG_RESTRICTED_BOOT=y`, the `e` option prints a warning and an unsigned ISO ends the boot attempt.
- A forced boot extends PCR4, so a Disk Unlock Key no longer unseals in that OS.
- A kernel path with a space in it now reaches `kexec` as one argument.

## Left out on purpose

- The BusyBox cpio in the initramfs unpacker follows `../` in archive paths. A check before the extraction needs a second copy of the decompressed initramfs in RAM, and a `chroot` needs a copy of BusyBox in the target folder. The maintainers should pick one.
- `check_config` returns without error when `kexec.sig` is missing. The first-boot and upgrade flows use that on purpose, so failing there is a design change.
- `kexec-iso-init.sh` still runs eval on the two ISO parameter files. Those files must carry the signature of the owner, and removing eval there would stop variables in files that users wrote.
- `basic-autoboot.sh` has no PCR4 extend, see the overlap above.

## Not checked

The checks ran on one Linux host with bash 5.2, BusyBox 1.36.1 and GnuPG 2.4. No Heads image was built, no firmware was flashed, no real TPM or smartcard was used, and nothing ran on Qubes. The TPM tool, kexec, mount and whiptail are stubs, so the harness shows which calls happen and in what order, not what a TPM does with them. The commits have no `Signed-off-by` line and no GPG signature, and the Heads contribution rules ask for both, so the owner has to add them before a pull request.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems | Gemini 4 Neon |
| Patches, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review of the patches, harnesses and this page | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the problems, Claude Sonnet 5.5 wrote the fixes and page, Gemini 4 Carbon reviewed them.
