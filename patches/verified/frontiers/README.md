# Frontier patches: 20 series for 15 repositories not covered before (3 December 2026)

These 20 patch series fix bugs in 12 Qubes OS 4.3 and Whonix/Kicksecure repositories audited for the first time, and in newly audited parts of `qubes-core-admin-linux`, `qubes-gui-agent-linux` and `qubes-manager`. The most visible bugs: the Heads updater skipped Tor for its download, a repeated boot option left PCI devices attached to dom0, split-ssh let a client qube lock or change the shared agent, and Qube Settings could silently give a qube full network access again.

None meets the default Qubes security bulletin bar ([advisories 32 to 36](../../../advisories/02-outside-threat-model-worth-fixing/README.md)). The Heads fix is merged upstream, and Kicksecure fixed the sdwdate bug on its own in `master` on 20 December 2026. That day several other issues and pull requests were still open, and some patches were not sent ([Where they were sent](#where-they-were-sent)).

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
| [qubes-notification-proxy-main.patch](qubes-notification-proxy-main.patch), [r43](qubes-notification-proxy-r43.patch) | A notification that dom0 rejects crashes the qube's notification agent, plus other proxy fixes |
| [qubes-gui-agent-linux-pipewire-main.patch](qubes-gui-agent-linux-pipewire-main.patch), [r43](qubes-gui-agent-linux-pipewire-r43.patch) | A malformed audio-domain setting makes PipeWire fall back to dom0, plus a use-after-free |
| [qubes-rpm-oxide-main.patch](qubes-rpm-oxide-main.patch) | A memory leak and checks of signature expiry and critical subpackets |

[Advisory 36](../../../advisories/02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md), LOW:

| Patch | What it fixes |
|---|---|
| [qubes-manager-main.patch](qubes-manager-main.patch), [r43](qubes-manager-r43.patch) | Saving in Qube Settings re-grants expired full network access or widens rules, and dom0 dialogs show qube text as rich text |

## Where they were sent

State on 20 December 2026, from the advisories' upstream sections and [`docs/submissions.md`](../../../docs/submissions.md):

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
| sdwdate | Not reported. Kicksecure merged its own fix into `master` on 20 December 2026. No release has it yet. |
| qubes-whonix | Not reported |
| notification proxy | The agent crash is [qubes-issues#11355](https://github.com/QubesOS/qubes-issues/issues/11355) (`P: minor`) with the PGP-signed pull request [qubes-notification-proxy#24](https://github.com/QubesOS/qubes-notification-proxy/pull/24), both open. No submission is recorded for the other notification fixes. |
| PipeWire | No submission is recorded |
| rpm-oxide | Not sent: no user or security impact shown, and marmarek asked on [qubes-vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230) not to send minor pull requests |
| qubes-manager | Re-granting on Apply then OK is [qubes-issues#11395](https://github.com/QubesOS/qubes-issues/issues/11395) (`P: minor`), open, with no pull request: the patch needs splitting because it includes other fixes. The rule rewrites and the rich-text escaping were not sent. |

## How they were tested

Every series failed its regression tests before the patch and passed after it, built with `-Werror` or tested with `pytest` or `cargo test`. See the technical notes for counts. Two model families found problems. The fixes were rechecked. Review logs and summaries: [`verification/verified-patches/frontiers/`](../../../verification/verified-patches/frontiers/).

<details>
<summary>Review records</summary>

The hostile reviews were cross-family, `gemini-4-carbon` <-> `claude-opus-5-5`. The post-repair verification is in [`09-gemini`](../../../verification/verified-patches/frontiers/09-gemini-hostile-review-round2-v2.md) and [`11-opus`](../../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md). The `claude-fable-5-2` review was not completed, because the upstream Bedrock service was unavailable.

The rebased `qubes-manager` files of 8 December passed dual `claude-fable-5-2` verification ([`fable-5-2-dec08-rebases-review.md`](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1–R2, [`fable-5-2-p7-pass2-and-rebases-review.md`](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7–R8) and `gemini-4-carbon` verification ([`gemini-4-carbon-post-saturation-cross-signoff-review.md`](../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8–R9).

</details>

## Rebases after upstream moved

On 8 December 2026 `qubes-manager` `main` moved to `55a87fe7ae`, where the older [`qubes-manager-main.patch`](qubes-manager-main.patch) no longer applied (`qubesmanager/restore.py`). The replacement was rebased onto `55a87fe7ae` along with [`../saturation/s4-dom0-wm-gui/qubes-manager-main.patch`](../saturation/s4-dom0-wm-gui/qubes-manager-main.patch), which stacks on it. Escaping the error text in upstream's new error handling resolved the one `restore.py` conflict (commit `1d0dcac`).

Offscreen PyQt6 tests in a Fedora 41 container gave upstream `pylint` 10.00/10, the upstream suite 422 passed and 1 skipped both before and after, and the lab regression tests 30/80 before and 80/80 after. This was not a live test. The rebased `main` patch no longer applies to the 4 December manifest's base, `d7d1016f4c`. `release4.3` (`v4.3.25-1`, `15f8d8e193`) did not move, and [`qubes-manager-r43.patch`](qubes-manager-r43.patch) applies there.

All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` here and in `../saturation/s4-dom0-wm-gui/`) were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`. Their trees and `git patch-id` didn't change.

On 5 December 2026, `onion-grater-main.patch` and `qubes-whonix-main.patch` (with `SHA256SUMS.txt`) were refreshed to apply to the current `origin/HEAD` with `git am --whitespace=error` and pass `pylint`.

## Patches that stack on this folder

See [`../saturation/README.md`](../saturation/README.md) and [`../post-saturation/README.md`](../post-saturation/README.md): `p5-ipc-userspace/` for `qubes-linux-utils`, `qubes-rpm-oxide` and `qubes-app-linux-input-proxy`, `p6-qubesd-net-whonix/` for `onion-grater`, and `pass2-unified/` for `qubes-core-admin-linux`.

<details>
<summary>Target branch, changes and test counts by patch</summary>

### `qubes-core-admin-linux-pciback-main.patch`, `-r43`

`qubes-core-admin-linux` (`main`, `release4.3`). Advisory 32.

`getargs` in `qubes-pciback.sh` for repeated `rd.qubes.hide_pci=` / `rd.qubes.dom0_usb=`, filtering of bare options, `LC_ALL=C`, and error checks for the bind of each device (`53/53` container checks on `dracut` 103 and 108). The pre-fix bug also occurred with dom0's shipped script and synthetic sysfs in [Trace 37](../../../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt).

### `fwupd-contrib-qubes-2.0.16-3.patch`, `qubes-fwupd-main.patch`

`fwupd` (`contrib/qubes` `2.0.16-3`) and `qubes-fwupd` (`main`). Advisory 32.

`heads_update()` forwarding of `whonix=whonix` ([lab-staged Trace 36](../../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt): `10 -> 0` packets), a sync of the Debian `debian/patches/series` (`0002`–`0020`, which fixes the `jcat` 0.2.5 crash on Debian 14 `forky`), handling of swapped RSA and PQ `.p7b` files, support for the `cdn.fwupd.org` URL, valid custom UpdateVM names, `0755` cache directories in dom0, and verification of the cached SHA-256 (`45/45` Python tests, plus RPM and DEB builds).

### `qubes-app-linux-input-proxy-main.patch`

`qubes-app-linux-input-proxy` (`main` / `v1.0.47`). Advisory 32.

`LC_ALL=C` uevent sanitization in `input-proxy-arg` and `qubes-input-sender`, a fix for the invalid `free()` of `strdup(optarg)`, a glibc `optind = 0` reset (`110 -> 304` libFuzzer edges on FC41), and a fuzzer stdout guard (`12/12` GCC and Clang `-Wall -Wextra -Werror` C tests under ASan, UBSan and LSan, plus `23/23` script tests).

### `qubes-app-linux-split-ssh-main.patch`

`qubes-app-linux-split-ssh` (`main`). Advisory 33, opt-in.

`ssh-agent -P ""` (disables PKCS#11 smartcards in the vault), a `mkdir` owned by the user for `$KEYDIR`, and a read-only filter of the SSH agent protocol (`11`, `13`, `session-bind@openssh.com`) that blocks client calls to add, wipe or lock keys and to use smartcards (`70/70` checks on real OpenSSH 9.9 and 10.2).

### `qubes-app-linux-pdf-converter-main.patch`

`qubes-app-linux-pdf-converter` (`main` / `v2.2.1`). Advisory 33, opt-in.

Refuses `VIDEO ` output on password-protected PDFs (the `_reencrypt()` bypass), rejects passwords with a newline, cancels both setup tasks on error, fixes `BatchEntry` cancel, and hardens the parsing of multiline `pdfinfo` `Pages:` output (`111/111` tests, `pylint 10/10`).

### `qubes-linux-utils-imgconverter-main.patch`, `-r43`

`qubes-linux-utils` (`main`, `release4.3`). Advisory 33.

Checks `os.path.exists()` before splitting on `:`, validates the `filetype` header tokens, and prefixes `./` on file names that start with `-` or `+`, using `os.fsdecode()` (`22/22` tests across GraphicsMagick 1.3.42 and 1.3.45).

### `qubes-video-companion-main.patch`

`qubes-video-companion` (`main`). Advisory 33.

Fixes the `on_device_pre_attach_webcam` typo, hardens the parent, format and `port_id/` prefix checks of webcam entries in the dom0 QubesDB, exits on an invalid `port_id` from the sender, and reads the 6-byte stream header in a loop while keeping odd screen-share sizes (`22/22` tests, `pylint 10/10`).

### `onion-grater-main.patch`

`Whonix/onion-grater` (`master` / `3:14.4-1`). Advisory 34.

Rewrites multi-line `650-` / `650+` events line by line and fails closed, anchors alternations with `(?:...)` and `fullmatch` with a scoped `(?i:...)`, blocks `own-onions-only` and `DisableNetwork=1` in `40_bisq.yml`, and makes `onion-grater-merger` atomic and `None`-safe (`28/28` and `30/30` hostile checks on real `tor 0.4.9.15` with `stem`). It was refreshed on 5 December 2026 for the `grouped_pattern()` and `40_bisq` check, with `0` new `pylint` warnings, and [`../post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch`](../post-saturation/p6-qubesd-net-whonix/README.md) stacks on it.

### `sdwdate-main.patch`

`Kicksecure/sdwdate` (`master` / `3:29.6-1`). Advisory 34.

`url_to_unixtime` now calls `requests.get(..., stream=True, allow_redirects=False, timeout=(125, 125))` and closes the socket right after reading `headers["Date"]` (`797 MiB -> 32 MiB` on a `255 KB` gzip bomb, `6/6` tests).

### `qubes-whonix-main.patch`

`Whonix/qubes-whonix` (`master` / `1:25.8-1`). Advisory 34.

Token boundaries for IPv4 and IPv6 in `replace-ips`, a safe write for the `EBUSY` case of Qubes `bind-dirs`, and hardening of `qubes-remote-support-provider` against symlinks, sparse archives, `known_hosts` and `ssh --` (`28/28` tests). Rebased on 5 December 2026 onto the current `origin/master`; `git am --whitespace=error` clean.

### `qubes-notification-proxy-main.patch`, `-r43`

`qubes-notification-proxy` (`main`, `v1.1.2` `release4.3`). Advisory 35.

Replaces the client's `todo!()` panic on rejected categories such as `'x-gnome.music'` ([Trace 38](../../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt) ran the round-1 binary; the final series was verified in FC41 and FC44 containers). Fixes the panic on reuse of a host ID in `Maps`, adds a semaphore for 8 requests in flight and a split client mutex (no deadlock in a full-stack test of 12x512 KiB plus a 256 KiB signal), fixes the `"s"` category and boolean hints, and enforces single-line titles and buttons.

### `qubes-gui-agent-linux-pipewire-main.patch`, `-r43`

`qubes-gui-agent-linux` (`main`, `release4.3`). Advisory 35.

Honours `org.qubes-os.audio-domain-xid`, fails closed (`-EINVAL`) on invalid QubesDB or property strings instead of returning `0` (dom0) ([lab-assisted live check in Trace 38](../../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt)), detaches the QubesDB watch before `free(impl)` (an ASan use-after-free fix), and clamps and requeues playback buffers (`68/68` ASan and UBSan tests on FC41 and FC44).

### `qubes-rpm-oxide-main.patch`

`qubes-rpm-oxide` (`main` / `v0.2.9`). Advisory 35.

Fixes a heap leak in the native `librpm` FFI of `RpmKeyring::validate_sig` (`0` bytes lost under Valgrind on FC41 and FC44), the relative offset of `SUBPACKET_SIG_EXPIRATION_TIME` per RFC 4880 plus the v3 future-date check, the rejection of a critical `SIGNER_USER_ID`, the scalar string count check, and `Reader::read_bytes()` (`51/51` signed RPMs verified identical).

### `qubes-manager-main.patch`, `-r43`

`qubes-manager` (`main`, `v4.3.25-1`). Advisory 36.

Escapes untrusted backup, restore and UpdateVM strings in the Qt rich-text dialogs of dom0, stops re-granting expired temporary full access on unrelated edits or on `Apply` then `OK`, blocks saving an empty host, and marks `/0`, host-scoped `icmp` and temporary `drop` rules read-only ("modified outside") instead of silently widening them (`73/73` combined tests on `main` and `r43`, zero new `pylint` messages).

</details>

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
