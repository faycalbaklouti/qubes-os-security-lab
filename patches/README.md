# Patch archive and verification status

This folder holds the audit patches and their test notes. The current patches are in [`verified/`](verified/README.md). Older passes remain here to preserve links and history. [docs/submissions.md](../docs/submissions.md) lists every issue and pull request this audit opened and its current state.

> [!WARNING]
> Don't apply the third-pass or fourth-pass bundles. Eighteen of them were [withdrawn on 2 December 2026](WITHDRAWN.md) after adversarial review found compile breaks, lock and deadlock bugs, incomplete bounds checks, and a `qrexec` authorization change that fails open (`fourth-pass/25`). Their old files now contain a `WITHDRAWN` notice instead of a usable diff.

## Current patches

### All verified patches

[`verified/`](verified/README.md) indexes all 405 verified patch files: 82 replacements for the withdrawn bundles, 20 frontier, 133 full-saturation, 94 post-saturation and unified Pass-2, and 76 from the 204-repository and 34-repository community expansion. They were compiled with `-Werror` or tested with `pytest` or `cargo test`, then reviewed adversarially by a second model family. The folder also holds 16 companion `.diff` files for upstream trees, in `xen-upstream-staging`, `qemu-upstream-master` and `qwt-win64-upstream`. Live Qubes OS 4.3.2, nested Xen, Wine 10.0 and QEMU master runs are in [Traces 26 to 56](../traces/README.md).

### Final patches of 12 December 2026

[`verified/final-completion-20261212/`](verified/final-completion-20261212/README.md) has 24 final patches, written after a hostile re-review. Buggy first versions have a `v2`. They cover the Qubes ISO builder template signature check, `qvm-create-windows-qube`, the community `qubes-os-helper` and `arkenoi` QWT-NG tools, the Whonix installer, Kicksecure, GRUB, TrenchBoot and TrouSerS. Four C QA fixes are kept only in this tracker. Tests used containers, harnesses and builds only. Nothing was installed in a live qube. Advisories: 63 to 65.

### Ecosystem patches of 11 December 2026

[`verified/ecosystem-xenstored-20261211/`](verified/ecosystem-xenstored-20261211/README.md) has 54 re-reviewed patches for Heads, Xen `xenstored` and `xenconsoled`, Qubes core and dom0 tools, Alpine, Gentoo, Whonix, Kicksecure, `rust-vmm`, MirageOS, quBSD, qusal and ansible-qubes. It also has 11 Qubes core patches prepared as pull requests. Tests used only harnesses and containers. Nothing was installed in a live qube.

### Post-saturation and unified Pass-2

[`verified/post-saturation/`](verified/post-saturation/README.md) has 94 patch files, each reviewed by a second model family:

| Subfolder | Covers | Files |
|---|---|---:|
| `p1-xen-419` | Xen 4.19.6-7 | 19 |
| `p2-linux-618` | Linux 6.18.65 | 13 |
| `p3-qemu-902` | QEMU 9.0.2 stubdomains | 20 |
| `p4-gui-x11` | `qubes-gui-daemon` v4.3.18 and v4.3.20 | 6 |
| `p5-ipc-userspace` | IPC, unpacker, U2F and proxies | 15 |
| `p6-qubesd-net-whonix` | `qubesd`, NetVM and Whonix | 6 |
| `pass2-unified` | Unified Pass-2 | 15 |

Live runs are in [Traces 39](../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) to [42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), and the reviews in the [post-saturation ledger](../verification/verified-patches/post-saturation/README.md).

### C userspace

[`verified/userspace-c/`](verified/userspace-c/README.md) has C userspace patches for `main` and `release4.3`, rebuilt and split. They were compiled on Fedora 41 and 44 with `-Wall -Wextra -Werror` and ASan, UBSan, MSan and LSan, and reviewed adversarially. They cover #11322, #11316, H03-02..04, #11330, #11331a and #11327b ([logs](../verification/verified-patches/userspace-c/SUMMARY.md)). See also [`p4-gui-x11/`](verified/post-saturation/p4-gui-x11/README.md) and [`p5-ipc-userspace/`](verified/post-saturation/p5-ipc-userspace/README.md).

### Xen and QEMU

[`verified/xen-qemu/`](verified/xen-qemu/README.md) has Xen 4.19.6-6 and 4.19.6-7 hypervisor patches and QEMU 9.0.2 stubdomain patches for #11325, #11326, #11327 and H10-02. They were built (`xen/xen.gz`, `xen/xen.efi`, and `qemu-9.0.2/qemu-system-i386` with `-Werror`). They were tested before and after on the real source with ASan, UBSan and LSan, and reviewed adversarially ([build and sanitizer logs](../verification/verified-patches/xen-qemu/)). Deploy the 11327 `xenstored` patch together with `0010`, `0017` and `0018` from [`p1-xen-419/`](verified/post-saturation/p1-xen-419/README.md). See also [`p3-qemu-902/`](verified/post-saturation/p3-qemu-902/README.md).

### Linux kernel

[`verified/linux-kernel/`](verified/linux-kernel/README.md) has kernel patches for #11315, #11328, #11329 and #11331. They build into 12 `.ko` modules and `events_base.o` under Linux 6.18.65 Kbuild with `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"`. They were tested before and after on the real source with ASan, UBSan and LSan, and reviewed adversarially ([logs](../verification/verified-patches/linux-kernel/SUMMARY.md)). They stack with [`saturation/s3-linux-kernel/`](verified/saturation/s3-linux-kernel/) and [`post-saturation/p2-linux-618/`](verified/post-saturation/p2-linux-618/README.md).

### Full saturation

[`verified/saturation/`](verified/saturation/README.md) has 133 patch files from the full-saturation audit of 124 Qubes OS R4.3, Whonix and Kicksecure repositories, all reviewed adversarially. The subfolders are `s1-xen-boot`, `s2-qemu-stubdom`, `s3-linux-kernel`, `s4-dom0-wm-gui`, `s5-admin-salt-ansible-aem`, `s6-ipc-unpacker-usb-auth`, `s7-windows-tools-pvdrivers` and `s8-whonix-kicksecure` ([ledgers and reviews](../verification/verified-patches/saturation/README.md)). They include the 5 December 2026 rebases onto `origin/HEAD` and the `mypy`, `black` and dry-run fixups. [`post-saturation/`](verified/post-saturation/README.md) extends them.

### Frontier repositories

[`verified/frontiers/`](verified/frontiers/README.md) has 20 patch series for 15 Qubes 4.3, Whonix and Kicksecure repositories, each reviewed by a second model family: `fwupd`, `qubes-pciback.sh`, `input-proxy`, `split-ssh`, `pdf-converter`, `imgconverter`, `video-companion`, `onion-grater`, `sdwdate`, `qubes-whonix`, `notification-proxy`, `pipewire-qubes`, `qubes-rpm-oxide` and `qubes-manager`. Live runs are in [Traces 36 to 38](../traces/README.md). The series include the 5 December 2026 refreshes of `onion-grater` and `qubes-whonix`.

### Core Python

[`verified/core-python/`](verified/core-python/README.md) has 25 Python, `nftables`, paranoid-restore, `qrexec` policy, `qvm-template`, U2F CTAP and `appicons` patches. They were split, tested on `main` and `release4.3`, and reviewed adversarially. They cover #11317, #11318, #11319, #11320, #11321, #11324, H12-03, H08-01, H02 and H07 ([logs](../verification/verified-patches/core-python/SUMMARY.md)), including the 5 December 2026 `pylint` refresh of 11317a. [`p6-qubesd-net-whonix/`](verified/post-saturation/p6-qubesd-net-whonix/README.md) and [`pass2-unified/`](verified/post-saturation/pass2-unified/README.md) extend them.

## Issue status

Checked on 18 December 2026 against [docs/submissions.md](../docs/submissions.md), the [retracted reports](../advisories/retracted/README.md) and the Qubes bulletins listed in the [root README](../README.md).

| Issue | State |
|---|---|
| [#11315](https://github.com/QubesOS/qubes-issues/issues/11315), [#11328](https://github.com/QubesOS/qubes-issues/issues/11328) | Fixed in Linux as XSA-544 and XSA-546, which Qubes shipped in [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt). This audit claims no credit for them. Both issues are closed as completed. |
| [#11316](https://github.com/QubesOS/qubes-issues/issues/11316) | Fixed by Qubes in `qubes-gui-daemon` v4.3.20 (commits `0542143` and `4d8c251`, 5 December 2026) and shipped in [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt). On 5 December, 4.3.20-1.fc41 was in R4.3 `current-testing` and `security-testing`, and `current` had 4.3.18-1.fc41. It reached `current` on 16 December 2026 ([updates-status#7078](https://github.com/QubesOS/updates-status/issues/7078)). The issue is closed as completed. |
| [#11322](https://github.com/QubesOS/qubes-issues/issues/11322) | Fixed upstream by [qubes-core-qubesdb#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86), which is merged. The fix is in `qubes-db` 4.3.4. The issue is closed as completed. |
| [#11327](https://github.com/QubesOS/qubes-issues/issues/11327) | Closed by this audit after its claims were retracted. Xen later fixed the grant part as XSA-543 ([QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt)), with the same check as patch 11327-01. `qubes-vmm-xen` v4.19.6-7 ships it as `0510-xsa543.patch`. |
| [#11317](https://github.com/QubesOS/qubes-issues/issues/11317), [#11326](https://github.com/QubesOS/qubes-issues/issues/11326), [#11329](https://github.com/QubesOS/qubes-issues/issues/11329) | Closed by this audit after their claims were retracted. |
| [#11324](https://github.com/QubesOS/qubes-issues/issues/11324) | Closed as not planned. A hardening fix is open as [qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84). |
| [#11318](https://github.com/QubesOS/qubes-issues/issues/11318), [#11319](https://github.com/QubesOS/qubes-issues/issues/11319), [#11320](https://github.com/QubesOS/qubes-issues/issues/11320), [#11321](https://github.com/QubesOS/qubes-issues/issues/11321) | Open. Open fixes, in order: [qubes-core-admin#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000), [#999](https://github.com/QubesOS/qubes-core-admin/pull/999), [qubes-core-agent-linux#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) and [#704](https://github.com/QubesOS/qubes-core-agent-linux/pull/704). |
| [#11325](https://github.com/QubesOS/qubes-issues/issues/11325) | Open. Two pull requests for it, [qubes-vmm-xen#227](https://github.com/QubesOS/qubes-vmm-xen/pull/227) and [#228](https://github.com/QubesOS/qubes-vmm-xen/pull/228), were closed unmerged. |
| [#11330](https://github.com/QubesOS/qubes-issues/issues/11330), [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) | Open. [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191) fixes the overflow of #11330 but not its abort on an empty element. [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256) is the open fix for #11331. |

The retractions concern the claimed impact, not the code. The replacement patches for these issues stay in `verified/`, and the narrower source bugs of #11317 are described in [02-MEDIUM](../advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md).

## Older passes and withdrawn patches

### Withdrawn patches

[`WITHDRAWN.md`](WITHDRAWN.md) lists the 18 withdrawn diffs, their withdrawal reasons and their archived SHA-256 digests. It also describes the second-pass patches that were repaired.

### Third pass

[`third-pass/`](third-pass/README.md) has the third-pass table. 03, 04, 05 and 08 are withdrawn. 01 needs a fix for the reference leak in `rebind_evtchn_irq()` and a Kbuild build. 02 is a draft for `main` only that covers several issues. 06 is blocked by an upstream `db-cmds.c` build failure under `-Wextra -Werror`.

### Fourth pass

[`fourth-pass/`](fourth-pass/README.md) has the fourth-pass table. 10 to 13, 15 to 22, 24 and 25 are withdrawn. 01 to 09 and 14 were only checked to apply on a snapshot. 23 changes `pacat-simple-vchan.c` only in part and was never built. 26 is the one-line fix of the `qubes-guid` cardinal parser: ASan fails before it and passes after it in [Trace 24](../traces/24-real-source-setuid-gui-cardinal-overflow.txt).

### Second-pass patches and backports

The `*.patch` files in this folder and in [`backports/`](backports/README.md) are second-pass patches, each repaired to one concern: `qubes-app-linux-split-gpg.patch`, `qubes-core-agent-linux-firewall-leaks.patch`, `qubes-gui-daemon.patch`, `qubes-core-qubesdb.patch` and others ([maintainer re-run logs](../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)). Series for `main` and `release4.3` that apply without conflicts next to `verified/` are in [`pass2-unified/`](verified/post-saturation/pass2-unified/README.md).

### Review-only candidates

[Three narrow replacement candidates](../verification/maintainer-triage/candidates/README.md), for #11318, #11320 and #11324, come with their exact upstream base commits and with unit or kernel network namespace logs from before and after. The #11318 candidate still needed a cleanup fix for `expire=` timers on deleted unnamed disposables, and none of them was installed as a Qubes RPM. See the table above for the later upstream pull requests.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
