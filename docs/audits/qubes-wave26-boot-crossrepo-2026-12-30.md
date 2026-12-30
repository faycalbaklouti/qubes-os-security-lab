# Audit update 30 December 2026: Wave 26, Heads boot chain, SecureDrop and cross-repository RPC

We read nine repositories on 30 December 2026 and found no Qubes security bulletin. All 32 defensive patches sit in three tracker-only bundles. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in `linuxboot/heads`. The boot menu scan runs `eval` on text from boot configs, and a directory like `/boot/kexec_x` is in no signed or hashed list. Someone who can write to the disk plants a config there, and a menu title such as `$(command)` then runs as root in the initramfs on a normal boot. The signature still verifies and the owner key is not needed. The harness shows both halves.

| Bundle | Repositories | Patches | Commit |
|---|---:|---:|---|
| [qubes-defensive-heads-measured-boot-initrd-20261230](../../proofs/qubes-defensive-heads-measured-boot-initrd-20261230) | 1 | 8 | `dbc00d41eab1` |
| [qubes-defensive-securedrop-qtunnel-vm-hardening-20261230](../../proofs/qubes-defensive-securedrop-qtunnel-vm-hardening-20261230) | 4 | 12 | `ad9f94a49dbe` |
| [qubes-defensive-crossrepo-policy-rpc-features-20261230](../../proofs/qubes-defensive-crossrepo-policy-rpc-features-20261230) | 4 | 12 | `1082070f9ee0` |

The last bundle has 6 fixes and 6 separate test commits. The other two have one commit per patch and no test file in the target repository.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every patch stays in our tracker. None of the bugs meets the bar for `QubesOS/qubes-issues`, which only gets verified security impact on shipped Qubes OS.

- **Heads** is firmware for a different boot chain. It is not part of a default Qubes OS install, and every chain starts with an attacker who already writes to the boot disk or to a signed ISO folder.
- **The `QubesOS/*` composition bugs** all need a precondition that default users do not meet. Two need a compromised NetVM, a compromised USB qube or a Linux standalone qube that sends crafted `qubes.FeaturesRequest` data. One needs an administrator to save Global Config settings before Whonix exists. None breaks isolation between qubes on a default install, and the `os` feature fix limits what a Linux qube can change on itself.
- **SecureDrop and Qubes-tunnel** need a malicious vault listing, a hostile VPN server or a local file that a normal user cannot place. Qubes-tunnel and Qubes-VM-hardening are community tools, and SecureDrop Workstation is a separate product.

## Track 1: Heads measured boot

One repository, `linuxboot/heads`, with 8 patches. Each patch fixes one problem in the scripts that run in the initramfs before the OS starts.

| Patch | What breaks | Fix |
|---|---|---|
| 1 | `kexec_hashes.txt` and `kexec_tree.txt` skip every path that starts with `./kexec`, so `/boot/kexec_x` and its files are in no manifest. `kexec.sig` signs only the top-level `kexec*.txt` files. | Skip only top-level `kexec*` entries in `print_tree`, `kexec-sign-config.sh` and `oem-factory-reset.sh`. |
| 2 | `kexec-parse-boot.sh` and `kexec-parse-bls.sh` run `eval` on menu titles, kernel lines, append lines and `kernelopts` from `grubenv`. | Remove GRUB variable references with `sed` in one function and treat the rest as data. |
| 3 | `kexec-boot.sh` builds one command string and runs it with `eval`, so `$(command)` in a kernel parameter or in the directory of a signed ISO runs before the TPM is finalized and the flash is locked. | Keep the arguments in the positional parameters and run `kexec` on them. |
| 4 | A forced boot (`kexec-select-boot.sh -f`) hands over to the OS kernel with PCR4 not extended, so that kernel can unseal the TOTP and HOTP secret. | Extend PCR4 before the forced boot, also with a Disk Unlock Key. |
| 5 | With `CONFIG_RESTRICTED_BOOT=y`, an ISO without `.sig` or `.asc` still gets a prompt to boot it unsigned. | Die before the prompt. |
| 6 | With `CONFIG_RESTRICTED_BOOT=y`, the `e` option still opens `vi` as root, which can change the kernel command line and overwrite initramfs files with `:w!`. | Refuse to edit. |
| 7 | `root-hashes-gui.sh` skips every file with `kexec` in its name in `bin boot lib sbin usr`, such as `/sbin/kexec`. | Skip only top-level `kexec*` paths in `boot`. |
| 8 | `initrd/mount-boot.sh` checks the signature with `gpg --verify` and then cuts commands out of the file with `awk`, so text before the signed block runs as root. | Require a valid signature from the trusted keyring first, then run only the text that `gpg --decrypt` writes. |

These lines show the third harness.

```
before:
FAIL the append value ran as a command
FAIL the iso_path value ran as a command
after:
PASS the append value did not run
PASS the iso_path value did not run
```

Patch 4 touches only the forced boot. The report `linuxboot/heads#2295` covers `usb-autoboot.sh`, which no patch here touches.

We left four things out on purpose:

- The BusyBox `cpio` path traversal in the initramfs unpacker.
- The missing `kexec.sig` check, which first-boot flows use.
- The `eval` on the two ISO parameter files.
- The missing PCR4 extend in `basic-autoboot.sh`.

## Track 2: SecureDrop and Qubes-tunnel

Four repositories with 12 patches. The audit made 14 reports, and 9 led to a patch.

| Repository | What goes wrong | Fix | Patches |
|---|---|---|---:|
| `freedomofpress/securedrop-workstation` | A vault that lists `../../.bashrc` makes `copy_admin_config()` write outside the staging directory of `sd-admin`. A key whose user ID has six spaces and the configured fingerprint passes the fingerprint check. | Refuse names with a slash, `.` and `..`. Read `gpg2 --with-colons` output and compare after the `sec` record. | 2 |
| `freedomofpress/securedrop-client` | The export code runs `mimetype` without `-M`, so `x.pdf` with other content reaches CUPS unconverted. A volume label with " at " cuts the mount point. `_close_volume()` returns `/dev//dev/sda1`. The start-vm command writes `ERROR_GENERIC` without a status. The log saver raises while it unpacks dict keys. `X-Request-ID` in another case passes unchecked. The proxy logs the method before it parses it. | Pass `-M`, match the device up to the first space, return the device name as it is, write a status only when there is one, loop over values, compare header names without case, parse before logging. | 7 |
| `Tasket/Qubes-tunnel` | A VPN server can push a `dhcp-option DNS` value that `qtunnel-connect` splits without quoting, so globs and text reach iptables and sed. The provider config filter misses `--up` and the options `route-up`, `route-pre-down`, `ipchange`, `iproute`, `tls-verify` and `plugin`. | Split with `read` and keep only a dotted quad. Match an optional `--` and add the names. | 2 |
| `Tasket/Qubes-VM-hardening` | With `vm-boot-protect-root`, `chattr -R -i` on `/rw/config` and other private paths runs before `/rw` exists, so an immutable directory stays and `mv` fails silently. | Clear the flag below the temporary mount point and divert the start when a directory is still in place. | 1 |

The worst case is the DNS option.

```
before:
info: DNS servers written for the firewall: '192.0.2.1,$(false) 198.51.100.1/e glob-victim-1 203.0.113.53  '
after:
info: DNS servers written for the firewall: '203.0.113.53  '
```

Five reports have no patch. They need a design decision or the app toolchain.

- The firewall of Qubes-tunnel on R4.2 and R4.3 needs a port to nftables.
- The immutable home rename changes how the tool protects the home folder.
- The outer decryption check and the resumed download live in the client app.
- The submission key export to USB shows no boundary in a default qube.

The obsolete repositories securedrop-export, securedrop-log and securedrop-proxy now live in `securedrop-client`, so their fixes are in its patches. The merged pull request `securedrop-workstation#2071` fixed spaces in the USB folder path. No patch here touches that code.

## Track 3: Cross-repository RPC and policy

Four repositories with 12 commits, 6 fixes and 6 tests. Each fix is a small series where one component trusts data that another component lets the wrong qube set.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-gui-daemon` | Detaching the microphone asks the net qube of the audio qube whether `qubes.AudioInputDisable` exists. The net qube can claim it through `qubes.FeaturesRequest`, so the detach fails and the microphone stays attached. | Ask the template of the audio qube. | 2 |
| `QubesOS/qubes-desktop-linux-manager` | Saving update settings in Global Config before Whonix is installed writes only a `@type:TemplateVM` rule, so Whonix templates installed later update through `sys-net`. | Always save the `@tag:whonix-updatevm` rule. Without Whonix it points at `sys-whonix`, like the default policy. | 2 |
| `QubesOS/qubes-core-admin` | A `boot-mode.default-user.<mode>` feature is not checked, so `-k`, `user:cmd` or `$(id)` get in. Two modes with the same user drop a whole set of boot modes. A Linux standalone qube can send `os=Windows` and `qrexec=1` and switch to Windows defaults. | Check the user with the rules of `default_user`, compare only boot mode names, keep the `os` feature once it is set. | 6 |
| `QubesOS/qubes-app-linux-usb-proxy` | `device-get:usb` does not check the port name. A short name such as `1` matches the device `1-1`, and a name with an uppercase letter ends up in a runtime policy file name that makes qrexec refuse every call. | Check the name with `usb_device_re` and look up the name followed by a slash. | 2 |

Five harnesses load the real code of every repository involved.

| Harness | Before | After |
|---|---|---|
| `h01_mic_supported_rpc.py` | detach calls the missing service | detach switches the microphone off in QubesDB |
| `h02_global_config_updates.py` | Whonix templates resolve to `sys-net` | they resolve to `sys-whonix` |
| `h04_boot_mode_default_user.py` | bad users are stored, shared users drop all boot modes | bad users are refused, shared users work |
| `h06_usb_port_name.py` | port `1-A` is found and qrexec refuses its policy directory | nothing is found and qrexec keeps working |
| `h07_windows_os_feature.py` | a Linux qube gets the Windows defaults | its features stay as they were |

The `qubes-core-admin` commits form two series. Commits 1 to 4 cover the boot mode, and commits 5 to 6 cover the notify-tools feature.

Open reports already cover related work, so we left it alone:

- Whonix and Kicksecure tag order: `qubes-issues#11418` and `qubes-core-admin#1041`.
- Paranoid restore features: `qubes-issues#11412` and two pull requests.
- USB attachment listing: `qubes-app-linux-usb-proxy#65` and `#66`.
- Feature count limits: `qubes-core-admin#1023`.
- Microphone state after an audio qube switch: `qubes-gui-daemon#207`.

Two Global Config findings need a design decision, so they have no patch.

- Global Config rules for opening URLs and files in a qube come before the Whonix policy.
- File copy allow rules match any argument.

## Defensive bundles

Each patch fixes one defect, and none of these repositories has a test for these problems. Each bundle has harnesses that run the real scripts and code with stand-ins for the system around them. Every check fails on the base commit and passes with the patches.

| Repository | Base commit | Final tree | Patches or commits |
|---|---|---|---:|
| `linuxboot/heads` | `7f649a4b5585` | `cbcb3e0b7a9a` | 8 |
| `securedrop-workstation` | `b90226bb3940` | `c9b76189b5e6` | 2 |
| `securedrop-client` | `72630be6f5c6` | `f934a158d251` | 7 |
| `Qubes-tunnel` | `76063119330e` | `e5b048ff62b8` | 2 |
| `Qubes-VM-hardening` | `b85fac02828c` | `42a49027d4ae` | 1 |
| `qubes-gui-daemon` | `04fa479dd3b6` | `b6f875abced2` | 2 |
| `qubes-desktop-linux-manager` | `29328b587ebc` | `2d8eb542ca14` | 2 |
| `qubes-core-admin` | `8e45f31d198d` | `d7e33aebe0e2` | 6 |
| `qubes-app-linux-usb-proxy` | `7c09f19ec505` | `3517f1e4f4ba` | 2 |

## What changes for users

- Heads: a directory below `/boot` that starts with `kexec` and holds files makes the tamper check fail until the owner signs the boot folder again.
- Heads with `CONFIG_ROOT_CHECK_AT_BOOT=y`: the first check after the update reports `/sbin/kexec` and similar files as new and offers to update the hashes.
- Heads with `CONFIG_RESTRICTED_BOOT=y`: the `e` option prints a warning, and an unsigned ISO ends the boot attempt.
- A forced Heads boot extends PCR4, so a Disk Unlock Key no longer unseals in that OS.
- SecureDrop: a vault listing a file name with a slash makes the import stop with an error, and a configured subkey fingerprint no longer passes.
- Qubes-tunnel: a pushed DNS address that is not IPv4 gets no DNS rule, and a config line that starts with `--up` or the new option names is dropped.
- Global Config always saves the Whonix update proxy rule.
- A Linux qube can no longer switch itself to the Windows defaults.

None of the patches carries a `Signed-off-by` line or a GPG signature, so a person has to add both and review them first.

## Not checked

All checks ran on one Linux host, not on Qubes OS. No Heads image was built, no firmware was flashed, and no real TPM or smartcard was used. The TPM tool, `kexec`, mount and `whiptail` are stubs. The `mimetype` check uses a stand-in because `File::MimeInfo` is missing, and the udisksctl line is canned. No OpenVPN ran for Qubes-tunnel, and no Qubes VM booted for Qubes-VM-hardening. In the cross-repository bundle I did not run `qrexec-client`, and the shell in `qubes.GetAppmenus` is read from the script. No unit tests were added to the Heads, SecureDrop or Qubes-tunnel repositories.

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery, Heads and cross-repository RPC | Gemini 4 Neon |
| Discovery, SecureDrop and Qubes-tunnel | Gemini 4 Carbon |
| Cross-family review, SecureDrop and Qubes-tunnel | Gemini 4 Neon |
| Cross-family review, Heads and cross-repository RPC | Gemini 4 Carbon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |
| Cross-family review of this report | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found bugs, Claude Sonnet 5.5 wrote patches and report, Neon reviewed it.
