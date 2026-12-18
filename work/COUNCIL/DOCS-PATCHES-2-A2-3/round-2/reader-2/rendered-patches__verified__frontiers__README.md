# Frontier patches: 20 series for 15 repositories not covered before (3 December 2026)

These fixes cover 12 newly audited Qubes OS 4.3 and Whonix/Kicksecure repositories and newly audited parts of `qubes-core-admin-linux`, `qubes-gui-agent-linux` and `qubes-manager`. The Heads updater downloaded without Tor, a repeated boot option left PCI devices attached to dom0, split-ssh let a client qube lock or change the shared agent, and Qube Settings could silently give a qube full network access again.

None meets the default Qubes security bulletin bar ([advisories 32 to 36](../../../advisories/02-outside-threat-model-worth-fixing/README.md)). The Heads fix is merged upstream. On 18 December 2026 several other issues and pull requests remained open, and some patches were unsent ([Where they were sent](#where-they-were-sent)).

## The patches

[Advisory 32](../../../advisories/02-outside-threat-model-worth-fixing/32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md), MEDIUM:

| Patch | What it fixes |
|---|---|
| [qubes-core-admin-linux-pciback-main.patch](qubes-core-admin-linux-pciback-main.patch), [r43](qubes-core-admin-linux-pciback-r43.patch) | Only the last `rd.qubes.hide_pci=` option counts, leaving earlier devices in dom0 |
| [fwupd-contrib-qubes-2.0.16-3.patch](fwupd-contrib-qubes-2.0.16-3.patch), [qubes-fwupd-main.patch](qubes-fwupd-main.patch) | The Heads update ignores `--whonix` and downloads without Tor; also a crash on Debian 14 and other fwupd fixes |
| [qubes-app-linux-input-proxy-main.patch](qubes-app-linux-input-proxy-main.patch) | Locale-dependent filtering in two helper scripts, an invalid `free()` and fuzzer fixes |

[Advisory 33](../../../advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md), MEDIUM, opt-in:

| Patch | What it fixes |
|---|---|
| [qubes-app-linux-split-ssh-main.patch](qubes-app-linux-split-ssh-main.patch) | A client qube can add a key to the vault's shared SSH agent or wipe or lock it for all other clients |
| [qubes-app-linux-pdf-converter-main.patch](qubes-app-linux-pdf-converter-main.patch) | A password-protected PDF can skip re-encryption through `VIDEO ` output; also passwords with newlines, cancellation and page-count parsing |
| [qubes-linux-utils-imgconverter-main.patch](qubes-linux-utils-imgconverter-main.patch), [r43](qubes-linux-utils-imgconverter-r43.patch) | File names with `:` or a leading `-` or `+`, and unchecked file-type tokens |
| [qubes-video-companion-main.patch](qubes-video-companion-main.patch) | A typo in a device hook, weak checks of webcam entries in dom0, and an invalid port ID that doesn't stop the stream |

[Advisory 34](../../../advisories/02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md), MEDIUM:

| Patch | What it fixes |
|---|---|
| [onion-grater-main.patch](onion-grater-main.patch) | Event filtering that doesn't fail closed, loose regex anchoring, and the opt-in Bisq profile |
| [sdwdate-main.patch](sdwdate-main.patch) | `sdwdate` downloads whole responses to read one header, so a gzip bomb costs hundreds of MiB |
| [qubes-whonix-main.patch](qubes-whonix-main.patch) | Address replacement that matches inside longer tokens, and the remote-support helper |

[Advisory 35](../../../advisories/02-outside-threat-model-worth-fixing/35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md), LOW:

| Patch | What it fixes |
|---|---|
| [qubes-notification-proxy-main.patch](qubes-notification-proxy-main.patch), [r43](qubes-notification-proxy-r43.patch) | A rejected notification from dom0 crashes the qube's agent, plus other proxy fixes |
| [qubes-gui-agent-linux-pipewire-main.patch](qubes-gui-agent-linux-pipewire-main.patch), [r43](qubes-gui-agent-linux-pipewire-r43.patch) | A malformed audio-domain setting makes PipeWire fall back to dom0, plus a use-after-free |
| [qubes-rpm-oxide-main.patch](qubes-rpm-oxide-main.patch) | A memory leak and checks of signature expiry and critical subpackets |

[Advisory 36](../../../advisories/02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md), LOW:

| Patch | What it fixes |
|---|---|
| [qubes-manager-main.patch](qubes-manager-main.patch), [r43](qubes-manager-r43.patch) | Saving in Qube Settings re-grants expired full network access or widens rules, and dom0 dialogs show qube text as rich text |

## Where they were sent

State on 18 December 2026, from the advisories' upstream sections and [`docs/submissions.md`](../../../docs/submissions.md):

| Patch | Upstream |
|---|---|
| pciback | Filed as [qubes-issues#11359](https://github.com/QubesOS/qubes-issues/issues/11359) (`P: default`) with the PGP-signed pull request [qubes-core-admin-linux#251](https://github.com/QubesOS/qubes-core-admin-linux/pull/251), both open. The pull request covers only the repeated option. The local patch also checks every unbind and bind write and strictly parses device IDs. |
| fwupd | The Heads leak is fixed: [qubes-fwupd#12](https://github.com/QubesOS/qubes-fwupd/pull/12) was merged on 10 December 2026 and [fwupd/fwupd#11575](https://github.com/fwupd/fwupd/pull/11575) on 11 December 2026. [qubes-issues#11360](https://github.com/QubesOS/qubes-issues/issues/11360) is closed, and its labels show the fixed package in the R4.3 stable repositories. No separate report is recorded for the Debian series or other hardening. |
| input-proxy | Not sent: no gain beyond the documented design, and it overlaps `qubes-app-linux-input-proxy#43` |
| split-ssh | The tested agent filter went to [qubes-issues#1962](https://github.com/QubesOS/qubes-issues/issues/1962) as a comment. This patch was not sent, because forcing `ssh-agent -P ""` breaks PKCS#11 users. |
| PDF converter | The page-count parsing bug is [qubes-issues#11394](https://github.com/QubesOS/qubes-issues/issues/11394), open, issue only. Other fixes were not sent: no impact beyond the documented design. |
| image converter | Not sent: no submission recorded |
| Video Companion | Filed as [qubes-issues#11380](https://github.com/QubesOS/qubes-issues/issues/11380) and [#11381](https://github.com/QubesOS/qubes-issues/issues/11381), with the pull requests [qubes-video-companion#48](https://github.com/QubesOS/qubes-video-companion/pull/48) and [#49](https://github.com/QubesOS/qubes-video-companion/pull/49), all open |
| onion-grater | The cross-workstation part of the Bisq finding is [Whonix/onion-grater#15](https://github.com/Whonix/onion-grater/issues/15), with its fix [#16](https://github.com/Whonix/onion-grater/pull/16), both open with no answer. The other findings remain unreported. |
| sdwdate, qubes-whonix | Not reported |
| notification proxy | The agent crash is [qubes-issues#11355](https://github.com/QubesOS/qubes-issues/issues/11355) (`P: minor`) with the PGP-signed pull request [qubes-notification-proxy#24](https://github.com/QubesOS/qubes-notification-proxy/pull/24), both open. No submission recorded for the other notification fixes. |
| PipeWire | No submission is recorded |
| rpm-oxide | Not sent: no user or security impact shown, and marmarek asked on [qubes-vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230) not to send minor pull requests |
| qubes-manager | Re-granting on Apply then OK is [qubes-issues#11395](https://github.com/QubesOS/qubes-issues/issues/11395) (`P: minor`), open, with no pull request: the patch needs splitting because it includes other fixes. The rule rewrites and the rich-text escaping were not sent. |

## How they were tested

Regression tests failed before each patch series and passed after. Builds used `-Werror` or tests used `pytest` or `cargo test`. See the technical notes for counts. Two model families found problems. The fixes were rechecked. Review logs and summaries: [`verification/verified-patches/frontiers/`](../../../verification/verified-patches/frontiers/).

[collapsed: Review records]

## Rebases after upstream moved

On 8 December 2026 `qubes-manager` `main` moved to `55a87fe7ae`, where the older [`qubes-manager-main.patch`](qubes-manager-main.patch) no longer applied (`qubesmanager/restore.py`). The replacement was rebased onto `55a87fe7ae` along with [`../saturation/s4-dom0-wm-gui/qubes-manager-main.patch`](../saturation/s4-dom0-wm-gui/qubes-manager-main.patch), which stacks on it. Escaping the error text in upstream's new error handling resolved the one `restore.py` conflict (commit `1d0dcac`).

Offscreen PyQt6 tests in a Fedora 41 container gave upstream `pylint` 10.00/10, the upstream suite 422 passed and 1 skipped both before and after, and the lab regression tests 30/80 before and 80/80 after. This was not a live test. The rebased `main` patch no longer applies to the 4 December manifest's base, `d7d1016f4c`. `release4.3` (`v4.3.25-1`, `15f8d8e193`) did not move, and [`qubes-manager-r43.patch`](qubes-manager-r43.patch) applies there.

All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` here and in `../saturation/s4-dom0-wm-gui/`) were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`. Their trees and `git patch-id` didn't change.

On 5 December 2026, `onion-grater-main.patch` and `qubes-whonix-main.patch` (with `SHA256SUMS.txt`) were refreshed to apply to the current `origin/HEAD` with `git am --whitespace=error` and pass `pylint`.

## Patches that stack on this folder

See [`../saturation/README.md`](../saturation/README.md) and [`../post-saturation/README.md`](../post-saturation/README.md): `p5-ipc-userspace/` for `qubes-linux-utils`, `qubes-rpm-oxide` and `qubes-app-linux-input-proxy`, `p6-qubesd-net-whonix/` for `onion-grater`, and `pass2-unified/` for `qubes-core-admin-linux`.

[collapsed: Target branch, changes and test counts by patch]

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
