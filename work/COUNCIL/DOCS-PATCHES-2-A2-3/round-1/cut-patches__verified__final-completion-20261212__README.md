# Patches from the last audit round (12 December 2026)

 Each patch had a hostile second review. If it found a bug, only the revised `v2` is published here. The [last section](#refuted-and-downgraded-claims) explains why reviewers refuted or downgraded several claims.

None of these patches fixes a Qubes security bulletin issue. The most important is a supply-chain gap in the Qubes ISO builder (`01`, MEDIUM), which upstream has fixed with its own pull request. Next come a community dom0 tool that lets a compromised qube write files into dom0 (`05`, HIGH) and a developer testbed whose policy lets its dev qube take over other qubes (`07` and `08`, MEDIUM, testbed only). Advisories: [`63`](../../../advisories/02-outside-threat-model-worth-fixing/63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md), [`64`](../../../advisories/02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md) and [`65`](../../../advisories/02-outside-threat-model-worth-fixing/65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md).

## Qubes OS core tools (advisory 63)

| Patch | What it fixes |
|---|---|
| [`01`](01-qubes-builderv2-installer-template-sigcheck-v2.diff) | `dnf download` never checks signatures, so template RPMs cached for the ISO were not verified. v2 checks them with `rpmkeys --checksig` and stops importing the disabled Fedora repo keys, which let a Fedora-signed RPM pass as a template in v1. |
| [`02`](02-qvm-create-windows-qube-install-verify-and-cleanup-v2.diff) | `install.sh` verified the 2019 root commit and then installed the unverified tip into dom0. v2 verifies `HEAD`, turns off the `windows-mgmt` NetVM on any exit including Ctrl-C, and removes the temporary `qubes.Filecopy` rule on early exit. |
| [`03`](03-openqa-tests-qubesos-comment-validation.diff) | `openQArun` comments with `.` in values or a second line were mangled. No security impact: only allow-listed Qubes members can trigger it. |
| [`04`](04-qubes-infrastructure-mirrors-redirect-fix.diff) | The mirror checker crashed on HTTP redirects. No user or security impact. |

<details>
<summary>Target, base and evidence of patches 01 to 04</summary>

| Patch | Target and base | Evidence |
|---|---|---|
| `01` | `QubesOS/qubes-builderv2` `12fc331b` | `make iso-templates-cache` in Fedora 41 and 44 containers: unsigned, tampered, wrong-key and Fedora-key RPMs accepted before, rejected after; real signed Qubes 4.3 templates still accepted |
| `02` | `QubesOS/qvm-create-windows-qube` `3da35c5` | Harness using the actual `install.sh`, main script, `git`, `gpg` and upstream history (mocked `qvm-*`); ShellCheck clean |
| `03` | `QubesOS/openqa-tests-qubesos` | Code review against the webhook path |
| `04` | `QubesOS/qubes-infrastructure-mirrors` | One-line fix, code review |

</details>

## Community dom0 and Windows tools (advisory 64)

| Patch | What it fixes |
|---|---|
| [`05`](05-gizooyx-qubes-os-helper-tar-and-formula-hardening-v2.diff) | Copying a file or Salt formula from a qube into dom0 extracted whatever the qube's tar stream held, for example `~/.bashrc` or `/srv/salt/_grains/*.py` as root. v2 allows only regular files and directories, extracts only the requested name, drops owner and setuid bits, and checks formula names. |
| [`06`](06-gizooyx-qubes-formulas-mullvad-ipv6-futureproof.diff) | Creates the `ip6 qubes` table and chain before use. This only matters if Qubes ever loads its IPv6-disabled ruleset; on 4.3.2 the formula already works. |
| [`07`](07-arkenoi-qubes-win-idd-driver-tag-policy-v2.diff) | The testbed policy let the dev qube tag any qube, including `vault`, and get a shell in it. Not part of the user RPM. |
| [`08`](08-arkenoi-qubes-win-idd-driver-windowshot-v2.diff) | The testbed screenshot service could return dom0's own windows |
| [`09`](09-arkenoi-qubes-win-idd-driver-stage-openurl-v2.diff) | Ships the fixed `open-url.exe` and `vm-file-editor.exe` (`10`, `11`) instead of the stock 4.2.2 ones, and registers them so the CI tripwire passes |
| [`10`](10-arkenoi-qubes-core-agent-windows-open-url-v2.diff) | `qubes.OpenURL` in Windows qubes (qubes-issues#11363). Cherry-picked from upstream PR #20. |
| [`11`](11-arkenoi-qubes-core-agent-windows-vm-file-editor-v2.diff) | `qubes.OpenInVM` in Windows qubes (qubes-issues#11364). Cherry-picked from upstream PR #21: explicit editor via `CreateProcessW`, no extension denylist. |
| [`12`](12-arkenoi-qubes-dispvm-fetch-single-file-mode.diff) | In `--file`/`--sha256` mode, extra unverified files from the disposable were saved next to the verified one. Low priority. |

<details>
<summary>Target, base and evidence of patches 05 to 12</summary>

| Patch | Target and base | Evidence |
|---|---|---|
| `05` | `Gizooyx/qubes-os-helper` `53da352` | 119 of 119 upstream tests, 4 regression tests, and 18 of 18 bypass tests pass (the first patch failed 10 of 18) |
| `06` | `Gizooyx/qubes-formulas` `35ab91f` | `nft -f` passes in all three ruleset states |
| `07` | `arkenoi/qubes-win-idd-driver` `6fc67415` | Generated policy evaluated with the real `qrexec` policy parser; harness `tag.List` and `tag.Remove` still allowed |
| `08` | same | Xvfb run with real `xprop`, `xwininfo` and `scrot`: dom0 terminal captured before, refused after |
| `09` | same | Code review against `check-ours-wins.ps1`; not run in CI |
| `10` | `arkenoi/qubes-core-agent-windows` `9d1d598` | ASan harness: heap overflow before, 15 of 15 after; mingw Win64 `-Werror` build |
| `11` | same | mingw Win64 build and import check (`CreateProcessW`, no `ShellExecute*`) |
| `12` | `arkenoi/qubes-dispvm-fetch` `1cb87db` | Upstream suite 25 of 25; bypass suite 17 of 39 before, 39 of 39 after |

</details>

## Whonix, Kicksecure, boot chain and C QA (advisory 65)

| Patch | What it fixes |
|---|---|
| [`13`](13-whonix-installer-exe-path-and-quoting-v2.diff) | The Windows installer ran `VBoxManage.exe` or `cmd.exe` from its start folder as Administrator. v2 uses only the default path and full `System32` paths, quotes the path and re-raises write errors. Windows hosts only. |
| [`14`](14-kicksecure-tor-control-panel-validation-v2.diff) | `tcp-write-torrc` printed validation errors and wrote the torrc anyway, and the Unicode check never ran. Low priority: `user` on the gateway can already reach Tor's control port by design. |
| [`15`](15-kicksecure-systemcheck-sudoers-cleanup-v2.diff) | `/etc/sudoers.d/systemcheck` still lets `user` read the full journal, `dmesg` and `apparmor-info` without a password, which privleap limits to the `systemcheck` account. v2 removes those four rules and keeps the two that helper-scripts still uses as a fallback. Low priority, intra-VM only. |
| [`16`](16-grub-multiboot-elf-wrap-and-filesz-v2.diff) | The Multiboot ELF loader read `p_filesz` bytes into a buffer sized from `p_memsz`, and a 32-bit wrap still overflowed after the first patch. LOW: the attacker would already control `/boot`, and Secure Boot checks the file first. |
| [`16b`](16b-trenchboot-grub-aem-multiboot-elf-wrap-and-filesz-v2.diff) | Same fix for the Anti Evil Maid branch |
| [`17`](17-trousers-system-data-bounds-v2.diff) | An oversized SRK record in `system.data` overflows a stack buffer in `tcsd`. LOW: with Fedora flags the stack protector stops it, and an evil maid can already stop the AEM secret from showing. |
| [`18`](18-trenchboot-landing-zone-pcr18-tag-v2.diff) | PCR18 hashed the address of a local pointer instead of the Multiboot2 info, so command lines were never measured. LOW: unmaintained since 2021, not shipped by Qubes. |
| [`19`](19-trenchboot-grub-slaunch-slrt-ternary-v2.diff) | The TPM event log format is swapped (TPM 1.2 format on TPM 2.0), so AMD launches fail. Functional bug in an unreleased branch. |
| [`20`](20-xen-xenstored-live-update-fdopen-check.diff) | `fdopen()` result was not checked before reading live-update state |
| [`21`](21-qubes-gui-daemon-double-buffer-zero-size.diff) | `double_buffer_append(NULL, 0)` passed NULL to `memcpy` |
| [`22`](22-qubes-gui-daemon-policy-helper-fork-fd-leak.diff) | Both socket ends leaked when `fork()` failed in the clipboard policy helper |
| [`23`](23-qubes-gui-daemon-create-window-reject-leak.diff) | A rejected create-window message leaked the new `vm_window` allocation |

Patches `21` to `23` split one QA diff into three hunks for separate review. Together they produce the same tree. They weren't sent as separate `QubesOS/*` PRs because they fix no user-visible bug.

<details>
<summary>Target, base and evidence of patches 13 to 23</summary>

| Patch | Target and base | Evidence |
|---|---|---|
| `13` | `Whonix/Whonix-Installer` `44fea80` | `lazbuild` cross-builds for Win64 and Linux (the first patch broke the Linux build); unit test of `whonixutils.pas` |
| `14` | `Kicksecure/tor-control-panel` `1c65cc0` | Real validator and `unicode-show`: `ClientTransportPlugin ... exec /bin/sh`, `User root` and bidi Unicode written before, refused after; all GUI-generated bridge configs still accepted |
| `15` | `Kicksecure/systemcheck` `53be64f` | `sudo -n -l` per command and `visudo -c` in a Debian trixie container: log commands allowed before, denied after; both fallbacks still allowed (the first patch broke them) |
| `16` | TrenchBoot `grub` `master` `bd7fe35`, `grub-sl-2.12-v16` `3be2ffd`, GNU GRUB `master` `b07cc37` | ASan heap overflow before and after v1, rejected with v2 on all three branches; real Qubes R4.3.2 `xen.gz` still loads |
| `16b` | TrenchBoot `grub` AEM branch `b3fd590` | Same tests |
| `17` | TrouSerS 0.3.15, also with the Fedora rawhide patches | ASan before, rejected after; 2048-byte boundary still accepted; Fedora-flag build shows `stack smashing detected` before |
| `18` | `TrenchBoot/landing-zone` | Upstream `-Wall -Werror` build |
| `19` | TrenchBoot `grub-sl-2.12-v16` | `git apply --check`; code reading against `slr_table.h` |
| `20` | Xen `f0afc445`, on top of verified `xenstored` series `03` to `08` | Regression test: NULL `FILE *` reached the caller before, fatal error path after |
| `21` | `QubesOS/qubes-gui-daemon` `4d8c2519` | UBSan error before, clean after |
| `22` | same | `fd0_open=1 fd1_open=1` before, `0 0` after |
| `23` | same | LSan 88-byte leak before, `calloc=1 free=1` after |

</details>

## Where they were sent

State on 18 December 2026, from [`docs/submissions.md`](../../../docs/submissions.md) and the advisories:

| Patch | Upstream |
|---|---|
| `01` | Fixed. [qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391) was closed on 16 December by the merge of Frédéric Pierret's own fix, [qubes-builderv2#275](https://github.com/QubesOS/qubes-builderv2/pull/275). This audit's [#273](https://github.com/QubesOS/qubes-builderv2/pull/273) was closed in its favour. |
| `02` | [qubes-issues#11392](https://github.com/QubesOS/qubes-issues/issues/11392) (`P: default`) and [qvm-create-windows-qube#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102), open, no review yet |
| `03` | Tracker only |
| `04` | Tracker only, not sent |
| `05` | [Issue #1](https://github.com/Gizooyx/qubes-os-helper/issues/1) and [PR #2](https://github.com/Gizooyx/qubes-os-helper/pull/2), open |
| `06` | Tracker only, future-proofing |
| `07` | [Issue #10](https://github.com/arkenoi/qubes-win-idd-driver/issues/10) and [PR #11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11), open |
| `08` | Same as `07` |
| `09` | Same as `07` |
| `10` | Carries [qubes-core-agent-windows#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20), which omeg approved on 10 December; open |
| `11` | Carries [qubes-core-agent-windows#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21), open. On 14 December omeg proposed a list of approved file handlers; our 16 December design question awaits his answer. |
| `12` | [Issue #1](https://github.com/arkenoi/qubes-dispvm-fetch/issues/1) and [PR #2](https://github.com/arkenoi/qubes-dispvm-fetch/pull/2), open |
| `13` | [Issue #4](https://github.com/Whonix/Whonix-Installer/issues/4) and [PR #5](https://github.com/Whonix/Whonix-Installer/pull/5), open |
| `14` | [Issue #6](https://github.com/Kicksecure/tor-control-panel/issues/6) and [PR #7](https://github.com/Kicksecure/tor-control-panel/pull/7), closed by this audit on 16 December, because an earlier pull request by another contributor, `org-ai-assisted/tor-control-panel#18`, fixes the same bugs |
| `15` | [Issue #7](https://github.com/Kicksecure/systemcheck/issues/7) and [PR #8](https://github.com/Kicksecure/systemcheck/pull/8), open |
| `16` | [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49), open, with no pull request because TrenchBoot expects a real-name sign-off. For GNU GRUB, an RFC went to the GRUB development list (see below). |
| `16b` | Same as `16` |
| `17` | Not filed: TrouSerS has been inactive since 2020, and deleting the file causes the same crash |
| `18` | [landing-zone#78](https://github.com/TrenchBoot/landing-zone/issues/78), open, with the fix in the issue. No pull request, since every commit there carries a real-name sign-off. |
| `19` | [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49). Already fixed on the maintained `tb-dev` branch by `d1abbefce` (18 February 2025); only the frozen `grub-sl-2.12-v16` branch still has it, and #49 says so. |
| `20` | Tracker only (C QA hygiene) |
| `21` | Tracker only (C QA hygiene) |
| `22` | Tracker only (C QA hygiene) |
| `23` | Tracker only (C QA hygiene) |

The first report said the installer (`13`) searched all of `C:\` for `VBoxManage.exe`. A live Windows 11 test didn't confirm this: the installer didn't run `C:\Tools\VBoxManage.exe` planted by another user. Issue #4 was corrected in place to cover only programs saved in the start folder ([test record](../../../proofs/Whonix__Whonix-Installer__5/README.md)).

GRUB now takes patches as merge requests on gitlab.freedesktop.org, and the old `<email>` list no longer takes them. A first copy of the Multiboot ELF RFC went to that old list on 12 December 2026. The fix was then mailed, with allocation checks for `kern/xen/cmdline`, as `[RFC PATCH 0/2]` to `<email>`, with the four current GRUB maintainers in Cc. [Advisory 65](../../../advisories/02-outside-threat-model-worth-fixing/65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md#fix-and-upstream) has the message IDs.

## How to apply

Check the files from this directory with `sha256sum -c SHA256SUMS.txt`. Apply `git format-patch` files starting with `From <sha>` using `git am`. The others are plain diffs for `patch -p1` or `git apply`.

On 12 December 2026 every patch except `16` to `20` was dry-run with `patch -p1 --dry-run -F0` against an untouched copy of its base: 18 of 18 applied with no offset or fuzz. Patches `16` to `19` passed `git apply --check` on their trees during review, including TrouSerS with the Fedora rawhide patches. Patch `20` applies on top of the verified `xenstored` series in [`ecosystem-xenstored-20261211/`](../ecosystem-xenstored-20261211/README.md).

## Refuted and downgraded claims

| Claim | Outcome |
|---|---|
| `Whonix/derivative-maker`: a tag named like a branch lets `derivative-update` check out an unverified or older commit | **Refuted as a security issue.** Local refs are trusted by design, the default `sq-git` trust root has no path back to an older commit, and the build's sanity step rejects an unsigned tag at `HEAD`. The first test stub did not model `sq-git`. The optional hygiene fix remains unpublished here. |
| `Gizooyx/qubes-formulas`: `sys-mullvad` never applies its DNS redirect because IPv6 is off | **Refuted on Qubes OS 4.3.2.** `qubes-iptables` always loads `qubes-ipv6.nft` (it compares against `ip6tables` but is called with `ipv6`), so the chain exists and the unmodified file loads with exit 0. Verified on a live 4.3.2 qube. `06` is only for future-proofing. |
| `arkenoi/liteqube`: `core-tor` forwards non-DNS UDP outside Tor | **Real, and fixed** by the maintainer's own [PR #20](https://github.com/arkenoi/liteqube/pull/20), which this audit verified (0 of 5 UDP packets leaked, also with forwarding forced back on). arkenoi merged it on 14 December 2026. No duplicate patch or issue. |
| GRUB Multiboot ELF overflow "before DRTM measurement", TrouSerS AEM stack overflow, `landing-zone` PCR18, `slrt.c` log format | **Downgraded to LOW.** Pre-launch GRUB is outside the DRTM trusted base, Secure Boot verifies the kernel file before parsing, the TrouSerS overflow is caught by the stack protector, and the TrenchBoot items are in code Qubes doesn't ship. The second TrouSerS sink (`psfile_is_pub_registered`) is not reachable from AEM. |
| `openqa-tests-qubesos` comment parsing, `qubes-infrastructure-mirrors` redirect crash | **No security impact.** Kept in this tracker only. |
| `arkenoi/qubes-win-idd-driver` tag policy and window screenshot | **Real, but testbed only.** `dom0/` and `mgmt/` are the developer's own rig and are not in the user RPM. |
| `qubes-gui-agent-windows` keycode >= 256 out-of-bounds read | **No security impact.** The only sender is the trusted GUI daemon. Same as upstream PR [#16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16), which omeg approved on 10 December and which was open on 18 December; no patch published here. |

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
