# Heads firmware (`linuxboot/heads`): boot media can run shell commands as root inside Heads, overwrite Heads' own scripts, and boot unsigned ISOs in Restricted Boot

If you boot a USB stick or an ISO file through Heads, a crafted boot configuration on that media can run shell commands as root inside Heads. So can a validly signed ISO that someone renamed. This happens before Heads locks the SPI flash and the TPM platform hierarchy. A crafted initramfs inside an ISO can also overwrite Heads' own scripts while Heads checks the ISO, and "Restricted Boot" still offers to boot unsigned ISOs. Until you run a fixed build, boot only media you prepared yourself.

This is a security bug for users of Heads, the coreboot and LinuxBoot firmware that many Qubes users run on supported laptops. The attacker is whoever controls the boot media, or can rename files on it. They get root inside the firmware before it locks itself, which on boards without hardware write protection means they can still write the SPI flash. It needs a Heads build at or before `b03f445903af` and booting external media through it. It was shown with the real Heads scripts and a freshly built Heads BusyBox in a script harness, not on a board. Heads is outside Qubes OS, so it gets no Qubes security bulletin, and its page belongs in this folder.

| Status | 18 December 2026 |
|---|---|
| Rating | HIGH on this tracker's scale for Heads users who boot external media |
| Affected | `linuxboot/heads` `master` up to `b03f445903af`, checked on 11 December 2026 |
| Shown by | The real Heads scripts against a freshly built Heads BusyBox 1.36.1, in three shells. Not flashed to a board or booted in QEMU. |
| Fix | Two patches in this repository; the maintainer is writing his own fix |
| Upstream | Issue [`linuxboot/heads#2280`][h2280], and the maintainer's draft pull request [`#2295`][h2295] ([details](#fix)) |
| Workaround | Boot only media you prepared yourself ([details](#workaround)) |

## What goes wrong

Heads builds its boot menu by parsing `grub.cfg`, `isolinux.cfg` and BLS entries from the media. Five kinds of input reach the shell or the firmware:

1. `kexec-parse-boot.sh` and `kexec-parse-bls.sh` run every entry through `eval "echo \"$entry\""`. Whoever controls the menu titles, kernel paths and kernel lines on a USB stick or inside an ISO can make `$(...)` or backticks run as root while the menu is built.
2. `kexec-boot.sh` runs the final command with `eval "$kexeccmd"`, and `_build_final_cmdline()` pastes the name of the ISO into an unescaped `sed s|...|...|`. The detached signature of an ISO covers the file contents, not its name. So the name `x$(cmd).iso` runs `cmd`. A name with `|e;...` uses the `e` flag of GNU `sed` on builds without BusyBox, or aborts BusyBox `sed`.
3. `kexec-parse-bls.sh` pastes `default_kernelopts` from `grub.cfg` into `sed s@...@...@`, so `set default_kernelopts=...` in `grub.cfg` gives the same `sed` injection.
4. `unpack_initramfs.sh` extracts the initramfs of the ISO with BusyBox `cpio -i -d` during "Verify ISO compatibility". BusyBox 1.36.1 `cpio` doesn't strip `../`. With its default "extract if newer" rule and Heads' files dated 1970, an entry such as `../../bin/kexec-select-boot.sh` replaces the live Heads script. Hard-link entries hide it from `cpio -t`.
5. `kexec-iso-init.sh` never checks `CONFIG_RESTRICTED_BOOT`. Restricted Boot still asks "Boot unsigned?" for an unsigned ISO and boots it if you answer yes, although `doc/architecture.md` says it should refuse.

Code that runs at points 1 to 3 runs before `lock_chip.sh` and before `tpmr.sh kexec_finalize`. On boards that rely on `CONFIG_FINALIZE_PLATFORM_LOCKING=y` instead of hardware write protection, it can still write the SPI flash. When `CONFIG_HAVE_GPG_KEY_BACKUP=y`, the GPG User PIN is still cached in `/tmp/secret/gpg_pin` and the smartcard is still inserted. The TPM-sealed secrets, TOTP or HOTP and the disk unlock key, aren't exposed on the normal "Boot from USB" path, because `usb-init.sh` extends PCR 4 with `usb` first.

## Who is affected

You are affected if your Heads build is at or before `b03f445903af` and you boot external media through Heads ("Boot from USB", ISO boot). Three non-default setups also parse untrusted configurations without that step:

- `CONFIG_BASIC=y`, which parses `/boot/grub.cfg` on every boot without a signature.
- `CONFIG_BASIC_USB_AUTOBOOT=y`, which parses any attached USB stick at boot, without extending PCR 4 first.
- `CONFIG_BOOTSCRIPT=/bin/generic-init.sh`, where deleting `/boot/kexec.sig` and `/boot/kexec*.txt` makes Heads parse a tampered `/boot/grub.cfg`.

If you only boot your signed internal `/boot` in Normal or Restricted mode, and never boot external media through Heads, you are not exposed.

## Am I affected?

Run this in a checkout of the Heads source your ROM was built from:

```sh
grep -n 'eval "echo' initrd/bin/kexec-parse-boot.sh initrd/bin/kexec-parse-bls.sh
grep -n 'eval "$kexeccmd"' initrd/bin/kexec-boot.sh
grep -c RESTRICTED_BOOT initrd/bin/kexec-iso-init.sh
```

On an affected tree the first two commands print matching lines and the third prints `0`.

## Workaround

Until you run a fixed build, don't boot USB sticks or ISO files you didn't prepare yourself. Before booting an ISO through Heads, check that its file name contains only letters, digits, `.`, `-` and `_`. In Restricted Boot, answer "No" when Heads asks whether to boot an unsigned ISO.

## Fix

Patch `0001` removes every `eval` and `sed` substitution of untrusted text. A new `strip_boot_entry_vars()` blanks unresolved GRUB variables. `kexec-boot.sh` builds the `kexec` arguments with POSIX `set --`. `xargs` is replaced, because it stripped quotes from arguments such as `acpi_osi="!Windows 2020"` and failed on an apostrophe in a file name. Line splitting is quoted, so `*` is never globbed. Patch `0002` adds a BusyBox patch that strips `../` in `cpio`, adds a check for `..` in the raw headers to `unpack_initramfs.sh` for unpatched BusyBox, and makes Restricted Boot refuse unsigned ISOs.

The two patches are [`01-linuxboot-heads-0001-no-eval-untrusted-boot-config-v2.patch`](../../patches/verified/ecosystem-xenstored-20261211/01-linuxboot-heads-0001-no-eval-untrusted-boot-config-v2.patch) and [`02-linuxboot-heads-0002-cpio-traversal-and-restricted-iso.patch`](../../patches/verified/ecosystem-xenstored-20261211/02-linuxboot-heads-0002-cpio-traversal-and-restricted-iso.patch), applied in that order on `b03f445903af`. An earlier version of this fix was rejected in review: it used a `bash` array, which breaks BusyBox `ash` builds (`CONFIG_BASH=n`), and it missed points 3 to 5 above.

The bug is filed upstream as issue [`linuxboot/heads#2280`][h2280], with both patches linked. This audit filed no pull request, because Heads requires a real-name sign-off. On 15 December 2026 the Heads maintainer, Thierry Laurion, opened his own fix series as the draft pull request [`linuxboot/heads#2295`][h2295], which is set to close #2280. On 17 December 2026 it had no review and wasn't merged.

To check a patched tree:

```sh
grep -n 'eval "echo' initrd/bin/kexec-parse-boot.sh initrd/bin/kexec-parse-bls.sh   # expect no output
grep -n 'eval "$kexeccmd"' initrd/bin/kexec-boot.sh                                  # expect no output
busybox sh -n initrd/bin/kexec-boot.sh && echo syntax-ok                              # expect syntax-ok
```

## What was tested and what wasn't

The real Heads scripts ran against a freshly built Heads BusyBox 1.36.1 (`config/busybox.config`), in three shells: `bash` with GNU tools, `bash` with the BusyBox applets of Heads, and BusyBox `ash` of Heads.

| Evidence | Result |
|---|---|
| Adversarial suite of 12 cases, upstream `b03f445903af` | 10 failures (`bash`), 10 (`bash` and BusyBox), 9 (`ash`) |
| Same suite, patched tree | 0 failures in all three shells, also against an unpatched BusyBox `cpio` |
| Parser output and `kexec` arguments for 13 real entries: 6 from the Qubes R4.3.2 installer ISO, the installed Qubes R4.3 Xen, Memtest86+, an Ubuntu ISO, `isolinux` and Fedora BLS | Byte-identical before and after, in `bash` and `ash` |
| The upstream `tests/iso-test/iso-boot-test.sh` on the Qubes R4.3.2 ISO | 49 of 49 pass |

Not tested: a coreboot and Heads ROM flashed to hardware or booted in QEMU, real SPI flash writes, and the TPM. The injection itself was shown in the script harness, not on a board.

[h2280]: https://github.com/linuxboot/heads/issues/2280
[h2295]: https://github.com/linuxboot/heads/pull/2295

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5.
