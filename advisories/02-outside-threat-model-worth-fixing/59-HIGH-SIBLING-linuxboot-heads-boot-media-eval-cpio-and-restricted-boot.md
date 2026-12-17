# Heads firmware (`linuxboot/heads`): boot media can run shell commands as root inside Heads, overwrite Heads' own scripts, and boot unsigned ISOs in Restricted Boot

> **Upstream (checked 17 December 2026):** [`linuxboot/heads#2280`](https://github.com/linuxboot/heads/issues/2280) (open, issue only; heads requires a real-name DCO sign-off for PRs). On 15 December 2026 the Heads maintainer Thierry Laurion opened his own fix series for it as the draft pull request [`linuxboot/heads#2295`](https://github.com/linuxboot/heads/pull/2295), which is set to close #2280. It has no review yet and is not merged.

If you boot a USB stick or an ISO file through Heads, a crafted boot config on that media, or a validly signed ISO that someone renamed, can run shell commands as root inside Heads before it locks the SPI flash and the TPM platform hierarchy. A crafted initramfs inside an ISO can also overwrite Heads' own scripts while Heads checks the ISO, and "Restricted Boot" still offers to boot unsigned ISOs.

Heads is the coreboot/LinuxBoot firmware many Qubes users run on supported laptops. It is not part of Qubes OS, so this is not a Qubes security bulletin. The attacker is whoever controls the boot media or can rename files on it.

| | |
|---|---|
| **Classification** | Folder `02` (sibling firmware project, not Qubes code). Rated HIGH for Heads users who boot external media. |
| **Affected versions** | `linuxboot/heads` `master` up to `b03f445903af` (checked 11 December 2026). |
| **How it was proven** | Real Heads scripts run against a freshly built Heads BusyBox 1.36.1 (`config/busybox.config`), in three shells: `bash` with GNU tools, `bash` with Heads BusyBox applets, and Heads BusyBox `ash`. A 12-case adversarial suite fails 9 or 10 cases on upstream and passes 12 of 12 on the fixed tree in all three shells. Not flashed to a board or booted in QEMU. |
| **Verified fix** | [`01-linuxboot-heads-0001-no-eval-untrusted-boot-config-v2.patch`](../../patches/verified/ecosystem-xenstored-20261211/01-linuxboot-heads-0001-no-eval-untrusted-boot-config-v2.patch) and [`02-linuxboot-heads-0002-cpio-traversal-and-restricted-iso.patch`](../../patches/verified/ecosystem-xenstored-20261211/02-linuxboot-heads-0002-cpio-traversal-and-restricted-iso.patch), applied in that order on `b03f445903af`. Corrected 12 Dec: filed upstream as issue [`linuxboot/heads#2280`](https://github.com/linuxboot/heads/issues/2280) with both patches linked (no PR, because Heads requires a real-name sign-off). |

## What goes wrong

Heads builds its boot menu by parsing `grub.cfg`, `isolinux.cfg` and BLS entries from the media. Three kinds of input reach the shell.

| # | Where | What an attacker controls | Effect |
|---|---|---|---|
| 1 | `kexec-parse-boot.sh` and `kexec-parse-bls.sh` run every entry through `eval "echo \"$entry\""` | Menu titles, kernel paths and kernel lines on a USB stick or inside an ISO | `$(...)` or backticks run as root while the menu is built |
| 2 | `kexec-boot.sh` runs the final command with `eval "$kexeccmd"`, and `_build_final_cmdline()` pastes the ISO name into an unescaped `sed s|...|...|` | The file name of a signed ISO. The detached signature covers the file contents, not its name. | `x$(cmd).iso` runs `cmd`. A name with `|e;...` uses GNU `sed`'s `e` flag on builds without BusyBox, or aborts BusyBox `sed`. |
| 3 | `kexec-parse-bls.sh` pastes `default_kernelopts` from `grub.cfg` into `sed s@...@...@` | `set default_kernelopts=...` in `grub.cfg` | Same `sed` injection |
| 4 | `unpack_initramfs.sh` extracts the ISO's initramfs with BusyBox `cpio -i -d` during "Verify ISO compatibility" | The ISO's initramfs | BusyBox 1.36.1 `cpio` does not strip `../`. With its default "extract if newer" rule and Heads' files dated 1970, an entry such as `../../bin/kexec-select-boot.sh` replaces the live Heads script. Hard-link entries hide it from `cpio -t`. |
| 5 | `kexec-iso-init.sh` never checks `CONFIG_RESTRICTED_BOOT` | An unsigned ISO | Restricted Boot still asks "Boot unsigned?" and boots it if you answer yes, although `doc/architecture.md` says it should refuse |

Code that runs at points 1 to 3 runs before `lock_chip.sh` and before `tpmr.sh kexec_finalize`. On boards that rely on `CONFIG_FINALIZE_PLATFORM_LOCKING=y` instead of hardware write protection, it can still write the SPI flash. When `CONFIG_HAVE_GPG_KEY_BACKUP=y`, the GPG User PIN is still cached in `/tmp/secret/gpg_pin` and the smartcard is still inserted. TPM-sealed secrets (TOTP/HOTP and the disk unlock key) are not exposed on the normal "Boot from USB" path, because `usb-init.sh` extends PCR 4 with `usb` first.

## Who is affected

You are affected if your Heads build is at or before `b03f445903af` and you boot external media through Heads ("Boot from USB", ISO boot). Three non-default setups also parse untrusted configs without that step:

- `CONFIG_BASIC=y`, which parses `/boot/grub.cfg` on every boot without a signature.
- `CONFIG_BASIC_USB_AUTOBOOT=y`, which parses any attached USB stick at boot, without extending PCR 4 first.
- `CONFIG_BOOTSCRIPT=/bin/generic-init.sh`, where deleting `/boot/kexec.sig` and `/boot/kexec*.txt` makes Heads parse a tampered `/boot/grub.cfg`.

If you only boot your signed internal `/boot` in Normal or Restricted mode, and never boot external media through Heads, you are not exposed.

## Am I affected?

In a checkout of the Heads source your ROM was built from:

```sh
grep -n 'eval "echo' initrd/bin/kexec-parse-boot.sh initrd/bin/kexec-parse-bls.sh
grep -n 'eval "$kexeccmd"' initrd/bin/kexec-boot.sh
grep -c RESTRICTED_BOOT initrd/bin/kexec-iso-init.sh
```

On an affected tree the first two commands print matching lines and the third prints `0`.

## Workaround

Until you run a fixed build, don't boot USB sticks or ISO files you didn't prepare yourself. Before booting an ISO through Heads, check that its file name contains only letters, digits, `.`, `-` and `_`. In Restricted Boot, answer "No" when Heads asks whether to boot an unsigned ISO.

## Fix

Patch `0001` removes every `eval` and `sed` substitution of untrusted text. Unresolved GRUB variables are blanked by a new `strip_boot_entry_vars()`, `kexec-boot.sh` builds the `kexec` arguments with POSIX `set --`, `xargs` is replaced (it stripped quotes from arguments such as `acpi_osi="!Windows 2020"` and failed on an apostrophe in a file name), and line splitting is quoted so `*` is never globbed. Patch `0002` adds a BusyBox patch that strips `../` in `cpio`, adds a raw-header `..` check in `unpack_initramfs.sh` for unpatched BusyBox, and makes Restricted Boot refuse unsigned ISOs.

An earlier version of this fix was rejected in review. It used a `bash` array, which breaks BusyBox `ash` builds (`CONFIG_BASH=n`), and it missed items 3 to 5 above.

## Verify after patching

```sh
grep -n 'eval "echo' initrd/bin/kexec-parse-boot.sh initrd/bin/kexec-parse-bls.sh   # expect no output
grep -n 'eval "$kexeccmd"' initrd/bin/kexec-boot.sh                                  # expect no output
busybox sh -n initrd/bin/kexec-boot.sh && echo syntax-ok                              # expect syntax-ok
```

## What was tested and what wasn't

| Evidence | Result |
|---|---|
| 12-case adversarial suite, upstream `b03f445903af` | 10 failures (`bash`), 10 (`bash` + BusyBox), 9 (`ash`) |
| Same suite, patched tree | 0 failures in all three shells, also against an unpatched BusyBox `cpio` |
| Parser output and `kexec` argv for 13 real entries (6 from the Qubes R4.3.2 installer ISO, installed Qubes R4.3 Xen, Memtest86+, Ubuntu ISO, `isolinux`, Fedora BLS) | Byte-identical before and after, in `bash` and `ash` |
| Upstream `tests/iso-test/iso-boot-test.sh` on the Qubes R4.3.2 ISO | 49 of 49 pass |

Not tested: a coreboot + Heads ROM flashed to hardware or booted in QEMU, real SPI flash writes, and the TPM. The injection itself was shown in the script harness, not on a board.
