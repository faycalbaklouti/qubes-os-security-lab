# Whonix Windows installer search-path bug, Kicksecure `tor-control-panel` and `systemcheck` fixes, GRUB, TrenchBoot and TrouSerS bounds bugs, and C QA fixes

> **Upstream (checked 12 December 2026):** GRUB now takes patches as merge requests on gitlab.freedesktop.org; the old `grub-devel@gnu.org` list no longer takes patches. A first copy of the Multiboot ELF RFC went to that old list on 12 Dec 2026 (`<179704986062.2642324.8451939378434902331@proton.me>`). The Multiboot ELF fix and the `kern/xen/cmdline` allocation checks were then mailed as `[RFC PATCH 0/2]` to `grub-devel@lists.freedesktop.org`, against GRUB `master` `3f18b9a49`, with the four current GRUB maintainers (Leo Sandoval, Marta Lewandowska, Alex Burmashev, Vladimir Serbinenko) in Cc, asking one of them to carry the patches (`<179706402945.2837119.16591537542667985791@proton.me>`). We have no account on that GitLab instance.

The Whonix installer for Windows runs elevated and searches the whole `C:\` drive for `VBoxManage.exe`, then runs the first one it finds as Administrator. On a shared Windows PC, another local user can plant that file and get Administrator when an admin runs the installer. That is the most important item here, and it only affects Whonix on Windows hosts, not Qubes.

Everything else is low priority: two Kicksecure intra-VM fixes, four boot-chain bounds bugs that review downgraded to LOW, and four small C error-path fixes found by sanitizer QA. One `derivative-maker` security claim was refuted.

| | |
|---|---|
| **Classification** | Folder `02`. Highest item MEDIUM (Windows host, outside the Qubes threat model). Nothing here meets the Qubes security bulletin bar. |
| **Affected versions** | `Whonix/Whonix-Installer` `44fea80`; `Kicksecure/tor-control-panel` `1c65cc0`; `Kicksecure/systemcheck` `53be64f`; TrenchBoot `grub` `master` `bd7fe35`, AEM branch `b3fd590`, `grub-sl-2.12-v16` `3be2ffd`; GNU GRUB `master` `b07cc37`; TrouSerS 0.3.15 (also with the Fedora rawhide patches); `TrenchBoot/landing-zone` (last pushed 2021); Xen `f0afc445` `xenstored`; `QubesOS/qubes-gui-daemon` `4d8c2519`. All were `HEAD` on 12 December 2026. |
| **How it was proven** | Whonix-Installer: `lazbuild` cross-builds for Win64 and Linux plus a unit test of `whonixutils.pas`. `tor-control-panel`: the real validator, `unicode-show` and `tcp-write-torrc` with redirected paths. `systemcheck`: `sudo -n -l` and `visudo -c` in a Debian trixie container. GRUB and TrouSerS: ASan/UBSan harnesses around the real source, a Fedora-flags build, and the real Qubes R4.3.2 `xen.gz`. C QA: sanitizer regression tests. No live Qubes, Whonix, Windows or DRTM hardware test. |
| **Verified fix** | [`13`](../../patches/verified/final-completion-20261212/13-whonix-installer-exe-path-and-quoting-v2.diff) to [`23`](../../patches/verified/final-completion-20261212/23-qubes-gui-daemon-create-window-reject-leak.diff) in [`patches/verified/final-completion-20261212/`](../../patches/verified/final-completion-20261212/README.md). Where review found a problem in the first patch, only `v2` is published. |

## Findings, most important first

| # | Component | What breaks | Verdict | Patch and upstream |
|---|---|---|---|---|
| 1 | `Whonix/Whonix-Installer` | `EnsureExePath()` falls back to `where /r C:\ VBoxManage.exe` and runs the first hit elevated. Bare `cmd.exe` and `msiexec` resolve through the CreateProcess search order, which starts in the installer's own folder. `StreamSaveToFile()` swallows write errors, so a failed extract runs a stale file. | MEDIUM, Windows hosts only | `13` (v2); [issue #4](https://github.com/Whonix/Whonix-Installer/issues/4), [PR #5](https://github.com/Whonix/Whonix-Installer/pull/5) |
| 2 | `Kicksecure/tor-control-panel` | `tcp-write-torrc` (root via privleap) prints validation errors and installs the torrc anyway. The Unicode check passes `--` to `unicode-show`, which treats it as a file and always fails. `ClientTransportPlugin <type> <anything>` is accepted. | LOW: `user` on Whonix-Gateway is in `debian-tor` and can already make Tor run a plugin through `SETCONF` | `14` (v2); [issue #6](https://github.com/Kicksecure/tor-control-panel/issues/6), [PR #7](https://github.com/Kicksecure/tor-control-panel/pull/7) |
| 3 | `Kicksecure/systemcheck` | `/etc/sudoers.d/systemcheck` still lets `user` read the full journal, `dmesg` and `apparmor-info` without a password, while privleap limits them to the `systemcheck` account | LOW, intra-VM; only matters where `user` has password-protected sudo | `15` (v2); [issue #7](https://github.com/Kicksecure/systemcheck/issues/7), [PR #8](https://github.com/Kicksecure/systemcheck/pull/8) |
| 4 | GRUB Multiboot ELF loader (TrenchBoot branches and GNU GRUB `master`) | `p_filesz` bytes are read into a chunk sized from `p_memsz`; an ELF32 `p_paddr + p_memsz` wrap overflows the same buffer even with the first patch | LOW | `16`, `16b` (v2); [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49) (no PR: TrenchBoot expects a real-name sign-off), RFC to `grub-devel@lists.freedesktop.org` |
| 5 | TrouSerS `init_disk_cache()` | An SRK record larger than 2048 bytes in `system.data` overflows `srk_blob[2048]` in `tcsd`, which AEM starts as root before unseal | LOW | `17` (v2), not sent: no TrouSerS activity since 2020, and the effect is a crash equal to deleting the file |
| 6 | `TrenchBoot/landing-zone` | PCR18 is extended with the address of a local pointer (`&tag`) instead of the Multiboot2 info, so command lines are never measured | LOW, unmaintained and not shipped by Qubes | `18` (v2); [landing-zone#78](https://github.com/TrenchBoot/landing-zone/issues/78) has the fix; no PR, since every commit there carries a real-name sign-off |
| 7 | TrenchBoot `grub-sl-2.12-v16` `slrt.c` | TPM 1.2 log format is selected on TPM 2.0 and the reverse, so AMD launches fail | LOW, functional bug in an unreleased branch. Already fixed on TrenchBoot's maintained `tb-dev` branch by `d1abbefce` (18 February 2025); only the frozen `grub-sl-2.12-v16` branch still has it, and #49 now says so. | `19` (v2); [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49) |
| 8 | Xen `xenstored` live update, `qubes-gui-daemon` | Unchecked `fdopen()`, `memcpy` from NULL on a zero-size append, socket leak on `fork()` failure, and a leaked window struct on a rejected create message | Hygiene, no security impact shown | `20` to `23`, tracker only |

### Why each first patch was replaced

| Patch | Problem in the first version |
|---|---|
| `13` Whonix-Installer | Broke the Linux build (`Identifier not found "GetSystem32ExePath"`), switched to `%ProgramFiles%` (wrong in 32-bit builds) and changed `cmd` quoting for user names with `&` or `(`. v2 touches 2 files, +25/-33. |
| `14` tor-control-panel | Correct, but moved an unrelated loop. v2 is +13/-3 instead of +21/-8. |
| `15` systemcheck | Removed two sudo rules that helper-scripts still uses when privleap is unreachable (`onion-time-pre-script`, `fuser` on the dpkg lock). |
| `16` GRUB | Checked only `p_filesz > p_memsz`. A wrapping second segment still caused an ASan heap overflow (WRITE of 4096 bytes). |
| `17` TrouSerS | Correct. v2 is the smaller alternative that adds only the two missing size checks, in upstream's existing style. |
| `18`, `19` | Same change, re-exported with context lines so `git apply` accepts it. |

GRUB results (ASan harness around the real loader):

| Input | Before | First patch | v2 |
|---|---|---|---|
| Wrapping second segment, all three branches | heap overflow | heap overflow | rejected |
| Valid two-segment ELF with `.bss` | loads | loads | loads |
| Real Qubes R4.3.2 `xen.gz` (Xen 4.19.5, ELF32) | loads | - | loads |

## Am I affected?

Whonix on Windows: on a PC where other people have accounts, check for copies outside the VirtualBox folder from an administrator prompt:

```bat
where /r C:\ VBoxManage.exe
```

Anything other than `C:\Program Files\Oracle\VirtualBox\VBoxManage.exe` is suspicious.

Qubes users are not affected by items 1 to 3 in any way that crosses a qube boundary. Items 4 to 7 only matter for TrenchBoot or GRUB development builds and TPM 1.2 Anti Evil Maid setups. Qubes R4.3.2 ships `grub2-2.06-8.fc41`, which probably shares the GNU loader code, but that was not checked.

## Workarounds

Run the Whonix Windows installer only after installing VirtualBox to its default folder, and only on a PC where no untrusted user can write to `C:\`. For `tor-control-panel`, check `/usr/local/etc/torrc.d/40_tor_control_panel.conf` in `sys-whonix` for `ClientTransportPlugin` lines you didn't add. For Anti Evil Maid, keep the boot stick in your possession. These were not run on the lab systems.

## Refuted and downgraded claims

| Claim | Outcome |
|---|---|
| `Whonix/derivative-maker`: a tag named like a branch (`origin/master`, `master`) lets `derivative-update` check out an unverified or older commit | **Refuted as a security issue.** Local refs are trusted by the project's own security model. With the default `sq-git` trust root (`HEAD`) there is no authenticated path back to an older commit, and the build's sanity step refuses an unsigned or duplicate tag at `HEAD`, so the build fails closed. The first test used a stub that accepted any commit, and its own log showed `rc=1` while the report said it succeeded. Only an optional hygiene fix remains, which is not published here. |
| `tor-control-panel` gives `user` root on Whonix-Gateway | **Downgraded to LOW.** Tor drops privileges before starting plugins, the Debian unit is sandboxed, and `user` can already reach the control port. No path to root was shown. |
| GRUB overflow happens "before DRTM measurement" and breaks the measured launch | **Downgraded to LOW.** Pre-launch GRUB is outside the DRTM trusted base by design. Without Secure Boot, whoever can write the kernel file can also replace `grub.cfg`. With Secure Boot, the kernel file is verified before it is parsed. |
| TrouSerS overflow gives an evil maid code execution before unseal | **Downgraded to LOW.** A Fedora-flags build stops it with `stack smashing detected`. The demonstrated effect is that `tcsd` dies and the AEM secret is not shown, which an evil maid can also cause by deleting `system.data`. |
| TrouSerS `psfile_is_pub_registered()` overflow is reachable from AEM | **Refuted.** AEM unseal only uses the SRK, and the sink needs a public key larger than any TPM 1.2 key. The missing check is still added in `17`. |
| `Kicksecure/vm-config-dist` shared-folder mountpoint should be `1770` | **Refuted.** Once a share is mounted, its own root directory hides the mountpoint's mode, so a sticky bit protects nothing. Adding `nosuid,nodev` to the KVM and VirtualBox share mounts is reasonable, but those units never start under Xen, so Qubes is not affected. No patch was written. |

## What was not tested

No run of the Whonix installer on real Windows, no live Whonix-Gateway, no TPM 1.2 AEM boot, no DRTM launch on real hardware, and no live dom0 for the C QA fixes. ELF64 was not run in the GRUB harness.
