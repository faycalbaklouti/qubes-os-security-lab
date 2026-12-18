# Whonix Windows installer search-path bug, Kicksecure `tor-control-panel` and `systemcheck` fixes, GRUB, TrenchBoot and TrouSerS bounds bugs, and C QA fixes

The Whonix installer for Windows runs elevated, searches the whole `C:\` drive for `VBoxManage.exe`, and runs the first one it finds as Administrator. On a shared Windows PC, another local user can plant that file and get Administrator when an administrator runs the installer. This affects only Whonix on Windows hosts, not Qubes OS. Run the installer only after installing VirtualBox to its default folder, on a PC where no untrusted user can write to `C:\`.

None of this is a security vulnerability under the Qubes OS threat model. The installer bug is on Windows hosts, outside Qubes. The two Kicksecure fixes stay inside one qube. The four boot-chain bounds bugs were downgraded to LOW in review: pre-launch GRUB is outside the trusted base of DRTM by design, and the TrouSerS crash equals deleting a file. The four C fixes are error-path hygiene. They are still worth fixing: each is code that trusts input it shouldn't, in tools people use around Qubes. One `derivative-maker` security claim was refuted.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for the Windows installer, LOW for the rest |
| Threat model | Outside: a Windows host, inside one qube, or development builds |
| Affected | The upstream `HEAD` of each component on 12 December 2026, listed under [Findings](#findings-most-important-first) |
| Shown by | Cross-builds and unit tests, container runs and sanitizer harnesses. The installer, `tor-control-panel` and `systemcheck` fixes were later tested on Windows 11 and on Qubes-Whonix 18 ([details](#how-it-was-shown)). |
| Fix | Patches `13` to `23` in this repository |
| Upstream | Issues and pull requests for the installer, `systemcheck`, TrenchBoot and GRUB ([details](#fix-and-upstream)) |
| Workaround | See [Workarounds](#workarounds) |

## Am I affected?

For Whonix on Windows: on a PC where other people have accounts, check from an administrator prompt for copies outside the VirtualBox folder:

```bat
where /r C:\ VBoxManage.exe
```

Anything other than `C:\Program Files\Oracle\VirtualBox\VBoxManage.exe` is suspicious.

Qubes users aren't affected by items 1 to 3 in any way that crosses a qube boundary. Items 4 to 7 only matter for TrenchBoot or GRUB development builds and for Anti Evil Maid setups with TPM 1.2. Qubes R4.3.2 ships `grub2-2.06-8.fc41`, which probably shares the GNU loader code, but that wasn't checked.

## Workarounds

Run the Whonix Windows installer only after installing VirtualBox to its default folder, and only on a PC where no untrusted user can write to `C:\`. For `tor-control-panel`, check `/usr/local/etc/torrc.d/40_tor_control_panel.conf` in `sys-whonix` for `ClientTransportPlugin` lines you didn't add. For Anti Evil Maid, keep the boot stick in your possession. These weren't run on the lab systems.

## Findings, most important first

The code audited: `Whonix/Whonix-Installer` `44fea80`, `Kicksecure/tor-control-panel` `1c65cc0`, `Kicksecure/systemcheck` `53be64f`, TrenchBoot `grub` `master` `bd7fe35`, the AEM branch `b3fd590` and `grub-sl-2.12-v16` `3be2ffd`, GNU GRUB `master` `b07cc37`, TrouSerS 0.3.15 (also with the Fedora rawhide patches), `TrenchBoot/landing-zone` (last pushed 2021), Xen `f0afc445` `xenstored` and `QubesOS/qubes-gui-daemon` `4d8c2519`, all `HEAD` on 12 December 2026.

| Item | Component, what breaks, the rating and the patch |
|---|---|
| 1 | `Whonix/Whonix-Installer`. `EnsureExePath()` falls back to `where /r C:\ VBoxManage.exe` and runs the first hit elevated. Bare `cmd.exe` and `msiexec` resolve through the CreateProcess search order, which starts in the folder of the installer itself. `StreamSaveToFile()` swallows write errors, so a failed extract runs a stale file. MEDIUM, Windows hosts only. Patch `13` (v2). |
| 2 | `Kicksecure/tor-control-panel`. `tcp-write-torrc`, which runs as root through privleap, prints validation errors and installs the torrc anyway. The Unicode check passes `--` to `unicode-show`, which treats it as a file and always fails. `ClientTransportPlugin <type> <anything>` is accepted. LOW: `user` on Whonix-Gateway is in `debian-tor` and can already make Tor run a plugin through `SETCONF`. Patch `14` (v2). |
| 3 | `Kicksecure/systemcheck`. `/etc/sudoers.d/systemcheck` still lets `user` read the full journal, `dmesg` and `apparmor-info` without a password, while privleap limits them to the `systemcheck` account. LOW, inside one qube; it only matters where `user` has sudo protected by a password. Patch `15` (v2). |
| 4 | GRUB Multiboot ELF loader, on the TrenchBoot branches and GNU GRUB `master`. `p_filesz` bytes are read into a chunk sized from `p_memsz`. An ELF32 `p_paddr + p_memsz` that wraps overflows the same buffer, even with the first patch. LOW. Patches `16` and `16b` (v2). |
| 5 | TrouSerS `init_disk_cache()`. An SRK record larger than 2048 bytes in `system.data` overflows `srk_blob[2048]` in `tcsd`, which AEM starts as root before unseal. LOW. Patch `17` (v2), not sent: there has been no TrouSerS activity since 2020, and the effect is a crash equal to deleting the file. |
| 6 | `TrenchBoot/landing-zone`. PCR18 is extended with the address of a local pointer (`&tag`) instead of the Multiboot2 information, so command lines are never measured. LOW: unmaintained and not shipped by Qubes. Patch `18` (v2). |
| 7 | TrenchBoot `grub-sl-2.12-v16` `slrt.c`. The TPM 1.2 log format is selected on TPM 2.0 and the other way round, so AMD launches fail. LOW, a functional bug in an unreleased branch. It is already fixed on the maintained `tb-dev` branch of TrenchBoot by `d1abbefce` (18 February 2025); only the frozen `grub-sl-2.12-v16` branch still has it, and #49 now says so. Patch `19` (v2). |
| 8 | Xen `xenstored` live update, `qubes-gui-daemon`. An unchecked `fdopen()`, a `memcpy` from NULL on an append of size zero, a socket leak when `fork()` fails, and a leaked window struct on a rejected create message. Hygiene, with no security impact shown. Patches `20` to `23`, tracker only. |

### Why each first patch was replaced

| Patch | Component and problem in the first version |
|---|---|
| `13` | Whonix-Installer. Broke the Linux build (`Identifier not found "GetSystem32ExePath"`), switched to `%ProgramFiles%`, which is wrong in 32-bit builds, and changed the `cmd` quoting for user names with `&` or `(`. v2 touches 2 files, +25/-33. |
| `14` | tor-control-panel. Correct, but moved an unrelated loop. v2 is +13/-3 instead of +21/-8. |
| `15` | systemcheck. Removed two sudo rules that `helper-scripts` still uses when privleap is unreachable (`onion-time-pre-script`, and `fuser` on the dpkg lock). |
| `16` | GRUB. Checked only `p_filesz > p_memsz`. A second segment that wraps still caused an ASan heap overflow (WRITE of 4096 bytes). |
| `17` | TrouSerS. Correct. v2 is the smaller alternative that adds only the two missing size checks, in the existing style of upstream. |
| `18`, `19` | The same change, exported again with context lines so that `git apply` accepts it. |

The GRUB results came from an ASan harness around the real loader:

| Input | Result |
|---|---|
| A second segment that wraps, all three branches | A heap overflow before and with the first patch, rejected by v2 |
| A valid two-segment ELF with `.bss` | Loads before, with the first patch and with v2 |
| The real Qubes R4.3.2 `xen.gz` (Xen 4.19.5, ELF32) | Loads before and with v2, and has no result for the first patch |

## How it was shown

Whonix-Installer: `lazbuild` cross-builds for Win64 and Linux, plus a unit test of `whonixutils.pas`. `tor-control-panel`: the real validator, `unicode-show` and `tcp-write-torrc` with redirected paths. `systemcheck`: `sudo -n -l` and `visudo -c` in a Debian trixie container. GRUB and TrouSerS: ASan and UBSan harnesses around the real source, a build with the Fedora flags, and the real Qubes R4.3.2 `xen.gz`. C QA: sanitizer regression tests.

Later, three of the fixes were tested in their real environment. The installer pull request ran on Windows 11 in a KVM guest: with `master`, a `VBoxManage.exe` or `cmd.exe` saved in Downloads ran with Administrator rights when the installer was started from there, and with the reworked branch neither ran and Whonix installed and started normally ([proof](../../proofs/Whonix__Whonix-Installer__5__rework/README.md)). The `tor-control-panel` pull request ran on Whonix-Gateway 18 in Qubes OS 4.3.2 ([proof](../../proofs/Kicksecure__tor-control-panel__7/README.md)), and the `systemcheck` pull request on Qubes-Whonix 18 ([proof](../../proofs/Kicksecure__systemcheck__8/README.md)).

Not tested: a TPM 1.2 AEM boot, a DRTM launch on real hardware, and a live dom0 for the C QA fixes. ELF64 wasn't run in the GRUB harness.

## Fix and upstream

The patches [`13`](../../patches/verified/final-completion-20261212/13-whonix-installer-exe-path-and-quoting-v2.diff) to [`23`](../../patches/verified/final-completion-20261212/23-qubes-gui-daemon-create-window-reject-leak.diff) are in [`patches/verified/final-completion-20261212/`](../../patches/verified/final-completion-20261212/README.md). Where review found a problem in the first patch, only `v2` is published.

| Item | Upstream, as of 17 December 2026 |
|---|---|
| 1. Whonix-Installer | [issue #4](https://github.com/Whonix/Whonix-Installer/issues/4) and [PR #5](https://github.com/Whonix/Whonix-Installer/pull/5), open |
| 2. tor-control-panel | [issue #6](https://github.com/Kicksecure/tor-control-panel/issues/6) and [PR #7](https://github.com/Kicksecure/tor-control-panel/pull/7), closed by this audit on 16 December, because an earlier pull request by another contributor, `org-ai-assisted/tor-control-panel#18`, fixes the same bugs ([advisory 51](51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md)) |
| 3. systemcheck | [issue #7](https://github.com/Kicksecure/systemcheck/issues/7) and [PR #8](https://github.com/Kicksecure/systemcheck/pull/8), open |
| 4 and 7. GRUB | [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49), open, with no pull request because TrenchBoot expects a real-name sign-off. For GNU GRUB, see below. |
| 6. landing-zone | [landing-zone#78](https://github.com/TrenchBoot/landing-zone/issues/78) has the fix. There is no pull request, since every commit there carries a real-name sign-off. |

GRUB now takes patches as merge requests on gitlab.freedesktop.org, and the old `grub-devel@gnu.org` list no longer takes them. A first copy of the Multiboot ELF RFC went to that old list on 12 December 2026 (`<179704986062.2642324.8451939378434902331@proton.me>`). The Multiboot ELF fix and the allocation checks of `kern/xen/cmdline` were then mailed as `[RFC PATCH 0/2]` to `grub-devel@lists.freedesktop.org`, against GRUB `master` `3f18b9a49`. The four current GRUB maintainers, Leo Sandoval, Marta Lewandowska, Alex Burmashev and Vladimir Serbinenko, were in Cc, and the mail asked one of them to carry the patches (`<179706402945.2837119.16591537542667985791@proton.me>`). This audit has no account on that GitLab instance.

## Corrections

| Claim | Outcome |
|---|---|
| `derivative-maker` of Whonix: a tag named like a branch (`origin/master`, `master`) lets `derivative-update` check out an unverified or older commit | Refuted as a security issue. The security model of the project trusts local refs. With the default `sq-git` trust root (`HEAD`) there is no authenticated path back to an older commit, and the sanity step of the build refuses an unsigned or duplicate tag at `HEAD`, so the build fails closed. The first test used a stub that accepted any commit, and its own log showed `rc=1` while the report said it succeeded. Only an optional hygiene fix remains, which isn't published here. |
| `tor-control-panel` gives `user` root on Whonix-Gateway | Downgraded to LOW. Tor drops privileges before starting plugins, the Debian unit is sandboxed, and `user` can already reach the control port. No path to root was shown. |
| The GRUB overflow happens "before DRTM measurement" and breaks the measured launch | Downgraded to LOW. Pre-launch GRUB is outside the trusted base of DRTM by design. Without Secure Boot, whoever can write the kernel file can also replace `grub.cfg`. With Secure Boot, the kernel file is verified before it is parsed. |
| The TrouSerS overflow gives an evil maid code execution before unseal | Downgraded to LOW. A build with the Fedora flags stops it with `stack smashing detected`. The demonstrated effect is that `tcsd` dies and the AEM secret isn't shown, which an evil maid can also cause by deleting `system.data`. |
| The second TrouSerS overflow is reachable from AEM | Refuted. AEM unseal uses only the SRK, and the sink needs a public key larger than any TPM 1.2 key. The missing check is still added in `17`. |
| The mountpoint of the `Kicksecure/vm-config-dist` shared folder should be `1770` | Refuted. Once a share is mounted, its own root directory hides the mode of the mountpoint, so a sticky bit protects nothing. Adding `nosuid,nodev` to the KVM and VirtualBox share mounts is reasonable, but those units never start under Xen, so Qubes isn't affected. No patch was written. |

The second TrouSerS overflow is in `psfile_is_pub_registered()`.

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5.
