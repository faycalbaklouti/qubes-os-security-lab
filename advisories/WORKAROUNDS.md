# Test your own Qubes 4.3 system, and protect it today

> **⚠️ CONFIDENTIALITY & AI-INFERENCE EXPOSURE WARNING:**
> Because this security audit was executed using commercial and third-party AI model APIs, **all vulnerability information, source analysis, reproduction details, and patches in this repository have likely already been exposed to OpenRouter and its downstream inference providers, DeepSeek, Google, OpenAI, and Anthropic.** There is **absolutely no confidentiality guarantee** for any finding discovered in this audit. For that reason, all verified findings, immediate user workarounds, and minimal defensive patches are published openly here so Qubes OS, Xen, Linux, and QEMU users and maintainers can apply mitigations immediately.

> **Updated 2 December 2026 (fourth review pass — Ring -1 Xen, QEMU stubdomain & Ring-0 Linux memory-corruption audit).** Six originally ranked fourth-pass groups (**Sections 0A to 0F**) are listed first. Many are source/model candidates, not confirmed default-install exploits; the listed source-based settings are **not all live-verified mitigations** (`xen_netback.max_queues=1 provides_xdp_headroom=0 hash_cache_size=0`, `qvm-features sys-net/sys-usb video-model none`, `spec-ctrl=eager-fpu=1`, `vcpus 1`, disposable USB/block isolation) plus links to proposed changes in `patches/fourth-pass/` (application checks do not prove a deployed fix). All third-pass (Sections 1 to 7) and second-pass / VPN guide sections (Sections 8 to 15) remain intact below.

> **URGENT PATCH WARNING (2 December 2026):** Prior links to [core-admin patch 03](../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) and [NetVM patch 05](../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) and [netback patch 16](../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch) now lead to **withdrawal notices, not applicable fixes**. Patch 03 risks `qubesd` startup and does not fix firewall expiration; patch 16 deletes a kernel header and can deadlock a reader. [Details and archived bytes](../patches/WITHDRAWN.md). **Do not install either old diff.**

> **ADDITIONAL WITHDRAWALS:** Fourth-pass patches [10](../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch), [17](../patches/fourth-pass/17-linux-xen-pciback-and-scsiback-fixes.patch), [22](../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch), [24](../patches/fourth-pass/24-qubes-gui-agent-linux-clipboard-and-window-flags.patch), and [25](../patches/fourth-pass/25-qubes-core-qrexec-daemon-oob-and-null-deref.patch) are **also not usable patches**. Patch 25 is especially unsafe: a failed policy evaluation may be treated as ALLOW. See [withdrawal reasons](../patches/WITHDRAWN.md).

This page is for Qubes OS users. For each issue it gives you three things:

1. **A self-check** for relevant configuration or version. Unless it sends/observes traffic or runs a real source test, it is **not proof of a vulnerability**.
2. **A workaround** only where live results support one; source-based guesses are labeled unverified and may break normal VM functions.
3. **A check** for the resulting setting or traffic. A setting change alone does not prove the reported security issue is fixed.

The commands below do not intentionally add an `allow` rule, but configuration changes may break networking, USB, GUI, or VPN setups. **Check each issue's evidence and test a rollback on an isolated system before applying an unvalidated mitigation.**

## Summary (most critical first)

### Fourth-pass Ring -1 Xen, QEMU stubdomain & Ring-0 Linux memory-corruption findings

| Section | Applies to you if | Immediate zero-rebuild workaround? |
|---|---|---|
| [0A. `xen-netback` Ring-0 double-free, infinite loop & kernel panic (`M4-01`, `M4-03`, `M4-04`)](#0a-xen-netback-ring-0-double-free-infinite-loop--kernel-panic-m4-01-m4-03-m4-04) | Installations using 2-queue `xen-netback` in a NetVM; only `M4-01` has a live pre-fix panic trace | **Source-based exposure reduction, NOT a proven full mitigation:** the three module settings below require a NetVM restart; no full post-fix/mitigation run has been recorded |
| [0B. `sys-net`/`sys-usb` → Stubdom QEMU (`QSTUB-01`, `QSTUB-03`) + Ring -1 Xen `ioreq` P2M UAF (`XEN-419-M5-01`)](#0b-sys-netsys-usb--stubdom-qemu-qstub-01-qstub-03--ring--1-xen-ioreq-p2m-uaf-xen-419-m5-01) | Everyone with HVM `sys-net` or `sys-usb` | **Unverified source-based exposure reduction:** disabling emulated VGA may remove one proposed QEMU code path, but no guest-to-stubdom before/after or full-chain closure was observed. Changing system-qube video needs a recovery plan; Xen/QEMU patches remain unbuilt. |
| [0C. Reverse Qubes boundary: `sys-net`/`sys-firewall`/`sys-usb` → `personal`/`work`/`vault` Ring 0 (`W2-6-01`..`05`)](#0c-reverse-qubes-boundary-sys-netsys-firewallsys-usb--personalworkvault-ring-0-w2-6-0105) | Anyone using `qvm-usb`, `qvm-block`, or networked AppVMs | **General isolation advice, not a verified fix for these candidates:** avoid attaching untrusted USB/block devices to high-trust qubes and test in a disposable VM first. The reported netfront/USB/block exploit paths are source/model only and patches are not deployed. |
| [0D. Ring -1 Xen `vcvtps2ph` `#NM` panic on AMD (`XEN-419-W22-04`) & `vcpu_time` 32 B UAF (`XEN-419-W22-01`)](#0d-ring--1-xen-vcvtps2ph-nm-panic-on-amd-xen-419-w22-04--vcpu_time-32-b-uaf-xen-419-w22-01) | Everyone on AMD CPUs (`W22-04`) or running `>= 2`-vCPU untrusted qubes (`W22-01`) | **Unverified hardware-dependent candidates, NOT a full mitigation:** eager-FPU Xen boot flags or reducing vCPUs may change the proposed code paths but were not tested on the claimed AMD hardware or with an actual guest-triggered panic; changing GRUB can risk boot failure. |
| [0E. Other Ring -1 Xen hypervisor bugs (`XEN-419-M5-02`, `W2-1-01`, `W2-1-02`, `W22-02`, `M5-03`, `W2-1-03`)](#0e-other-ring--1-xen-hypervisor-bugs-xen-419-m5-02-w2-1-01-w2-1-02-w22-02-m5-03-w2-1-03) | Everyone running unpatched `xen-hypervisor-4.19.6-6` | **No full runtime workaround** — review proposed Xen patches `02`, `04`–`09` (not rebuilt or live-tested) in `patches/fourth-pass/` |
| [0F. Local setuid/driver hardening (no privilege escalation demonstrated)](#0f-local-qubes-group-lpes-usrbinqubes-guid-m2-01--devxen-w2-4-0108) | Opt-in `sys-gui*` or hardened multi-user dom0 | Keep untrusted accounts out of group `qubes`; **no root escalation was demonstrated** for `M2-01`; patch `26` is the source-tested cardinal-overflow fix (patch `23` is pacat-only), while patch `22` is separate Linux hardening |

### Default-install findings confirmed in the third pass

| Section | Applies to you if | What the workaround is based on |
|---|---|---|
| [1. dom0 kernel `xen-blkback` UAF (`H10-01`)](#1-dom0-kernel-xen-blkback-uaf-h10-01) | Everyone running Qubes OS 4.3.2 on unpatched Linux `6.18.64` (`xen-blkback`) | Live dom0 kprobe/ftrace + ASan/UBSan ([Trace 17](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)). **No runtime workaround** — kernel patch required. |
| [2. GUI colored border bypass on `override_redirect` windows (`H03-01`)](#2-gui-colored-border-bypass-on-override_redirect-windows-h03-01) | Everyone using GUI qubes on `qubes-gui-dom0` / `qubes-gui-daemon` `4.3.18`–`4.3.19` | Exact `4.3.18` code parity + Xvfb/ASan/UBSan (`0/1264` -> `1264/1264` px, [Trace 16](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt)). Per-VM `gui-override-redirect disabled` breaks popups; patch required for full fix. |
| [3. Paranoid backup restore leftover tags and duplicate IP (`H05B-02` and `H05B-01`)](#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01) | Anyone who runs `qvm-backup-restore --paranoid-mode` or has restored qubes | Live Qubes 4.3.2 proof ([Trace 14](../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt)): forged protected tags + colliding IP overwriting `sys-firewall` rules. Drop-in dom0 policy + cleanup checks. |
| [4. Named disposables losing inherited firewall (`H05A-01`)](#4-named-disposables-losing-inherited-firewall-h05a-01) | Anyone using named disposables (`qvm-create --class DispVM` / GUI "Create New Qube -> Disposable") from a firewalled template | Live Qubes 4.3.2 proof ([Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)): fails open to `0 accept` after `qubesd` restart; saving rules directly on the named disposable kept it blocked (`HTTP=000`, `0` packets). |
| [5. Expiring firewall rules (`expire=`) surviving `qubesd` restart (`H05A-02`)](#5-expiring-firewall-rules-expire-surviving-qubesd-restart-h05a-02) | Anyone using temporary firewall access (`expire=` or GUI "Allow full access for X min") | Live Qubes 4.3.2 proof ([Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)): `sys-firewall` kept `0000 = action=accept` while `qvm-firewall` hid it; re-saving/reloading closed it (`100% packet loss`). |
| [6. Upstream NetVM packet injection into ProxyVM tunnels (`H12-04`)](#6-upstream-netvm-packet-injection-into-proxyvm-tunnels-h12-04) | Anyone running VPN ProxyVMs (`sys-vpn`), `sys-firewall`, or `sys-net` | Live Qubes 4.3.2 proof ([Trace 13](../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)): `3` masqueraded packets injected into `wg_test0` before mitigation -> `0` after `iifgroup != 2 ct state new drop`. |
| [7. Runtime firewall tightening leaving active TCP/UDP and ICMP/GRE flows open (`H12-01` and `H12-02`)](#7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02) | Anyone tightening `qvm-firewall` on a running qube or relying on `expire=` termination | Live Qubes 4.3.2 proof ([Trace 12](../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt)): active TCP `18080` and ICMP stream survived lockdown; flushing `conntrack` inside the NetVM closes all active flows. |

### Community VPN guides, defense-in-depth, and second-pass workarounds

| Section | Applies to you if | What the workaround is based on |
|---|---|---|
| [8. VPN qube: test for leaks and add a fail-closed kill switch](#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) | You route qubes through a VPN qube | Tested live with guides #19141 and #35168: leaked lines before, `0` after (traces 05 to 08). Still run the test on your own setup. |
| [9. Firewall service stop and restart leak (`qubes-firewall`)](#9-firewall-service-stop-and-restart-leak-qubes-firewall) | You rely on `qvm-firewall` rules, for example to block a qube or as a VPN kill switch | Tested live: leaked packets before, `0` packets after ([Trace 01](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)). |
| [10. Preloaded disposables keeping old firewall, and `qubes.StartApp` long app IDs](#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids) | You tighten the firewall of `default-dvm` while disposables are preloaded | Tested live ([Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt)): corrected preload refresh sequence blocked `3/3` requests. |
| [11. Split-GPG: check who your vault trusts](#11-split-gpg-check-who-your-vault-trusts) | You keep GnuPG keys in a vault qube with classic Split-GPG | Check and clean-up tested against real GnuPG 2.4.4. |
| [12. Clipboard: copy again before every paste](#12-clipboard-copy-again-before-every-paste) | You copy text between qubes | Habits that follow from how the bug works. No setting exists. |
| [13. dom0 memory manager: check and recover](#13-dom0-memory-manager-check-and-recover) | Everyone | Self-check run on the live lab ([Trace 04](../traces/04-qmemman-310-digit-dom0-freeze.txt)). Recovery only, no prevention. |
| [14. Firstboot USB keyboard, and optional E-core isolation](#14-firstboot-usb-keyboard-and-optional-e-core-isolation) | You do not use a USB keyboard for dom0, or you run an Intel Hybrid CPU | Policy check in dom0; E-core cpupool isolation is optional hardening with no demonstrated security impact. |
| [15. Optional CPU side-channel hardening (boot options)](#15-optional-cpu-side-channel-hardening-boot-options) | AMD Zen 1–4, or Intel 12th generation and newer | From a source audit of Xen. Option names checked against the Xen 4.19.6 source. Not tested on hardware. |

Where a command must run is always stated: **dom0**, or the name of a qube.

---

## 0A. `xen-netback` Ring-0 double-free, infinite loop & kernel panic (`M4-01`, `M4-03`, `M4-04`)

**Observed effect:** A dedicated guest module triggered a **pre-fix NetVM kernel panic** in `xen-netback` (`M4-01`; [Trace 25](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)). Other `M4-01` memory-corruption modes and `M4-03`/`04` outcomes are source/model predictions, not additional live results. The supposed 10,000 clean post-fix rounds were **not logged**. Details: [00d `xen-netback` advisory](01-in-qubes-threat-model-qsb/00d-CRITICAL-xen-netback-multiqueue-mcast-double-free-and-panics.md), [Trace 19](../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt), and [WITHDRAWN patch 16 (unsafe, do not apply)](../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch).

### Am I affected?

Run inside **`sys-firewall`** (and `sys-net`):

```bash
uname -r
cat /sys/module/xen_netback/parameters/max_queues     /sys/module/xen_netback/parameters/provides_xdp_headroom     /sys/module/xen_netback/parameters/hash_cache_size
```

These values indicate the *reported code-path prerequisites*, not proof that your machine is exploitable by all three scenarios. Only the `M4-01` pre-fix panic was observed live in a throwaway NetVM.

### Candidate exposure reduction (no complete live post-mitigation test)

The following settings are supported by source-level reasoning, **not an end-to-end measured mitigation**. They restart NetVMs and may interrupt networking. On an isolated test setup, take a snapshot and preserve existing `kernelopts` for rollback before changing them; confirm which qubes use the NetVM. In **dom0**, set the parameters only on the NetVMs you intend to test:

```bash
for vm in sys-firewall sys-net; do
  cur=$(qvm-prefs "$vm" kernelopts 2>/dev/null || true)
  qvm-prefs "$vm" kernelopts "$cur xen_netback.max_queues=1 xen_netback.provides_xdp_headroom=0 xen_netback.hash_cache_size=0"
done
```

*(Note: if `sys-firewall` is a named disposable, apply this to its disposable template `default-dvm` or via `/etc/modprobe.d/xen-netback-hardening.conf` in the NetVM template: `options xen_netback max_queues=1 provides_xdp_headroom=0 hash_cache_size=0`.)*

### Verify After Mitigation

Inside **`sys-firewall`** after restarting it:

```bash
cat /sys/module/xen_netback/parameters/max_queues     /sys/module/xen_netback/parameters/provides_xdp_headroom     /sys/module/xen_netback/parameters/hash_cache_size
# Expected:
# 1
# N
# 0
```

Those values verify that the options took effect, **not that every reported bug is gone**. Also check basic VM Internet/DNS/VPN traffic and obtain a complete isolated pre/post regression before asserting the workaround fixes any case. **[Patch 16 was withdrawn and must not be installed](../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch).**

---

## 0B. `sys-net`/`sys-usb` → Stubdom QEMU (`QSTUB-01`, `QSTUB-03`) + Ring -1 Xen `ioreq` P2M UAF (`XEN-419-M5-01`)

**What happens.** **Evidence levels differ:** A Xen page-lifetime flaw and a lab-assisted stubdomain trigger were observed live. The proposed *HVM → QEMU stubdomain* stage (`QSTUB-01`/`03`) rests on QEMU source/models; **no complete guest-to-stubdom-to-host chain was run**. Avoid claiming that ordinary `sys-net` or `sys-usb` code execution alone reached the Xen host page. Full details: [00a Xen `ioreq` P2M UAF](01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md) and [00b Stubdom QEMU overflow & UAF](01-in-qubes-threat-model-qsb/00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md).

### Am I affected?

Run in **dom0**:

```bash
rpm -q xen-hypervisor xen-hvm-stubdom-linux
qvm-features sys-net video-model; qvm-features sys-usb video-model
```

If `xen-hypervisor` is `4.19.6-6` (or earlier unpatched `4.19.x`) and `video-model` is unset (defaults to `vga`), both `sys-net-dm` and `sys-usb-dm` run with `-device VGA,vgamem_mb=16` and `-device usb-ehci` + `usb-tablet`.

### Candidate VGA exposure reduction (not a verified end-to-end fix)

1. **For `XEN-419-M5-01` itself:** There is **no Xen boot flag or runtime sysctl** that disables `XEN_DMOP_get_ioreq_server_info` or `XENMEM_decrease_reservation` from stubdomains (`CONFIG_XSM` is not compiled into Qubes Xen `4.19.6-6`). **Do NOT disable stubdomains** (moving QEMU into dom0 is strictly worse). A reviewed, built Xen fix is required; [`01-xen-419-ioreq-p2m-uaf.patch`](../patches/fourth-pass/01-xen-419-ioreq-p2m-uaf.patch) is only an **application-tested proposal**, not a booted Xen fix.
2. **Possible reduction of a source-identified VGA code path, not proven to close either vulnerability:** changing emulated VGA in **dom0** restarts critical network/USB qubes and can affect console recovery. Save original feature values and test the behavior in an isolated lab *before* considering this on a system you use:
   ```bash
   qvm-features sys-net video-model none
   qvm-features sys-usb video-model none
   qvm-shutdown --wait sys-net sys-usb
   qvm-start sys-net sys-usb
   ```
   *(App windows such as NetworkManager still work via `qubes-gui-agent` over vchan; only the emulated VGA BIOS framebuffer inside the stubdomain is removed.)*
3. **For `QSTUB-03` (`usb-ehci` + `usb-tablet`):** Source review suggests a per-VM libvirt Jinja override under `/etc/qubes/templates/libvirt/xen/by-name/` could omit `<input type="tablet" bus="usb"/>` for headless system qubes. **This is an untested configuration experiment, not a demonstrated fix.** Do not change the live system based on the model alone; patch 12 is not built or verified live.

### Verify After Mitigation

In **dom0**, the following checks only confirm that a requested feature value changed; they do **not** show that QEMU/host memory is safe or that GUI/networking remains functional:

```bash
qvm-features sys-net video-model    # prints: none
qvm-features sys-usb video-model    # prints: none
```

---

## 0C. Reverse Qubes boundary: `sys-net`/`sys-firewall`/`sys-usb` → `personal`/`work`/`vault` Ring 0 (`W2-6-01`..`05`)

**What happens.** Source/disassembly and standalone models identified **candidate** frontend/USB/block driver defects. No live compromised `sys-usb`/`sys-net` to real AppVM-kernel before/after was recorded, so a zero-click Ring-0 compromise or kernel-memory exfiltration is **not demonstrated**. Isolating unknown devices is prudent, but does not prove these candidates are fixed. Full details: [00e Reverse-boundary Ring-0 advisory](01-in-qubes-threat-model-qsb/00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md) and patches [`18`](../patches/fourth-pass/18-linux-usbip-core-iso-and-actual-length.patch)–[`21`](../patches/fourth-pass/21-linux-xen-blkfront-free-ring-uaf-double-free.patch).

### Am I affected?

Run in **dom0** or an AppVM: `uname -r` to identify the tested kernel version. A matching version is a **scope check**, not proof of a working exploit or that every candidate applies to your VM.

### Immediate Workaround

1. **USB & block attachments (`W2-6-01`, `W2-6-02`, `W2-6-04`, `W2-6-05`):** Until Linux patches [`18`](../patches/fourth-pass/18-linux-usbip-core-iso-and-actual-length.patch), [`19`](../patches/fourth-pass/19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch), and [`21`](../patches/fourth-pass/21-linux-xen-blkfront-free-ring-uaf-double-free.patch) are installed, **never attach USB devices (`qvm-usb`) or block devices (`qvm-block`) directly from `sys-usb` into `vault` or high-trust AppVMs**. Attach them only to a throwaway disposable qube (`dispVM`), copy sanitized files via `qvm-copy`, and prefer `qubes.U2FProxy` / Split-GPG2 over raw USB/IP passthrough.
2. **Offline qubes (`W2-6-03`):** Keep `vault` and sensitive offline qubes with no NetVM (`qvm-prefs vault netvm ''`). For networked AppVMs, patching `xen-netfront.c` ([`20-linux-xen-netfront-rx-double-fetch-and-xdp.patch`](../patches/fourth-pass/20-linux-xen-netfront-rx-double-fetch-and-xdp.patch)) is required.

---

## 0D. Ring -1 Xen `vcvtps2ph` `#NM` panic on AMD (`XEN-419-W22-04`) & `vcpu_time` 32 B UAF (`XEN-419-W22-01`)

**What happens.** Xen source and standalone tests suggest an AMD lazy-FPU panic path and a 2-vCPU time-area lifetime race. **Neither was triggered live on a Qubes host and no patched Xen build booted**, so the stated host-panic or 32-byte write impact is not demonstrated end to end. Full details: [00c](01-in-qubes-threat-model-qsb/00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md) and [00f](01-in-qubes-threat-model-qsb/00f-HIGH-xen-ring-minus-1-guest-host-panics.md).

### Am I affected?

Run in **dom0**:

```bash
xl dmesg | grep -E 'EAGER_FPU|Xen settings'
qvm-ls --fields NAME,VCPUS
```

An absent `EAGER_FPU` setting or a VM with `VCPUS >= 2` checks **proposed prerequisites** only. It does not demonstrate that either Xen issue is exploitable on your hardware.

### Possible configuration changes (unverified, hardware dependent)

1. **AMD hosts (`XEN-419-W22-04`):** **Not a tested user workaround:** An advanced administrator who has an independent recovery path may evaluate **`spec-ctrl=eager-fpu=1`** inside `GRUB_CMDLINE_XEN_DEFAULT="..."` in `/etc/default/grub`, regenerate GRUB (`sudo grub2-mkconfig -o /boot/grub2/grub.cfg`), and reboot. Verify after reboot with `xl dmesg | grep EAGER_FPU` (must show `EAGER_FPU`).
2. **High-risk untrusted qubes (`XEN-419-W22-01`):** For the proposed multi-vCPU race, using one vCPU may avoid the model's inter-vCPU condition, but **this is not a live-verified mitigation**. Consider performance/compatibility before changing VM settings; patch [`03-xen-419-vcpu-time-area-uaf.patch`](../patches/fourth-pass/03-xen-419-vcpu-time-area-uaf.patch) is not a built fix:
   ```bash
   qvm-prefs untrusted vcpus 1
   qvm-prefs default-dvm vcpus 1
   ```

---

## 0E. Other Ring -1 Xen hypervisor bugs (`XEN-419-M5-02`, `W2-1-01`, `W2-1-02`, `W22-02`, `M5-03`, `W2-1-03`)

**What happens.** Source/model review proposes that a 1-vCPU PVH/HVM qube might reach `replace_grant_p2m_mapping()` type-safety code (`XEN-419-M5-02`) or a candidate 32-bit compat `XENMEM_increase_reservation` `BUG_ON` (`XEN-419-W2-1-01`); models suggest `shared_info` refcount and `SHUTDOWN_soft_reset` risks in HVM qubes, and possible PV-stubdomain paths to `decode.c:1125` `BUG()` (`XEN-419-W22-02`), `ioreq_send` NULL deref (`XEN-419-M5-03`/`W22-03`), or (for non-PCI HVMs) PoD superpage `BUG_ON` (`XEN-419-W2-1-03`).

**Workaround status:** There is **no runtime configuration workaround** for `XEN-419-M5-02`, `W2-1-01`, `W2-1-02`, `W22-02`, or `M5-03` — reviewing proposed, **unbuilt/unbooted** Xen patches [`02`](../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch) and [`04`](../patches/fourth-pass/04-xen-419-compat-memory-increase-reservation-xlat.patch)–[`09`](../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) in `patches/fourth-pass/` is required. Avoid running untrusted workloads in non-PCI HVM qubes to avoid `XEN-419-W2-1-03` and `QSTUB-02`.

---

## 0F. Local `qubes`-group LPEs (`/usr/bin/qubes-guid` `M2-01` & `/dev/xen/*` `W2-4-01`..`08`)

**What happens.** Setuid-root `/usr/bin/qubes-guid` (`%attr(4750,root,qubes)`) has a 2× heap overflow in `parse_cmdline_prop()` while `EUID == 0` (`M2-01`), and `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` (`0660 root:qubes`) have seven source/model-identified candidate local driver bugs, **not seven live exploit traces** (`W2-4-01`..`07`). Full details: [27 Setuid `qubes-guid`](02-outside-threat-model-worth-fixing/27-HIGH-LOCAL-qubes-guid-setuid-heap-overflow.md) and [28 Linux dom0 Xen core](02-outside-threat-model-worth-fixing/28-HIGH-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md).

### Immediate Workaround

In `dom0` or opt-in `sys-gui*`, verify that only trusted administrative accounts belong to group `qubes` (`getent group qubes`), never run unprivileged untrusted code under group `qubes`, but do **not** apply [withdrawn Linux patch 22](../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch). It was never Kbuild-tested and can deadlock under a memory-pressure/pin condition. [GUI parser patch 26](../patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch) passed a real-source sanitizer regression only; **no setuid exploit or installed-package build** was shown.

---

## 1. dom0 kernel `xen-blkback` UAF (`H10-01`)

**What happens.** Any untrusted guest qube can write `0` to its own XenStore VBD frontend state node while disk I/O is in flight, causing `dom0`'s `xen-blkback` driver to free `struct xenbus_device` while event-channel bindings and deferred `xen_blkif_free()` still hold raw pointers to it. In live testing on Qubes OS 4.3.2 (`kernel-6.18.64-1.qubes.fc41.x86_64`), `dom0` kprobe/ftrace captured `xenbus_dev_release` followed by two matching `__unbind_from_irq` operations referencing the exact freed `xendev` pointer (`RECLAIMS=0`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0`; guest-to-dom0 RCE was **not** demonstrated). Details: [dom0 kernel `xen-blkback` UAF advisory](01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md), [Trace 17](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt), and [third-pass ledger](../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md).

### Am I affected?

Run this read-only check in **dom0**:

```bash
uname -r
lsmod | grep xen_blkback
grep CONFIG_DEBUG_KOBJECT /boot/config-$(uname -r)
```

You are affected if `dom0` is running an unpatched `6.18.x` kernel (such as `6.18.64-1.qubes.fc41.x86_64`), `xen_blkback` is loaded, and `# CONFIG_DEBUG_KOBJECT is not set`. (Every standard running qube has guest-writable VBD state nodes in XenStore — you can optionally inspect one with `xenstore-ls -p /local/domain/$(xl domid <vm>)/device/vbd/*/state`, which shows `n<domid>,r0`.)

### Immediate Workaround

**There is no runtime `sysctl`, Xen boot parameter, or qrexec policy workaround for this bug.** Every normal qube requires write access to its own XenStore VBD state node during normal boot and disk negotiation.

- **Required fix:** Patch Linux `drivers/block/xen-blkback/xenbus.c` and `drivers/xen/events/events_base.c` with [`patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch`](../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch) (or upgrade `dom0`'s kernel as soon as upstream/Qubes ships a patched build).
- **Interim risk reduction until patched:** Minimize untrusted guest VBD exposure where possible — do not attach unnecessary block devices to untrusted qubes, shut down untrusted qubes when not actively needed, and avoid running untrusted code in long-lived qubes with heavy storage attachment.

### Verify After Patching

Once a patched `dom0` kernel is installed and booted:

```bash
uname -r   # confirm you booted into the patched kernel build
```

For developers/maintainers verifying the patch logic before deploying a kernel build, run the standalone ASan/UBSan harness [`test_h10_01_blkback_xendev_uaf.c`](../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c) with `-DFIX_APPLIED` (documented in [`reproducers/README.md`](../reproducers/README.md) and [Trace 17](../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)).

---

## 2. GUI colored border bypass on `override_redirect` windows (`H03-01`)

**What happens.** A compromised GUI qube can attach a `1x1` shared-memory image before mapping an `override_redirect` popup window and then send an interior-only pixel update, causing `qubes-guid` to skip painting the mandatory 2-pixel colored Qubes security border (`0 / 1264` border pixels in the Xvfb harness, [Trace 16](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt)). That makes an untrusted popup look indistinguishable from a trusted `dom0` dialog. Full explanation: [GUI border bypass advisory](01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md).

### Am I affected?

Run this read-only check in **dom0**:

```bash
rpm -q qubes-gui-dom0 qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect 2>/dev/null || echo "default (allow)"
for vm in $(qvm-ls --raw-list); do
  v=$(qvm-features "$vm" gui-override-redirect 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: gui-override-redirect=$v"
done
```

You are affected if `qubes-gui-dom0` / `qubes-gui-daemon` is `4.3.18-1.fc41` (or `4.3.19` / upstream `9d1dc9648e7f` without this patch) and `gui-default-override-redirect` / per-VM `gui-override-redirect` is not set to `disabled`.

### Immediate Workaround

- Note that turning off fullscreen (`qvm-features <untrusted-vm> gui-allow-fullscreen ''`) does **not** stop `override_redirect` windows.
- As an interim hardening measure for specific high-risk untrusted qubes — **at the cost of breaking popup menus, tooltips, and dropdowns inside those qubes** — you can disable `override_redirect` in **dom0** (note that `/etc/qubes/guid.conf` is no longer read directly in Qubes OS 4.3; `qvm-start-daemon` translates `gui-override-redirect`):

```bash
# In dom0, disable override_redirect for a specific untrusted qube (restart the qube afterwards):
qvm-features untrusted gui-override-redirect disabled

# To revert later after patching qubes-gui-daemon:
qvm-features -D untrusted gui-override-redirect
```

Because disabling `override_redirect` breaks normal tooltips and application menus, **only patching `qubes-gui-daemon`** with [`patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch`](../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch) fully closes this bug while keeping desktop apps usable.

### Verify After Mitigation

In **dom0**:

```bash
qvm-features untrusted gui-override-redirect   # should print: disabled
```

After patching `qubes-gui-daemon` (`02-qubes-gui-daemon-override-redirect-border-and-invariants.patch`), the Xvfb + ASan/UBSan test [`test_border_invariant.c`](../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c) confirms `1264 / 1264` red border pixels ([Trace 16](../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt)).

---

## 3. Paranoid backup restore leftover tags and duplicate IP (`H05B-02` and `H05B-01`)

**What happens.** When `qvm-backup-restore --paranoid-mode` finishes, it strips only `backup-restore-in-progress` and leaves `backup-restore-mgmt` and the `tag-created-vm-with` feature behind on restored qubes. A restored qube carrying those leftovers can later call `admin.vm.Create.*` to mint new qubes stamped with forged protected tags (`created-by-dom0`, `backup-restore-in-progress`, `anon-gateway`), retain full restore-time Admin API write control over them, and assign a duplicate IP address matching another qube (`10.137.0.10`). When that colliding qube starts after restore finalization, `sys-firewall`'s `/qubes-firewall/<victim_ip>/` rules are silently overwritten from `action=drop` to `action=accept` while `dom0` still displays `0 drop` ([Trace 14](../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt)). Full explanation: [paranoid backup restore advisory](01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) (and the non-QSB `net.fake-ip` validation check in [02-MEDIUM](02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md)).

### Am I affected?

Run this read-only audit in **dom0**:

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

On unpatched Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`), `85-admin-backup-restore.policy` allows wildcard `feature.Set *`, `property.Set *`, and `tag.Set *` from `@tag:backup-restore-mgmt`. Any qube printed by checks 1–3 should be inspected and cleaned up immediately. If check 4 matches `@qubes.events.handler("feature-pre-set:net.fake-ip")` (missing the `domain-` prefix), `dom0` skips IPv4 validation on `net.fake-ip`.

### Immediate Workaround (No RPM Rebuild Required)

1. **Clean up any flagged existing qubes in `dom0`** (replace `<vm>` with each qube flagged above):

```bash
qvm-tags <vm> del backup-restore-mgmt backup-restore-storage
qvm-features -D <vm> tag-created-vm-with
qvm-features -D <vm> set-created-guivm
# If a qube has a colliding duplicate IP, reset it to automatic assignment:
qvm-prefs -D <vm> ip
```

2. **Install `/etc/qubes/policy.d/30-hardened-backup-restore.policy` in `dom0`** (prefix `30-` is evaluated before `85-admin-backup-restore.policy`, matching and extending the advisory's `84-harden-backup-restore.policy` deny list to also cover `internal`, `whonix-*`, `net.fake-*`, `virt_mode`, `kernel`, and `provides_network`):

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

After any restore (normal or paranoid), inspect every restored qube's `tags`, `features`, `autostart`, `template_for_dispvms`, and `ip` before starting it or suspending/rebooting `dom0`. **No tested complete upstream fix is provided.** [Old core-admin patch 03 is WITHDRAWN as unsafe](../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch); patch 04 bundles an unrelated template change and is not by itself a verified full restore fix.

### Verify After Mitigation

Run in **dom0**:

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

`qubes-policy-lint` must exit `0` with no errors, and the tag/feature and duplicate-IP checks must print nothing.

---

## 4. Named disposables losing inherited firewall (`H05A-01`)

**What happens.** When you create a named disposable qube (`qvm-create --class DispVM` or GUI **Create New Qube -> Disposable**) from a firewalled disposable template, `qubesd` clones the template's firewall rules only in RAM and never writes `/var/lib/qubes/appvms/<name>/firewall.xml` to disk. After the next reboot, routine `qubes-core-dom0` update (`systemctl restart qubesd`), or backup restore, the named disposable silently resets to `0 accept` and gains unrestricted outbound network access ([Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)). Opening Qube Settings -> Firewall and clicking **OK** without editing a rule does **not** write `firewall.xml`. Full explanation: [named disposable firewall advisory](01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md).

### Am I affected?

Run this read-only check in **dom0** to list all `DispVM` qubes and compare any missing `firewall.xml` against their template:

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

Any named disposable (`auto_cleanup=False`) listed above whose template has restrictive firewall rules will silently reset to `0 accept` on the next `qubesd` restart or reboot.

### Immediate Workaround

In **dom0**, explicitly save the firewall rules directly onto each named disposable so `qubesd` writes `/var/lib/qubes/appvms/<name>/firewall.xml` to disk:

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

### Verify After Mitigation

In **dom0**:

```bash
ls -l /var/lib/qubes/appvms/<named-dispvm>/firewall.xml
qvm-firewall <named-dispvm> list
```

`firewall.xml` must now exist on disk and match your intended rules. In [Trace 10](../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt), saving directly on `k2-named` created `firewall.xml`, preserved `0 drop` across `systemctl restart qubesd`, and kept outbound traffic blocked (`HTTP=000`, `0` packets in `sys-net`). **No verified permanent source fix is published:** [old patch 03 was withdrawn as unsafe](../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch). Continue only the live-tested workaround appropriate for this section until a separate tested fix is reviewed.

---

## 5. Expiring firewall rules (`expire=`) surviving `qubesd` restart (`H05A-02`)

**What happens.** When you grant temporary network access with `expire=` (or Qube Settings -> **Allow full access for X min**), `sys-firewall` receives plain `action=accept` with no expiration timestamp and relies solely on an in-memory timer inside `dom0`'s `qubesd`. If `qubesd` restarts (for example during a `qubes-core-dom0` update) or the host reboots before the deadline, the timer is dropped: `sys-firewall` enforces `0000 = action=accept` indefinitely while `qvm-firewall <vm> list` and Qube Settings hide the expired rule and show only `0 drop` ([Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)). Full explanation: [expiring firewall rule advisory](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md).

### Am I affected?

Run this read-only check in **dom0**:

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

If `qvm-firewall <vm> list` shows `0 drop` (or your allowlist) while `sys-firewall`'s QubesDB still shows `0000 = action=accept`, a stale expired rule is still active.

### Immediate Workaround

- Avoid relying on `expire=` / GUI **"Allow full access for X min"** across reboots, `qubesd` restarts (including `qubes-core-dom0` updates), or on disposable templates with active disposables.
- Whenever a temporary access window should have expired (or after any `qubesd` restart/reboot), force `qubesd` to resync `sys-firewall` in **dom0**:

```bash
# Option A (verified live in Trace 11 — prunes expired rules from firewall.xml AND updates sys-firewall):
qvm-firewall <vm> add drop
qvm-firewall <vm> list                    # note the index of the newly appended drop rule
qvm-firewall <vm> del --rule-no <index-of-added-drop-rule>

# Option B (immediate QubesDB resync without editing rules; note the --reload flag):
qvm-firewall --reload <vm>
```

If the qube is running and may have open connections from the temporary window, also flush its `conntrack` table in its NetVM (see [section 7](#7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02)).

### Verify After Mitigation

In **dom0**:

```bash
VM=<vm>
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "qubesdb-multiread /qubes-firewall/$IP/"
```

Confirm the stale `action=accept` line is gone and QubesDB matches `qvm-firewall <vm> list`. In [Trace 11](../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt), re-saving updated QubesDB from `0000 = action=accept` to `0000 = action=drop`, and `ping` went from `2 received, 0% packet loss` to `0 received, 100% packet loss` (`Packet filtered`). **No verified permanent source fix is published:** [old patch 03 was withdrawn as unsafe](../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch). Continue only the live-tested workaround appropriate for this section until a separate tested fix is reviewed.

---

## 6. Upstream NetVM packet injection into ProxyVM tunnels (`H12-04`)

**What happens.** Stock `qubes-ipv4.nft` and `qubes-ipv6.nft` leave `chain forward` on `policy accept;` with only `oifgroup 2 counter drop` and no `iifgroup 2` check (and `dnat-dns` rules omit `iifgroup 2`). A compromised upstream NetVM (`sys-net` or `sys-firewall`) can route arbitrary new packets through a downstream VPN ProxyVM's `eth0` straight into its VPN tunnel (`wg0`/`tun0`), NAT-masqueraded as the VPN ProxyVM itself ([Trace 13](../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)). Downstream AppVMs behind a ProxyVM stay protected by `oifgroup 2 drop`, and `sys-whonix` is not affected. Full explanation: [nftables forward `iifgroup 2` advisory](01-in-qubes-threat-model-qsb/06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md).

### Am I affected?

Run this read-only check inside **each VPN ProxyVM (`sys-vpn`), `sys-firewall`, and `sys-net`**:

```bash
rpm -q qubes-core-agent-networking
sudo nft list chain ip qubes forward
sudo nft list chain ip qubes dnat-dns
```

You are affected if `chain forward` shows `policy accept;` with no `iifgroup 2` restriction, and `chain dnat-dns` rules omit `iifgroup 2`.

### Immediate Workaround

Inside each VPN ProxyVM (`sys-vpn`), `sys-firewall`, and `sys-net`, drop new forwarded connections arriving from non-`vif*` interfaces via `/rw/config/qubes-firewall-user-script` (note that `ip qubes forward` and `ip6 qubes forward` both execute `jump custom-forward` as their very first rule):

```bash
# Inside sys-vpn / sys-firewall / sys-net:
# (If you already have custom rules in /rw/config/qubes-firewall-user-script, merge these nft add rule lines instead of overwriting.)
sudo tee /rw/config/qubes-firewall-user-script >/dev/null <<'EOF'
#!/bin/sh
nft flush chain ip qubes custom-forward 2>/dev/null || true
nft add rule ip qubes custom-forward iifgroup != 2 ct state new counter drop 2>/dev/null || true
nft flush chain ip6 qubes custom-forward 2>/dev/null || true
nft add rule ip6 qubes custom-forward iifgroup != 2 ct state new counter drop 2>/dev/null || true
EOF
sudo chmod +x /rw/config/qubes-firewall-user-script
sudo /rw/config/qubes-firewall-user-script
```

To also enforce `iifgroup 2` directly inside `prerouting` `dnat-dns` rules (`network/qubes-setup-dnat-to-ns`), apply [`patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch`](../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) (the `custom-forward` drop rule above already prevents any DNATed upstream packet from forwarding out into a tunnel or uplink).

### Verify After Mitigation

Inside the ProxyVM / `sys-vpn` / `sys-firewall`:

```bash
sudo nft list chain ip qubes custom-forward
sudo nft list chain ip6 qubes custom-forward
```

Both chains must show `iifgroup != 2 ct state new counter packets ... drop`. Verified live in [Trace 13](../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt): upstream `sys-net` -> `wg_test0` masqueraded packets dropped from `packets 3 bytes 252` to `packets 0 bytes 0`.

---

## 7. Runtime firewall tightening leaving active TCP/UDP and ICMP/GRE flows open (`H12-01` and `H12-02`)

**What happens.** When you tighten `qvm-firewall` rules on a **running** qube — or when a temporary `expire=` rule ends — `qubes-firewall` in `sys-firewall` compares port ranges as ASCII strings instead of integers (`'2000' <= '18080'` is `False`, `'80' <= '443'` is `False`) and skips all portless protocols (ICMP, ICMPv6, GRE, IPIP, 6in4) as well as pre-DNAT virtual DNS flows (`10.139.1.1:53`). Already-established TCP/UDP flows on mismatched port ranges and active ICMP/GRE streams keep exchanging data indefinitely past the firewall lockdown ([Trace 12](../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt)). Full explanation: [runtime firewall tightening advisory](01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md).

### Am I affected?

Run this read-only check inside **`sys-firewall`** (or its TemplateVM):

```bash
rpm -q qubes-core-agent
grep -n 'rule_port_range\[0\] <= con_dport' /usr/lib/python3.*/site-packages/qubesagent/firewall.py
grep -n 'if not dst or not dport' /usr/lib/python3.*/site-packages/qubesagent/firewall.py
```

If both `grep` commands match (comparing string `rule_port_range[0] <= con_dport` without `int(...)`, and skipping entries where `not dport`), your `qubes-core-agent` is affected.

### Immediate Workaround

Whenever you tighten `qvm-firewall` rules on a **running** qube (or after an `expire=` window ends), flush all active `conntrack` entries for that qube's IP inside its NetVM (`sys-firewall`, and `sys-net` if connected directly):

```bash
# Option A: run from dom0:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "conntrack -D -s $IP 2>/dev/null || true; conntrack -D -d $IP 2>/dev/null || true"
```

Or run directly inside **`sys-firewall`**:

```bash
sudo conntrack -D -s <qube-ip>
sudo conntrack -D -d <qube-ip>
```

Alternatively, restarting the qube (or detaching and re-attaching its NetVM) causes `vif-route-qubes` to purge all `conntrack` entries for that IP.

### Verify After Mitigation

In **dom0** (or directly inside `sys-firewall`):

```bash
qvm-run -p -u root "$NETVM" "conntrack -L -s $IP 2>/dev/null || true"
```

No disallowed TCP, UDP, ICMP, GRE, or DNS flows for `<qube-ip>` should remain active. Permanent fix: [`patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch`](../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch).

---

## 8. VPN qube: test for leaks and add a fail-closed kill switch

> Tested live on 30 November 2026 with guides #19141 and #35168: with this setup, 0 leaked lines in `sys-net` in every tunnel-down test (traces [05](../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) to [08](../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)). Also apply [section 6](#6-upstream-netvm-packet-injection-into-proxyvm-tunnels-h12-04) inside your VPN ProxyVM to prevent an upstream NetVM from injecting packets into the tunnel.

**What happens.** Several popular community guides leave gaps: DNS or ping allowed past the tunnel, a kill switch that loads late, or no protection outside the VPN qube. What each guide does and does not do: [guide audit](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md).

### Step 1: test your VPN qube (three terminals)

Names used here: `sys-vpn` is your VPN qube, and `work` is a qube whose network qube is `sys-vpn`.

**Terminal 1, in `sys-net`** - watch for traffic that should be inside the tunnel:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 or udp port 53 or icmp'
```

Other qubes that use the network directly also produce DNS and ping here. Shut them down for the test, or only count packets to `198.51.100.77`.

**Terminal 2, in `work`** - keep probing:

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

While the VPN is connected, `ip=` shows the VPN's address and Terminal 1 shows nothing for the test address.

**Terminal 3, in `sys-vpn`** - disconnect the VPN the way you normally would, for example `mullvad disconnect`, `sudo wg-quick down wg0`, or `sudo systemctl stop openvpn-client@<name>`.

**How to read the result.** After the disconnect, Terminal 2 must print `ip=blocked`. Terminal 1 is the ground truth: if it shows packets to `198.51.100.77`, DNS queries on port 53, or pings, your setup leaks. A `dns=` answer in Terminal 2 right after the disconnect can come from a cache; trust Terminal 1.

Stop the background sender in `work` with `kill %1` when you are done.

Also check the rules in **dom0**:

```bash
qvm-firewall sys-vpn list
```

It should allow only your VPN server. A line with `dns` or `icmp` in the "SPECIAL TARGET" or "PROTOCOL" column means DNS or ping may leave outside the tunnel.

### Step 2: two layers that fail closed

**Layer 1, in dom0.** Allow the VPN qube to reach only the VPN server. Run it with the VPN qube shut down, because `reset` briefly allows everything.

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

Anything not listed is dropped. This layer is enforced in `sys-firewall`, outside the VPN qube, so it holds even if the VPN program crashes. It depends on the firewall service described in [section 9](#9-firewall-service-stop-and-restart-leak-qubes-firewall), so apply that workaround too.

**Layer 2, inside the VPN qube.** A kill switch that is loaded before the qube starts forwarding.

In **`sys-vpn`**, create the rule file. `/rw/config` survives restarts:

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

`oifgroup 1` is how Qubes marks the uplink interface, so the rule drops everything forwarded towards the uplink for IPv4 and IPv6. Traffic forwarded into the tunnel is not touched.

In the **template of `sys-vpn`**, create and enable the service that loads the file. A file under `/etc` in an ordinary app qube is lost at shutdown, which is why this goes into the template. If `sys-vpn` is a standalone qube, do this in `sys-vpn` itself.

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

`ConditionPathExists` means the service does nothing in other qubes based on the same template. `RequiresMountsFor=/rw` makes it wait until `/rw` is mounted. Note the capital `T` in `Type=oneshot`; a lower-case `type=` is silently ignored by systemd.

Shut the template down, then start `sys-vpn`.

### Step 3: check that it worked

In **`sys-vpn`**, after it has started:

```bash
systemctl is-active vpn-failclosed-killswitch.service   # active
sudo nft list table inet vpn_killswitch                 # shows the drop rule and its counter
```

Then repeat Step 1. After the disconnect, Terminal 2 must print `ip=blocked` and Terminal 1 must show nothing for the test address, port 53 or ping.

If you ever load kill-switch rules by hand while traffic is already flowing, also clear existing connections with `sudo conntrack -F` (check that the tool exists with `command -v conntrack`). Connections that were already established can otherwise keep flowing past a rule added later; the lab captured exactly that in [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 110–165.

---

## 9. Firewall service stop and restart leak (`qubes-firewall`)

**What happens.** When the `qubes-firewall` service inside your firewall qube stops or restarts, your `qvm-firewall` rules stop being enforced, while `dom0` still shows them. Full explanation: [firewall advisory](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md).

**Am I affected?** The tested affected version is `qubes-core-agent-networking-4.3.48`. Check yours inside the firewall qube with `rpm -q qubes-core-agent-networking` (Fedora) or `dpkg -l qubes-core-agent-networking` (Debian). The test below tells you for certain.

### Step 1: see the leak (three terminals)

Use a spare test qube, because the first commands replace its firewall rules. Here it is called `personal` and sits behind `sys-firewall`.

**dom0** - give the test qube a single rule, "drop everything":

```bash
qvm-firewall personal reset
qvm-firewall personal del --rule-no 0
qvm-firewall personal add action=drop
qvm-firewall personal list        # must show exactly one rule: drop
```

**Terminal 1, in `sys-net`** - watch what really leaves your machine:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 and udp port 53532'
```

`198.51.100.77` is an address reserved for documentation, so nothing real is contacted. The lab used `-i eth0`; on a laptop the outgoing interface of `sys-net` has another name, which is why `any` is used here. With `any`, one leaked packet may be printed twice. If `tcpdump` is missing, install it in the template (`sudo dnf install tcpdump` or `sudo apt install tcpdump`).

**Terminal 2, in `personal`** - send a small test packet every 50 ms:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"LEAK-TEST",("198.51.100.77",53532)); time.sleep(0.05)'
```

Terminal 1 should stay silent. The rule works.

**Terminal 3, in `sys-firewall`** - stop the service, then start it again:

```bash
sudo systemctl stop qubes-firewall      # watch Terminal 1: packets appear
sudo systemctl start qubes-firewall     # Terminal 1 goes silent again
sudo systemctl restart qubes-firewall   # a few packets can slip out during the restart
```

**What the lab saw:** after `stop`, ping requests, a UDP test packet and a full web request (`HTTP/1.1 200 OK`) left `sys-net`, while `qvm-firewall personal list` still showed only `drop`. During restarts, 9 test packets escaped. Capture: [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt).

When you are done: press `Ctrl+C` in Terminals 1 and 2, make sure the service is started, and in `dom0` run `qvm-firewall personal reset` to give the test qube its default rule back.

### Step 2: workaround

Run this in the **template** your firewall qube is based on (for example `fedora-44-xfce`), and in the template of every VPN qube. Then shut the template down and restart the firewall qube.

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

Repeat Step 1 and run `sudo systemctl stop qubes-firewall` in `sys-firewall`. Terminal 1 must stay silent. In the lab this showed `0 packets captured`.

While the service is stopped you can also see the rule in `sys-firewall`:

```bash
sudo nft list table inet qubes-firewall-failclosed
```

**What this does not cover.** The workaround was tested for the stopped state. It was not tested for the short restart window, and it removes its rule just before the service starts, so a brief gap during a restart may remain. Until fixed packages exist, do not restart `qubes-firewall` while qubes that must stay blocked are running behind it. Shut them down first.

---

## 10. Preloaded disposables keeping old firewall, and `qubes.StartApp` long app IDs

> Second review pass: the preloaded-disposable problem was shown live ([Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). Step 2 below is the live-verified corrected procedure: the earlier command (`preload-dispvm-max` on `default-dvm`) did not remove old preloads. Full explanation: [preloaded disposables & `qubes.StartApp` advisory](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md).

### Am I affected?

Run in any TemplateVM (for `qubes.StartApp`):

```bash
grep -n 'hash-app-dispvm' /etc/qubes-rpc/qubes.StartApp
```

If line 24 reads `== arg:` instead of `== arg.encode():`, a `service.app-dispvm.<app>` rule does not take effect for apps whose `.desktop` ID is longer than 37 characters (no default template ships such an ID; no security impact demonstrated).

For preloaded disposables, check in **dom0**:

```bash
qvm-features dom0 preload-dispvm-max
qvm-features default-dvm preload-dispvm
```

### Immediate Workaround

1. Inside each TemplateVM (as `root`, for `qubes.StartApp` long app IDs):

```bash
sed -i 's|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode():|' /etc/qubes-rpc/qubes.StartApp
```

2. If disposables are preloaded, replace them whenever you tighten the firewall rules or tags of their disposable template (for example `default-dvm`). In **dom0** (live-verified in [Trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt): `0` of `3` requests got out):

```bash
qvm-features dom0 preload-dispvm-max          # note this number, for example 2
qvm-features dom0 preload-dispvm-max 0
qvm-features default-dvm preload-dispvm       # repeat until this prints nothing
qvm-features dom0 preload-dispvm-max 2        # put back the number you noted
```

### Verify After Mitigation

Once new preloads exist, confirm in **dom0** that each preloaded disposable lists the same firewall rules as its template:

```bash
qvm-firewall default-dvm list
for vm in $(qvm-features default-dvm preload-dispvm); do echo "== $vm"; qvm-firewall "$vm" list; done
```

---

## 11. Split-GPG: check who your vault trusts

> Second review pass: both problems were moved out of the threat-model folder (ledger rows QSB04-TRUST and QSB04-OOB). The trust change needs the attacker's key to be in the vault's keyring already, and it does not happen on plain signing. Upstream fixed the memory bug in version 2.0.88. Neither problem was shown on a live system. An earlier version of this section said the `dom0` package gives every qube an `ask` rule; that is true only for old `dom0` releases (Fedora 32 and older), not for Qubes 4.3.

**What happens.** With classic Split-GPG (the `qubes.Gpg` service), a client qube can make the vault treat a key as ultimately trusted, if that key is already in the vault's keyring, and in version 2.0.87 it can corrupt memory in the vault process. Full explanation: [Split-GPG advisory](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

### Am I affected?

**dom0** - which qubes may use classic Split-GPG?

```bash
cat /etc/qubes-rpc/policy/qubes.Gpg 2>/dev/null
grep -rn '^qubes\.Gpg\b' /etc/qubes/policy.d/
```

Qubes 4.3 installs no `qubes.Gpg` rule. The `qubes-gpg-split-dom0` package installs its old rule (`$anyvm $anyvm ask`) only on Fedora 32 and older `dom0` releases (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54), and the lab's Qubes 4.3 `dom0` has no `qubes.Gpg` rule at all. Classic Split-GPG works only after you, or a guide you followed, added a rule. If such a rule says `ask`, the `dom0` prompt cannot show which GnuPG options a request carries, so approving a request from a compromised qube is enough for the attack.

No output from either command means no qube is allowed and you are not exposed. Lines with `allow` or `ask` name the qubes that could attack the vault. Rules for `qubes.Gpg2` are Split-GPG2 and are not affected.

**In the vault qube** - has trust already been planted?

```bash
gpg --with-colons --list-keys | awk -F: '$1=="pub" && $2=="u" && $9!="u" {print "SUSPICIOUS: key " $5 " is treated as ultimately trusted, but was never marked so"}'
```

No output is the good result. Your own keys are not reported, because you marked them as trusted yourself.

Do not use `gpg --export-ownertrust` for this. A planted key does not show up there.

### Clean up, if the check reported a key

In the **vault qube**:

```bash
gpg --batch --update-trustdb
```

Then run the check again. It must print nothing. This rebuilds the trust database from the trust values you set yourself.

The key can be planted again for as long as a compromised client keeps its access, so also do the next step.

### Workaround

1. Move client qubes to Split-GPG2 (`qubes.Gpg2`) where you can. It is a different program without this code.
2. In `dom0`, narrow the `qubes.Gpg` rules so that only the client qubes that really need the vault are listed, and prefer `ask` over `allow`. The Qubes Split-GPG documentation describes the rule format. Only tighten rules. Do not add new `allow` rules, and do not add rules for all qubes.

There is no safe way to test the memory bug on your own vault. Use the version check instead: in the vault, `rpm -q qubes-gpg-split` or `dpkg -l qubes-gpg-split`. Version 2.0.87 contains the bug; upstream fixed it in 2.0.88.

---

## 12. Clipboard: copy again before every paste

**What happens.** A qube in which you once pressed `Ctrl+Shift+C` can answer that request much later and put its own text into the Qubes clipboard. Full explanation: [clipboard advisory](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

**Am I affected?** In **dom0**: `rpm -q qubes-gui-dom0`. Version `4.3.18` is the one installed on the tested system.

**Workaround.** There is no setting for this. Three habits remove what the attack needs:

1. **Copy again right before each paste.** Do not press `Ctrl+Shift+V` twice for one copy. The planted text is only delivered by a paste that has no fresh copy before it.
2. **Avoid `Ctrl+Shift+C` in qubes you do not trust.** The attack needs one earlier copy request in the attacker's qube.
3. **Shut down an untrusted qube after copying from it.** The pending request belongs to that qube's own GUI process in `dom0` and ends with it.

This was shown in a test harness, not on a live desktop, so there is no live test to run here.

---

## 13. dom0 memory manager: check and recover

**What happens.** Any qube can report an absurdly long number as its memory use. `dom0`'s memory manager then fails on every balancing round until that qube is shut down. Full explanation: [dom0 denial-of-service advisory](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

### Am I affected?

**dom0** - this only calls the parser in a separate process. It does not touch the running memory manager.

```bash
python3 -c 'import qubes.qmemman.algo as a; print(a.sanitize_and_parse_meminfo("9"*310))'
```

- A very long number is printed: affected. The value is accepted.
- `None` is printed: fixed. The value is rejected.

To see the actual error on an affected system (also harmless):

```bash
python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
# OverflowError: int too large to convert to float
```

The lab ran this on `qubes-core-dom0-4.3.53`: [`traces/04`](../traces/04-qmemman-310-digit-dom0-freeze.txt).

### Recover

There is no tested way to prevent this before the fix. If new qubes stop starting and memory is no longer shared out, shut down your least trusted running qubes one at a time, in **dom0**:

```bash
qvm-shutdown --wait untrusted      # replace "untrusted" with the qube's name
```

Balancing resumes once the offending qube is gone.

The related problem in the same advisory, a qube growing its helper process in `dom0`, has no tested workaround either. Shutting the qube down ends that process.

---

## 14. Firstboot USB keyboard, and optional E-core isolation

> Second review pass: the U2F policy claim (XSW-07) is retracted, so its check and workaround were removed from this section. The E-core item (MA-02) has no demonstrated security impact. Full explanation: [firstboot USB keyboard advisory](02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md).

### Am I affected?

Run in **dom0**:

```bash
# 1. Check unintended USB keyboard allow rules left by Firstboot:
grep -rn 'qubes.InputKeyboard' /etc/qubes/policy.d/

# 2. Check Xen CPU/cmdline settings (for optional Intel Hybrid E-core isolation):
xl info | grep -E 'nr_cpus|threads_per_core|xen_commandline'
```

### Immediate Workarounds

- **USB keyboard (`DOM0-REM-01`):** If you do **not** use a USB keyboard for `dom0`, change `qubes.InputKeyboard * sys-usb dom0 allow` in `/etc/qubes/policy.d/50-config-input.policy` to `ask` or `deny`. Verify with `qubes-policy-lint /etc/qubes/policy.d/50-config-input.policy`.
- **Intel Hybrid E-core L2 isolation (`MICROARCH-02`, optional):** Separate P-cores (`Pool-0` for `dom0`/`vault`/`sys-whonix`) from 4-core shared-L2 E-core clusters (`Pool-Ecore` for `untrusted`/`sys-net`) using `xl cpupool-create` and `xl cpupool-cpu-remove`/`add` as documented in [`audit/tcb/novel-microarchitectural-flaws-qubes-xen.md`](../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md).

---

## 15. Optional CPU side-channel hardening (boot options)

> Second review pass: no security impact was shown for the CPU items behind these options (ledger rows MA-02 to MA-08). They remain optional hardening that costs performance.

These come from a source audit of Xen `4.19.6-6`, summarised in [`audit/tcb/README.md`](../audit/tcb/README.md). They were **not tested on real hardware**, and each costs some performance. The option names below were checked against the Xen 4.19.6 command-line parser and documentation.

| Your CPU | Check in dom0 (run soon after boot) | If affected, add this Xen option | After reboot you should see |
|---|---|---|---|
| **AMD Zen 1 to Zen 4** | `xl dmesg \| grep 'Xen settings'` does not contain `IBPB-ctxt` | `spec-ctrl=ibpb=1` | `IBPB-ctxt` in that line |
| **Intel 12th generation or newer** | `xl dmesg \| grep 'Xen settings'` shows `BHB-Seq: SHORT` and no `BHI_DIS_S+` | `spec-ctrl=bhb-seq=long` | `BHB-Seq: LONG` in that line |

What they do:

- **AMD Zen 1 to Zen 4:** by default Xen does not flush the branch predictor when a CPU core switches from `dom0` to a qube, so a qube may be able to learn something about code that `dom0` just ran. `spec-ctrl=ibpb=1` makes Xen flush on every switch between virtual CPUs. Xen's documentation describes leaving `dom0` out as a deliberate performance choice.
- **Intel 12th generation or newer without the `BHI_DIS_S` control:** Xen uses the short version of a branch-history clearing sequence. Intel's longer version is available but only on request. If the line shows `BHI_DIS_S+`, the hardware control is active and you do not need this.

How to set a Xen option, in **dom0**:

```bash
sudo nano /etc/default/grub                    # or any editor: append the option inside GRUB_CMDLINE_XEN_DEFAULT="..."
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
sudo reboot
```

On an older UEFI installation where `/boot/efi/EFI/qubes/grub.cfg` is a full configuration instead of a short stub, regenerate that file as well.

After the reboot, confirm that Xen accepted the option:

```bash
xl info | grep xen_commandline
xl dmesg | grep 'has invalid value'            # must print nothing
```

Two notes on spelling:

- There is **no** `spec-ctrl=ibpb-entry=dom0` option in Xen 4.19.6. After `ibpb-entry=` the parser accepts only `pv` or `hvm`. Anything else is rejected and has no effect.
- Xen's documentation also offers plain `spec-ctrl=ibpb-entry`, which adds a flush on every entry from `dom0` into Xen. That is a heavier alternative to `ibpb=1`.
