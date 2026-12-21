# <a id="immediate-self-checks-and-tested-workarounds-for-qubes-os-432"></a>Self-checks and workarounds for Qubes OS 4.3.2

Install the [official updates](#install-the-official-updates-first) first. Then find your problem in the [contents](#contents).

Each step names the qube or **dom0**. The checks under **Am I affected?** change nothing unless they say so. Replace names in angle brackets, such as `<qube>`, with your own. Each section says which steps ran live, which ran only in containers or models and which are untested precautions.

Many **Am I affected?** and **Verify** checks hide error messages. A command that fails then looks like a normal result: a qube is missing from a list, a value is empty, or the block prints a fallback such as `not set`. Before you act on such a result, run the command on its own, without `2>/dev/null` and without the part after `||`, for each qube or file whose result you rely on. Then check that it prints no error.

This audit used third-party AI services ([disclosure guidance](../SECURITY.md)). To build a source fix yourself, use only the patches in [`patches/verified/`](../patches/verified/README.md). Never apply the withdrawn bundles listed in [`patches/WITHDRAWN.md`](../patches/WITHDRAWN.md).

## Install the official updates first

Since 20 December 2026, the default dom0 repository, `current`, has had all the fixes below except QSB-132. It has Xen 4.19.6-9, the GUI daemon 4.3.20 and the kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1, which are newer than those of QSB-129. On 21 December 2026, GUI daemon 4.3.21 (QSB-132) was still only in `security-testing` and `current-testing`. The bulletins warn that testing packages arrive sooner but may have more bugs. If these repositories are disabled in dom0, name one of them for the update, here `qubes-dom0-security-testing`:

```bash
sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing
```

That command updates only dom0. For template testing repositories, see [how to enable them](https://doc.qubes-os.org/en/latest/user/how-to-guides/how-to-install-software.html#testing-repositories).

| Update | Fixes | Still open |
|---|---|---|
| [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt): dom0 kernel 7.3.7-2, 6.18.66-2 or 6.12.120-2, or newer in the same series. Restart dom0. | [1](#1-dom0-kernel-xen-blkback-uses-a-structure-after-freeing-it) and the first bug in [0A](#0a-a-qube-can-crash-the-kernel-of-its-net-qube). Kernels from 6.18.68, 7.3.9 and 6.12.122 on also fix the hash cache bug. | The `xdp-headroom` loop in 0A |
| [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt): `xen-hypervisor` 4.19.6-7. Restart dom0. | XSA-543 in [0E](#0e-other-xen-bugs-and-the-december-xen-advisories) | [0G](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain) and the other Xen items |
| [QSB-130](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt): `xen-hypervisor` 4.19.6-8, which also has the fix of QSB-126. Restart dom0. | XSA-537 and XSA-538, not described on this page | [0G](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain) and the other Xen items |
| [QSB-131](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt): `xen-hypervisor` 4.19.6-9, which also has the fixes of QSB-126 and QSB-130. Restart dom0. | XSA-552 in [0D](#0d-two-xen-candidates-fpu-emulation-on-amd-and-the-vcpu-time-area) | [0G](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain) and the other Xen items |
| [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) and [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt): `qubes-gui-daemon` 4.3.20, in dom0 and in the template of an interface qube if you use one. Restart your qubes. | [2](#2-no-colored-border-on-small-popup-windows) and most of [12](#12-clipboard-copy-again-before-every-paste) | [18.2](#182-a-qube-can-hide-its-name-and-three-sides-of-its-window-frame), which QSB-132 fixes, and one clipboard case in 12 |
| [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt): `qubes-gui-daemon` 4.3.21 in dom0, which also has the fixes of QSB-127 and QSB-128. Log out of dom0 and back in. | [18.2](#182-a-qube-can-hide-its-name-and-three-sides-of-its-window-frame) | One clipboard case in [12](#12-clipboard-copy-again-before-every-paste) |

After the update, check `rpm -q xen-hypervisor` and restart dom0.

If you use Anti Evil Maid, reseal your secret after a kernel or Xen update, as the bulletins explain.

## <a id="summary-most-critical--immediately-actionable-first"></a><a id="a-live-verified-zero-rebuild-workarounds-you-can-apply-today"></a><a id="b-bugs-requiring-a-packagekernelxen-build-no-zero-rebuild-runtime-workaround"></a><a id="c-post-saturation--expansion-checks--container-kvm-or-namespace-verified-not-live-qubes-dom0-verified"></a>Contents

| Component | Sections |
|---|---|
| Xen hypervisor | 0G [Freed memory page stays mapped for a stubdomain](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain)<br>0D [FPU and vCPU time-area candidates](#0d-two-xen-candidates-fpu-emulation-on-amd-and-the-vcpu-time-area)<br>0E [XSA-543, the December XSA list, five candidates](#0e-other-xen-bugs-and-the-december-xen-advisories)<br>17.2 [Running out of domain IDs](#172-a-qube-that-may-start-disposables-freely-can-use-up-all-domain-ids)<br>18.1 [IO-APIC crash from HVM qubes](#181-hvm-qubes-and-the-xen-io-apic-crash) |
| CPU side channels | 14.2 [E-core isolation](#142-optional-keep-trusted-qubes-off-shared-e-core-clusters)<br>15.1 [AMD Zen 1 to Zen 4](#151-amd-zen-1-to-zen-4-flush-the-branch-predictor-on-every-switch)<br>15.2 [Intel 12th generation or newer](#152-intel-12th-generation-or-newer-use-the-long-branch-history-sequence) |
| Linux kernel | 0A [Net qube kernel crash](#0a-a-qube-can-crash-the-kernel-of-its-net-qube)<br>1 [dom0 `xen-blkback`](#1-dom0-kernel-xen-blkback-uses-a-structure-after-freeing-it)<br>0F [Local bugs behind the `qubes` group](#0f-local-bugs-behind-the-qubes-group)<br>0C [Frontend driver claims (retracted)](#0c-frontend-driver-claims-retracted) |
| HVM qubes | 18.3 [Optional emulated devices](#183-optional-emulated-devices-of-hvm-qubes)<br>25.3 [Changing the net qube of a running HVM](#253-changing-the-net-qube-of-a-running-hvm)<br>0B [QEMU stubdomain claims (retracted)](#0b-qemu-stubdomain-claims-retracted) |
| GUI, clipboard, audio | 2 [No border on small popups](#2-no-colored-border-on-small-popup-windows)<br>18.2 [Hidden qube name and window frame](#182-a-qube-can-hide-its-name-and-three-sides-of-its-window-frame)<br>12 [Clipboard](#12-clipboard-copy-again-before-every-paste)<br>24.1 [Microphone records after detach](#241-a-qube-can-keep-recording-after-you-detach-the-microphone)<br>24.2 [Prompts in an interface qube](#242-prompts-in-an-interface-qube-list-every-allowed-target-not-a-bug)<br>24.5 [Audio qube policy](#245-audio-qube-from-the-forum-guide-tighten-its-policy) |
| Firewall rules | 4 [Named disposables lose their rules](#4-named-disposables-lose-the-firewall-rules-of-their-template)<br>5 [Temporary rules stay active](#5-temporary-firewall-rules-stay-active-after-a-qubesd-restart)<br>7 [Open connections survive tighter rules](#7-open-connections-survive-tighter-firewall-rules)<br>9 [`qubes-firewall` stopped or restarting](#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting)<br>16.3 [Qube Settings edits widen a rule](#163-saving-the-firewall-tab-in-qube-settings-can-widen-a-rule)<br>18.5 [IPv6-off rules](#185-ipv6-off-rules-inside-qubes) |
| Disposables | 10.1 [Preloaded disposables keep old rules](#101-preloaded-disposables-keep-the-firewall-rules-they-started-with)<br>18.6 [Preloading is on by default](#186-preloaded-disposables-are-on-by-default-on-new-installs)<br>10.2 [Long app IDs in `qubes.StartApp`](#102-apps-with-a-long-id-open-files-in-the-qube-instead-of-a-disposable) |
| VPN and DNS | 8 [VPN leak test and kill switch](#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch)<br>21.2 [Kill switch without a template edit](#212-a-vpn-kill-switch-for-one-vpn-qube-without-a-template-edit)<br>6 [Uplink traffic into a VPN tunnel](#6-traffic-from-the-uplink-can-enter-a-vpn-tunnel-in-a-qube-you-set-up-yourself)<br>18.4 [DNS flows after a VPN or DNS change](#184-dns-flows-after-a-vpn-or-dns-change)<br>21.1 [`sys-dns` qube](#211-a-sys-dns-qube-built-from-forum-guide-13749)<br>24.3 [`qubes-core-wg` gateway](#243-qubes-core-wg-check-the-dns--lines-before-you-build-a-gateway) |
| Backup and restore | 3 [Paranoid-mode restore: tags and IPs](#3-paranoid-mode-restore-leftover-tags-and-duplicate-ip-addresses)<br>25.1 [`qubesctl` and a restored `disp-mgmt` qube](#251-qubesctl-and-a-restored-disp-mgmt-qube)<br>22 [Wyng backups](#22-wyng-backups-an-encrypted-archive-can-be-swapped-for-an-unencrypted-one) |
| dom0 services, qrexec | 13 [Memory manager](#13-dom0-memory-manager-check-and-recover)<br>25.4 [RemoteVM calls](#254-remotevm-calls-sent-to-another-remotevm) |
| Keys and login | 11 [Split-GPG trust](#11-split-gpg-check-who-your-vault-trusts)<br>23.1 [Split-GPG2 signing subkeys](#231-split-gpg2-a-client-can-get-signatures-from-an-rsa-signing-subkey-without-a-prompt)<br>17.3 [YubiKey login](#173-yubikey-login-an-empty-or-malformed-key-file-unlocks-without-the-yubikey) |
| PCI and USB devices | 14.1 [USB keyboard rule](#141-the-installer-allows-a-usb-keyboard-for-dom0-although-you-unticked-the-box)<br>16.1 [PCI devices hidden at boot](#161-only-the-last-rdqubeshide_pci-option-hides-devices)<br>17.1 [`permissive=False`](#171-the-pci-options-permissivefalse-and-no-strict-resetfalse-switch-the-option-on)<br>18.7 [USB detach](#187-usb-detach-reporting-success-after-a-failure) |
| Storage | 25.2a [LVM devices file after an upgrade](#252a-lvm-devices-file-after-an-in-place-upgrade-from-r42)<br>25.2b [LVM devices file on a Btrfs install](#252b-lvm-devices-file-on-a-btrfs-install-with-an-lvm-pool-added-later) |
| Templates | 20 [Arch Linux pacman key](#20-arch-linux-template-the-pacman-master-secret-key-is-in-the-published-image)<br>26 [Arch Linux updates stop at xorg-server 26.1](#26-arch-linux-template-updates-stop-at-xorg-server-2610-4)<br>24.4 [Devuan 6](#244-devuan-6-template-unlocked-passwords-and-mount-options) |
| Whonix | 16.2 [`onion-grater` profiles](#162-optional-onion-grater-profiles-show-onion-events-to-other-workstations)<br>18.8 [Gateway settings](#188-whonix-gateway-settings)<br>19 [`status-files` permissions](#19-whonix-18-and-kicksecure-permissions-of-the-status-files-directory)<br>23.2 [Time zone](#232-whonix-qubes-can-read-the-time-zone-of-dom0) |
| Windows qubes | 17.4 [`qubes.OpenURL` and `qubes.OpenInVM`](#174-windows-qubes-qubesopenurl-and-qubesopeninvm-can-start-programs)<br>25.3 [Changing the net qube of a running HVM](#253-changing-the-net-qube-of-a-running-hvm) |
| Mirage firewall | 23.3 [Mirage in front of an OpenBSD net qube](#233-mirage-firewall-in-front-of-an-openbsd-net-qube-drop-rules-by-host-name-fail-open)<br>24.6 [OpenBSD 7.6 as the net qube of Mirage](#246-openbsd-76-as-the-net-qube-of-a-mirage-firewall-dns-answers-refused) |
| Developers | 18.9 [Re-run the model tests of this repository](#189-for-developers-re-run-the-model-tests-of-this-repository) |

## How to read the evidence

| The page says | It means |
|---|---|
| shown live, tested live | Run on an installed Qubes OS 4.3.2 system. "On bare metal" means real hardware, and "under KVM" means Qubes OS inside a virtual machine. |
| lab-assisted | Live, but we did by hand something an attacker would first have to achieve. The section says what. |
| container, namespace, harness | The real code or scripts were run outside Qubes OS. |
| model, source reading | A program that copies the logic of the source was run, or the source was only read. The component itself did not run. |
| by construction | It follows from how the component works. Nobody tested it. |

Undo steps were run on test qubes on Qubes OS 4.3.2 under KVM on 14 December 2026 where a section says so ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). All other undo steps are marked untested.

---

## <a id="0a-xen-netback-ring-0-double-free-infinite-loop--kernel-panic-m4-01-m4-03-m4-04"></a>0A. A qube can crash the kernel of its net qube

A test qube crashed the kernel of its net qube through one of three reported bugs in the `xen-netback` driver. The other two rest on source reading and models. The dom0 kernel update of [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) fixes the one that was shown live. You are affected if a net qube runs an older kernel.

| Bug | Evidence and fix |
|---|---|
| Race on the multicast list (XSA-546) | A purpose-built kernel module in a test qube made the kernel of its throwaway net qube panic ([Trace 25](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)). Other outcomes, such as memory corruption, are predictions from source and models. The QSB-129 kernel update fixes it. |
| `BUG_ON` on the hash cache when a qube reconnects (XSA-547) | Source reading and a sanitizer model only. Linux 6.18.68, 6.12.122 and 7.3.9 carry the fix. Their Qubes packages reached the dom0 `current` repository on 20 December 2026. |
| Endless loop when a qube sets `xdp-headroom` to 4096 | Source reading and a sanitizer model only. There is no upstream fix. It needs a kernel patch. |

Details: [advisory](01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md) and the model runs in [Trace 19](../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt).

### Am I affected?

Run this in `sys-firewall` and `sys-net`.

```bash
uname -r
cat /sys/module/xen_netback/parameters/max_queues     /sys/module/xen_netback/parameters/provides_xdp_headroom     /sys/module/xen_netback/parameters/hash_cache_size
```

The first bug is fixed in kernels 7.3.7-2, 6.18.66-2 and 6.12.120-2, and in newer kernels of each series. The hash cache bug is fixed in 6.18.68, 6.12.122 and 7.3.9 and newer. The three values show the reported conditions, not whether all three attacks work on your machine.

### <a id="candidate-exposure-reduction-for-m4-01-and-m4-04-only-provides_xdp_headroom0-does-not-block-m4-03"></a>Workaround

Install the QSB-129 kernel update in dom0 and restart dom0. By default, qubes use the kernel that dom0 provides. A qube that boots the kernel of its own distribution needs the update of that distribution. After the restart, check the packages in dom0 with `rpm -q kernel kernel-latest kernel-612`, and run `uname -r` in both net qubes.

If you can't update yet, `max_queues=1` and `hash_cache_size=0` gate the multicast race and the hash cache bug in the source code. They take effect only when the module is loaded. The two settings took effect on a live test net qube ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). No test showed that they prevent either crash, and only a kernel patch stops the `xdp-headroom` loop.

> **Corrected 2 December 2026:** earlier versions of this section also offered `xen_netback.provides_xdp_headroom=0` against the `xdp-headroom` loop. That was wrong and is retracted. The driver uses this parameter only to announce a feature, and it still accepts the value 4096 from a qube.

<details>
<summary>Source lines behind this correction</summary>

In `drivers/net/xen-netback/xenbus.c`, `provides_xdp_headroom` is read only at line `1075` to advertise `feature-xdp-headroom` in XenStore. `read_xenbus_frontend_xdp()` (`xenbus.c:398-414`, called unconditionally at lines `441` and `981`) never checks `provides_xdp_headroom` and still accepts a guest's `xdp-headroom = 4096`.

Qubes OS builds the driver as a module (`CONFIG_XEN_NETDEV_BACKEND=m`, `xen-netback.ko`), so `max_queues=1` and `hash_cache_size=0` apply at module-load time only. In the source they gate the multicast race (`xenbus.c:741`) and the hash cache `BUG_ON` (`hash.c:90,101,125,455`).

</details>

Try the settings on a test system first. The `kernelopts` commands below work only if dom0 provides the kernel of the net qube, which is the default. In that case `qvm-prefs <net-qube> kernel` prints a kernel version.

Before changing each net qube, save the output of `qvm-prefs <net-qube> | grep kernelopts` for Undo. A `D` in that line means that the qube uses the default. Also check which qubes use each net qube. Then set the two options in dom0, only on the net qubes you want to test. On a named disposable, such as a disposable `sys-firewall`, the commands give it a value of its own and don't change its disposable template:

```bash
for vm in sys-firewall sys-net; do
  cur=$(qvm-prefs "$vm" kernelopts 2>/dev/null || true)
  qvm-prefs "$vm" kernelopts "$cur xen_netback.max_queues=1 xen_netback.hash_cache_size=0"
done
```

The loop hides read errors. Check that each new `kernelopts` line contains the saved value followed by the two options. If part of the old value is missing, set the whole value again with `qvm-prefs <net-qube> kernelopts "<old value> xen_netback.max_queues=1 xen_netback.hash_cache_size=0"`.

An untested alternative is a `modprobe.d` file. It may also work with a kernel of the qube's own distribution, if that distribution loads `xen-netback` as a module with `modprobe`. Put this line into `/etc/modprobe.d/xen-netback-hardening.conf` in the template of the net qube. For a named disposable, that is the template of its disposable template. The file then applies to every net qube based on that template:

```text
options xen_netback max_queues=1 hash_cache_size=0
```

Shut that template down before you restart the net qubes.

### <a id="verify-after-mitigation"></a>Verify

Run this in each net qube you changed, after you restarted it. To restart a net qube, shut down the qubes that use it first, or `qvm-shutdown` refuses:

```bash
cat /sys/module/xen_netback/parameters/max_queues     /sys/module/xen_netback/parameters/hash_cache_size
# Expected:
# 1
# 0
```

The values confirm that the options took effect, not that they prevent a crash. Check that downstream qubes still reach the network, DNS and your VPN.

### Undo

In dom0, set `kernelopts` of each qube you changed back to the value you wrote down. Then shut down the qubes that use the net qube, or `qvm-shutdown` refuses, and restart it:

```bash
qvm-prefs <net-qube> kernelopts "<old value>"
```

If the line you wrote down showed `D`, the qube used the default. Reset the property instead:

```bash
qvm-prefs -D <net-qube> kernelopts
```

Both forms were run on a test net qube ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). After the reset and a restart, the two parameters had their old values again. The first form was checked only by reading the property back.

If you used the `modprobe.d` file, delete it in the template where you put it, and shut that template down. Then shut down the qubes that use the net qube and restart the net qube. That variant was not tested.

### Permanent fix

The QSB-129 kernels contain XSA-546. Our packaging PR [`qubes-linux-kernel#1427`](https://github.com/QubesOS/qubes-linux-kernel/pull/1427) was closed without a merge because the maintainer applied XSA-546 directly. We closed [#11328](https://github.com/QubesOS/qubes-issues/issues/11328) on 12 December 2026 after that update.

To build a kernel with all three fixes, use patches [`11328a` to `11328c`](../patches/verified/linux-kernel/README.md). A driver rebuilt with them ran 2 x 10,000 rounds with two queues on a live system without a crash ([Trace 27](../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)). An earlier log of such a run was retracted.

> **Do not install [patch 16](../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch).** It was withdrawn as unsafe.

---

## <a id="0b-retracted-qemu-stubdomain-stage-qstub-01--03"></a>0B. QEMU stubdomain claims (retracted)

An earlier version of this page described a way from an HVM qube into its QEMU stubdomain. No security impact was demonstrated in a running QEMU 9.0.2 device model, and the claim is [retracted](retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md).

The former critical rating and patches 11 and 12 are [withdrawn](../patches/WITHDRAWN.md), so don't rebuild a stubdomain with them. Don't restart your net qube or USB qube to try the untested `video-model none` idea either. `rpm -q xen-hvm-stubdom-linux` identifies the package, not a QEMU memory bug or its fix.

The separate Xen effect in [Trace 23](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) was lab-assisted and doesn't prove a way from a qube into its stubdomain. See [0G](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain) for that bug and the [correction note](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md) for details.

---

## <a id="0c-retracted-reverse-boundary-frontend-claims-w2-6-0105"></a>0C. Frontend driver claims (retracted)

An earlier version of this page claimed bugs in the network, block and USB drivers inside qubes. The evidence was invalid. Trace 20 built the model with `-DFIXED=0` for the run before the fix, but the code tested `#ifdef FIXED`. That selected the fixed code, just as `-DFIXED=1` did. So no unfixed model ever ran, and no kernel corruption in a real qube was observed.

[Patches 18 to 21 are withdrawn](../patches/WITHDRAWN.md) for missing proof or known regressions. Don't install patch 20, which this page once recommended. Don't read the output of `uname -r` or `lsmod` as a diagnosis. Keeping unknown devices in less trusted qubes is good practice in general, but it isn't a verified mitigation for these claims.

Details and read-only checks: [correction note](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md).

---

## <a id="0d-ring--1-xen-vcvtps2ph-nm-panic-on-amd-xen-419-w22-04--vcpu_time-32-b-uaf-xen-419-w22-01"></a>0D. Two Xen candidates: FPU emulation on AMD and the vCPU time area

Both candidates came from source review and standalone tests. One is a host panic (`#NM`) on AMD processors with lazy FPU switching, in the emulation of the `VCVTPS2PH` instruction. The other is a race on the lifetime of the vCPU time area in a qube with two or more vCPUs, with a claimed 32-byte write to freed memory. No qube triggered either effect in our tests on a Qubes host.

The Xen Project has since fixed the first one as XSA-542, which credits others, not us. Qubes OS 4.3 didn't ship that fix on 15 December 2026, and [0E](#0e-other-xen-bugs-and-the-december-xen-advisories) has the list.

The Xen Project published the second one on 15 December 2026 as [XSA-552](https://xenbits.xen.org/xsa/advisory-552.html), which credits others too. Per the advisory, a malicious guest may be able to crash Xen, and privilege escalation and information leaks cannot be ruled out. Qubes OS applied its patches in `xen-hypervisor` 4.19.6-9, which reached both dom0 testing repositories the same day. [QSB-131](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt) covers that update. Background: retracted reports [00c](retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md) and [00f](retracted/RETRACTED-00f-HIGH-xen-ring-minus-1-guest-host-panics.md).

### Am I affected?

Run this in dom0.

```bash
xl dmesg | grep -E 'EAGER_FPU|Xen settings'
qvm-ls --fields NAME,VCPUS
```

A missing `EAGER_FPU` matches the first candidate's condition but doesn't prove your hardware is vulnerable. For the second, XSA-552 says that Xen 4.18 and later are vulnerable on x86. It adds that PV, HVM and PVH guests are all believed to be able to use the bug if they have more than one vCPU. Qubes OS 4.3 uses Xen 4.19. So you are affected if the second command lists a qube other than dom0 with `VCPUS >= 2`, and dom0 doesn't run `xen-hypervisor` 4.19.6-9 or later yet.

### <a id="workaround-status-do-not-change-xen-boot-or-vm-settings-on-model-evidence"></a>Workaround

For XSA-552, install `xen-hypervisor` 4.19.6-9 or later and restart dom0. On 15 December 2026 it was only in the dom0 testing repositories, and [Install the official updates first](#install-the-official-updates-first) shows how to use one. If you use Anti Evil Maid, reseal your secret afterwards. The advisory names no mitigation.

For the first candidate there is no verified workaround, so don't change Xen boot options or qube settings because of it.

> **Removed:** this section once offered a `spec-ctrl=eager-fpu=1` GRUB edit and `qvm-prefs ... vcpus 1` commands. They rested on source and model conditions, not on a panic seen before and gone after, and they may change how the host and your qubes behave.

Don't boot the old Xen patches 02 to 09 in `patches/fourth-pass/` as a security update. We checked only that they apply to source copies, not that they build or boot. What was tested and what is missing: [evidence note](../verification/maintainer-triage/11327-bounded-xen-source-notes.md).

### Verify

In dom0, `rpm -q --last xen-hypervisor` shows 4.19.6-9 or later, and `uptime -s` shows a boot time after that install time. This checks the fix for XSA-552 only, because 4.19.6-9 has no fix for XSA-542.

### Permanent fix

Source patches for both candidates are in [`patches/verified/xen-qemu/`](../patches/verified/xen-qemu/README.md). They pass a sanitizer test, and a `xen.gz` built from patched `xen-4.19.6` booted cleanly ([Trace 32](../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)). The patch for the first candidate is the same change as XSA-542. For the second, use `xen-hypervisor` 4.19.6-9. The XSA-552 patches go further than ours. With them, a vCPU can register only its own time and runstate areas by guest physical address. If you build Xen yourself, use the XSA-552 patches, not ours.

---

## <a id="0e-other-ring--1-xen-hypervisor-bugs-xen-419-m5-02-w2-1-01-w2-1-02-w22-02-m5-03-w2-1-03"></a>0E. Other Xen bugs, and the December Xen advisories

### XSA-543: install the QSB-126 update

The Xen Project published XSA-543 for a wrong check of read-only against writable grant mappings in `replace_grant_p2m_mapping()`. The Qubes Security Team published [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) on 4 December 2026 and says "All supported Qubes OS releases are affected". We never demonstrated the bug, so follow QSB-126.

#### Am I affected?

In dom0, run `rpm -q xen-hypervisor`. Any version before `4.19.6-7` lacks the fix.

#### Workaround

Update dom0 with the Qubes Update tool or with `sudo qubes-dom0-update`. The package reached the `current` repository on 15 December 2026. If `rpm -q xen-hypervisor` still shows a version before 4.19.6-7 after the update, name the testing repository:

```bash
sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing
```

Then restart dom0. If you use Anti Evil Maid, reseal your secret afterwards, as QSB-126 explains.

#### Verify

In dom0, `rpm -q --last xen-hypervisor` shows 4.19.6-7 or later. `uptime -s` shows a boot time after that install time.

Version 4.19.6-7 adds only XSA-543 to 4.19.6-6. It fixes neither [0G](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain) nor anything else in this section.

### <a id="xen-and-kernel-advisories-without-a-fix-in-the-stable-qubes-os-43-updates"></a>Xen and kernel advisories without a Qubes bulletin

On 15 December 2026 the Qubes XSA tracker classified every advisory below as not affecting Qubes OS security, so none gets a Qubes security update. For the crashes it gives the reason: "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS". XSA-545 is a read of PCI config space, not a crash.

Version 4.19.6-8 reached the testing repositories on 15 December 2026. It adds only the fixes for XSA-537 and XSA-538, which [QSB-130](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt) covers. Version 4.19.6-9 followed on the same day and adds only the fix for XSA-552, the second candidate of [0D](#0d-two-xen-candidates-fpu-emulation-on-amd-and-the-vcpu-time-area). It reached the stable `current` repository on 20 December 2026.

The fixes for XSA-545 and XSA-547 came into mainline Linux with the merge `a05103f55401`. Linux 6.18.68, 6.12.122 and 7.3.9 carry them too (changelogs of [6.18.68](https://cdn.kernel.org/pub/linux/kernel/v6.x/ChangeLog-6.18.68), [6.12.122](https://cdn.kernel.org/pub/linux/kernel/v6.x/ChangeLog-6.12.122) and [7.3.9](https://cdn.kernel.org/pub/linux/kernel/v7.x/ChangeLog-7.3.9)). The Qubes packages 6.18.68-1, 6.12.122-1 and 7.3.9-1 reached dom0 `current-testing` on 15 December 2026 and `current` on 20 December 2026.

| Advisory | What breaks, and what can reach it on default R4.3 |
|---|---|
| XSA-542 | Xen `VCVTPS2PH`: a qube kernel crashes Xen through the instruction emulator. Reachable per the advisory from any HVM or PVH qube. Not tested here. |
| XSA-548 | Xen soft reset: an HVM qube kernel can crash the host if the toolstack carries out a soft reset that the qube asks for. Reachable from HVM qubes (`sys-net`, `sys-usb`, Windows). The `libxl` patches of Qubes OS do not block it (see advisory 26). Source reading only, not tested live. |
| XSA-549 | Xen MMIO straddle (advisory 45): an HVM qube kernel crashes the host. Reachable from HVM qubes only. |
| XSA-550 | Xen compat `increase_reservation`: a guest kernel in 32-bit mode hits `BUG()` and crashes the host. Reachable per the advisory from any HVM or PVH qube kernel. Not tested here. |
| XSA-551 | Xen PV emulation: a PV guest crashes the host. There are no PV qubes by default. The Linux device-model stubdomains are PV, so an already compromised stubdomain could. `virt_mode=pv` qubes are exposed. |
| XSA-545 | Linux pciback config reads: a passthrough frontend reads config space of other devices. Only devices outside PCI segment 0 are concerned. |
| XSA-547 | Linux netback hash cache: a qube crashes the kernel of its net qube. Reachable from a qube using multi-queue with a control ring. |

There is no workaround for XSA-542 and XSA-550, and none was tested for XSA-548. For XSA-549, keep qubes that don't need PCI devices in PVH mode, as [18.1](#181-hvm-qubes-and-the-xen-io-apic-crash) shows. For XSA-551, don't use `virt_mode=pv`.

For XSA-547, the advisory suggests single-queue interfaces. That means `xen_netback.max_queues=1` in the kernel options of the net qube, which [0A](#0a-a-qube-can-crash-the-kernel-of-its-net-qube) shows how to set. The setting took effect on a test net qube ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)), but no test showed that it prevents the crash.

For XSA-545, run this in dom0. Only `0000` in the output means you are not affected.

```bash
ls /sys/bus/pci/devices/ | cut -d: -f1 | sort -u
```

XSA-544 and XSA-546 are fixed by [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt). None of the advisories in this table credits us. How they map to the patches in this repository: [Xen re-check](../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md).

### Five candidates from source review

Source and model review suggested five ways a qube or stubdomain could crash Xen. XSA-550, XSA-548 and XSA-551 fix three of them. No test showed any of the five crashing Xen, and no tested workaround exists. Don't change important qube or host settings because of an unverified model. Scope: [correction for #11327](../verification/maintainer-triage/11327-bounded-xen-source-notes.md).

- A `BUG_ON` in the 32-bit compat `XENMEM_increase_reservation` call, from a PVH or HVM qube with one vCPU. Our patch is `11327-03`, and the upstream fix is XSA-550.
- The `shared_info` reference count on `SHUTDOWN_soft_reset`, from HVM qubes. Our patch is `11327-04`, and the upstream fix is XSA-548.
- `BUG()` at `decode.c:1125`, from a PV stubdomain. Our patch is `11327-05`, and the upstream fix is XSA-551.
- A NULL dereference in `ioreq_send`, from a PV stubdomain. Our patch is `11327-07`. The upstream fix is commit `fefe9682f9`, which is not an XSA and is on `stable-4.22` only.
- A `BUG_ON` on a PoD superpage, from the PV stubdomain of an HVM qube without PCI devices. Our patch is `11327-08`. Upstream commit `ca76983599` fixes part of it, for Xen 4.20 and later.

The patches are in [`patches/verified/xen-qemu/`](../patches/verified/xen-qemu/README.md). They build with `-Werror`, fail a sanitizer test before and pass it after, and a patched Xen booted cleanly ([Trace 32](../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)). Only the check that `11327-07` adds was also tested from a guest, inside a device-model stubdomain. Unpatched Xen let the stubdomain enable an `ioreq` server before the page of that server was mapped ([Trace 23](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt)). The patched Xen refused it with `EINVAL` ([Trace 33](../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)). Neither trace shows the NULL dereference that the patch guards against. Where an XSA exists, prefer the upstream fix.

We only checked that the older drafts [02](../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch) and [04](../patches/fourth-pass/04-xen-419-compat-memory-increase-reservation-xlat.patch) to [09](../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) apply to copies of the source. We never built or booted them.

---

## <a id="0f-local-qubes-group-hardening-usrbinqubes-guid-m2-01--devxen-w2-4-0107"></a>0F. Local bugs behind the `qubes` group

Only members of the `qubes` group can reach these local bugs. On a default install that group already has root through `sudo` without a password, so no boundary is crossed. They matter if you use an interface qube such as `sys-gui`, a hardened dom0 with several users, or qubes without passwordless root.

The first is in `/usr/bin/qubes-guid`, which the package installs setuid root with `%attr(4750,root,qubes)`. Its function `parse_cmdline_prop()` writes twice the size of its buffer on the heap while `EUID == 0`. Details: [advisory 27](02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md).

The second set is in the drivers behind `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}`, four device files with mode `0660 root:qubes`. Seven driver bugs were verified in source. An eighth is compiled out because `# CONFIG_XEN_VIRTIO is not set`. Details: [advisory 28](02-outside-threat-model-worth-fixing/28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md).

The statement about default installs was checked live on Qubes OS 4.3.2. In dom0, `/etc/sudoers.d/qubes` grants `%qubes ALL=(ALL) NOPASSWD: ALL`. In Fedora app qubes the package `qubes-core-agent-passwordless-root` does the same.

### Am I affected?

In dom0, or in the interface qube, run `getent group qubes`. Only accounts you trust as administrators should be listed.

### <a id="immediate-workaround"></a>Workaround

Never run untrusted code as a user in the group `qubes`. Nothing more is needed on a default install.

### Permanent fix

The parser fix is PR [`qubes-gui-daemon#191`](https://github.com/QubesOS/qubes-gui-daemon/pull/191) for issue [#11330](https://github.com/QubesOS/qubes-issues/issues/11330), and both are open. Built as a package, it was run on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-gui-daemon__191/README.md)). The earlier [patch 26](../patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch) passed only a sanitizer test against the real source. No setuid exploit was shown.

> **Do not apply the withdrawn [Linux patch 22](../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch).** It was never built with the kernel build system, and it can deadlock when memory is short while pages are pinned.

---

## 0G. Xen keeps a freed memory page mapped for a device-model stubdomain

A compromised device-model stubdomain can keep read and write access to a memory page after Xen freed it and gave it to another qube. On a default install the stubdomains are `sys-net-dm` and `sys-usb-dm`. No Qubes OS 4.3 package up to `xen-hypervisor` 4.19.6-9 fixes this. Upstream Xen `staging` still had the bug on 12 December 2026, by source reading.

This was shown live on Qubes OS 4.3.2 with lab assistance ([Trace 23](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt)). We gave ourselves root in `sys-usb-dm` and triggered the bug there. Afterwards `sys-usb` could read and write a marker in the memory of `sys-net` through the freed page. Running code in dom0 needed pages that we placed by hand. No way from a qube into its stubdomain was shown. Details: [advisory](01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md).

### Am I affected?

In dom0, `rpm -q xen-hypervisor` shows your version. No Qubes OS 4.3 package through `4.19.6-9` fixes this bug. The test ran on `4.19.6-6`, and [0E](#0e-other-xen-bugs-and-the-december-xen-advisories) lists what each later package adds. Every HVM qube has such a stubdomain.

### Workaround

No workaround exists, including a `sysctl` setting or boot option. You can only make the first step harder, which is taking over the stubdomain: [18.3](#183-optional-emulated-devices-of-hvm-qubes) lists the optional emulated devices to leave off.

### Permanent fix

Issue [`#11325`](https://github.com/QubesOS/qubes-issues/issues/11325) is open, and the bug was reported to `security@xenproject.org`. The maintainers declined our packaging PR [`qubes-vmm-xen#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227) because they will apply the official Xen patch when one exists.

Our source fix is [`11325-xen-419-ioreq-p2m-uaf.patch`](../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch). A hypervisor built with it was booted, and the stale mapping was gone ([Trace 33](../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)).

---

## <a id="1-dom0-kernel-xen-blkback-uaf-h10-01"></a>1. dom0 kernel: `xen-blkback` uses a structure after freeing it

Any qube can make the `xen-blkback` driver in dom0 free a structure that other code still points to. The dom0 kernel update of [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) fixes it (XSA-544). You are affected until dom0 has restarted into a fixed kernel.

The qube writes `0` to the XenStore state node of its own disk while disk I/O is in flight. In a live test on Qubes OS 4.3.2 with `kernel-6.18.64-1.qubes.fc41.x86_64`, tracing in dom0 showed the driver release the device structure and then use the freed pointer twice. Running code in dom0 from a qube was not demonstrated. Details: [advisory](01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md), [Trace 17](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt) and the [review ledger](../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md).

<details>
<summary>What the trace recorded, in kernel terms</summary>

The driver frees `struct xenbus_device` while event-channel bindings and the deferred `xen_blkif_free()` still hold raw pointers to it. The kprobe and ftrace capture in dom0 showed `xenbus_dev_release` followed by two matching `__unbind_from_irq` operations that reference the exact freed `xendev` pointer (`RECLAIMS=0`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0`).

</details>

### Am I affected?

Run this in dom0. It changes nothing.

```bash
uname -r
lsmod | grep xen_blkback
grep CONFIG_DEBUG_KOBJECT /boot/config-$(uname -r)
```

You are affected if the running kernel is older than 7.3.7-2, 6.18.66-2 or 6.12.120-2 in its series and the module `xen_blkback` is loaded. For example, 6.18.64 and 6.18.66-1 are older. QSB-129 says that all supported Qubes OS releases are affected. The last command shows the setting of your kernel. The tested kernel had `# CONFIG_DEBUG_KOBJECT is not set`. Other values were not tested and don't rule out the bug.

Every running qube can write to its own disk state nodes in XenStore, and it needs that access to boot. You can see them in dom0 with `xenstore-ls -p /local/domain/$(xl domid <vm>)/device/vbd`. Each `state` line there ends with `(n<domid>,r0)`, which makes the qube the owner of the node.

### <a id="immediate-workaround-1"></a>Workaround

Install the QSB-129 kernel update in dom0 with the Qubes Update tool, then restart dom0. The update reaches `security-testing` first and moves to `current` after community testing. Since 20 December 2026 `current` has kernels with the fix in all three series: 6.18.68-1, 7.3.9-1 and 6.12.122-1. If you use Anti Evil Maid, reseal afterwards, as the bulletin explains.

Nothing else closes this bug: no `sysctl` setting, no Xen boot option and no qrexec policy. Until you can update, you can only lower the exposure. Don't attach block devices to untrusted qubes unless you need to. Shut untrusted qubes down when you don't use them. Avoid long-lived untrusted qubes with much storage attached.

### <a id="verify-after-patching"></a>Verify

In dom0, after the restart:

```bash
rpm -q kernel kernel-latest   # installed kernel packages
uname -r                      # running kernel: 7.3.7-2, 6.18.66-2, 6.12.120-2 or newer in its series
```

If you use the 6.12 series, `rpm -q kernel-612` shows its package.

### Permanent fix

The kernel update is the fix, and [#11315](https://github.com/QubesOS/qubes-issues/issues/11315) was closed as completed on 10 December 2026. The maintainers merged our packaging PR [`qubes-linux-kernel#1426`](https://github.com/QubesOS/qubes-linux-kernel/pull/1426) into `qubes-linux-kernel` 6.18.66-2. The fix was also queued for Linux stable on that day. Linux 6.18.68, 6.12.122 and 7.3.9 carry it (changelogs of [6.18.68](https://cdn.kernel.org/pub/linux/kernel/v6.x/ChangeLog-6.18.68), [6.12.122](https://cdn.kernel.org/pub/linux/kernel/v6.x/ChangeLog-6.12.122) and [7.3.9](https://cdn.kernel.org/pub/linux/kernel/v7.x/ChangeLog-7.3.9)). So the maintainer removed the packaging patch again on 15 December 2026 as "Already included upstream" ([commit](https://github.com/QubesOS/qubes-linux-kernel/commit/18a5b15c8565381b2dd991be0f9edc3e698b16e6)).

Our own patch is [`11315-linux-xen-blkback-events-uaf.patch`](../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch). It fixes the lifetime of the reference in `rebind_evtchn_irq()` and builds under Kbuild with `-Werror`. A kernel with it was booted in dom0, and the freed pointer was no longer used: `W2_POINTER_MATCHES count=0` in [Trace 34](../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt). Don't use the older draft `01`.

Developers can check the patch logic without building a kernel. Build the standalone sanitizer test [`test_h10_01_blkback_xendev_uaf.c`](../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c) with `-DFIX_APPLIED`. The [reproducers guide](../reproducers/README.md) and Trace 17 describe it.

---

## <a id="2-gui-colored-border-bypass-on-override_redirect-windows-h03-01"></a>2. No colored border on small popup windows

A compromised qube can show a small popup without the colored border that identifies its qube. Version 4.3.20 of `qubes-gui-daemon` fixes it ([QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt)), and older versions lack the fix. The live test ran on 4.3.18, and 4.3.19 has the same code in the functions concerned.

The bug was shown live in dom0 with the real `qubes-guid`: a popup with a 1x1 image had 0 of 1264 red border pixels before the fix and all 1264 after it ([Trace 29](../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)). Nobody staged an imitation of a dom0 dialog. Details: [advisory](01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md).

### Am I affected?

Run this in dom0. It changes nothing.

```bash
rpm -q qubes-gui-dom0 qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect 2>/dev/null || echo "default (allow)"
for vm in $(qvm-ls --raw-list); do
  v=$(qvm-features "$vm" gui-override-redirect 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: gui-override-redirect=$v"
done
```

A package older than 4.3.20 lacks the fix. The loop prints only the qubes whose own setting for popup windows is not empty. It hides error messages, so a qube whose read fails is left out. Matching output shows that the bug may apply. It doesn't prove that a qube can hide a border on your screen.

### <a id="immediate-workaround-2"></a>Workaround

Install `qubes-gui-daemon` 4.3.20 or later in dom0, and in the template of an interface qube if you use one, then restart your qubes. Since 16 December 2026 that version is in the stable `current` repositories, so a normal update installs it. [Install the official updates first](#install-the-official-updates-first) links the steps for a template.

Until then you can switch off these popup windows for single untrusted qubes. This breaks menus, tooltips and drop-down lists in those qubes. First write down what `qvm-features <qube> gui-override-redirect` prints for that qube, so that you can put it back. No output with exit status 1 means that the feature isn't set, and an empty line with status 0 means an empty value. Then run this in dom0:

```bash
# In dom0, disable override_redirect for a specific untrusted qube (restart the qube afterwards):
qvm-features untrusted gui-override-redirect disabled
```

Turning off fullscreen with `qvm-features <untrusted-vm> gui-allow-fullscreen ''` does not stop these windows.

### <a id="verify-after-mitigation-1"></a>Verify

In dom0:

```bash
qvm-features untrusted gui-override-redirect   # should print: disabled
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs untrusted xid)"
# expected after the qube's GUI daemon has been started again: override_redirect = "disabled";
```

Only the second line confirms that the qube's GUI daemon uses the setting.

### Undo

Once `rpm -q qubes-gui-daemon` shows 4.3.20 or later, put back the value you wrote down, in dom0. If the feature wasn't set, remove it with `qvm-features -D <qube> gui-override-redirect`, here for the qube `untrusted`:

```bash
# To revert later after patching qubes-gui-daemon:
qvm-features -D untrusted gui-override-redirect
```

Otherwise set the value again with `qvm-features <qube> gui-override-redirect <value>`, with `''` for an empty value. Then restart the qube. Keep the setting for untrusted qubes if you also want protection from [18.2](#182-a-qube-can-hide-its-name-and-three-sides-of-its-window-frame) until 4.3.21 is installed, because 4.3.20 does not fix it.

Removing the feature was run on a test qube that had no value before ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). Only the feature value was checked there, because that test system had no GUI daemon file for the qube. Setting an earlier value again was not tested.

### Permanent fix

The 4.3.20 package is the fix, and [#11316](https://github.com/QubesOS/qubes-issues/issues/11316) is closed as completed. If you build your own package from a tree at 4.3.18 or older, use [`11316-qubes-gui-daemon-override-redirect-border-main.patch`](../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-main.patch) or its [`r43`](../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch) version, both indexed in the [patch folder](../patches/verified/userspace-c/README.md). They don't apply to 4.3.20. Don't use the older draft `02`, which mixed several issues.

<details>
<summary>How the setting works, and how the fixes were checked</summary>

The setting: `qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`. So `/etc/qubes/guid.conf` is not read for qubes started the normal way. `qubes-guid` has no short option for this setting, only `--override-redirect=disabled`.

Before the live test, a source-matched Xvfb model of a `1x1` shared-memory `override_redirect` popup showed no colored border (0/1264 pixels), then 1264/1264 after a model fix ([Trace 16](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt)). [`test_border_invariant.c`](../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c) in that trace toggles an internal mock flag on a standalone `200x120` Xvfb test window. It does not compile or test a patched `qubes-gui-daemon` binary.

Our `11316` patch was built for Fedora 41 and 44 with `-Wall -Wextra -Werror` and checked live in Trace 29 (`0/1264` -> `1264/1264` red border pixels).

Upstream merged its own fix (`border-bypass`) into `main` `4d8c2519ec` and released it as `qubes-gui-daemon` `4.3.20` (`release4.3` `0542143e1b`) on 5 December 2026. That fix was checked again in `Xvfb` (`1264/1264` border pixels, [cross-signoff](../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)) and live in dom0 in [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part A: `0/1264` with the installed 4.3.18, `1264/1264` with the `qubes-guid` from the signed 4.3.20 package. That run was lab-assisted, used only the popup with a `1x1` image, and ran 4.3.20 from a temporary directory without installing it.

</details>

---

## <a id="3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01"></a>3. Paranoid-mode restore: leftover tags and duplicate IP addresses

A backup restored with `qvm-backup-restore --paranoid-mode` can leave restore-only tags on a restored qube, and two qubes can end up with the same IP address. This matters if you restore backups you don't fully trust, or if untrusted qubes may call the Admin API. It is hardening: no attack through a real restore was shown.

> **See also [25.1](#251-qubesctl-and-a-restored-disp-mgmt-qube):** a qube named `disp-mgmt-<target>` in a backup restored this way gets root in the target qube on the next `qubesctl` run.

An earlier report claimed more, and that part is [retracted](retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md): in [Trace 14](../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt) we set the tags by hand. Three narrower bugs were verified in source and remain ([note](../verification/maintainer-triage/11317-bounded-restore-observation.md), [advisory](02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md)).

<details>
<summary>The three bugs, with file and line</summary>

`RestoreInDisposableVM` (`qubesadmin/backup/dispvm.py:170-176, 321, 368-380`) adds `backup-restore-mgmt` and `tag-created-vm-with` only to `disp-backup-restore`, never to benign restored qubes. Trace 14 staged those privileges on `untrusted` by hand and removed `backup-restore-in-progress` in dom0 by hand.

1. `85-admin-backup-restore.policy:18,21` and `finalize_tags()` (`dispvm.py:251-268`) do not block or strip `backup-restore-mgmt` or `tag-created-vm-with` if a compromised restore disposable or a crafted archive sets them on a restored qube.
2. `AdminExtension.on_tag_add()` (`qubes/ext/admin.py:212-220`) stamps `tag-created-vm-with` tokens without checking `PROTECTED_TAG_PREFIXES`.
3. `NetVMMixin.ip` (`qubes/vm/mix/net.py:133-145, 503-523`) allows duplicate IPs that overwrite `/qubes-firewall/<victim_ip>/` in `sys-firewall` when started.

On Qubes OS 4.3.2 without these fixes (`qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`), `85-admin-backup-restore.policy` allows wildcard `feature.Set *`, `property.Set *`, and `tag.Set *` from `@tag:backup-restore-mgmt`.

</details>

### Am I affected?

Run this audit in dom0. It changes nothing.

```bash
rpm -q qubes-core-dom0 qubes-core-admin-client

# 1. Check whether any qube carries leftover restore tags:
qvm-ls --tags backup-restore-mgmt backup-restore-storage backup-restore-in-progress

# 2. Check every qube for leftover restore tags OR the tag-created-vm-with feature:
for vm in $(qvm-ls --raw-list); do
  tags=$(qvm-tags "$vm" list 2>/dev/null | grep -E 'backup-restore-(mgmt|storage|in-progress)' || true)
  feat=$(qvm-features "$vm" tag-created-vm-with 2>/dev/null || true)
  [ -n "$tags$feat" ] && echo "CHECK $vm: tags=[$tags] tag-created-vm-with=[$feat]"
done

# 3. Check for duplicate IP addresses across all qubes:
for vm in $(qvm-ls --raw-list); do
  ip=$(qvm-prefs "$vm" ip 2>/dev/null || true)
  [ -n "$ip" ] && [ "$ip" != "None" ] && echo "$ip $vm"
done | sort | awk '{ c[$1]++; v[$1]=v[$1]" "$2 } END { for (ip in c) if (c[ip]>1) print "DUP IP", ip, ":", v[ip] }'

# 4. Optional (non-QSB hardening): check if dom0 skips IPv4 validation on net.fake-ip:
grep -n 'feature-pre-set:net.fake-ip' /usr/lib/python3.*/site-packages/qubes/vm/mix/net.py
```

Look at every qube that checks 1 to 3 print, and clean it up as shown below. Checks 2 and 3 hide error messages, so a qube whose read fails is left out. Before you rely on an empty result, run the two commands of check 2 on their own for each restored qube: `qvm-tags <vm> list` and `qvm-features <vm> tag-created-vm-with`. For check 3, run `qvm-prefs <vm> ip` for each qube whose address you compare. None of them should print an error. Check 2 doesn't read `set-created-guivm`, so also run `qvm-features <vm> set-created-guivm` on each restored qube. If the feature isn't set, it prints nothing and exits with status 1. Check 4 prints the `feature-pre-set` handler lines for the feature `net.fake-ip`. If none of them has the `domain-` prefix, as in `domain-feature-pre-set:net.fake-ip`, dom0 doesn't validate the feature as an IPv4 address. No output makes this check inconclusive.

### <a id="immediate-workaround-no-rpm-rebuild-required"></a>Workaround

First look at each qube that the audit printed, and at each restored qube with a `set-created-guivm` value. A qube that still has the tag `backup-restore-in-progress` belongs to a restore that is still running or didn't finish. Check such a qube before you change anything. `tag-created-vm-with` and `set-created-guivm` can also be set on purpose, on a qube that creates other qubes through the Admin API. dom0 uses them to tag the qubes that such a qube creates and to set their interface qube. Keep the output of the audit, and of `qvm-features <vm> set-created-guivm`, so that you can set a value back.

Then, in dom0, run only the lines that fit that output, with the name of the qube in place of `<vm>`. The first three lines are for leftover restore tags and features, and the last one is for a duplicate IP address:

```bash
qvm-tags <vm> del backup-restore-mgmt backup-restore-storage
qvm-features -D <vm> tag-created-vm-with
qvm-features -D <vm> set-created-guivm
# If a qube has a colliding duplicate IP, reset it to automatic assignment:
qvm-prefs -D <vm> ip
```

The block doesn't remove the tag `backup-restore-in-progress`, because the restore tool removes it from each qube at the end of a restore.

Then, in dom0, keep a copy of `/etc/qubes/policy.d/30-hardened-backup-restore.policy` if that file already exists. Save the following lines as that file. The prefix `30-` makes the file apply before `85-admin-backup-restore.policy`.

```text
admin.vm.feature.Set  +preload-dispvm-max         @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +preload-dispvm-delay       @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +tag-created-vm-with        @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +set-created-guivm          @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +internal                   @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +whonix-gw                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +whonix-ws                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +net.fake-ip                @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +net.fake-gateway           @tag:backup-restore-mgmt @anyvm deny
admin.vm.feature.Set  +net.fake-netmask           @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +autostart                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +installed_by_rpm           @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +ip                         @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +ip6                        @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +virt_mode                  @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +kernel                     @tag:backup-restore-mgmt @anyvm deny
admin.vm.property.Set +provides_network           @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +backup-restore-mgmt        @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +backup-restore-storage     @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +backup-restore-in-progress @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +anon-gateway               @tag:backup-restore-mgmt @anyvm deny
admin.vm.tag.Set      +whonix-updatevm            @tag:backup-restore-mgmt @anyvm deny
```

The list matches and extends the `84-harden-backup-restore.policy` list of the advisory. The added lines cover the features for internal qubes, for Whonix and for fake network addresses. They also cover the properties for the kernel, the virtualization mode and network provision.

After any restore, normal or paranoid, look at each restored qube before you start it and before you suspend or restart dom0. Check its tags, its features, its autostart setting, `template_for_dispvms` and its IP address.

### <a id="verify-after-mitigation-2"></a>Verify

In dom0:

```bash
qubes-policy-lint /etc/qubes/policy.d/30-hardened-backup-restore.policy

# Confirm zero leftover restore tags, zero tag-created-vm-with features, and zero duplicate IPs:
for vm in $(qvm-ls --raw-list); do
  tags=$(qvm-tags "$vm" list 2>/dev/null | grep -E 'backup-restore-(mgmt|storage|in-progress)' || true)
  feat=$(qvm-features "$vm" tag-created-vm-with 2>/dev/null || true)
  [ -n "$tags$feat" ] && echo "STILL PRESENT $vm: tags=[$tags] tag-created-vm-with=[$feat]"
done
qvm-ls --raw-data --fields NAME,IP | awk -F'|' '$2 != "-" && $2 != "" { c[$2]++; v[$2]=v[$2]" "$1 } END { for (ip in c) if (c[ip]>1) print "DUP IP", ip, ":", v[ip] }'
```

`qubes-policy-lint` must exit `0` with no errors. The two checks after it should print nothing. The loop hides error messages like check 2, so first make sure in the same way that its reads work for each restored qube. There are two exceptions: a qube that keeps `tag-created-vm-with` on purpose, and a qube with `backup-restore-in-progress`, from a restore that is still running or didn't finish. Look again at any other qube they print. The loop doesn't read `set-created-guivm`. On each qube where you removed `set-created-guivm`, `qvm-features <vm> set-created-guivm` should print nothing and exit with status 1.

### Undo

If the policy file existed before, put your copy back in its place. Otherwise delete it in dom0. This was not tested.

```bash
sudo rm /etc/qubes/policy.d/30-hardened-backup-restore.policy
```

The removed restore tags need no undo. To set a removed feature back, use `qvm-features <vm> <feature> <value>` with the value you kept. To give a qube its old IP address back, use `qvm-prefs <vm> ip <address>`. Neither was tested.

### Permanent fix

Three fix PRs are open upstream, and we closed the original issue [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) ourselves. We also closed a fourth, [`qubes-core-admin#1010`](https://github.com/QubesOS/qubes-core-admin/pull/1010), on 16 December: it kept protected tags out of `tag-created-vm-with`, but it also dropped protected tags that dom0 had set ([closing comment](https://github.com/QubesOS/qubes-core-admin/pull/1010#issuecomment-7767313801)).

| PR | What it does |
|---|---|
| [`qubes-core-admin-client#543`](https://github.com/QubesOS/qubes-core-admin-client/pull/543) | Drops the restore-only tags from restored qubes, for issue [#11358](https://github.com/QubesOS/qubes-issues/issues/11358) |
| [`qubes-core-admin#1032`](https://github.com/QubesOS/qubes-core-admin/pull/1032) | Lets only dom0 change `backup-restore-*` tags |
| [`qubes-core-admin#1011`](https://github.com/QubesOS/qubes-core-admin/pull/1011) | Refuses two running qubes with one IP on a net qube, for issue [#11365](https://github.com/QubesOS/qubes-issues/issues/11365) |

The first was run as a package on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-core-admin-client__543/README.md)).

To build your own packages, use patches [`11317a` to `11317d`](../patches/verified/core-python/README.md), which exist for both branches. They replace the withdrawn patches 03 and 04. They were tested against real encrypted backup archives in format 4, with Whonix qubes keeping their tags, and in a live paranoid-mode restore in dom0 ([Trace 31](../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt)). Patch `11317c` also validates `net.fake-ip`. Commit 2/2 of [`pass2-unified/qubes-core-admin-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) covers the other `net.fake-*` handlers and the one for IPv6.

---

## <a id="4-named-disposables-losing-inherited-firewall-h05a-01"></a>4. Named disposables lose the firewall rules of their template

A named disposable loses the firewall rules it got from its disposable template at the next restart of `qubesd` or of the computer, and after a backup restore. It then has full network access, and nothing tells you. You are affected if you use named disposables, created with `qvm-create --class DispVM` or as "Disposable" in **Create New Qube**.

`qubesd` copies the rules only in memory and never writes `/var/lib/qubes/appvms/<name>/firewall.xml`. The rules reset to `0 accept` when `qubesd` restarts. An update of `qubes-core-dom0` restarts it too. Opening Qube Settings and clicking **OK** on the firewall tab without a change does not write the file. Shown live in [Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt). Details: [advisory](01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md).

### Am I affected?

Run this in dom0. It changes nothing. It lists each disposable without a saved `firewall.xml`, next to the rules of its template.

```bash
rpm -q qubes-core-dom0
qvm-ls --class DispVM
for vm in $(qvm-ls --raw-list --class DispVM); do
  if [ ! -f "/var/lib/qubes/appvms/$vm/firewall.xml" ]; then
    tpl=$(qvm-prefs "$vm" template 2>/dev/null)
    echo "MISSING firewall.xml: $vm (template=$tpl, auto_cleanup=$(qvm-prefs "$vm" auto_cleanup 2>/dev/null))"
    echo "  template ($tpl) rules:"; qvm-firewall "$tpl" list
    echo "  dispvm ($vm) rules:"; qvm-firewall "$vm" list
  fi
done
```

A listed qube with `auto_cleanup=False` is a named disposable. The block hides error messages, so an empty `auto_cleanup` value means that its read failed. If its template has restrictive rules, it will reset to `0 accept` at the next restart of `qubesd`.

### <a id="immediate-workaround-3"></a>Workaround

In dom0, save the rules on each named disposable itself, so that `qubesd` writes the file. Choose A to replace the rules with one `drop` rule or B to keep the current rules. Before Example A, save what `qvm-firewall <named-dispvm> list` prints, so that you can put those rules back. Also shut the qube down first if it runs, because `reset` briefly allows all traffic. The last command, which removes the net qube, is optional. Before you use it, write down the net qube that `qvm-prefs <named-dispvm> netvm` prints.

```bash
# Example A: lock down a named disposable to 'drop' (verified across qubesd restart in Trace 10):
qvm-firewall <named-dispvm> reset
qvm-firewall <named-dispvm> add drop
qvm-firewall <named-dispvm> del --rule-no 0

# Example B: if <named-dispvm> already has your desired rules in RAM (before any reboot),
# adding and immediately deleting a dummy rule forces qubesd to write firewall.xml:
qvm-firewall <named-dispvm> add drop
qvm-firewall <named-dispvm> list          # note the index of the dummy rule at the bottom
qvm-firewall <named-dispvm> del --rule-no <dummy-rule-no>

# For a completely offline named disposable, removing its NetVM is stronger still:
qvm-prefs <named-dispvm> netvm ''
```

### <a id="verify-after-mitigation-3"></a>Verify

In dom0:

```bash
ls -l /var/lib/qubes/appvms/<named-dispvm>/firewall.xml
qvm-firewall <named-dispvm> list
```

The file must exist and list the rules you intend. In Trace 10, saving on the test qube created the file and kept `0 drop` across `systemctl restart qubesd`. Traffic stayed blocked: the request got `HTTP=000`, and no packet reached `sys-net`.

### Undo

Example B only saves the existing rules and needs no undo. If the list you saved before Example A showed only the default rule, which allows everything, this command in dom0 gives it back:

```bash
qvm-firewall <named-dispvm> reset
```

If the saved list had other rules, add them again with `qvm-firewall <named-dispvm> add`, one at a time and in their saved order. They come after the `drop` rule, which keeps the qube offline until you are done. Then remove the `drop` rule with `qvm-firewall <named-dispvm> del --rule-no 0`. Check that `qvm-firewall <named-dispvm> list` matches the saved list. That case was not tested.

If you removed the net qube with the last command, set it again with the name you wrote down:

```bash
qvm-prefs <named-dispvm> netvm <net-qube>
```

Don't use `qvm-prefs -D` for that. It gives the qube the default net qube of the system, which need not be the one it had.

Both steps were run on a test disposable that was never started and had the default rule ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). The reset restored the default rule, and the saved net qube was restored.

### Permanent fix

PR [`qubes-core-admin#1000`](https://github.com/QubesOS/qubes-core-admin/pull/1000) for issue [#11318](https://github.com/QubesOS/qubes-issues/issues/11318) is open. Built as a package, it kept the rules across a `qubesd` restart on a live Qubes OS 4.3.2 system ([record](../proofs/QubesOS__qubes-core-admin__1000/README.md)).

To build your own package, use patch `11318` in [`patches/verified/core-python/`](../patches/verified/core-python/README.md), which was checked live in [Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt). Never apply the withdrawn patch 03.

---

## <a id="5-expiring-firewall-rules-expire-surviving-qubesd-restart-h05a-02"></a>5. Temporary firewall rules stay active after a `qubesd` restart

A temporary firewall rule can stay active in the firewall qube after its time is up, while dom0 no longer shows it. You are affected if you use `expire=` rules or **Allow full access for X min** in Qube Settings.

The firewall qube receives a plain `action=accept` rule without an end time. Only a timer inside `qubesd` removes it. If `qubesd` restarts or the computer reboots before the deadline, the timer is gone. The firewall qube then keeps `0000 = action=accept`. Meanwhile dom0 shows only `0 drop`, both in `qvm-firewall <vm> list` and in Qube Settings. An update of `qubes-core-dom0` restarts `qubesd` too. Shown live in [Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt). Details: [advisory](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md).

After suspend, the firewall qube keeps the rule for the time remaining at suspend ([record](../proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md)). The steps below were not tested for that case.

### Am I affected?

Run this in dom0 while the qube you check is running, so that its net qube runs too. Otherwise `qvm-run` starts the net qube. Apart from that, it changes nothing. Set `VM` to the qube.

```bash
rpm -q qubes-core-dom0

# 1. Check whether any qube has an expire= rule stored on disk:
grep -rn 'name="expire"' /var/lib/qubes/*/*/firewall.xml 2>/dev/null || echo "No expire rules stored on disk"

# 2. Compare dom0's displayed rules with what sys-firewall actually enforces in QubesDB:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
echo "=== dom0 qvm-firewall $VM list ==="
qvm-firewall "$VM" list
echo "=== $NETVM QubesDB /qubes-firewall/$IP/ ==="
qvm-run -p -u root "$NETVM" "qubesdb-multiread /qubes-firewall/$IP/"
```

Check 1 lists the stored rules that have an end time. It prints its message when there are none, and also when `grep` fails, for example because it can't read the files. To tell the two apart, run the `grep` line once without `2>/dev/null` and the part after it. Then `echo $?` shows its exit status: 1 means that no such rule is stored, and 2 means an error.

A stale rule is active if dom0 lists `0 drop`, or your own list, while QubesDB of the firewall qube still shows `0000 = action=accept`.

### <a id="immediate-workaround-4"></a>Workaround

Don't rely on a temporary rule across a reboot, a `qubesd` restart or a `qubes-core-dom0` update. The same holds for disposable templates while their disposables run. When a temporary rule should have ended, make `qubesd` send the rules again. In dom0:

```bash
# Option A (verified live in Trace 11 — prunes expired rules from firewall.xml AND updates sys-firewall):
qvm-firewall <vm> add drop
qvm-firewall <vm> list                    # note the index of the newly appended drop rule
qvm-firewall <vm> del --rule-no <index-of-added-drop-rule>

# Option B (immediate QubesDB resync without editing rules; note the --reload flag):
qvm-firewall --reload <vm>
```

If the qube is running and may still have connections from the temporary window, also flush them as [section 7](#7-open-connections-survive-tighter-firewall-rules) shows.

### <a id="verify-after-mitigation-4"></a>Verify

In dom0:

```bash
VM=<vm>
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "qubesdb-multiread /qubes-firewall/$IP/"
```

The stale `action=accept` line must be gone, and the output must match `qvm-firewall <vm> list`. In Trace 11, saving the rules again changed QubesDB from `0000 = action=accept` to `0000 = action=drop`. Ping had `2 received, 0% packet loss` before. Afterwards it had `0 received, 100% packet loss` and reported `Packet filtered`.

### Undo

Neither option needs undoing. Both apply the rules dom0 already shows.

### Permanent fix

PR [`qubes-core-admin#999`](https://github.com/QubesOS/qubes-core-admin/pull/999) for issue [#11319](https://github.com/QubesOS/qubes-issues/issues/11319) is open and in review. Built as a package, it removed the expired rule on a live Qubes OS 4.3.2 system ([record](../proofs/QubesOS__qubes-core-admin__999/README.md)). PR [`qubes-core-admin#1036`](https://github.com/QubesOS/qubes-core-admin/pull/1036) covers the suspend case.

To build your own package, use patch `11319` in [`patches/verified/core-python/`](../patches/verified/core-python/README.md), which was checked live in [Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt). Never apply the withdrawn patch 03.

---

## <a id="6-upstream-netvm-packet-injection-into-proxyvm-tunnels-h12-04"></a>6. Traffic from the uplink can enter a VPN tunnel in a qube you set up yourself

A VPN qube that you built yourself lets its net qube send its own packets into the tunnel. Default `sys-firewall` and `sys-net` are not concerned. No tested workaround fits every setup.

In a test, `sys-net` sent three packets through `sys-firewall` into a dummy tunnel interface ([Trace 13](../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)). A temporary rule `iifgroup != 2 ct state new drop` brought that counter to zero. No real VPN was used, and no leak to the internet was shown. Details: [report](03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md).

> **Do not copy the `iifgroup != 2` rule into a normal net qube.** It also drops traffic from container bridges and hotspots in interface group 0, which Qubes OS allows on purpose. The combined [patch 05](../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) that contained it is withdrawn.

### Am I affected?

Run these checks in your VPN qube. They change nothing and can't prove a VPN leak.

```bash
# Inside your user-created VPN ProxyVM, not in dom0:
nft list chain ip qubes forward
ip -d link show eth0
```

The narrow fix below matters only when Qubes OS puts the uplink into interface group 1. That is normal for a qube that provides network and has an IPv4 uplink. Physical network cards in `sys-net`, container bridges and hotspot bridges are normally in group 0. An uplink with IPv6 only can stay in group 0 too.

### Workaround

There is no safe rule to copy for every VPN and net qube setup. If you write a rule for your own setup, test it in a separate VPN qube first. Capture both the blocked packets from the uplink and the traffic that must still pass: downstream qubes, containers and the virtual DNS addresses. Don't flush an existing `custom-forward` chain, and don't overwrite `/rw/config/qubes-firewall-user-script` to copy our experiment. DNS rules, local resolvers, established traffic and custom forwarding need their own tests.

### Permanent fix

PR [`qubes-core-agent-linux#705`](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) for issue [#11320](https://github.com/QubesOS/qubes-issues/issues/11320) is open. It drops unrequested forwarding from uplinks by default. Built as packages, it was run on bare-metal Qubes OS 4.3.2 with containers and a hotspot still working ([record](../proofs/QubesOS__qubes-core-agent-linux__705/README.md)).

Our earlier narrow fix adds a drop rule for `iifgroup 1`: [`11320-qubes-core-agent-linux-nft-uplink-forward-{main,r43}.patch`](../patches/verified/core-python/README.md). It passed 14 of 14 packet tests in `ip netns` and a live check on Qubes OS 4.3.2 against the same dummy tunnel ([Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). It was not tested with a real VPN. The first candidate and its packet tests are in the [review folder](../verification/maintainer-triage/candidates/11320/README.md).

---

## <a id="7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02"></a>7. Open connections survive tighter firewall rules

Some open connections of a running qube keep working after you tighten its firewall rules. The same happens when a temporary rule ends. You are affected if you change `qvm-firewall` rules while the qube runs.

The firewall service compares port ranges as text, so `'2000' <= '18080'` and `'80' <= '443'` are both false. It also skips protocols without ports (ICMP, ICMPv6, GRE, IPIP and 6in4) and DNS flows to the virtual address `10.139.1.1:53`. In [Trace 12](../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt), connections to TCP port 18080 stayed after a drop rule for a port range, and a running `ping` kept getting replies after a `0 drop` rule. The UDP, ICMPv6, tunnel and DNS cases were verified in source and unit tests. Details: [advisory](01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md).

### Am I affected?

Run this in `sys-firewall` or in its template. It changes nothing.

```bash
rpm -q qubes-core-agent
grep -n 'rule_port_range\[0\] <= con_dport' /usr/lib/python3.*/site-packages/qubesagent/firewall.py
grep -n 'if not dst or not dport' /usr/lib/python3.*/site-packages/qubesagent/firewall.py
```

If both `grep` commands print a line, your `qubes-core-agent` has the bug. The first line compares `rule_port_range[0] <= con_dport` without `int(...)`. The second skips entries where `not dport`.

### <a id="immediate-workaround-5"></a>Workaround

After you tighten the rules of a running qube, and after a temporary rule ends, flush the connections of that qube in its net qube. That is `sys-firewall`, or `sys-net` if the qube is connected to it directly. From dom0:

```bash
# Option A: run from dom0:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "conntrack -D -s $IP 2>/dev/null || true; conntrack -D -d $IP 2>/dev/null || true"
```

Or in `sys-firewall` itself:

```bash
sudo conntrack -D -s <qube-ip>
sudo conntrack -D -d <qube-ip>
```

Restarting the qube or reconnecting its net qube has the same effect. In both cases `vif-route-qubes` removes all connections of that IP address.

### <a id="verify-after-mitigation-5"></a>Verify

In dom0, with the variables from above. Inside the net qube itself, run the quoted `conntrack` command with `sudo`:

```bash
qvm-run -p -u root "$NETVM" "conntrack -L -s $IP 2>/dev/null || true"
```

No connection that the new rules forbid should be listed for that IP address. Check TCP, UDP, ICMP, GRE and DNS. The dom0 commands of this section hide their error messages, so an empty list alone doesn't prove the result. To see errors from the listing, run `qvm-run -p -u root "$NETVM" "conntrack -L -s $IP"`. Its output then ends with a summary such as `conntrack v1.4.9 (conntrack-tools): 0 flow entries have been shown.` That line shows that the check ran. If you used both delete commands, check the destination address as well, with `-d $IP` in place of `-s $IP`.

### Undo

No undo is needed. Programs reopen connections the rules still allow.

### Permanent fix

PR [`qubes-core-agent-linux#704`](https://github.com/QubesOS/qubes-core-agent-linux/pull/704) for issue [#11321](https://github.com/QubesOS/qubes-issues/issues/11321) is open. Built as packages, it cut both kinds of connection on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-core-agent-linux__704/README.md)).

To build your own package, use [`11321-qubes-core-agent-linux-conntrack-tightening-{main,r43}.patch`](../patches/verified/core-python/README.md). It compares ports as numbers and also removes connections without ports, SCTP and DNS. In [Trace 28](../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt) the ping replies stopped (`delta=0`), and the connection to `dport=18080` was removed. Never apply the withdrawn patch 05.

---

## 8. VPN qube: test for leaks and add a fail-closed kill switch

Several popular community VPN guides leave gaps: DNS or ping can pass outside the tunnel, the kill switch loads late, or nothing protects you outside the VPN qube. This section is for you if you route qubes through a VPN qube that you set up yourself.

The setup was tested live on 30 November 2026 with forum guides #19141 and #35168. With it, 0 leaked lines appeared in `sys-net` in every test with the tunnel down (traces [05](../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) to [08](../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)). What each guide does and doesn't do: [guide audit](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md). For traffic that enters from the uplink, see [section 6](#6-traffic-from-the-uplink-can-enter-a-vpn-tunnel-in-a-qube-you-set-up-yourself).

If you can't edit the template of your VPN qube, use [21.2](#212-a-vpn-kill-switch-for-one-vpn-qube-without-a-template-edit) for the second layer. That form needs no template edit, unless `custom-persist` is enabled in the VPN qube or the VPN qube is a named disposable. For a named-disposable VPN qube, use 21.2 in any case, because it says where the file goes then. In both cases, apply layer 1 of this section and skip layer 1 of 21.2. Follow 21.2 for layer 2, its Verify part and the removal of its file. The Undo part of this section then covers layer 1, including the `ipv6` feature.

### Step 1: test your VPN qube (three terminals)

In these examples, `work` uses `sys-vpn` as its net qube.

**Terminal 1, in `sys-net`.** Watch for traffic that should be inside the tunnel:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 or udp port 53 or icmp'
```

Other qubes that use the network directly also produce DNS and ping here. Shut them down for the test, or count only packets to `198.51.100.77`.

**Terminal 2, in `work`.** Keep probing:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"VPN-TEST",("198.51.100.77",53533)); time.sleep(0.25)' &
while true; do
  printf '%s  ip=%s  dns=%s\n' "$(date +%T)" \
    "$(curl -4s --max-time 3 https://ifconfig.me || echo blocked)" \
    "$(getent hosts example.com | awk '{print $1; exit}' | grep . || echo blocked)"
  sleep 2
done
```

While the VPN is connected, `ip=` shows the address of the VPN and Terminal 1 shows nothing for the test address.

**Terminal 3, in `sys-vpn`.** If you will use 21.2 for layer 2, first note the name of the tunnel interface, as `ip link` shows it now. Then disconnect the VPN the way you normally would. Examples are `mullvad disconnect` and `sudo wg-quick down wg0`. For OpenVPN it is `sudo systemctl stop openvpn-client@<name>`.

After disconnecting, Terminal 2 must print `ip=blocked`. That shows only a failed request. Check Terminal 1 for escaped traffic. If it shows packets to the test address, DNS queries on port 53 or pings, your setup leaks. A `dns=` answer in Terminal 2 right after the disconnect can come from a cache, so trust Terminal 1.

Stop the background sender in `work` with `kill %1` when you are done.

Also check the rules in dom0:

```bash
qvm-firewall sys-vpn list
```

The list should allow only your VPN server. A line with `dns` or `icmp` in the "SPECIAL TARGET" or "PROTOCOL" column means DNS or ping may leave outside the tunnel.

### Step 2: two layers that fail closed

**Layer 1, in dom0.** Allow the VPN qube to reach only the VPN server. These commands replace the firewall rules the VPN qube has now, so keep the list from Step 1 if you may want them back. Also note what `qvm-features sys-vpn ipv6 || echo 'not set'` prints, because the last command changes the feature. If it prints an error as well, fix that first, because `not set` then says nothing about the feature. Run them with the VPN qube shut down, because `reset` briefly allows everything. Shut down the qubes that use the VPN qube first. While one of them runs, `qvm-shutdown` refuses to stop the VPN qube, and the other commands would then change its rules while it is up.

```bash
VPN_VM=sys-vpn
VPN_SERVER_IP=203.0.113.10     # your VPN server's address
VPN_PORT=51820                 # your VPN server's port
VPN_PROTO=udp                  # udp or tcp

qvm-shutdown --wait "$VPN_VM"
qvm-firewall "$VPN_VM" reset
qvm-firewall "$VPN_VM" del --rule-no 0
qvm-firewall "$VPN_VM" add action=accept dsthost="$VPN_SERVER_IP" proto="$VPN_PROTO" dstports="$VPN_PORT"
qvm-firewall "$VPN_VM" list    # one accept line for your server, no dns, no icmp
qvm-features "$VPN_VM" ipv6 '' # switch IPv6 off unless your VPN carries it
```

Anything not listed is dropped. This layer is enforced in `sys-firewall`, outside the VPN qube, so it holds even if the VPN program crashes. It depends on the firewall service that [section 9](#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting) describes. If you can edit templates, also apply Step 2 of section 9, which makes a stopped service fail closed.

**Layer 2, inside the VPN qube.** A kill switch that is loaded before the qube starts forwarding. A named disposable loses changes to its own `/rw` at shutdown, so for a named-disposable `sys-vpn` use [21.2](#212-a-vpn-kill-switch-for-one-vpn-qube-without-a-template-edit) for this layer, as the start of this section explains. Any other `sys-vpn` was left shut down by layer 1. Start it, for example by opening a terminal in it, and create the rule file there. The directory `/rw/config` keeps the file across restarts.

```bash
sudo tee /rw/config/vpn-killswitch.nft >/dev/null <<'EOF'
table inet vpn_killswitch {}
delete table inet vpn_killswitch
table inet vpn_killswitch {
    chain forward {
        type filter hook forward priority filter; policy accept;
        meta oifgroup 1 counter drop
    }
}
EOF
sudo nft -c -f /rw/config/vpn-killswitch.nft && echo "rule file is valid"
```

`oifgroup 1` is how Qubes OS marks the uplink interface. The rule drops everything forwarded towards the uplink, for IPv4 and IPv6. Traffic forwarded into the tunnel is not touched.

In the template of `sys-vpn`, create and enable the service that loads the file. Ordinary app qubes lose changes under `/etc` at shutdown. If `sys-vpn` is a standalone, do this in `sys-vpn` itself.

```bash
sudo tee /etc/systemd/system/vpn-failclosed-killswitch.service >/dev/null <<'EOF'
[Unit]
Description=Drop forwarded clearnet traffic before networking starts
DefaultDependencies=no
ConditionPathExists=/rw/config/vpn-killswitch.nft
RequiresMountsFor=/rw
Before=network-pre.target qubes-network.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /rw/config/vpn-killswitch.nft

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable vpn-failclosed-killswitch.service
```

`ConditionPathExists` means the service does nothing in other qubes based on the same template. `RequiresMountsFor=/rw` makes it wait until `/rw` is mounted. Use `Type=oneshot`. systemd ignores lowercase `type=` and logs only a journal warning.

Shut the template down. Then restart `sys-vpn`, so that it starts with the service. If you started qubes that use it in the meantime, shut them down first. The test wrote the rule file before layer 1 and installed the service after it ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)).

### Step 3: check that it worked

In `sys-vpn`, after it has started:

```bash
systemctl is-active vpn-failclosed-killswitch.service   # active
sudo nft list table inet vpn_killswitch                 # shows the drop rule and its counter
```

Then repeat Step 1. After the disconnect, Terminal 2 must print `ip=blocked`. Terminal 1 must show nothing for the test address, port 53 or ping.

If you ever load kill-switch rules by hand while traffic is already flowing, also clear the existing connections with `sudo conntrack -F`. You can check that the tool exists with `command -v conntrack`. Connections that were already established can otherwise keep flowing past a rule added later. Our test captured exactly that in [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 110 to 165.

### Undo

Remove the kill switch only if the qube no longer needs it.

For layer 2, disable and remove the service in the template of `sys-vpn`. If `sys-vpn` is a standalone, do it there.

```bash
sudo systemctl disable vpn-failclosed-killswitch.service
sudo rm /etc/systemd/system/vpn-failclosed-killswitch.service
sudo systemctl daemon-reload
```

Then remove the rule file in `sys-vpn`:

```bash
sudo rm /rw/config/vpn-killswitch.nft
```

For layer 1, put back in dom0 the rules you saved in Step 1, with `qvm-firewall`. If the qube had the default rule, which allows everything, run `qvm-firewall sys-vpn reset` instead. If the check of the feature printed `not set`, run `qvm-features -D sys-vpn ipv6`. If it printed an empty line, the feature was already off, and nothing needs to change. Otherwise set the value you noted with `qvm-features sys-vpn ipv6 <value>`.

Then shut the template down, shut down the qubes that use `sys-vpn`, and restart `sys-vpn`. The table `inet vpn_killswitch` is then gone.

These steps were run on a test qube and its template, which had the default rule and no `ipv6` feature before ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). Afterwards the service, the table, the rule and the feature were as before. Putting back rules or an `ipv6` value of your own was not tested, and neither was the standalone variant.

---

## <a id="9-firewall-service-stop-and-restart-leak-qubes-firewall"></a>9. Firewall rules not applied while `qubes-firewall` is stopped or restarting

Your `qvm-firewall` rules don't apply while the `qubes-firewall` service in your firewall qube is stopped or restarting. dom0 still shows them. This is not a security issue. No attacker is involved, because only root, or an administrator, in the firewall qube can stop or restart the service.

The [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) says a stopped service fails closed, and the service doesn't. So either the code or the documentation is wrong, and which one is for the maintainers to decide ([QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732)). Until 14 December 2026 this section called the behavior a leak. Details: [firewall advisory](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md).

The tested version is `qubes-core-agent-networking-4.3.48`. To see yours, run `rpm -q qubes-core-agent-networking` in the firewall qube on Fedora. On Debian the command is `dpkg -l qubes-core-agent-networking`.

### Step 1: see what happens when the service stops (three terminals)

This test changes your system: it replaces the firewall rules of one qube and stops the firewall service for a moment. Use a spare test qube that has only the default firewall rule, because the test ends by giving it that rule back. Here it is called `personal` and sits behind `sys-firewall`. While the service is stopped, the rules of every qube behind this firewall qube don't apply. Shut down the qubes that must stay blocked before you start.

**dom0.** Give the test qube a single rule, "drop everything":

```bash
qvm-firewall personal reset
qvm-firewall personal del --rule-no 0
qvm-firewall personal add action=drop
qvm-firewall personal list        # must show exactly one rule: drop
```

**Terminal 1, in `sys-net`.** Watch what really leaves your machine:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 and udp port 53532'
```

`198.51.100.77` is an address reserved for documentation, so nothing real is contacted. Our test used `-i eth0`. On a laptop the outgoing interface of `sys-net` has another name, which is why `any` is used here. With `any`, one packet may be printed twice. If tcpdump is missing, install it in the template with `sudo dnf install tcpdump` or `sudo apt install tcpdump`.

**Terminal 2, in `personal`.** Send a small test packet every 50 ms:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"LEAK-TEST",("198.51.100.77",53532)); time.sleep(0.05)'
```

Terminal 1 should stay silent.

**Terminal 3, in `sys-firewall`.** Stop the service, then start it again:

```bash
sudo systemctl stop qubes-firewall      # watch Terminal 1: packets appear
sudo systemctl start qubes-firewall     # Terminal 1 goes silent again
sudo systemctl restart qubes-firewall   # a few packets can pass during the restart
```

In our test, after the stop, ping requests, a UDP test packet and a full web request left `sys-net`. The web request got `HTTP/1.1 200 OK`. Meanwhile `qvm-firewall personal list` still showed only `drop`. During restarts, 9 test packets passed. Capture: [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt).

When you are done, press `Ctrl+C` in Terminals 1 and 2 and make sure the service is started. Then run `qvm-firewall personal reset` in dom0 to give the test qube its default rule back.

### Step 2: make a stopped service fail closed (optional)

This gives you what the documentation describes and changes nothing while the service runs. Run it in the template your firewall qube is based on, for example `fedora-44-xfce`, and in the template of every VPN qube. Then shut the template down and restart the firewall qube. Shut down the qubes that use it first, or `qvm-shutdown` refuses.

```bash
# 1) A rule file that drops everything forwarded from downstream qubes:
sudo tee /etc/qubes/qubes-firewall-failclosed.nft >/dev/null <<'EOF'
table inet qubes-firewall-failclosed {}
delete table inet qubes-firewall-failclosed
table inet qubes-firewall-failclosed {
    chain forward {
        type filter hook forward priority filter + 1; policy accept;
        iifgroup 2 drop
    }
}
EOF
sudo nft -c -f /etc/qubes/qubes-firewall-failclosed.nft && echo "rule file is valid"

# 2) Load it whenever qubes-firewall stops; remove it when the service starts:
sudo mkdir -p /etc/systemd/system/qubes-firewall.service.d
sudo tee /etc/systemd/system/qubes-firewall.service.d/fail-closed.conf >/dev/null <<'EOF'
[Service]
ExecStopPost=/usr/sbin/nft -f /etc/qubes/qubes-firewall-failclosed.nft
ExecStartPre=-/usr/sbin/nft delete table inet qubes-firewall-failclosed
EOF
sudo systemctl daemon-reload
```

### Step 3: check that it worked

Shut down the qubes that must stay blocked again. Repeat the dom0 step and Terminals 1 and 2 of Step 1. Then, in Terminal 3, run only `sudo systemctl stop qubes-firewall`. Terminal 1 must stay silent. In our test this showed `0 packets captured`.

While the service is stopped you can also see the rule in `sys-firewall`:

```bash
sudo nft list table inet qubes-firewall-failclosed
```

Then start the service again with `sudo systemctl start qubes-firewall`, and finish as at the end of Step 1.

The workaround was tested for the stopped state only. It was not tested for the short restart window, and it removes its rule just before the service starts. So a brief gap during a restart may remain. Shut down qubes that must stay blocked before stopping or restarting their `qubes-firewall` service.

### Undo

In the template, remove the two files and reload systemd:

```bash
sudo rm /etc/systemd/system/qubes-firewall.service.d/fail-closed.conf
sudo rm /etc/qubes/qubes-firewall-failclosed.nft
sudo systemctl daemon-reload
```

Then shut the template down. Shut down the qubes that use the firewall qube, or `qvm-shutdown` refuses, and restart it. The empty directory `qubes-firewall.service.d` stays behind and does no harm.

This was run on a test template and a qube based on it. Afterwards, stopping the service no longer loaded the drop table ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)).

### Permanent fix

Commit 10/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) and its [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) version keep forwarding filtered while the service is stopped, and they replace its tables in one step on start. The patch offered on #11352 does the same. With it, stopping the service blocks new connections from every qube behind the firewall qube.

Built as an RPM, it let 0 packets through after a stop and during restarts on bare-metal Qubes OS 4.3.2. The released package let through 6 of 6 after a stop and 8 during restarts ([proof](../proofs/QubesOS__qubes-issues__11352/README.md)).

<details>
<summary>How the older patch files relate to this one</summary>

Commit 10/12 is the same change as commit 1/2 of the older [`qubes-core-agent-linux-firewall-leaks.patch`](../patches/qubes-core-agent-linux-firewall-leaks.patch) (identical `git patch-id`), now checked with a strict `git am` on current upstream. The IPv6-off commit of that older file is superseded by commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch) and its [`-r43`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch) version.

</details>

---

## <a id="10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids"></a>10. Preloaded disposables with old firewall rules, and long app IDs in `qubes.StartApp`

Neither problem below is in the Qubes threat model, because an attacker can't trigger either. Details: [advisory](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md).

### 10.1 Preloaded disposables keep the firewall rules they started with

A preloaded disposable keeps the firewall rules and tags its disposable template had when it started. If you tighten the template later, the waiting disposables don't follow. You are affected if disposables are preloaded. That is the default on new installs with about 15 GB of RAM or more ([18.6](#186-preloaded-disposables-are-on-by-default-on-new-installs)).

Shown live in [Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt).

> **Corrected:** an earlier version of this section set `preload-dispvm-max` on `default-dvm`. That did not remove the waiting disposables.

#### Am I affected?

Run this in dom0. It changes nothing. It prints the global setting and the waiting disposables of `default-dvm`. Then it lists each disposable template that has waiting disposables, with its own maximum if it has one. The loop hides error messages. If the read of its waiting list fails, a template is left out. An empty `max=` is normal for a template without a maximum of its own, but a failed read shows it too.

```bash
qvm-features dom0 preload-dispvm-max
qvm-features default-dvm preload-dispvm
# templates with their own setting, and their waiting disposables
for vm in $(qvm-ls --raw-list); do
  w=$(qvm-features "$vm" preload-dispvm 2>/dev/null)
  [ -n "$w" ] && echo "$vm: max=$(qvm-features "$vm" preload-dispvm-max 2>/dev/null) waiting: $w"
done
```

#### <a id="immediate-workaround-6"></a>Workaround

Replace the waiting disposables whenever you tighten the firewall rules or tags of their disposable template. In dom0:

```bash
qvm-features dom0 preload-dispvm-max          # note this number, for example 2
qvm-features dom0 preload-dispvm-max 0
qvm-features default-dvm preload-dispvm       # repeat until this prints nothing
qvm-features dom0 preload-dispvm-max 2        # put back the number you noted
```

In Trace 09, 0 of 3 requests got out after these steps.

The dom0 setting governs only the global default disposable template. A template can have its own `preload-dispvm-max`. Then do the same on that template. Set it to 0 with `qvm-features <template> preload-dispvm-max 0`, wait until `qvm-features <template> preload-dispvm` prints nothing, and set the old value again. That form was checked in a unit run, not live.

Disposables that are already in use keep the rules they started with. Close them after you tighten their template.

#### <a id="verify-after-mitigation-6"></a>Verify

Once new disposables are waiting, check in dom0 that each lists the same firewall rules as its template:

```bash
qvm-firewall default-dvm list
for vm in $(qvm-features default-dvm preload-dispvm); do echo "== $vm"; qvm-firewall "$vm" list; done
```

This check works for a tightened template. It can't show the case of a temporary rule. After an `expire=` rule has run out, `qvm-firewall` no longer lists it, even while the firewall qube still applies it to a disposable that copied it. See item 4 of the [advisory on temporary rules](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md). So replace the waiting disposables after such a rule ends as well.

#### Undo

The last command restores your original number.

#### Permanent fix

PR [`qubes-core-admin#1015`](https://github.com/QubesOS/qubes-core-admin/pull/1015) for issue [#11372](https://github.com/QubesOS/qubes-issues/issues/11372) is open. Built as a package, it replaced the waiting disposable on a live Qubes OS 4.3.2 system ([record](../proofs/QubesOS__qubes-core-admin__1015/README.md)).

To build your own package, use commit 1 of [`p6-qubesd-net-whonix/qubes-core-admin-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch) or its [`-r43`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch) version. Use it together with the fix for temporary rules from [section 5](#5-temporary-firewall-rules-stay-active-after-a-qubesd-restart). It replaces waiting disposables when the rules or tags of the template change, and when one of their temporary rules expires. It replaces commit 2/4 of the older [`qubes-core-admin.patch`](../patches/qubes-core-admin.patch).

The commit is unit-tested and was reviewed by two models. It was also run live on the released 4.3.53 in [Trace 41](../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt), in an adapted form with one `firewall.py` hunk left out, as [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) explains.

### 10.2 Apps with a long ID open files in the qube instead of a disposable

A `service.app-dispvm.<app>` rule makes one app open its files and links in a disposable. The rule has no effect for an app whose `.desktop` ID is longer than 37 characters, so files and links from that app open in the qube itself. Long IDs occur with Flatpak-style names. No default template ships one.

#### Am I affected?

Run this in any template. It changes nothing.

```bash
grep -n 'hash-app-dispvm' /etc/qubes-rpc/qubes.StartApp
```

You are affected if line 24 reads `== arg:` instead of `== arg.encode():`.

#### Workaround

In each template, as root, keep a copy of the file and then change the line. The copy goes outside `/etc/qubes-rpc`, because every file in that directory is a service that other qubes can ask for.

```bash
cp -p /etc/qubes-rpc/qubes.StartApp /root/qubes.StartApp.orig
```

```bash
sed -i 's|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode():|' /etc/qubes-rpc/qubes.StartApp
```

Shut the template down and restart the qubes based on it.

#### Verify

Run the check from above again. Line 24 must now read `== arg.encode():`.

#### Undo

If `qubes-core-agent` was updated, don't restore the older package's file. Reinstall `qubes-core-agent` with the package manager of the template instead. That case was not tested.

Otherwise, in the template, as root, copy the saved file back:

```bash
cp -p /root/qubes.StartApp.orig /etc/qubes-rpc/qubes.StartApp
```

Then shut the template down and restart the qubes based on it. The copy in `/root` stays, and you can delete it.

This was run in a test template. The file then had its old checksum, and `rpm -V` reported no change to it ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)).

#### Permanent fix

Commit 11/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) and its [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) version makes the same change as the workaround. The commit is unit-tested and was not run live.

---

## 11. Split-GPG: check who your vault trusts

A classic Split-GPG client (`qubes.Gpg`) can make the vault ultimately trust any key already in its keyring. In version 2.0.87 a client can also corrupt memory in the vault process. You are affected only if a qrexec policy rule lets a qube use `qubes.Gpg`. Split-GPG2 is not affected.

The trust change was shown live on bare-metal Qubes OS 4.3.2 with the shipped `qubes-gpg-split` 2.0.87 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)). It doesn't happen on plain signing. The memory bug was not shown live, and upstream fixed it in version 2.0.88. Details: [Split-GPG advisory](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

> **Corrected 12 December 2026:** the check and the clean-up that this section gave before did not work. On GnuPG 2.4.5, 2.4.7 and 2.4.9 a planted key shows ownertrust `u`, the same as your own keys, so the old `awk` check printed nothing. `gpg --batch --update-trustdb` exits 0 but leaves the planted trust in place.

### Am I affected?

First find out which qubes may use classic Split-GPG. In dom0:

```bash
cat /etc/qubes-rpc/policy/qubes.Gpg 2>/dev/null
grep -rnE '^[[:space:]]*qubes\.Gpg\b' /etc/qubes/policy.d/
```

dom0 also reads policy files from `/run/qubes/policy.d/`, so search that directory too:

```bash
grep -rnE '^[[:space:]]*qubes\.Gpg\b' /run/qubes/policy.d/
```

These searches are a starting point. They also find rules indented with spaces or tabs, which dom0 applies too. If neither search prints a match or an error, neither directory has a rule for the service `qubes.Gpg` itself. The `cat` hides its errors, so run it again without `2>/dev/null` if it printed nothing. A missing or empty file adds no rule, and a file that dom0 can't read leaves the check inconclusive. A rule for the service `*` can still allow it, and so can an `!include-service` line or a file included from elsewhere. Rules for `qubes.Gpg2` belong to Split-GPG2 and don't count.

dom0 sorts the policy files of `/etc/qubes/policy.d/` and `/run/qubes/policy.d/` together by name, and the first rule that matches a call decides. A file in `/run/qubes/policy.d/` replaces one of the same name in `/etc/qubes/policy.d/`. So read the rules in that order, including the rules for `*` and the included files, before you rule out access. A line with `allow` or `ask` names a qube that could attack the vault, unless an earlier rule denies that call.

Qubes OS 4.3 installs no `qubes.Gpg` rule, so classic Split-GPG works only after you, or a guide you followed, added one. If such a rule says `ask`, the prompt in dom0 can't show which GnuPG options a request carries. Approving one request from a compromised qube is then enough for the attack.

Check for planted trust in the vault qube as the keyring owner. Use bash because plain `sh` lacks `<(...)`.

```bash
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
```

It prints the fingerprint of every key that GnuPG treats as ultimately trusted although nobody set that trust with the trust commands of GnuPG. The check hides the error messages of GnuPG. So run `gpg --batch --with-colons --list-keys` and `gpg --batch --export-ownertrust` once on their own, as the same user, and make sure that neither prints an error. Only then is no output the good result.

Keys you trusted yourself appear in `gpg --export-ownertrust` with the value `6`, so the check leaves them out. A planted key doesn't appear there. A key that you trust on purpose through a `trusted-key` line in `gpg.conf` is printed too, and you can ignore that one.

### <a id="clean-up-if-the-check-printed-a-key"></a>Workaround

For each printed key that you didn't mean to trust, set its trust back to "unknown" in the vault qube. Put the printed fingerprint in place of `FINGERPRINT`:

```bash
echo 'FINGERPRINT:2:' | gpg --batch --import-ownertrust
```

GnuPG answers `gpg: changing ownertrust from 6 to 2`.

The key can be planted again for as long as a compromised client keeps its access, so also limit that access. Move client qubes to Split-GPG2 (`qubes.Gpg2`) where you can. It is a different program without this code.

In dom0, narrow the `qubes.Gpg` rules to the client qubes that really need the vault. Prefer `ask` to `allow`. The Qubes Split-GPG documentation describes the rule format. Only tighten rules. Add no new `allow` rules and no rules for all qubes.

If you use sops with classic Split-GPG, every sops encryption plants trust in the same way. The stock `qubes-gpg-client-wrapper` passes `--trusted-key` for each recipient key. After a sops run the vault treats all recipients of that file as ultimately trusted, and the check above lists them. Reset the ones you didn't mean to trust in the same way. The next sops run plants them again.

### Verify

Run the check in the vault again, after the same two GnuPG commands. It may print only keys that you trust on purpose through a `trusted-key` line, and signatures made with a reset key are reported as `TRUST_UNDEFINED` again.

There is no safe way to test the memory bug on your own vault. Use the version instead: in the vault, run `rpm -q qubes-gpg-split` or `dpkg -l qubes-gpg-split`. Version 2.0.87 has the bug, and 2.0.88 has the fix. On 18 December 2026 the Fedora 44 `current` repository had 2.0.89, so a normal update of a Fedora 44 template installs the fix.

### Undo

If you reset a key that you do trust, set its trust again with the trust commands of GnuPG. If you narrowed a policy rule too far, put the old line back. Neither was tested.

### Permanent fix

Issue [`#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) is open, with our patch linked. A one-commit version of that patch refuses `--trusted-key`. Rebuilt on upstream 2.0.89, it was tested live on bare metal: the vault refused the option, also from an unpatched client. Signing, encryption, `git commit -S` and sops through the wrapper kept working ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)).

The pull request [`qubes-app-linux-split-gpg#125`](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125) of 17 December 2026 refuses the option in both the backend and the client. It has no review yet. Unlike the patch above, it leaves the wrapper unchanged, so sops can no longer encrypt through the wrapper, while decryption keeps working ([record](../proofs/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/README.md)).

The older form is commits 1 and 2 of [`s6 …split-gpg-main.patch`](../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch), the same changes as [`qubes-app-linux-split-gpg.patch`](../patches/qubes-app-linux-split-gpg.patch). They refuse `--trusted-key`. As `--trust-model` they accept only the values always, direct and auto. Those commits were not run live.

<details>
<summary>How the check and the clean-up were tested, and the notes on sops and old dom0 releases</summary>

Tested on 12 December 2026. The clean-up was run against GnuPG 2.4.5 and 2.4.7 in containers. The check and the clean-up were run end to end with GnuPG 2.4.9 and `qubes-gpg-split` 2.0.87 in throwaway qubes on a bare-metal Qubes OS 4.3 system. The check printed the planted key, and nothing after the reset. On all three versions `gpg --batch --update-trustdb` left the planted trust in place, and on 2.4.9 `gpg --batch --check-trustdb` did too. Commands, versions and logs of the bare-metal run: [proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md) (`phase-shipped.log` sections 5 and 6: the old check printed nothing, the new one printed the planted key).

sops can't avoid the wrapper by calling `qubes-gpg-client` directly: that fails on every version with `qubes-gpg-client: unrecognized option '--yes'`, so sops only works through the wrapper. Both sops results were seen live with sops 3.13.3 on 2.0.87 and on upstream 2.0.89 (same proof).

The `qubes-gpg-split-dom0` package installs its old rule, `$anyvm $anyvm ask`, only on dom0 releases based on Fedora 32 and older (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54). The dom0 of our Qubes OS 4.3 test system has no `qubes.Gpg` rule at all. An earlier version of this section said the dom0 package gives every qube an `ask` rule. That is true only for those old releases, not for Qubes OS 4.3.

</details>

---

## 12. Clipboard: copy again before every paste

A qube in which you once pressed `Ctrl+Shift+C` can answer that request much later and put its own text into the Qubes clipboard. Version 4.3.20 of `qubes-gui-daemon` contains the upstream fixes for this kind of attack ([QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt), "Global clipboard injection"). Details: [clipboard advisory](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

This was shown only in a test harness. There is no live test here.

### Am I affected?

In dom0, run `rpm -q qubes-gui-dom0 qubes-gui-daemon`. Versions older than 4.3.20 lack the fixes, and 4.3.18 is the version on the tested system.

### Workaround

Install 4.3.20 or later in dom0, and in the template of an interface qube if you use one, then restart your qubes. On 18 December 2026 the stable `current` repository had 4.3.20 for dom0, so a normal update installs it. [Install the official updates first](#install-the-official-updates-first) links the steps for a template.

No setting closes this. Three habits remove what the attack needs:

1. Copy again right before each paste. Don't press `Ctrl+Shift+V` twice for one copy. The planted text is only delivered by a paste that has no fresh copy before it.
2. Avoid `Ctrl+Shift+C` in qubes you don't trust. The attack needs one earlier copy request in the qube of the attacker.
3. Shut down an untrusted qube after you copied from it. The pending request belongs to the GUI process of that qube in dom0 and ends with it.

Keep these habits at least until 4.3.20 or later is installed. They stay useful after that. Our test harness was run against 4.3.20 on 11 December 2026 ([advisory](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md)). 8 of the 13 cases that apply to it pass. One of the five that fail is a clipboard case: 4.3.20 still accepts a reply that arrives one hour after the copy request, because upstream added no time limit for a pending request. The other four concern window properties and window management, not the clipboard. The upstream changes fix the stale replies across copy and paste that the harness tests.

### Permanent fix

The 4.3.20 package carries the upstream fixes. For a tree at 4.3.18 or older, our patch is [`qubes-gui-daemon.patch`](../patches/qubes-gui-daemon.patch).

---

## 13. dom0 memory manager: check and recover

Any qube can report an absurdly long number as its memory use. The memory manager in dom0 then fails on every balancing round until that qube is shut down. New qubes may stop starting, and memory is no longer shared out. Details: [dom0 denial-of-service advisory](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

### Am I affected?

Run this in dom0. It only calls the parser in a separate process and does not touch the running memory manager.

```bash
python3 -c 'import qubes.qmemman.algo as a; print(a.sanitize_and_parse_meminfo("9"*310))'
```

A very long number means the parser accepted it and you're affected. `None` means the fix rejected it.

To see the actual error on an affected system, which is also harmless:

```bash
python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
# OverflowError: int too large to convert to float
```

We ran this on `qubes-core-dom0-4.3.53`: [`traces/04`](../traces/04-qmemman-310-digit-dom0-freeze.txt).

### <a id="recover"></a>Workaround

Until the fix, only recovery has been tested. If new qubes stop starting and memory is no longer shared out, shut down your least trusted running qubes one at a time, in dom0:

```bash
qvm-shutdown --wait untrusted      # replace "untrusted" with the qube's name
```

Balancing resumes once the offending qube is gone.

The same advisory describes a related problem: a qube can make its helper process in dom0 grow. That has no tested workaround either. Shutting the qube down ends that process.

### Permanent fix

For the memory manager, commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) and its [`-r43`](../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch) version reject reported values longer than 16 digits. It is the same change as commit 1/4 of the older [`qubes-core-admin.patch`](../patches/qubes-core-admin.patch), and it was not run live.

For the growing helper process, PR [`qubes-core-qubesdb#88`](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) is open. It adds a quota per qube. Built as packages, it was run on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-core-qubesdb__88/README.md)). Our older fix is commits 7/8 and 8/8 of [`qubes-core-qubesdb.patch`](../patches/qubes-core-qubesdb.patch). It does not apply on top of the verified `11322` and `s6` QubesDB patches.

---

## 14. Firstboot USB keyboard, and optional E-core isolation

Run both checks in dom0. They change nothing.

```bash
# 1. Check unintended USB keyboard allow rules left by Firstboot:
grep -rn 'qubes.InputKeyboard' /etc/qubes/policy.d/

# 2. Check Xen CPU/cmdline settings (for optional Intel Hybrid E-core isolation):
xl info | grep -E 'nr_cpus|threads_per_core|xen_commandline'
```

An earlier claim about the U2F policy was retracted, and its check and workaround were removed from this section. Details: [advisory](02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md).

### 14.1 The installer allows a USB keyboard for dom0 although you unticked the box

The initial setup ignores it when you untick "Automatically accept USB keyboard". If a USB keyboard was detected, dom0 then accepts keystrokes from `sys-usb` without a prompt. You are affected if you don't use a USB keyboard for dom0 and the rule is there anyway.

This was shown on a real Qubes OS 4.3.2 install from the official ISO ([record](../proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md)).

#### Am I affected?

Check 1 of the block at the start of [section 14](#14-firstboot-usb-keyboard-and-optional-e-core-isolation) prints the rules. Run it in dom0. You are affected if it prints `qubes.InputKeyboard * sys-usb dom0 allow` and you don't want a USB keyboard to control dom0.

#### <a id="immediate-workarounds"></a>Workaround

In dom0, open `/etc/qubes/policy.d/50-config-input.policy` in an editor. Change that line so that it ends in `ask` or `deny`, for example:

```text
qubes.InputKeyboard * sys-usb dom0 ask
```

#### Verify

Run `qubes-policy-lint /etc/qubes/policy.d/50-config-input.policy` in dom0. It must report no error. With `deny` in that line, dom0 refused the keyboard from `sys-usb` in the record above.

#### Undo

Change the word back to `allow` in the same line and run the lint command again. This was not tested.

#### Permanent fix

PR [`qubes-anaconda-addon#30`](https://github.com/QubesOS/qubes-anaconda-addon/pull/30) was merged on 16 December 2026 and closed issue [#11408](https://github.com/QubesOS/qubes-issues/issues/11408). The package is in the R4.4 development testing repository, and there is no R4.3 package yet. With the fix, the same install gave `deny` with the box unticked and still `allow` with the box ticked (same record). The earlier [`qubes-anaconda-addon.patch`](../patches/qubes-anaconda-addon.patch) in this repository fixes the same choice.

### 14.2 Optional: keep trusted qubes off shared E-core clusters

Intel hybrid CPUs have clusters of four E-cores that share one L2 cache. You can put the P-cores and the E-core clusters into separate Xen CPU pools, so that trusted and untrusted qubes don't share a cluster. No security impact was demonstrated for this item, and the steps were not tested on real hardware.

#### Am I affected?

In dom0, run check 2 of the block at the start of [section 14](#14-firstboot-usb-keyboard-and-optional-e-core-isolation). It prints the CPU count, the threads per core and the Xen command line. These values describe what Xen sees, not a fault.

#### Workaround

The commands are in [`audit/tcb/novel-microarchitectural-flaws-qubes-xen.md`](../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md). They create a second pool with `xl cpupool-create`. They move cores between the pools with `xl cpupool-cpu-remove` and `xl cpupool-cpu-add`.

| Pool | Cores | Qubes |
|---|---|---|
| `Pool-0` | P-cores | dom0, `vault`, `sys-whonix` |
| `Pool-Ecore` | E-core clusters | `untrusted`, `sys-net` |

That document has no undo steps, and none were tested.

---

## 15. Optional CPU side-channel hardening (boot options)

Two Xen boot options harden against CPU side channels at some cost in performance. No security impact was shown for the CPU items behind them. They come from a source audit of Xen `4.19.6-6`, summarized in [`audit/tcb/README.md`](../audit/tcb/README.md), and were not tested on real hardware. The option names were checked against the command-line parser and the documentation of Xen 4.19.6.

### 15.1 AMD Zen 1 to Zen 4: flush the branch predictor on every switch

Xen does not flush the branch predictor by default when a CPU core switches from dom0 to a qube. A qube may then learn something about code that dom0 just ran. The Xen documentation describes leaving dom0 out as a deliberate performance choice.

#### Am I affected?

In dom0, soon after boot, run `xl dmesg | grep 'Xen settings'`. You are affected if the line does not contain `IBPB-ctxt`.

#### Workaround

Add the Xen option `spec-ctrl=ibpb=1`, as [15.3](#153-how-to-set-check-and-remove-a-xen-boot-option) shows. Going by the Xen source, it makes Xen flush on every switch between virtual CPUs. On Qubes R4.3 Xen 4.19.6-9, booted under KVM with a spoofed AMD Zen 2 identity, not on real hardware, the `Xen settings` line gained `IBPB-ctxt` ([record](../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/README.md)).

#### Verify

After the reboot, the same line contains `IBPB-ctxt`.

### 15.2 Intel 12th generation or newer: use the long branch-history sequence

Xen uses the short version of a sequence that clears the branch history on Intel CPUs of the 12th generation or newer. Intel also has a longer version, which Xen uses only on request.

#### Am I affected?

In dom0, soon after boot, run `xl dmesg | grep 'Xen settings'`. You are affected if the line shows `BHB-Seq: SHORT` and no `BHI_DIS_S+`. If it shows `BHI_DIS_S+`, the hardware control is active and you don't need this.

#### Workaround

Add the Xen option `spec-ctrl=bhb-seq=long`, as [15.3](#153-how-to-set-check-and-remove-a-xen-boot-option) shows. On Qubes R4.3 Xen 4.19.6-9, booted under KVM with the host's Intel CPU, family 6 model 0xAD, not on bare metal, the line changed from `BHB-Seq: SHORT` to `BHB-Seq: LONG` ([record](../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/README.md)).

#### Verify

After the reboot, the line shows `BHB-Seq: LONG`.

### 15.3 How to set, check and remove a Xen boot option

In dom0, run the three commands below. On an older UEFI installation, `/boot/efi/EFI/qubes/grub.cfg` can be a full configuration instead of a short stub. In that case, regenerate that file as well, after the second command and before the reboot.

```bash
sudo nano /etc/default/grub                    # or any editor: append the option inside GRUB_CMDLINE_XEN_DEFAULT="..."
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
sudo reboot
```

After the reboot, confirm that Xen accepted the option:

```bash
xl info | grep xen_commandline
xl dmesg | grep 'has invalid value'            # must print nothing
```

Xen 4.19.6 has no `spec-ctrl=ibpb-entry=dom0` option. After `ibpb-entry=` the parser accepts only pv or hvm, and it rejects anything else without effect. The Xen documentation also offers plain `spec-ctrl=ibpb-entry`, which adds a flush on every entry from dom0 into Xen. That is a heavier alternative to `ibpb=1`.

#### Undo

Edit `/etc/default/grub` again and take the option out of `GRUB_CMDLINE_XEN_DEFAULT`. Then run the other two commands again, with the extra step for an older UEFI installation. This was not tested.

---

## <a id="16-frontier-self-checks-multiple-rdqubeshide_pci-flags-whonix-40_bisq-and-qubes-manager-firewall-edits"></a>16. PCI devices hidden at boot, Whonix `onion-grater` profiles, and firewall edits in Qube Settings

None of the three configuration traps below is in the Qubes threat-model folder. Each has a check and a workaround that needs no new package.

### 16.1 Only the last `rd.qubes.hide_pci=` option hides devices

On the dom0 kernel command line, devices in earlier `rd.qubes.hide_pci=` options stay with their dom0 drivers. Shown live in [Trace 37](../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt). Details: [Advisory 32](02-outside-threat-model-worth-fixing/32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md).

#### Am I affected?

Run this in dom0. It changes nothing.

```bash
tr ' ' '\n' < /proc/cmdline | grep '^rd\.qubes\.hide_pci='
```

You are affected if more than one line is printed.

#### Workaround

In dom0, put all device addresses into one option, separated by commas, for example `rd.qubes.hide_pci=00:14.0,02:00.0`. Edit `/etc/default/grub` for that, regenerate the GRUB configuration, run `dracut -f` and reboot.

#### Verify

After the reboot, `lspci -k` in dom0 shows `Kernel driver in use: pciback` for each hidden device.

#### Undo

In dom0, put the old options back in `/etc/default/grub` and repeat the same steps. This was not tested.

#### Permanent fix

PR [`qubes-core-admin-linux#251`](https://github.com/QubesOS/qubes-core-admin-linux/pull/251) for issue [#11359](https://github.com/QubesOS/qubes-issues/issues/11359) is open. Built as a package, it hid both devices of two separate options after a reboot of dom0 under KVM ([record](../proofs/QubesOS__qubes-core-admin-linux__251/README.md)). The patch files are `qubes-core-admin-linux-pciback-{main,r43}.patch` in the [`frontiers`](../patches/verified/frontiers/README.md) folder.

### 16.2 Optional `onion-grater` profiles show onion events to other workstations

The default `sys-whonix` is not affected. With the optional `40_bisq.yml` profile, a workstation can send `SETCONF DisableNetwork=1`. The profile also passes `HS_DESC` events about onion addresses to all workstations that share the gateway. The Cwtch, Haveno and OnionShare profiles pass the same events to every workstation that uses them. Details: [Advisory 34](02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md) and [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md).

#### Am I affected?

Run this in `sys-whonix`. It changes nothing.

```bash
ls -la /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/ 2>/dev/null; grep -nE 'DisableNetwork(=\[01\]|\.\*)' /etc/onion-grater.d/30_autogenerated.yml
```

The first command lists the profiles you enabled. It hides its errors, so a directory that doesn't exist or can't be read is left out. If a directory is missing from the listing, run `ls` on it without `2>/dev/null` to see why. A line from `grep` means a profile allows the `DisableNetwork` setting.

#### Workaround

If you use the Bisq, Cwtch, Haveno or OnionShare profile, give each such workstation its own Whonix-Gateway qube. [18.8](#188-whonix-gateway-settings) has the other Whonix gateway settings.

#### Permanent fix

PR [`Whonix/onion-grater#16`](https://github.com/Whonix/onion-grater/pull/16) for issue [`Whonix/onion-grater#15`](https://github.com/Whonix/onion-grater/issues/15) is open. It was run on a real Whonix gateway with two workstations, under KVM and as Qubes-Whonix on bare metal ([record](../proofs/Whonix__onion-grater__16/README.md)). With it, one workstation no longer saw the onion events of the other. One known limit remains and is described there.

To patch it yourself, apply [`frontiers/onion-grater-main.patch`](../patches/verified/frontiers/onion-grater-main.patch) for `40_bisq`. Then apply [`p6-qubesd-net-whonix/onion-grater-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) for the other three profiles.

### 16.3 Saving the firewall tab in Qube Settings can widen a rule

Saving any change on the firewall tab of Qube Settings can bring back a temporary full-access rule that had already expired. Editing some rules can turn the saved rule into `accept`. This affects rules for `0.0.0.0/0`, `::/0` or ICMP, and temporary drop rules. Details: [Advisory 36](02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md).

These results come from offscreen tests of the real dialog code. One case was also shown live on bare metal with the shipped `qubes-manager` 4.3.25. There, **OK** after **Apply** started a new "Allow full access" period ([record](../proofs/QubesOS__qubes-manager__fw-apply-ok/README.md), issue [#11395](https://github.com/QubesOS/qubes-issues/issues/11395)).

#### Workaround

In dom0, run `qvm-firewall <vm> list` after each save in Qube Settings. A rule with `expire=` should appear only when you asked for one.

Don't use a rule for all addresses. Use two rules that each cover half of them. The `qvm-firewall` command widens such a rule too, through `qubesadmin.firewall`.

| In place of | Use both |
|---|---|
| `0.0.0.0/0` | `0.0.0.0/1` and `128.0.0.0/1` |
| `::/0` | `::/1` and `8000::/1` |

The same advisory covers error dialogs of backup, restore and the template manager. Don't click links in those dialogs.

#### Permanent fix

The patches for `qubes-manager` are in [`patches/verified/frontiers/`](../patches/verified/frontiers/README.md).

---

## <a id="17-saturation-self-checks-pci-permissivefalse-trap-dispvm-domid-limit-qubes-app-yubikey-pam-and-qwt"></a>17. PCI `permissive=False`, running out of domain IDs, YubiKey login, and Windows Tools

None of the four configuration traps below is in the Qubes threat-model folder.

### 17.1 The PCI options `permissive=False` and `no-strict-reset=False` switch the option on

Passing `-o permissive=False` or `-o no-strict-reset=False` when you attach a PCI device turns the option on. This is fixed in `qubes-core-dom0` 4.3.54. On 15 December 2026, `current-testing` had 4.3.55 and `current` still had 4.3.53. Details: [Advisory 42](02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md).

#### Am I affected?

In dom0, `rpm -q qubes-core-dom0` shows your version. Versions before 4.3.54 have the bug. This lists the PCI devices of all qubes with their options, and changes nothing:

```bash
for vm in $(qvm-ls --raw-list); do qvm-pci list "$vm" 2>/dev/null; done
```

The loop hides errors and omits qubes it can't read.

#### Workaround

Until you have the fixed package, never pass either option with the value `False`. Leave the option out when you attach a PCI device in dom0: `qvm-pci attach <vm> <bdf>`.

#### Verify

In dom0, `qvm-pci list <vm>` shows neither of the two options.

#### Permanent fix

The maintainers merged PR [`qubes-core-admin#1009`](https://github.com/QubesOS/qubes-core-admin/pull/1009) and closed issue [#11357](https://github.com/QubesOS/qubes-issues/issues/11357) as completed. The 4.3 branch has the fix since version 4.3.54.

### 17.2 A qube that may start disposables freely can use up all domain IDs

Xen in Qubes OS 4.3 hands out each domain ID only once per boot, up to `32,751`. When they run out, the next attempt to create a domain fails and leaves the `domctl_lock` of Xen held. Every later `xl` or `qvm-start` call then hangs until you reboot. The bug is in patch 1011 of the Qubes Xen package. A qube that may start disposables without a prompt can use the IDs up. Details: [Advisory 37](02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md).

The hang was shown with the shipped hypervisor booted in QEMU ([record](../proofs/QubesOS__qubes-issues__11354/README.md)).

#### Am I affected?

In dom0, run `xl list` and look at the highest number in the `ID` column. A high number shows that this boot has used many IDs. A low one doesn't rule that out, because the list leaves out domains that have already exited.

#### Workaround

Prevent untrusted qubes from starting disposables without a prompt. First write down the line that `qvm-prefs untrusted | grep default_dispvm` prints. Then, in dom0, either clear the default disposable template of the qube:

```bash
qvm-prefs untrusted default_dispvm ""
```

Or add this line to `/etc/qubes/policy.d/30-user.policy`:

```text
* * untrusted @dispvm ask
```

#### Verify

In dom0, if you cleared the property, `qvm-prefs untrusted | grep default_dispvm` shows that it is set to none. If you added the policy line, `qubes-policy-lint /etc/qubes/policy.d/30-user.policy` reports no error.

#### Undo

If the line you wrote down showed `D`, the qube used the default, and this resets it in dom0:

```bash
qvm-prefs -D untrusted default_dispvm
```

Otherwise set the value you wrote down again with `qvm-prefs untrusted default_dispvm <value>`. If you added the policy line instead, remove it.

The reset was run on a test qube whose value was the default ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). Setting a value of your own again and removing the policy line were not tested.

#### Permanent fix

PR [`qubes-vmm-xen#226`](https://github.com/QubesOS/qubes-vmm-xen/pull/226) for issue [#11354](https://github.com/QubesOS/qubes-issues/issues/11354) is open. A Qubes OS 4.3.2 dom0 under KVM was restarted onto hypervisor packages built with and without it. Without the fix the next call hung, and with it the call returned and a qube started normally ([record](../proofs/QubesOS__qubes-vmm-xen__226/README.md)).

### 17.3 YubiKey login: an empty or malformed key file unlocks without the YubiKey

Anyone at the keyboard can log in or unlock the screen without the YubiKey if the optional `qubes-yubikey-dom0` package is set up for the screen locker or LightDM and its key file is unusable. The key file `yk-secret-key.hex` is unusable when it is empty, holds only comments, is malformed, has an odd length or has Windows line endings. If you set a YubiKey login password (`login-pass`), that password is still needed. Details: [Advisory 41](02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md).

This was shown with `pamtester` and the shipped package in a bare-metal dom0, against a test PAM service ([record](../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md)). Small programs stood in for the token. The screen locker and LightDM themselves were not touched. Before that it was shown with `pamtester` on the real package under Fedora 41 and 44, outside dom0.

#### Am I affected?

Run both blocks below as root in dom0, in a shell that `sudo -i` opens. The first block hides read errors, and the key file should be readable only by root. First list the PAM files that use the package:

```bash
rpm -q qubes-yubikey-dom0 2>/dev/null && grep -ls yubikey /etc/pam.d/*
```

Then check the key the same way `yk-auth` reads it. If `grep` can't read the key file, it prints an error, and the check prints `AFFECTED` too. Don't change PAM because of that result. This check was tested on sample key files only.

```bash
key=$(grep -v '^#' /etc/qubes/yk-keys/yk-secret-key.hex | tr -d ' \n'); printf '%s' "$key" | grep -Eqx '[0-9A-Fa-f]{40}' && echo 'key format OK' || echo 'AFFECTED: key empty or not 40 hex characters'
```

#### Workaround

In dom0, if the key check printed `AFFECTED` without a read error, and a PAM file includes `yubikey`, keep a copy of that PAM file. Then remove the `yubikey` line from it until the key is fixed.

Before you enable `pam_exec.so ... yk-auth` in `/etc/pam.d/`, make sure the key file holds a valid secret of 40 hex characters without Windows line endings. Then run `chmod 600 /etc/qubes/yk-keys/*`.

#### Verify

In dom0, the key check prints `key format OK`. With the YubiKey unplugged, a wrong password no longer unlocks the screen locker.

#### Undo

Once the key check prints `key format OK`, put the `yubikey` line back into the PAM file in dom0, from your copy. This was not tested.

#### Permanent fix

PR [`qubes-app-yubikey#25`](https://github.com/QubesOS/qubes-app-yubikey/pull/25) is open. In the same record, the patched package denied the logins that the shipped package granted without a token.

### 17.4 Windows qubes: `qubes.OpenURL` and `qubes.OpenInVM` can start programs

Qubes Windows Tools let a qube start programs in a Windows qube through `qubes.OpenURL` or `qubes.OpenInVM`, if a policy allows that call. Inside the Windows qube, any local user can also have a service run as `SYSTEM`. Details: [Advisory 40](02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md).

#### Am I affected?

You are affected if you have Windows qubes with Qubes Windows Tools. Run this in dom0. It changes nothing, and it prints the default disposable template of every qube:

```bash
for vm in $(qvm-ls --raw-list); do printf '%s: %s\n' "$vm" "$(qvm-prefs "$vm" default_dispvm 2>/dev/null)"; done
```

The default policy allows both services to `@dispvm` without a prompt. So until the fixes are installed, no qube should have a Windows disposable template as its `default_dispvm`. The loop hides error messages, so a value can also be empty because its read failed.

#### Workaround

Treat each Windows qube as one trust domain. In dom0, add `deny` rules to `/etc/qubes/policy.d/30-user.policy` for each Windows qube and for each Windows disposable template:

```text
qubes.OpenURL * @anyvm <windows-vm> deny
qubes.OpenURL * @anyvm @dispvm:<windows-dvm> deny
qubes.OpenInVM * @anyvm <windows-vm> deny
qubes.OpenInVM * @anyvm @dispvm:<windows-dvm> deny
```

You can use `ask` in place of `deny` if you need these calls sometimes.

#### Verify

In dom0, `qubes-policy-lint /etc/qubes/policy.d/30-user.policy` reports no error. The four lines passed that check on Qubes OS 4.3.2, with example names in place of the placeholders ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)).

#### Undo

Remove the lines from the policy file once the fixed Windows Tools are installed. This was not tested.

#### Permanent fix

The fix PRs below are open.

| Problem and issue | Fix PR |
|---|---|
| A local Windows user can have a service run as `SYSTEM` ([#11362](https://github.com/QubesOS/qubes-issues/issues/11362)) | [`qubes-core-agent-windows#19`](https://github.com/QubesOS/qubes-core-agent-windows/pull/19) with [`qubes-windows-utils#11`](https://github.com/QubesOS/qubes-windows-utils/pull/11) |
| `qubes.OpenURL` starts local programs ([#11363](https://github.com/QubesOS/qubes-issues/issues/11363)) | [`qubes-core-agent-windows#20`](https://github.com/QubesOS/qubes-core-agent-windows/pull/20) |
| `qubes.OpenInVM` runs `.exe` and `.bat` files ([#11364](https://github.com/QubesOS/qubes-issues/issues/11364)) | [`qubes-core-agent-windows#21`](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) |

On `qubes-core-agent-windows#21`, the maintainer proposed another design on 14 December 2026 ([comment](https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649)). A received file would open in the program that Windows has for its type if that program is on a list of approved programs, and in a text editor otherwise. The current commit of the PR opens every received file in Notepad, or in the editor set in the registry.

Our own builds of the fixes are in [`qwt-win64-upstream/`](../patches/verified/qwt-win64-upstream/README.md) and [`s7-windows-tools-pvdrivers/`](../patches/verified/saturation/s7-windows-tools-pvdrivers/).

---

## <a id="18-post-saturation-self-checks-december-2026"></a>18. Nine more checks (December 2026)

None of these issues has an official Qubes Security Bulletin. Review record: [verification ledger](../verification/verified-patches/post-saturation/README.md).

### 18.1 HVM qubes and the Xen IO-APIC crash

A compromised HVM qube can crash the whole computer through a bug in the emulated IO-APIC of Xen. By default the HVM qubes are `sys-net` and `sys-usb`, and Windows qubes are HVM too. PVH qubes can't reach the bug.

It was shown on Xen 4.19.6 running inside a virtual machine, not on a Qubes dom0. We rated it high as a denial of service in upstream Xen. Upstream fixed it on 11 December 2026 as XSA-549, which credits others, not us. Qubes OS didn't ship that fix on 15 December 2026, and it treats a host crash alone as outside its security bulletins. Details: [Advisory 45](02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md).

#### Am I affected?

Run this in dom0. It changes nothing.

```bash
xl info | grep -E '^xen_(version|major|minor|extra)'
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  [ "$(qvm-prefs "$vm" virt_mode 2>/dev/null)" = hvm ] && echo "HVM: $vm"
done
```

Every listed qube can reach the bug if its kernel is compromised. The loop hides error messages, so a qube whose read fails is left out.

#### Workaround

Every qube with PCI devices, such as `sys-net` and `sys-usb`, must stay HVM, and so must every Windows qube. Nothing can be done for them at run time. A Linux HVM qube without PCI devices that boots a kernel provided by Qubes OS can be switched to PVH, which has no emulated IO-APIC. This follows by construction and was not tested as a mitigation. In dom0:

```bash
qvm-prefs <qube> virt_mode pvh     # then restart the qube
```

#### Verify

In dom0, `qvm-prefs <qube> virt_mode` prints `pvh`.

For the hypervisor fix itself there is no safe test for users. Check the version of `xen-hypervisor` instead. Neither XSA-549 nor our patch `0012` is in any package through 4.19.6-9, the newest on 15 December 2026.

#### Undo

Set the mode back in dom0 and restart the qube:

```bash
qvm-prefs <qube> virt_mode hvm
```

This was run on a test qube. As PVH it had no device-model stubdomain, and after the undo it ran as HVM with one again ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)).

### <a id="182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01"></a><a id="182-a-qube-hiding-its-window-title"></a>18.2 A qube can hide its name and three sides of its window frame

A compromised qube can make one of its own windows cover the `[qube-name]` text in its title bar and the colored frame on the left, right and bottom. Only a thin band in the color of the qube stays visible at the top. Every qube with a GUI is affected unless these popup windows are switched off for it. Version 4.3.21 of `qubes-gui-daemon` fixes this ([QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt)). Version 4.3.20, the QSB-128 update, does not.

This was shown live on the default Xfce desktop with versions 4.3.18 and 4.3.20, with lab assistance. On each version, 5 of 5 windows were faulty ([Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), and [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B). Details: [`08-MEDIUM`](01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md).

#### Am I affected?

Run this in dom0. It changes nothing.

```bash
rpm -q qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect || echo 'global default: not set (popups allowed)'
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  printf '%s: %s\n' "$vm" "$(qvm-features "$vm" gui-override-redirect 2>/dev/null || echo 'not set (follows the global default)')"
done
```

A qube is exposed unless its own line says `disabled`, or its line says "not set" and the default of its interface qube is `disabled`. The block prints the default of dom0, which is the interface qube of every qube unless you use another one. If `rpm -q qubes-gui-daemon` prints 4.3.21 or later and you logged out of dom0 and back in after the update, the fix of QSB-132 is in effect. On 18 December 2026 that version was only in the dom0 testing repositories, `security-testing` and `current-testing`.

The loop hides error messages, and a read that fails prints "not set" too. The global line shows its errors, but it prints its fallback after an error as well. So before you change anything, confirm each "not set" without the fallback. For the global line, run `qvm-features dom0 gui-default-override-redirect`, and for a qube `qvm-features <qube> gui-override-redirect`. If the feature isn't set, each prints nothing and no error and exits with status 1. An empty line with status 0 means an empty value. Keep only results without an error for the Undo part. For a running qube, the `grep` line of the Verify part shows the value that its GUI daemon uses.

#### Workaround

Install `qubes-gui-daemon` 4.3.21 or later in dom0, then log out of dom0 and back in. [Install the official updates first](#install-the-official-updates-first) shows how to name a testing repository. Until then, use the setting below.

Keep the output of the check above, so that you can put the old values back. Then, in dom0:

```bash
qvm-features <qube> gui-override-redirect disabled
qvm-shutdown --wait <qube> && qvm-start <qube>
```

The qube's menus and tooltips become ordinary windows when its GUI daemon next starts.

It was tested live twice, each time by running `qvm-start-daemon <qube>` on the running qube. With the setting, 0 of 5 windows were faulty, both with the installed 4.3.18 and with the `qubes-guid` from the signed 4.3.20 package. A full restart of the qube was not tested.

To set it for every qube that has no setting of its own and whose `guivm` is dom0, run `qvm-features dom0 gui-default-override-redirect disabled` and restart those qubes. If another interface qube, such as `sys-gui`, shows the windows of a qube, the default of that interface qube applies instead. This global form was read from the source of `qvm-start-daemon` and was not tested live.

#### Verify

In dom0, after the restart:

```bash
qvm-features <qube> gui-override-redirect          # expected: disabled
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)"
# expected: override_redirect = "disabled";
```

The second line is what Trace 42 shows for run 5 and Trace 43 for run B2. The feature value alone doesn't show that the GUI daemon uses the setting. If you used the global form, the first command prints nothing for a qube without a value of its own, and only the second line shows that the setting applies.

#### Undo

Wait until `qubes-gui-daemon` 4.3.21 or later is installed and you have logged out of dom0 and back in. Then put back, in dom0, the values that the check printed before you changed them. For a qube whose line said "not set", run `qvm-features --unset <qube> gui-override-redirect`. For a qube that had a value, set it again with `qvm-features <qube> gui-override-redirect <value>`, with `''` for an empty value. If you used the global form and the default was not set before, remove it with `qvm-features --unset dom0 gui-default-override-redirect`. If it had a value, set that value again. Then restart the qubes you changed.

Unsetting the feature of one qube was run on a test qube with `-D`, which is the same option as `--unset` ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). Only the feature value was checked there. The global form was not tested, and neither was setting an earlier value again.

#### Permanent fix

The 4.3.21 package is the fix ([QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt)). marmarek merged PR [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193) on 17 December 2026, and issue [#11351](https://github.com/QubesOS/qubes-issues/issues/11351) is closed. Built as packages, the fix was run on bare-metal Qubes OS 4.3.2: 5 of 5 windows were faulty without it and 0 of 5 with it ([record](../proofs/QubesOS__qubes-gui-daemon__193/README.md)).

The patch is commit 1/2 of [`p4-gui-x11/`](../patches/verified/post-saturation/p4-gui-x11/README.md). It was run live before and after in Trace 42, with lab assistance, on 4.3.18 and 4.3.20 builds, and two models reviewed the code. It needs a rebuilt `qubes-gui-daemon`.

<details>
<summary>How the setting works, and what we did by hand in the tests</summary>

`qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`. It does not put the setting on the command line. Starting `qubes-guid` by hand with the long option `--override-redirect=disabled` had the same effect ([Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), run B3: 0 of 5). There is no short option.

The global form comes from `qubesadmin/tools/qvm_start_daemon.py`: a qube without `gui-override-redirect` uses `gui-default-override-redirect` of its interface qube, dom0 by default.

Both tests of the workaround were lab-assisted: with the installed 4.3.18 ([Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5) and with the `qubes-guid` from the signed 4.3.20 package (Trace 43, part B). With the same 4.3.20 binary and no setting, 5 of 5 were faulty. In Trace 42 the monitor-layout call hung because the qube's GUI agent had been stopped for the test. It was killed by hand after 651 seconds, and the recording shows the pause. In Trace 43 the qube's monitor-layout service was replaced by a stub, so the call returned at once. The 4.3.20 binary was run from a temporary directory and `qvm-start-daemon` was pointed at it.

</details>

### 18.3 Optional emulated devices of HVM qubes

Each HVM qube has its own QEMU 9.0.2, which runs in a stubdomain. No test showed the bugs fixed in [Advisory 46](02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md) reaching beyond that stubdomain. But a compromised `sys-net-dm` or `sys-usb-dm` is where the Xen bugs in [0G](#0g-xen-keeps-a-freed-memory-page-mapped-for-a-device-model-stubdomain) and [Advisory 37](02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md) start.

The VGA device, the IDE controller and the USB tablet are always present. The `lsi53c895a` SCSI controller is created too, but Linux HVM qubes unplug it at boot. The devices below are optional.

#### Am I affected?

Run this in dom0. It changes nothing.

```bash
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  [ "$(qvm-prefs "$vm" virt_mode 2>/dev/null)" = hvm ] || continue
  printf '%s: audio-model=%s stubdom-qrexec=%s video-model=%s\n' "$vm" \
    "$(qvm-features "$vm" audio-model 2>/dev/null)" \
    "$(qvm-features "$vm" stubdom-qrexec 2>/dev/null)" \
    "$(qvm-features "$vm" video-model 2>/dev/null)"
done
```

The loop hides error messages, so a qube whose read fails is left out, and a feature whose read fails shows an empty value.

#### Workaround

For untrusted HVM qubes, leave `video-model` unset, so that no `cirrus` device is created. Set `audio-model` only where you need audio, because it adds the HDA sound card and the xHCI USB controller. Don't attach CD or ISO images. Omitting a device removes that attack path by construction. This was not tested.

Before you remove a feature, run `qvm-features <qube> <feature>` on its own in dom0 and write down what it prints, so that you can put it back. No output with exit status 1 means that the feature isn't set, and an empty line with status 0 means an empty value. To remove a feature, run `qvm-features -D <qube> video-model` in dom0, or the same with `audio-model`, and restart the qube.

#### Verify

The loop above prints empty values for the features you removed. It hides error messages, and it shows an empty field both for a feature that isn't set and for one set to an empty value. So run `qvm-features <qube> <feature>` on its own for each feature you removed. It should print nothing and no error, and `echo $?` right after it should show 1.

#### Undo

In dom0, set the feature again with the value you wrote down, for example `qvm-features <qube> audio-model <value>`, with `''` for an empty value. Then restart the qube. This was not tested.

### 18.4 DNS flows after a VPN or DNS change

Qubes OS replaces the DNS redirect rules of a net qube when its DNS servers change. A client that keeps one UDP socket or one TCP connection to port 53 can still reach the old resolver. Such a client also kept getting answers after Qubes OS switched the redirect to `drop` because no resolver was left. Clients that open a new socket for each query are not affected. This concerns you if you run a VPN qube, or if the DNS servers of a net qube change.

The bug was shown on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-core-agent-linux__711/README.md)). The manual workaround below was run only in Linux network namespaces with the real Qubes scripts and rules. A leak past a full-tunnel VPN to the resolver of an ISP was not demonstrated. Details: [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md).

#### Am I affected?

Run this in the net qube or VPN qube. It changes nothing.

```bash
sudo conntrack -L -p udp --dport 53 2>/dev/null | grep -E 'dst=10\.139\.1\.[12]'
sudo conntrack -L -p tcp --dport 53 2>/dev/null | grep -E 'dst=10\.139\.1\.[12]'
```

Entries are stale if their reply side still comes from your old DNS server after the change. The commands hide the error messages of `conntrack`. Before you accept an empty result, run both listings again without `2>/dev/null`, and make sure that they print no error. Each then also prints a summary such as `conntrack v1.4.9 (conntrack-tools): 0 flow entries have been shown.`, which is not an error.

#### Workaround

Run this in the net qube or VPN qube right after the VPN connects or disconnects, or after the DNS servers change:

```bash
sudo /usr/lib/qubes/qubes-setup-dnat-to-ns || true
for ns in 10.139.1.1 10.139.1.2; do
  sudo conntrack -D -f ipv4 -p udp --dport 53 -d "$ns" 2>/dev/null || true
  sudo conntrack -D -f ipv4 -p tcp --dport 53 -d "$ns" 2>/dev/null || true
done
```

> **Do not edit `qubes-nmhook` so that it also reacts to the NetworkManager events named here.** They are `down`, `reapply` and `dns-change`. In a replay in network namespaces, that change made DNS go to the resolver of the ISP when a WireGuard tunnel dropped. Unmodified Qubes OS gave no answer in that case.

#### Verify

Run the check again. No entry should have the old resolver on its reply side.

#### Undo

There is nothing to undo. The commands clear the DNS connections to the two virtual DNS addresses and set up the DNS redirect rules again.

#### Permanent fix

PR [`qubes-core-agent-linux#711`](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) for issue [#11376](https://github.com/QubesOS/qubes-issues/issues/11376) is open. Built as packages, it moved or stopped both kinds of flow in the same bare-metal record.

### 18.5 IPv6-off rules inside qubes

A qube with IPv6 turned off loads the normal IPv6 rules instead of the stricter set for disabled IPv6, because a name check is out of date. IPv6 is off by default, so this applies to most qubes. IPv6 forwarding stays off, and IPv6 packets from downstream qubes are dropped anyway.

One effect was shown live on Qubes OS 4.3.2 under KVM ([record](../proofs/QubesOS__qubes-core-agent-linux__710/README.md)). A net qube with IPv6 off accepted a router advertisement from the qube above it and took a global IPv6 address and a default route. No leak from downstream qubes was shown. Details: [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md).

#### Am I affected?

Run this in any qube. It changes nothing.

```bash
sudo nft list tables | grep '^table ip6'
```

If you see only `table ip6 qubes` and no `table ip6 qbs-filter`, the IPv6-off rules are not in use.

#### Workaround

None is recommended. Loading the IPv6-off file by hand would also block IPv6 inside a VPN tunnel that the qube runs itself. The proper fix belongs in the package.

If you use the IPv6 kill-switch line from a forum VPN guide (`nft add rule ip6 qubes custom-forward …`), keep it. The proposed fix keeps that chain.

#### Permanent fix

PR [`qubes-core-agent-linux#710`](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) for issue [#11375](https://github.com/QubesOS/qubes-issues/issues/11375) was still open on 15 December 2026. The patch file is commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch).

### 18.6 Preloaded disposables are on by default on new installs

The installer selects disposable preloading on machines with about 15 GB of RAM or more. It sets `preload-dispvm-max` to 1, or to 2 from 32 GB. An in-place upgrade from 4.2 with `qubes-dist-upgrade` turns it on at stage 5 on machines with at least 15000 MiB of memory. While a disposable is waiting, tighter firewall rules or tags on its template don't reach it.

Both defaults were read from the installer, Salt and upgrade sources, and the upgrade was not run. The first-boot journal of our test system and the header of [Trace 41](../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt) show dom0 with `preload-dispvm-max` 1 and threshold 1500. Details: [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md).

#### Am I affected?

In dom0, run `qvm-features dom0 preload-dispvm-max`. A number above 0 means disposables are preloaded.

#### Workaround

Follow the live-tested procedure and verification in [10.1](#101-preloaded-disposables-keep-the-firewall-rules-they-started-with).

### 18.7 USB detach reporting success after a failure

`qubes.USBDetach` and `usb-import` treat a failed status lookup as exit status 0. `usb-import` runs in the receiving qube on every `qvm-usb attach`, and it can report a successful attach when the device never appeared. The two-argument form of `qubes.USBDetach` can exit with status 0 without detaching the device. The normal `qvm-usb detach` from dom0 uses the one-argument form in `sys-usb` and is not affected.

This was shown with tests of the real scripts, not on a live system. No wider security impact was demonstrated. Details: [Advisory 50](02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md).

#### Am I affected?

Run this in a qube that uses USB pass-through. It changes nothing.

```bash
grep -n 'if ! port_status=' /etc/qubes-rpc/qubes.USBDetach /usr/lib/qubes/usb-import 2>/dev/null
```

Any output means the bug is present. The block hides error messages, so it also prints nothing if it can't read either file.

#### Workaround

None is needed. After an attach or a detach, confirm the result with `qvm-usb list` in dom0. After an attach, also run `lsusb` in the receiving qube.

### 18.8 Whonix gateway settings

The Whonix hardening in [Advisory 49](02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) matters mainly for non-default modes and example profiles. You are concerned if you use `sys-whonix`.

#### Am I affected?

Run this in `sys-whonix`. It changes nothing, and both values should be `0`.

```bash
sysctl net.ipv6.conf.all.accept_ra net.ipv6.conf.all.accept_redirects
```

#### Workaround

In `sys-whonix`, keep these `security-misc` defaults.

Enable only the `onion-grater` example profiles that you really need. They come from `/usr/share/doc/onion-grater-merger/examples/`, and `ls /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/ 2>/dev/null` lists the enabled ones. [16.2](#162-optional-onion-grater-profiles-show-onion-events-to-other-workstations) says how to read its output.

The Cwtch, Haveno and OnionShare profiles need care when several workstations share one `sys-whonix`. Each workstation that uses one of them can see the `.onion` addresses of the others. Give such workstations their own gateway until the [`onion-grater` fix](../patches/verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch) is installed. [16.2](#162-optional-onion-grater-profiles-show-onion-events-to-other-workstations) has the profile names, the check and the state of that fix.

The `timesync-fail-closed` mode is not the default. If you use it, don't rely on it to keep local users of `sys-whonix` away from Tor before the clock is synchronized. That holds until the [`whonix-firewall` fix](../patches/verified/post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch) is installed. This point follows by construction and was not tested.

### <a id="189-re-run-the-repositorys-standalone-pc--rip-and-multi-step-chain-models"></a>18.9 For developers: re-run the model tests of this repository

The command below re-runs the model tests of this repository. These tests ask whether a bug could give an attacker control of the program counter (`RIP` or `EIP` on x86). They are C and Python models bound to the real source, checks of chains across several steps, and static disassembly. It does not scan a running Qubes installation.

Run it as a normal user, not as root, on an x86-64 Linux machine or in a disposable development qube. It needs gcc, clang, binutils, python3, pytest, dash, libglib2.0-dev and libjcat-dev.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/run_all_pc_proofs.py
```

The run should end with exit status `0`. The hardware `RIP` calibration self-test, `selftest_pc_guard.c`, should pass all 11 cases. That holds with gcc and with clang, natively with `-O2` and with `-fsanitize=address,undefined`.

The summary should show `31/31` suites with `failed=0`. It should also show `PC_CONTROLLED = 0` across the code paths after the fixes. The run covers 17 suites for single issues, 9 chain suites and 12 unusual mechanisms.

Records: [Trace 46](../traces/46-pc-register-control-absence-and-boundary-proofs.txt), [Trace 47](../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt) and the [proof ledger](../verification/pc-control-proofs/README.md). The guide and the limits of the tool are in [`reproducers/pc-control-proofs/README.md`](../reproducers/pc-control-proofs/README.md).

---

## <a id="19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist"></a>19. Whonix 18 and Kicksecure: permissions of the `status-files` directory

A user inside a Whonix 18 qube can plant a symbolic link that a root helper then follows. The package `setup-wizard-dist`, version 3:13.4-1, creates the directory `/var/cache/setup-dist/status-files` with mode 0777 and without the sticky bit. It is installed by default in `sys-whonix` and `anon-whonix`. The problem stays inside one qube.

Without the sticky bit, the Linux setting `fs.protected_symlinks=1` does not stop root from following a link that the account `user` put into that directory. Root does that when it runs `leaprun setup-dist-done`. Qubes OS keeps `/var/cache/setup-dist` across restarts through the bind-dirs file `40_setup-dist.conf`. This was verified in a container with Debian 13 and `privleapd`, not in a live Qubes qube. Details: [Advisory 51](02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md).

### Am I affected?

Run this in `sys-whonix` and in `anon-whonix`. It changes nothing.

```bash
stat -c '%a %U:%G %n' /var/cache/setup-dist/status-files 2>/dev/null
```

`777 root:root` means affected. `1777 root:root` means the workaround is in place. The block hides error messages, so no output means that the directory doesn't exist there or couldn't be read.

### Workaround

Run this as root in both Whonix templates, `whonix-gateway-18` and `whonix-workstation-18`. Also run it in `sys-whonix` and in every Whonix app qube that keeps its data.

```bash
chown --no-dereference root:root /var/cache/setup-dist/status-files
chmod 1777 /var/cache/setup-dist/status-files
```

### Verify

Run the check again. The expected output is `1777 root:root /var/cache/setup-dist/status-files`.

### Undo

Keep the corrected permissions. On a directory in the affected state, `777 root:root`, the change only adds the sticky bit, and undoing it would bring the problem back.

### Permanent fix

The patch is [`expansion/e1-whonix-priv-browser/setup-wizard-dist.patch`](../patches/verified/expansion/e1-whonix-priv-browser/setup-wizard-dist.patch). It sets the mode in `postinst` and through `tmpfiles.d`.

---

## <a id="20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation"></a>20. Arch Linux template: the pacman master secret key is in the published image

The community Arch Linux templates published for Qubes OS contain the secret half of the master key that `pacman` in the template trusts. Anyone can copy that key out of the public template package. An attacker who controls one of the update mirrors of the template can then get a package of their choice installed in it, and with it in every qube based on it. You are affected if you installed the `archlinux` template, or made a clone or a standalone from it.

For R4.3 the affected package is `qubes-template-archlinux-4.3.0-202608190001`, in the `templates-community-testing` repository. For R4.2 it is `qubes-template-archlinux-4.2.0-202309141139`, in `templates-community`. The key is the build-time `Pacman Keyring Master Key <pacman@localhost>`. It ended up on the root disk through a bug at `arch-chroot-lite:91`. The call to `setup_volatile_secret_key_dir` there leaves out its argument `"$1"`. Details: [Advisory 53](02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md).

The R4.3 template was checked on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-issues__11350/README.md)). The key was on its disk, and `pacman` installed a package signed with the copied key. After the same commands as below and a restart, the key was gone and the same package was refused. That run left out the final `pacman -Syu`, because the test template had no network. Earlier, both official images were unpacked and booted under plain KVM, not under Qubes OS, across restarts and a `pacman -Syu` of 335 packages. The R4.2 image was checked only that way.

### Am I affected?

Run this as root in your `archlinux` template, and in every clone or standalone made from it. It changes nothing that lasts.

```bash
mkdir -p /mnt/root-check
mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README -ls
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --finger pacman@localhost
```

At run time an empty ramfs is mounted over the key directory `/etc/pacman.d/gnupg/private-keys-v1.d`, as `/etc/fstab` says. That hides the key file from a plain `ls`. The temporary bind mount of `/` shows the real disk. On R4.2 under plain KVM the ramfs mount was missing in 8 of 11 boots, and the bind mount works either way. If the bind mount or the search fails, the result is inconclusive. If the mount worked, still run the `umount` line.

You are affected if `find` lists a non-empty `*.key` file of about 3,789 bytes. The template then still trusts the published build key. On `4.3.0-202608190001` the file is `88F86644797BFA44B3B740C4E0B2C31590A66331.key`. The fingerprint of that key is `3FF9 24EE A035 1AFC 5418  560C 1EFE B636 D533 71BA`.

### Workaround

This permanently destroys the template's old keyring, including any keys you added. If you want a way back, clone the template in dom0 first and delete the clone once the new keyring works.

Run this as root in each `archlinux` template, clone and standalone:

```bash
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
if mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d; then
    umount /etc/pacman.d/gnupg/private-keys-v1.d
fi
chattr -R -i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
shred -u /etc/pacman.d/gnupg/private-keys-v1.d/*.key 2>/dev/null || true
rm -rf /etc/pacman.d/gnupg

install -d -m 0755 /etc/pacman.d/gnupg
install -d -m 0000 /etc/pacman.d/gnupg/private-keys-v1.d
chattr +i /etc/pacman.d/gnupg/private-keys-v1.d
lsattr -d /etc/pacman.d/gnupg/private-keys-v1.d    # must show an "i" flag on disk
mount /etc/pacman.d/gnupg/private-keys-v1.d        # mounts the ramfs entry from /etc/fstab

pacman-key --init
pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg
pacman-key --populate archlinux qubesos-vm
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
pacman -Syu
```

`pacman-key --populate` prints `gpg: error reading key: No public key` once or twice, which is normal. Run `pacman -Syu` before you shut down, while the new master key is still in memory. Then shut the template down with `poweroff`, or from dom0 with `qvm-shutdown --wait archlinux`. Restart the app qubes based on it, so that the key disappears from their memory too.

On later boots, signature checks of packages work without any secret key. A later update of the `archlinux-keyring` package may print `==> ERROR: There is no secret key available to sign with.` In that session, run this before you shut down:

```bash
mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d || mount /etc/pacman.d/gnupg/private-keys-v1.d && pacman-key --init && pacman-key --populate archlinux qubesos-vm
```

### Verify

As root in the template. Run the commands one at a time, and stop if the bind mount fails. A count of 0 shows that the key is gone only if the bind mount and `find` worked. Run the `umount` line whenever the mount worked.

```bash
mkdir -p /mnt/root-check && mount --bind / /mnt/root-check
find /mnt/root-check/etc/pacman.d/gnupg/private-keys-v1.d -type f -size +0c ! -name README | wc -l
umount /mnt/root-check && rmdir /mnt/root-check
pacman-key --list-keys "Qubes OS"
```

The expected results are 0 key files on disk and `[  full  ]` trust on `Qubes OS 4.3 Archlinux Packages Signing Key`. Its fingerprint is `F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0`, or `E5001C1D49BE9129DEEC06284C6270146C463D90` on R4.2.

### Permanent fix

Issue [#11350](https://github.com/QubesOS/qubes-issues/issues/11350) is open, and the maintainers labeled it `security`. Community templates are outside Qubes security support, so there will be no bulletin. On 19 December 2026 marmarek merged the fix that keeps the key out of new template builds, but no template built with it is published yet. So run the workaround above on new installs too. He requested changes to the fix for installed templates that day. The audit revised it on 20 December 2026. It remains open.

| PR | What it does, and where it was tested |
|---|---|
| [`qubes-builder-archlinux#83`](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) | Keeps the key out of newly built template images. Tested in the Qubes CI container with a real Arch bootstrap ([record](../proofs/QubesOS__qubes-builder-archlinux__83/README.md)). |
| [`qubes-core-agent-linux#712`](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) | Removes the key from installed templates when `qubes-vm-core` is upgraded. Tested on bare-metal Qubes OS 4.3.2, offline ([record](../proofs/QubesOS__qubes-core-agent-linux__712/README.md)). |

The full patch for the template builder is [`expansion/e4-qubes-extra/qubes-builder-archlinux.patch`](../patches/verified/expansion/e4-qubes-extra/qubes-builder-archlinux.patch).

---

## <a id="21-user-created-sys-dns-qube-13749--no-template-edit-vpn-drop-ins-50-sys-dns-fail-closed--50-vpn-fail-closed"></a>21. `sys-dns` qube from a forum guide, and a VPN kill switch without a template edit

Use these steps if you followed forum guide #13749 for a `sys-dns` qube, or guide #3354 for OpenVPN with firewall rules from the GUI. Both parts normally use a file in `/rw/config/qubes-firewall.d/` inside one qube, and the steps say where it goes with `custom-persist` or in a named disposable. Reference files and their notes: [reference folder](03-community-vpn-guides-leaks/reference/README.md).

Tested live on Qubes OS 4.3.2 in round 2 of Trace 45: [`45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt`](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt) ([`.cast`](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.cast)). Also run in more than 250 phases of a Linux network-namespace model with `qubes-core-agent-linux` `v4.3.48`, with IPv6 off and on.

The live tests covered:

- the leaks of the guides,
- both files loaded at qube start, followed by an uplink re-attach, a resolver stop and a `qubes-firewall` restart,
- the `sys-dns` file loaded into a running qube with one open UDP DNS socket.

Only the model tested:

- the VPN file loaded into a running qube with open connections,
- both files keeping the connections of the qube itself and those answered locally,
- an invalid `VPN_IF` at qube start.

### <a id="a-user-created-sys-dns-qube-13749-am-i-affected-fail-closed-fix-and-verification"></a><a id="1-am-i-affected"></a><a id="2-fail-closed-workaround-50-sys-dns-fail-closed"></a><a id="3-verify-after-the-fix"></a>21.1 A `sys-dns` qube built from forum guide #13749

Qubes Forum guide [#13749](https://forum.qubes-os.org/t/13749), "How to set up a `sys-dns` qube", uses commands for Qubes OS 4.1 in its first post: `iptables -t nat ... PR-QBS`. On Qubes OS 4.2 and 4.3, `PR-QBS` no longer exists. The Qubes chain `ip qubes dnat-dns` stays active and forwards every DNS query of your qubes to the upstream resolver in cleartext, usually the one of your ISP. DNS keeps working, so you see no error.

Some replies in that thread only rewrite `ip qubes dnat-dns` with `nftables`, for example post #119. That works at boot. It goes back to cleartext when the uplink of `sys-dns` is attached again. That happens when `sys-net` restarts or when you change the net qube.

#### Am I affected?

In `sys-dns`, run:

```sh
sudo nft list chain ip qubes dnat-dns
sudo nft list tables
```

Look at the chain `ip qubes dnat-dns`. Your redirect is inactive or was overwritten if it shows `dnat to 10.139.x.x`, or the address of your router or ISP. That holds unless you have a separate redirect table at `dstnat - 10`. Confirm it from `sys-net` while a client qube behind `sys-dns` looks up a test name:

```sh
# Terminal 1 (in sys-net, replacing eth0 with your uplink from 'ip route show default'):
sudo tcpdump -nni eth0 port 53

# Terminal 2 (in a client qube behind sys-dns):
getent hosts sysdns-leak-check.example
```

If the test name appears in cleartext on the uplink of `sys-net`, your `sys-dns` qube bypasses its encrypting resolver.

#### Workaround

Keep a firewall qube between `sys-dns` and your app qubes, as in the first post of the guide:

```text
sys-net <- sys-dns <- sys-firewall <- app qubes
```

With the file below, queries are answered inside `sys-dns` before they reach the forward chain. For a qube attached directly to `sys-dns`, firewall rules without a `dns` line then no longer block DNS. A firewall qube further down keeps DNS blocking per qube working.

First choose where the steps go. Normally that is `sys-dns` itself. If `sys-dns` is a named disposable, do all of them in its disposable template instead. If `custom-persist` is enabled, the file goes into `/etc/qubes/qubes-firewall.d/` of the template in any case, in place of the path in the commands below. For a named disposable, that is the template of its disposable template. In a template, a file in `/etc/qubes/qubes-firewall.d/` reaches every qube based on it that runs `qubes-firewall`. In a disposable template, a file in `/rw` reaches each of its disposables that runs that service, unless `custom-persist` is enabled there. If `sys-firewall` shares that template or disposable template, it may load the file too, and it would then also redirect the DNS of the qubes behind it.

In `sys-dns`, or in its disposable template if it is a named disposable, keep a copy of `/rw/config/rc.local`. Then open it and remove the old iptables and dnat-dns lines. Make sure your encrypting resolver listens on `127.0.0.1:53`. For `dnscrypt-proxy` that is `listen_addresses = ['127.0.0.1:53']`. Then install [`50-sys-dns-fail-closed`](03-community-vpn-guides-leaks/reference/50-sys-dns-fail-closed) and make it executable:

```sh
sudo install -d -m 0755 /rw/config/qubes-firewall.d
sudo install -m 0755 50-sys-dns-fail-closed /rw/config/qubes-firewall.d/50-sys-dns-fail-closed
```

If you worked in a template or a disposable template, shut it down. Then shut down the qubes behind `sys-dns`, or `qvm-shutdown` refuses to stop it. Then restart `sys-dns` from dom0 with `qvm-shutdown --wait sys-dns && qvm-start sys-dns`. A restart loads the rules through `qubes-firewall` before `qubes-network` turns on IP forwarding. That avoids the window early in boot that `/rw/config/rc.local` leaves open.

If you installed the file in `sys-dns` itself and can't restart right away, run it there with `sudo /rw/config/qubes-firewall.d/50-sys-dns-fail-closed`. The file then forgets existing forwarded connections to port 53 and keeps those that the local resolver already answers. The first effect was shown live for one open UDP socket and otherwise in the model. The second was shown in the model only. Only a restart loads the file if you put it into a template or a disposable template.

#### Verify

In `sys-dns`:

```sh
sudo nft list table inet sysdns-failclosed     # must show redirect_dns (dnat ip to 127.0.0.1:53) and drop_forwarded_dns
sudo nft list chain ip qubes custom-input      # must show comment "sysdns-failclosed"
```

Then repeat the tcpdump check from above in `sys-net` while a qube behind `sys-dns` sends queries. Include a direct query with `dig @8.8.8.8 example.com`. Repeat it after you attached `sys-dns` to `sys-net` again. Repeat it once more after you stopped `dnscrypt-proxy`, where lookups must fail, and start `dnscrypt-proxy` again afterwards. No cleartext DNS packet from the qubes behind `sys-dns` should leave `sys-net`.

The resolver itself may send its own bootstrap queries from `sys-dns` when it starts, if its bootstrap resolvers use UDP port 53. That is the case for `dnscrypt-proxy`.

#### Undo

Remove the file from where you installed it. If you put it under `/etc/qubes/qubes-firewall.d/` in the template, remove it there. Otherwise remove it from `/rw`, in `sys-dns` or in its disposable template:

```bash
sudo rm /rw/config/qubes-firewall.d/50-sys-dns-fail-closed
```

To go back to the setup of the guide, put the old lines back into `/rw/config/rc.local` from your copy, in `sys-dns` or in its disposable template. Shut down a template or disposable template you changed. Then shut down the qubes behind `sys-dns` and restart it.

This was run on a test qube with the file in `/rw` ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). After the restart the table `inet sysdns-failclosed` was gone, and so was the rule in `custom-input`. A client qube resolved names again as before the workaround. The directory `/rw/config/qubes-firewall.d` stays behind, empty. The test didn't cover the template and disposable-template variants, or putting back the old lines.

### <a id="b-no-template-edit-vpn-kill-switch-drop-in-50-vpn-fail-closed"></a>21.2 A VPN kill switch for one VPN qube, without a template edit

[`50-vpn-fail-closed`](03-community-vpn-guides-leaks/reference/50-vpn-fail-closed) is the form of the kill switch that needs no template edit, unless `custom-persist` is enabled in the VPN qube or the VPN qube is a named disposable. [Section 8](#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) remains the main procedure, with a systemd unit in the template. Use both layers below together, and test the result with the three terminals of Step 1 in section 8.

#### Workaround

If you came from section 8, skip layer 1 here and go on with layer 2. You applied layer 1 there, and its Step 1 had you note the name of the tunnel interface. Otherwise, first note the kernel name of the tunnel interface, as `ip link` shows it in the VPN qube while the tunnel is connected. Layer 2 needs that name.

**Layer 1, in dom0.** Shut the VPN qube down first, because `qvm-firewall reset` briefly allows all traffic. Before that, shut down the qubes that use it, or `qvm-shutdown` refuses. These commands replace the firewall rules the VPN qube has now. Save what `qvm-firewall <vpn-qube> list` prints first if you may want those rules back.

```sh
qvm-shutdown --wait <vpn-qube>
qvm-firewall <vpn-qube> reset
qvm-firewall <vpn-qube> add accept dst4=<server-ip>/32 proto=udp dstports=<port>
qvm-firewall <vpn-qube> del --rule-no 0
qvm-firewall <vpn-qube> list     # verify: ONLY your VPN server line; NO 'dns' line and NO 'icmp' line
```

**Layer 2, inside the VPN qube.** First choose where the file goes. Normally that is `/rw/config/qubes-firewall.d/` in the VPN qube itself. If the VPN qube is a named disposable, use the same directory in its disposable template, as in 21.1. If `custom-persist` is enabled, use `/etc/qubes/qubes-firewall.d/` in the template in any case. For a named disposable, that is the template of its disposable template.

In a template, a file in `/etc/qubes/qubes-firewall.d/` reaches every qube based on it that runs `qubes-firewall`. In a disposable template, a file in `/rw` reaches each of its disposables that runs that service, unless `custom-persist` is enabled there. If `sys-firewall` shares that template or disposable template, it may load the file too. That would block traffic from the qubes behind it.

Layer 1 left the VPN qube shut down, so start the qube you chose, for example by opening a terminal in it. A new qube has no directory `/rw/config/qubes-firewall.d`. Create it with `sudo install -d -m 0755 /rw/config/qubes-firewall.d` if you use that path. Then, as root, copy the file into the directory you chose, for example to `/rw/config/qubes-firewall.d/50-vpn-fail-closed`, and make it executable with `chmod 0755`.

Set `VPN_IF` in the file to the name of the tunnel interface that you noted. Examples are `wg0` and `tun0`. A prefix with an asterisk, such as `wg*`, is accepted too. The name has at most 15 characters. Never use the readable name of the VPN profile.

If you used a template or a disposable template, shut it down. Then shut down the qubes that use the VPN qube and restart it. The test copied the file before it applied layer 1 ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). If the file is in `/rw` of the VPN qube itself, running `sudo systemctl restart qubes-firewall` there works too. It was run live with new connections only.

Only the model tested open connections. In the model, the file forgets existing forwarded connections so that they can't keep using the `qubes-accel` fast path. It keeps the connection of the VPN client to its server. Also in the model, if nft rejects the `VPN_IF` value, the first stage `inet vpn-failclosed-guard` stays loaded and blocks all forwarding for clients. In the model, forgetting took about one second per 200 open connections to different hosts, and those connections could still send during that time.

#### Verify

In the VPN qube:

```sh
# Inside <vpn-qube> (proves the in-qube layer loaded; 0 packets in sys-net alone could just be the dom0 rule!):
sudo nft list table inet vpn-failclosed        # must print chain tunnel_only with both iifgroup 2 / oifgroup 2 drop rules
```

Then run Step 1 of section 8. Keep a UDP socket sending in the client qube while you disconnect the tunnel, and watch `tcpdump -nni <uplink>` in `sys-net`. The expected count of leaked packets is `0`.

#### Undo

Remove the file from where you installed it. If you put it under `/etc/qubes/qubes-firewall.d/` in the template, remove it there and shut the template down. Otherwise remove it from `/rw`, in the VPN qube or in its disposable template, and shut a disposable template down afterwards:

```bash
sudo rm /rw/config/qubes-firewall.d/50-vpn-fail-closed
```

For layer 1, put back in dom0 the rules you saved, or run `qvm-firewall <vpn-qube> reset` if the qube had the default rule. Then shut down the qubes that use the VPN qube and restart it.

Both layers were undone on a test qube that had the default rule before ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). After the restart the table `inet vpn-failclosed` was gone, the rule list was as before, and a client qube resolved names again. The directory `/rw/config/qubes-firewall.d` stays behind, empty. The test didn't cover the template and disposable-template variants, or putting back rules of your own.

---

## <a id="22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check"></a>22. Wyng backups: an encrypted archive can be swapped for an unencrypted one

Wyng is a community backup tool. If the storage that holds your encrypted Wyng archive replaces it with an unencrypted archive under a different UUID, stock Wyng accepts that and exits `0`. A `receive` then restores forged data. Your next `send` writes the backup in cleartext and never asks for a passphrase. The only sign is one line on the console, `Un-encrypted archive`.

You are affected if you keep encrypted Wyng backups on a remote qube or server you don't trust. It makes no difference whether you use `wyng-util-qubes` in dom0. We showed the swap with the real Wyng command on loop-mounted Btrfs in private namespaces, not on a live Qubes dom0. That covered release v0.8.1 of `codeberg.org/tasket/wyng-backup`. It also covered its `09alpha` development branch at commit `f2cf5bd566`, from 8 December 2026. Details: [Advisory 55](02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md).

### Am I affected?

In dom0, look at the headers of the local Wyng cache, as root in a shell that `sudo -i` opens. This changes nothing.

```bash
head -n 3 /var/lib/wyng/a_*/archive.ini 2>/dev/null
```

An encrypted archive shows a cipher code that is not zero, such as `ci = 35` or `ci = 32`. The line stands under a `[WYNG03]` or `[WYNG04]` header. `ci = 00` means unencrypted. The block hides error messages, so no output means that there is no local cache, or that it couldn't be read.

### Workaround

Until Wyng is patched, check the archive by hand before every Wyng run against storage you don't trust. That means before `wyng receive` and `wyng send`. It also means before a backup or restore with `wyng-util-qubes`. Run `wyng arch-check --dest=<URL>` or `wyng list --dest=<URL>` first, in dom0 or wherever you run Wyng. Go on only if it asks for your passphrase and never prints `Un-encrypted archive`. That checks the archive only as the storage presents it at that moment, and the storage can still swap it before the next command. Always spell `--dest=<URL>` the same way.

### Permanent fix

Apply [`tasket__wyng-backup.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-backup.patch) together with [`tasket__wyng-util-qubes.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-util-qubes.patch). For the development branches on Codeberg, use the `-09alpha` and `-10alpha` files from the [patch folder](../patches/verified/expansion/c1-top-community/README.md). One of them is [`tasket__wyng-backup-09alpha.patch`](../patches/verified/expansion/c1-top-community/tasket__wyng-backup-09alpha.patch). With the patches, a swap to an unencrypted `ci = 00` archive aborts with exit code 3 and the message `AuthenticationError: Encrypted cache, not present on remote!`.

The Wyng maintainer answered our report on 11 December 2026 and opened [`tasket/wyng-backup#311`](https://codeberg.org/tasket/wyng-backup/issues/311) with a mitigation. He closed the issue on 13 December 2026. With [his change](https://codeberg.org/tasket/wyng-backup/commit/736a4b1654cece8302ed72149bdac765504798bb), Wyng exits with an error on an unencrypted archive unless `--encrypt=off` is given for each access. Both of his commits for the issue are in the `main` and `08beta` branches. The `09alpha` branch has the first one. No tagged release has them yet: the newest tags, v0.8.1 and v0.9alpha2, are from 31 May 2026. We haven't tested his change.

---

## <a id="23-opt-in-split-gpg2-rsa-signing-subkey-pkdecrypt-check-whonix-anon-timezone--mirage-openbsd-flip-pfconf-10-december-2026"></a>23. Split-GPG2 signing subkeys, the Whonix time zone, and Mirage in front of an OpenBSD net qube

### 23.1 Split-GPG2: a client can get signatures from an RSA signing subkey without a prompt

Split-GPG2 is optional. With RSA keys, a client qube can send a signing request as a decryption request (`PKDECRYPT`) that names the signing subkey, marked `[S]`. If the vault accepts decryption without a prompt, the client gets a valid signature from the signing subkey, and no signing prompt appears. Ed25519 keys are not affected. Details: [Advisory 58](02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md).

Shown on bare-metal Qubes OS 4.3.2 ([record](../proofs/QubesOS__qubes-app-linux-split-gpg2__43/README.md)).

#### Am I affected?

Run this in your Split-GPG2 vault qube. It changes nothing. It prints the RSA keys and subkeys that can sign.

```bash
gpg --list-secret-keys --with-colons | awk -F: '($1=="sec"||$1=="ssb") && ($3==1||$4==1) && $12 ~ /s/ {print "RSA signing key:", $5, $12}'
```

#### Workaround

In the vault qube, set `pkdecrypt_autoaccept = no` in `qubes-split-gpg2.conf`. From then on, check the subkey fingerprint in each decryption prompt before you approve it.

#### Undo

Set the option back to its old value once the fixed package is installed. This was not tested.

#### Permanent fix

PR [`qubes-app-linux-split-gpg2#43`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43) for issue [#11366](https://github.com/QubesOS/qubes-issues/issues/11366) is open. In the record above, the patched package refused the same requests, and normal signing and decryption kept working.

### 23.2 Whonix qubes can read the time zone of dom0

Whonix qubes still get the time zone of dom0 in QubesDB. Software in them can read it with `qubesdb-read /qubes-timezone`. The feature `anon-timezone` leaves that entry out, but nothing switches it on for Whonix yet. Shown live in [Trace 54](../traces/54-live-dom0-11308-whonix-anon-timezone-and-gtk-utils-clipboard.txt).

#### Am I affected?

In dom0, run this. It changes nothing.

```bash
for t in whonix-workstation-18 whonix-gateway-18; do printf '%s: %s\n' "$t" "$(qvm-features "$t" anon-timezone 2>/dev/null || echo 'not set')"; done
```

You are affected unless both lines end in `1`. If your Whonix templates have other names, use those in the check, the Workaround and the Undo commands. The block hides error messages, so a wrong name or a failed read prints `not set` too. Write the two lines down for the Undo part. Before you note a `not set`, run `qvm-features <template> anon-timezone` on its own. If the feature isn't set, it prints nothing and no error and exits with status 1. An empty line with status 0 means an empty value.

The old `&&` check skipped the second template when an unset feature made `qvm-features` exit with status 1.

#### Workaround

In dom0, switch the feature on for both Whonix templates, then restart the running Whonix qubes:

```bash
qvm-features whonix-workstation-18 anon-timezone 1 && qvm-features whonix-gateway-18 anon-timezone 1
```

#### Verify

Run `qubesdb-read /qubes-timezone` in `anon-whonix`. For the gateway template, run it in `sys-whonix` too. It should now print `Failed to read /qubes-timezone`, and `echo $?` right after it should show 2. That status means that the entry doesn't exist. Our undo test printed the same in a qube based on the Fedora template that stood in for the Whonix ones. The check is inconclusive after any other error, such as `Failed connect to local daemon` with status 1.

#### Undo

In dom0, put back for each template what the check printed before you changed it. For a template whose line said `not set`, remove the feature with its line of this block:

```bash
qvm-features -D whonix-workstation-18 anon-timezone
qvm-features -D whonix-gateway-18 anon-timezone
```

For a template that had a value, set that value again with `qvm-features <template> anon-timezone <value>`, with `''` for an empty value. Then restart the running Whonix qubes.

The test set and removed the feature on one Fedora template that had no such feature before. With the feature, a qube based on it could not read the time zone. After the removal and a restart it could again ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). Neither Whonix template was changed, and setting an earlier value again was not tested.

#### Permanent fix

PR [`qubes-core-admin-addon-whonix#32`](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32) for issue [#11308](https://github.com/QubesOS/qubes-issues/issues/11308) is open. Built as a package, it was run in a Qubes OS 4.3.2 dom0 under KVM ([record](../proofs/QubesOS__qubes-core-admin-addon-whonix__32/README.md)).

### 23.3 Mirage firewall in front of an OpenBSD net qube: `drop` rules by host name fail open

An unpatched Mirage firewall skips rules of the form `action=drop dsthost=<domain>` when its net qube is an OpenBSD qube, so the traffic passes. This concerns app qubes behind `qubes-mirage-firewall` in that setup. Details: [`docs/mirage-firewall-openbsd-flip-audit.md`](../docs/mirage-firewall-openbsd-flip-audit.md).

#### Workaround

Don't rely on `drop` rules with a host name in this setup until the firewall is rebuilt with a fix.

Also add this line to `/etc/pf.conf` in OpenBSD, so that app qubes can't reach services that listen on OpenBSD itself:

```text
block in quick on $int_if to { ($int_if), ($ext_if), 127.0.0.0/8 }
```

#### Undo

Remove the line from `/etc/pf.conf` and load the rules again. This was not tested.

#### Permanent fix

Issue [`mirage/qubes-mirage-firewall#239`](https://github.com/mirage/qubes-mirage-firewall/issues/239) is open. The maintainer of the Mirage firewall wrote PR [`mirage/qubes-mirage-firewall#244`](https://github.com/mirage/qubes-mirage-firewall/pull/244) for it, and that PR passed our end-to-end tests on bare-metal Qubes OS 4.3.2 ([record](../proofs/mirage__qubes-mirage-firewall__243-244/README.md)). We closed our own PR `#242` in its favor.

Our earlier patch is [`07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff`](../patches/verified/full-tcb-20261210/07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff).

---

## <a id="24-bare-metal-microphone-detach-check-11368-opt-in-guivm-ask-scope-11367-qubes-core-wg-devuan-6--30-sys-audiopolicy-11-december-2026"></a><a id="24-bare-metal-microphone-detach-check-11368-opt-in-guivm-ask-scope-11367-qubes-core-wg-devuan-6--30-sys-audio-policy-11-december-2026"></a>24. Microphone detach, prompts in an interface qube, `qubes-core-wg`, Devuan 6, and an audio qube

### 24.1 A qube can keep recording after you detach the microphone

A compromised qube that had the microphone attached can keep capturing live audio after you detach it. Meanwhile `qvm-device mic list` and the tray show the microphone as detached. You are affected if you attach `dom0:mic` to untrusted qubes with `qubes-audio-daemon` 4.3.20 or older.

Shown on bare-metal Qubes OS 4.3.2 in [Trace 57](../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt). Details: [`05-HIGH`](01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md).

#### Am I affected?

Run this in dom0 after you detached `dom0:mic`, for example with `qvm-device mic detach`. It changes nothing.

```sh
for vm in $(qvm-ls --running --raw-list); do
  [ "$vm" = "dom0" ] && continue
  printf "%s: config=%s active_stream=%s\n" "$vm" \
    "$(qubesdb-read -d dom0 "/audio-input-config/$vm" 2>/dev/null || echo -)" \
    "$(qubesdb-read -d dom0 "/audio-input/$vm" 2>/dev/null || echo -)"
done
```

If a line shows `config=0` together with `active_stream=1`, the audio process of that qube still holds an active capture stream. The block hides error messages, so a `-` can also mean that a read failed.

#### Workaround

Restart the audio daemon of that qube in dom0:

```sh
pkill -f "pacat-simple-vchan.* <qube>$"
qvm-start-daemon <qube>
qubesdb-read -d dom0 "/audio-input/<qube>"
```

Until the fix is installed, also keep the hardware microphone muted in dom0 when you are not speaking. The command is `wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1`.

#### Verify

The last command should print `0` or `Failed to read` with exit status 2. Status 2 means that the entry doesn't exist. Check the status with `echo $?` right after the command. Any other error leaves the result inconclusive.

#### Undo

To unmute the microphone, run the same `wpctl` command with `0` at the end. This was not tested.

#### Permanent fix

PR [`qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) for issue [#11368](https://github.com/QubesOS/qubes-issues/issues/11368) is open. Built as a package on top of 4.3.20, it was run on bare metal ([record](../proofs/QubesOS__qubes-gui-daemon__198/README.md)). The patch file is [`01-qubes-gui-daemon-pacat-mic-detach.diff`](../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff).

### 24.2 Prompts in an interface qube list every allowed target (not a bug)

An interface qube such as `sys-gui` or `sys-gui-gpu` shows every target that the policy allows when it prompts. marmarek closed [#11367](https://github.com/QubesOS/qubes-issues/issues/11367) on 11 December 2026: you limit the prompt by writing a narrower policy. PR [`qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260) was closed, so don't install its diff. Background: [`20-MEDIUM-OPTIN`](02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md) and bare-metal [Trace 59](../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt).

To see which qubes use an interface qube other than dom0, run this in dom0:

```bash
qvm-ls -O NAME,GUIVM | grep -Ev '^(NAME|dom0)\b|\bdom0$'
```

Before you edit a policy file in dom0, keep a copy of it. Then write `ask` rules whose targets are only the qubes the interface qube should handle. An example is `<service> * @tag:guivm-sys-gui @tag:guivm-sys-gui ask` in place of `@anyvm @anyvm ask`.

You can also protect high-trust qubes that dom0 manages with explicit `deny` rules. An example is `* * @tag:guivm-sys-gui vault deny` in `/etc/qubes/policy.d/30-guivm-protect-vault.policy`.

After each change, check the file with `qubes-policy-lint` in dom0. To undo a change, put the copy back, or delete a policy file that you created. Neither example rule was tested.

### 24.3 `qubes-core-wg`: check the `DNS =` lines before you build a gateway

`qubes-core-wg` is a community WireGuard gateway. With a crafted `DNS =` line in a WireGuard `.conf` file, an unfixed gateway sends copies of the traffic of your qubes out through the uplink in cleartext. Shown on bare-metal Qubes OS 4.3.2 ([record](../proofs/James333666999__qubes-core-wg__2/README.md), [Trace 60](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt)). Details: [`docs/community-qubes-core-wg-audit.md`](../docs/community-qubes-core-wg-audit.md).

#### Am I affected?

Before you run `mkvpn.sh`, look at every `DNS =` line in your WireGuard configuration files. It must hold only IPv4 addresses separated by commas, with no tabs, no `;` and no `#`. On a running gateway, inspect the output of `nft list chain inet qvpn dns`.

#### Workaround

Rebuild the gateway from a source tree that has the fix. Upstream merged it as PR [`James333666999/qubes-core-wg#2`](https://github.com/James333666999/qubes-core-wg/pull/2) on 14 December 2026. For an older tree, rebuild with [`04-qubes-core-wg-hardening-v2.diff`](../patches/verified/baremetal-and-community-20261211/04-qubes-core-wg-hardening-v2.diff).

### 24.4 Devuan 6 template: unlocked passwords and mount options

The community Devuan 6 (excalibur) template with OpenRC ships unlocked passwords for the accounts `root` and `user`. It also mounts `/rw` without the `nodev` option. Details: [`docs/community-devuan-template-audit.md`](../docs/community-devuan-template-audit.md) and [Trace 62](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt).

#### Am I affected?

As root in the template, run `passwd -S root` and `passwd -S user`. Each must show `L`, not `P`. Then run `findmnt -no OPTIONS /rw` and `findmnt -no OPTIONS /home`. The mount `/rw` needs the option `nodev`. The mount `/home` needs `nosuid,nodev`, which the unchanged template already had in the test.

#### Workaround

The script below has no undo. If you want a way back, clone the template in dom0 first.

Run [`07-devuan-harden-existing-template.sh`](../patches/verified/baremetal-and-community-20261211/07-devuan-harden-existing-template.sh) as root in the Devuan template. Then shut the template down and restart the qubes based on it.

The template and the script were built and run on bare-metal Qubes OS 4.3.2 ([record](../proofs/waterfish__allinone__mail-series/README.md)). Version 2 kept `apt-get update` working. Version 1 wrote a broken mirror address.

The same record shows an unresolved problem in both fixes. A firewall qube based on this template kept forwarding blocked traffic after `rc-service qubes-firewall stop`: 5 of 5 blocked test packets got out. This is the problem of [section 9](#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting), and the drop-in there is for systemd, not for OpenRC.

### 24.5 Audio qube from the forum guide: tighten its policy

This is for a `sys-audio` qube set up from the forum "Audio qube" guide. Details: [`docs/community-forum-audio-qube-policy-audit.md`](../docs/community-forum-audio-qube-policy-audit.md).

#### Workaround

The steps concern `sys-audio` and five other qubes: sys-net, sys-firewall, sys-whonix, sys-usb and vault. In dom0, first write down the line that `qvm-prefs sys-audio | grep netvm` prints, and the line that `qvm-prefs <qube> | grep audiovm` prints for each of the five. Then give `sys-audio` no network with `qvm-prefs sys-audio netvm ''`. Clear the `audiovm` property of the five qubes with `qvm-prefs <qube> audiovm ''`.

If `/etc/qubes/policy.d/30-sys-audio.policy` already exists, keep a copy of it. Then install the file as that document gives it. On `@adminvm` it uses `+` where the guide has an asterisk. It also leaves out `+domain-spawn` and denies `GetAll`.

#### Verify

In dom0, repeat the two checks with `grep` from the start of the workaround, for `sys-audio` and for each of the five qubes. Each line now shows `-  None`. `qubes-policy-lint /etc/qubes/policy.d/30-sys-audio.policy` reports no error. This check was not run as a whole. The test only saw the `audiovm` line of one qube show `-  None` after clearing it.

#### Undo

In dom0, set the two properties back to the values you wrote down. Put back your copy of the policy file, or delete the file if it didn't exist before. A line that showed `D` means that the property used the default, and `-D` resets it. The first command is for `sys-audio`, the second for each qube where you cleared `audiovm`:

```bash
qvm-prefs -D sys-audio netvm
qvm-prefs -D <qube> audiovm
```

For a value of your own, set it again, for example `qvm-prefs sys-audio netvm <net-qube>`.

Resetting `audiovm` with `-D` was run on a test qube whose value was the default ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)). The test didn't cover the `netvm` step, or putting back or deleting the policy file.

### <a id="246-openbsd-76-behind-a-mirage-firewall-dns-answers-refused"></a>24.6 OpenBSD 7.6 as the net qube of a Mirage firewall: DNS answers `REFUSED`

In the setup of [23.3](#233-mirage-firewall-in-front-of-an-openbsd-net-qube-drop-rules-by-host-name-fail-open), OpenBSD 7.6 redirects DNS queries from Mirage to `unbound` with `rdr-to 127.0.0.1`. The stock `unbound.conf` allows only queries from `127.0.0.0/8`. It answers all others with `REFUSED`.

To allow the queries from Mirage, add `access-control: <mirage_ip>/32 allow` to `/var/unbound/etc/unbound.conf` in the OpenBSD qube. Then reload `unbound`. With that line, the queries were answered in a test under QEMU/KVM ([`docs/mirage-firewall-openbsd-flip-audit.md`](../docs/mirage-firewall-openbsd-flip-audit.md)). They were also answered in a run on bare-metal Xen ([Trace 65](../traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt)). [Trace 61](../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt) is the run of Mirage in this layout.

To undo it, remove the line and reload `unbound` again. The undo was not tested.

---

## 25. Self-checks for the 14 December findings

Tests ran on Qubes OS 4.3.2 under KVM with KSM enabled on the host. The available fixes are still open pull requests. Commands run in dom0 unless the text names another qube. The findings are summarized in [README section 1c](../README.md#1c-new-security-findings-sent-on-14-december).

### 25.1 qubesctl and a restored disp-mgmt qube

You are affected if you restored a backup you don't fully trust with `qvm-backup-restore --paranoid-mode` and you use `qubesctl` (Salt) for your qubes. Before the fix, `qubesctl` uses any existing qube named `disp-mgmt-<target>` as the management disposable for that target, and gives it root there. Proof: [record](../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md).

#### Am I affected?

Run this in dom0. It changes nothing. `qubesctl` creates its management disposable for one run and removes it afterwards. So no qube with such a name should exist while `qubesctl` isn't running:

```sh
qvm-ls --raw-list | grep '^disp-mgmt-'
```

#### Workaround

If the check prints a name and no `qubesctl` run is in progress, look at that qube. Then remove it in dom0 before the next `qubesctl` run. Removing a qube deletes its data for good.

```sh
qvm-remove <name>
```

#### Verify

The check prints nothing.

#### Permanent fix

PR [qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50) for issue [qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412) is open. With it, every run creates a disposable named `disp-mgmt-` plus the first 12 characters of the target and 8 random hex digits, and removes it when the run ends. `journalctl -u qubesd | grep disp-mgmt` shows the names it used.

### <a id="252-lvm-devices-file-on-upgraded-and-btrfs-installs"></a>25.2a LVM devices file after an in-place upgrade from R4.2

R4.3 uses `/etc/lvm/devices/system.devices` to keep dom0's LVM away from disks that qubes write. After an upgrade, that file can list a volume that a qube controls. In the tests, a compromised qube then stopped dom0 from starting or creating qubes in an LVM pool. Nothing beyond that denial of service was shown.

You are affected if your system was upgraded in place from R4.2 with `qubes-dist-upgrade` and uses ephemeral volatile volumes, a pool option that is off by default, or a file-backed pool. For file-backed pools only the import code of the upgrade was run, not a whole upgrade. Proof, from Qubes OS 4.3.2 under KVM: [record](../proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/README.md).

#### Am I affected?

Run this in dom0. It changes nothing.

```sh
sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices
```

No output means that the file lists no ephemeral volatile volume of a qube and no loop-backed volume.

#### Workaround

In dom0, remove each listed entry with `lvmdevices --deldev` and the `DEVNAME=` value of its line, for example:

```sh
sudo lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
```

This was tested with the qube running and with it shut down. Afterwards the volume groups of the qube had no effect. The entry didn't come back when the qube restarted and wrote its header again.

#### Verify

The check prints nothing.

#### Undo

Leave the entry out. Adding it again would bring the problem back.

#### Permanent fix

Issue [qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) is open, and so is PR [qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26). It makes the upgrade build the devices file only from the devices that R4.2 used.

### 25.2b LVM devices file on a Btrfs install with an LVM pool added later

This is the same devices file as in [25.2a](#252a-lvm-devices-file-after-an-in-place-upgrade-from-r42). A system installed on Btrfs, or any install without LVM, has no such file. If you add an LVM pool on another disk later, a compromised qube can stop dom0 from starting or creating qubes in that pool. Nothing beyond that denial of service was shown. Proof, from Qubes OS 4.3.2 under KVM: [record](../proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md).

#### Am I affected?

Run this in dom0. It changes nothing.

```sh
ls -l /etc/lvm/devices/system.devices
sudo pvs
```

You are affected if the file doesn't exist and `pvs` lists the physical volume of the pool you added.

#### Workaround

In dom0, add that volume to a new devices file:

```sh
sudo lvmdevices --adddev /dev/mapper/luks-<uuid>
```

This was tested on an existing pool and immediately before and after `pvcreate` for a new pool. Don't create the file with `touch`. `lvmdevices --check` then reports `Updates needed for devices file` and returns 5.

#### Verify

`sudo cat /etc/lvm/devices/system.devices` lists only that volume, and qubes in the pool start again.

#### Undo

Don't remove the volume from the file again. That would bring the problem back.

#### Permanent fix

Issue [qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) is open. No fix exists yet for new Btrfs installs.

### 25.3 Changing the net qube of a running HVM

Some HVM qubes keep sending traffic through the old net qube after you change their `netvm` while they run. That holds even when you set it to none, although Qubes OS shows the new value. It concerns qubes without a Xen PV network driver. The same happens when you change `default_netvm` while such a qube runs on the default net qube.

The most common case is Windows without the network driver of Qubes Windows Tools. Proof, from Qubes OS 4.3.2 under KVM: [record](../proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/README.md).

#### Workaround

In dom0, shut the qube down before you change its net qube, and start it again afterwards. In the test, its packets then arrived only in the new net qube.

```sh
qvm-shutdown --wait <qube>
qvm-prefs <qube> netvm <new-net-qube>
qvm-start <qube>
```

Shut such qubes down before you change `default_netvm` too. That order was not run as a separate test.

#### Verify

`qvm-prefs <qube> ip` in dom0 gives the address of the qube. In the old net qube, `sudo tcpdump -ni any src host <address>` shows no packets from it after the restart.

#### Permanent fix

No fix is merged yet. After marmarek asked for a fix in libxl and the stubdomain, the pull requests [qubes-vmm-xen#231](https://github.com/QubesOS/qubes-vmm-xen/pull/231) and [qubes-vmm-xen-stubdom-linux#78](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78) went out on 16 December 2026, and neither has a review yet. [qubes-core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029) now holds regression tests for the change. With builds of both pull requests, the test that switches a running HVM with an emulated network card passed, and it failed on stock packages ([record](../proofs/QubesOS__qubes-core-admin__netvm-change-tests/README.md)). They answer the user report [qubes-issues#6829](https://github.com/QubesOS/qubes-issues/issues/6829).

### 25.4 RemoteVM calls sent to another RemoteVM

A qube that may reach one RemoteVM through an `ask` prompt or an `allow target=` redirect can name another RemoteVM behind the same relay, and the call goes there. You are affected only if you set up RemoteVMs by hand and one relay qube serves two or more of them. Proofs: [record](../proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md), from two Qubes OS 4.3.2 systems under KVM, and [live verdicts](../proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md).

#### Am I affected?

Run this in dom0. It changes nothing.

```sh
qvm-ls --raw-data --fields NAME,CLASS | grep RemoteVM
```

No output means no RemoteVM exists and nothing here applies.

#### Workaround

On the calling system, add an explicit `deny` rule for each RemoteVM that a qube must not reach. Put it in a policy file that comes before the stock rules. An example is `qubes.Filecopy * work other-remote deny` in `/etc/qubes/policy.d/30-user.policy`. A `deny` for the target that the caller names is honored.

On the receiving system, allow each remote caller only for the qubes it may reach. Both parts were checked live on the official package.

#### Verify

On the calling system, `qubes-policy-lint` reports no error for your policy file. The example line passed that check on Qubes OS 4.3.2 ([record](../proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md)).

The kit in the proof folder tests the fix, not your policy. Once the fix is installed, `rerun-kit/repro-run.sh` prints `RESULT: PASS`. Run `repro-setup.sh` before it and `repro-cleanup.sh` after it. The kit creates and removes its own `rvtest-*` qubes and policy file.

#### Undo

On the calling system, remove the `deny` lines you added. On the receiving system, remove the rules you added for the remote callers. This was not tested.

#### Permanent fix

PR [qubes-core-qrexec#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263) is open. It answers the user report [qubes-issues#10914](https://github.com/QubesOS/qubes-issues/issues/10914). marmarek requested changes on 20 December 2026.

## 26. Arch Linux template: updates stop at xorg-server 26.1.0-4

Both pacman and the Qubes updater stop before installing anything in the community Arch Linux template. This started on 18 December 2026 with Arch's xorg-server 26.1.0-4, which provides newer X ABI versions than `qubes-vm-gui` 4.3.21-1 accepts. The template still works. Proof, from bare-metal Qubes OS 4.3.2: [record](../proofs/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/README.md).

### Am I affected?

Run this in the Arch Linux template. It updates the template unless the dependency check fails:

```sh
sudo pacman -Syu
```

You are affected if it stops with these three `breaks dependency` lines:

```text
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
```

A template never updated since installation prints three `unable to satisfy dependency ... required by qubes-vm-gui` lines instead.

### Workaround

In the template, add this line under `[options]` in `/etc/pacman.conf`:

```text
IgnorePkg = xorg-server xorg-server-common xf86-input-libinput
```

Rerun `sudo pacman -Syu` or the Qubes updater. In the live test both completed, and after a restart Xorg 21.1.26 loaded both Qubes modules and a terminal opened. If you hold only the two server packages, pacman stops with `xf86-input-libinput-1.5.0-3 and xorg-server-21.1.26-1 are in conflict (X-ABI-XINPUT_VERSION<26)`.

The test used a template up to date on 17 December, not a never-updated one. Held packages stay at their installed versions (21.1.26-1 and 1.5.0-1 in the test) and get no fixes. Use this temporarily. It worked on 18 December 2026, but later Arch updates may require the new X server.

### Verify

`sudo pacman -Syu` completes. In the test it printed these three warnings:

```text
warning: xf86-input-libinput: ignoring package upgrade (1.5.0-1 => 1.5.0-3)
warning: xorg-server: ignoring package upgrade (21.1.26-1 => 26.1.0-4)
warning: xorg-server-common: ignoring package upgrade (21.1.26-1 => 26.1.0-4)
```

### Undo

Remove the `IgnorePkg` line and run `sudo pacman -Syu`. If the same dependency errors return, the R4.3 repository still lacks a fixed `qubes-vm-gui`. Put the line back. Removing the line once a fixed package is out was not tested. The first one, `qubes-vm-gui` 4.3.22-1, reached `current-testing` on 20 December 2026.

### Permanent fix

Issue [qubes-issues#11425](https://github.com/QubesOS/qubes-issues/issues/11425) is open. PR [qubes-gui-agent-linux#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) was merged into `main` on 20 December 2026. In the test, a build of `release4.3` with it updated the template to xorg-server 26.1.0-4, and the GUI kept working. With 4.3.21-1 still the newest `qubes-vm-gui` in the R4.3 repositories, the update failed again on 20 December 2026 ([record](../proofs/QubesOS__qubes-issues__11425-r43-still-fails/README.md)). Later that day marmarek applied the change to `release4.3`. The rebuilt `qubes-vm-gui` 4.3.22-1 reached R4.3 `current-testing`. Its X ABI requirements match xorg-server 26.1.0-4 exactly. No update was tested with it, and on 21 December 2026 `current` still had 4.3.21-1.

---

Models used: text and undo tests by Claude Fable 5.2, revisions by Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, findings and patches by the models named in the linked records. The boot tests in section 15 and the lines about them by Claude Opus 5.5, reviewed by GPT 6.3 Astra. Section 26 by Claude Opus 5.5 from its linked record, reviewed by GPT 6.3 Astra.

Written with AI assistance.
