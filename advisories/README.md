# Advisories

> **URGENT PATCH RETRACTIONS (2 December 2026):** Fourth-pass patches `10`–`13`, `15`–`22`, `24`, `25` (except `14`) and third-pass patches `03`, `05` and `08` are [withdrawn as unsafe or incomplete](../patches/WITHDRAWN.md); old links now contain **no applicable diff**. Do not assume any earlier 'Verified Patch' label applies to those files.

> **⚠️ CONFIDENTIALITY & AI-INFERENCE EXPOSURE WARNING:**
> Because this security audit was executed using commercial and third-party AI model APIs, **all vulnerability information, source analysis, reproduction details, and patches in this repository have likely already been exposed to OpenRouter and its downstream inference providers, DeepSeek, Google, OpenAI, and Anthropic.** There is **absolutely no confidentiality guarantee** for any finding discovered in this audit. For that reason, all verified findings, immediate user workarounds, and minimal defensive patches are published openly here so Qubes OS, Xen, Linux, and QEMU users and maintainers can apply mitigations immediately.

> **Fourth review pass (2 December 2026):** Six originally ranked memory-corruption candidate groups (`00a` through `00f`) covering Xen `4.19.6-6` Ring -1, Qubes stubdomain QEMU `9.0.2`/`11.1.x`, Linux `6.18.64` `xen-netback`, and the reverse Qubes trust boundary (`xen-netfront`/`xen-blkfront`/USB-IP `vhci_hcd`) have **different evidence levels** (many source/model-only and not yet demonstrated as default-install security impact); their historical pages are published at the top of [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md) (keeping existing third-pass `01`–`07` URLs intact). Six additional fourth-pass non-QSB / upstream / local-LPE / opt-in pages (`26` through `31`) were added to [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/). Full ledgers: [fourth-pass ledger](../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md), [third-pass ledger](../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md), and [second-pass ledger](../verification/adversarial-review/07-second-pass-hostile-review.md).

Findings are sorted into three folders by Qubes OS threat-model placement. Within each folder, filename prefixes sort the most critical real issues first on GitHub.

New here? Start with [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md) and **[WORKAROUNDS.md](WORKAROUNDS.md)** to check and mitigate your own Qubes OS 4.3.2 system today.

## 1. Historically listed QSB candidates (11 active pages, two retraction notices)

Folder: [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md)

Historical candidates, **not 10 confirmed default-install vulnerabilities**; two other entries are retracted, and one user-created-VPN report was moved to Folder 03: consult the [issue-by-issue evidence and missing-test matrix](../verification/maintainer-triage/README.md) before relying on a proposed patch or severity. None is an official Qubes Security Bulletin.

| File | Severity | In one sentence |
|---|---|---|
| [00a Xen `ioreq` P2M host page UAF](01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md) | **CRITICAL** | PV stubdomain (`sys-net-dm`/`sys-usb-dm`) frees a host physical RAM page back to Xen's global allocator while keeping it mapped RW in HVM EPT & IOMMU (unpatched on Xen `staging`) |
| [00c Xen HVM grant type-safety & `vcpu_time` UAF](01-in-qubes-threat-model-qsb/00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md) | **CRITICAL** | Any default PVH/HVM qube drops `PGT_writable_page` to `0` while keeping a writable EPT grant mapping (`arch/x86/hvm/grant_table.c:49`), or writes 32 B to a freed host page via `VCPUOP_register_vcpu_time_*` |
| [00d `xen-netback` Ring-0 double-free & panics](01-in-qubes-threat-model-qsb/00d-CRITICAL-xen-netback-multiqueue-mcast-double-free-and-panics.md) | **historical CRITICAL; proven NetVM availability loss only** | Any networked guest triggers Ring-0 `kmalloc-64` double-free/UAF (`M4-01`), `xdp-headroom=4096` infinite loop/deadlock (`M4-03`), or `BUG_ON` full kernel panic (`M4-04`) in an isolated NetVM (**M4-01 live pre-fix panic [Trace 25](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt); M4-03/04 only source/models; no complete live post-fix**). |
| [00f Xen Ring -1 guest-triggerable host panics](01-in-qubes-threat-model-qsb/00f-HIGH-xen-ring-minus-1-guest-host-panics.md) | **HIGH** | Deterministic Ring -1 host panics & `shared_info` refcount underflow (`W2-1-01`, `W2-1-02`, `W22-02`, `W22-04` on AMD, `M5-03`/`W22-03`, scoped `W2-1-03`) |
| [01 dom0 kernel `xen-blkback` UAF](01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md) | **HIGH** | Any Linux qube frees `struct xenbus_device` (`kmalloc-1k`) in dom0 while IRQ bindings still use it *(live kprobe proven; bounded DoS/integrity risk; `#11315`)* |
| [02 GUI colored border bypass](01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md) | **HIGH** | Any qube displays borderless `override_redirect` windows in dom0 (`0/1264` → `1264/1264` border pixels; `#11316`) |
| [03 Paranoid backup restore tag forgery & duplicate IP](01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) | **HIGH** | Leftover `backup-restore-mgmt` + `tag-created-vm-with` mints forged protected tags and overwrites another running qube's `sys-firewall` rules via duplicate IP *(live Trace 14; `#11317`)* |
| [04 Named disposable loses inherited firewall](01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md) | **HIGH** | Named disposables revert from `drop` to `0 accept` across `qubesd` restart/reboot because `firewall.xml` is never saved *(live Trace 10; `#11318`)* |
| [05 Expiring firewall rules survive `qubesd` restart](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md) | **MEDIUM** | Temporary `expire=` rules stay active in `sys-firewall` after `qubesd` restart while `qvm-firewall`/GUI show `drop` *(live Trace 11; `#11319`)* |
| [07 Runtime firewall tightening misses high ports & ICMP/GRE](01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md) | **MEDIUM** | Tightening a running qube's firewall skips active flows on ASCII-mismatched port ranges and portless protocols (`ICMP`/`ICMPv6`/`GRE`/`IPIP`/`6in4`) *(live Trace 12; `#11321`)* |

### Historical QSB labels withdrawn (not active advisories)

- [Historical 00b QEMU QSB label — RETRACTED](01-in-qubes-threat-model-qsb/00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md): no guest-driven QEMU 9.0.2 crash or safe replacement patch demonstrated.
- [Historical 00e reverse-boundary QSB label — RETRACTED](01-in-qubes-threat-model-qsb/00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md): Trace 20 never ran the pre-fix model; no real AppVM before/after.

[Evidence correction](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md).

## 2. Outside the threat model, still worth fixing (31 advisories)

Folder: [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/)

Pages `01`–`17` are from Passes 1–2; pages `18`–`25` from Pass 3; pages `26`–`31` from Pass 4.

| File | In one sentence |
|---|---|
| [01 `qubes.StartApp` and preloaded disposables](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) | Preloaded disposables keep old firewall rules (live Trace 09), and `qubes.StartApp` check fails for app IDs over 37 chars |
| [02 Paranoid restore (`net.fake-ip` & second-pass archive)](02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) | Archived second-pass note (superseded for `XSW-01` by Folder 01 `03-HIGH`) and unvalidated `net.fake-ip` |
| [03 Firstboot, Whonix and Kicksecure, dom0 fixes](02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md) | Firstboot USB-keyboard choice ignored, plus dom0-action items (U2F claim retracted) |
| [04 Clipboard](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md) | Stale clipboard refill across copy/paste (test harness only) |
| [05 Firewall stop and restart](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) | Stopping/restarting `qubes-firewall` drops enforcement (live Trace 01; requires root in firewall qube) |
| [06 qmemman and QubesDB](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | 310-digit `OverflowError` stops `qmemman` (Trace 04); unbounded QubesDB growth (availability only) |
| [07 Split-GPG](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md) | Limited trustdb poisoning & header bug (header fixed upstream in 2.0.88) |
| [08 Xen fixes](02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md) | Pass 1–2 non-default/dom0-only Xen toolstack fixes |
| [09 GUI agent](02-outside-threat-model-worth-fixing/09-LOW-gui-agent-in-qube-memory-safety.md) | Intra-qube display helper memory safety |
| [10 dom0 stability](02-outside-threat-model-worth-fixing/10-LOW-dom0-libvirt-kernel-stubdom-stability.md) | Suspend panic on half-initialized PCI device and two parsers |
| [11 dom0 `qubesd`](02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md) | Bad names/control chars stopping `qubesd` start/save |
| [12 Backup and tools](02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md) | Restore, GPT tools and Salt error reporting |
| [13 U2F and USB](02-outside-threat-model-worth-fixing/13-LOW-u2f-proxy-and-usb-proxy.md) | Ignored disable switch and robustness bugs |
| [14 Split-GPG2](02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) | Minor filter gaps in Split-GPG2 / gpg-sign |
| [15 Whonix](02-outside-threat-model-worth-fixing/15-LOW-whonix-wrong-netvm-safety-rails.md) | Safety rails against connecting anon qubes to wrong NetVM |
| [16 qrexec](02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md) | Interrupted policy save robustness |
| [17 QubesDB cleanup](02-outside-threat-model-worth-fixing/17-INFO-qubesdb-daemon-cleanup.md) | First-pass clean-ups |
| [18 QubesDB dom0 stack/ASLR leak](02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) | *(Pass 3, live Trace 15, `#11322`)* Uninitialized 72 B `struct qdb_hdr` leaks `29/48` dom0 userspace bytes over vchan |
| [19 RETRACTED: `sys-gui*` device behavior (historical HIGH filename)](02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md) | *(Pass 3, `#11323` closed as not applicable)* These behaviors are intentional. No security impact demonstrated; do not submit the corresponding parts of patch 03. |
| [20 Opt-in qrexec policy (`RemoteVM`, `GuiVM`, `@dispvm:`)](02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md) | *(Pass 3)* Opt-in `RemoteVM`/`GuiVM` `policy.Ask` and `@dispvm:` bugs (`H02-05` explicitly refuted) |
| [21 Bounded app-icon PNG re-tint](02-outside-threat-model-worth-fixing/21-MEDIUM-dom0-appicons-path-traversal.md) | *(Pass 3, `#11324`)* Direct installed-function test in temporary dom0-based directory changed an existing sibling PNG only; [old patch 08 WITHDRAWN](../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch). [Review-only main/r43/PR#81 real-function pre/post logs](../verification/maintainer-triage/candidates/11324/README.md); no full restore or installed post-fix. |
| [22 Xen 4.19.6 `guest_physmap_add_page()` M2P race](02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md) | *(Pass 3, Trace 17)* Missing page ref in PV `gnttab_transfer()`/`memory_exchange()` M2P update |
| [23 GUI daemon `_NET_FRAME_EXTENTS`, `MapNotify` uninit, `mic` QDB](02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md) | *(Pass 3, Trace 16)* Stale `_NET_FRAME_EXTENTS`, uninit `transient_for`, untrusted QubesDB mic indicator |
| [24 Opt-in IPv6 `ip6 nexthdr` PadN firewall bypass](02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md) | *(Pass 3)* Opt-in IPv6 port/protocol rules bypassed by IPv6 `PadN` extension header |
| [25 `qvm-template`, U2F CTAP 2.1, and defense-in-depth](02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md) | *(Pass 3)* `qvm-template` disabled-repo GPG keys, U2F CTAP 2.1 gaps, and minor hardening |
| [26 Upstream Xen C `xenstored` heap UAF](02-outside-threat-model-worth-fixing/26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md) | *(Pass 4, Trace 22)* ASan-proven `root` C `xenstored` heap UAF WRITE/READ (`domain.c:931, 1116`); Qubes patches `0612`/`1003`/`0618` block `M1-01` chain on Qubes 4.3.2 |
| [27 `qubes-guid` local heap overflow (severity revised to MEDIUM; historical filename kept)](02-outside-threat-model-worth-fixing/27-HIGH-LOCAL-qubes-guid-setuid-heap-overflow.md) | *(Pass 4, Traces 22 & 24)* real-parser ASan pre/post; **no live setuid exploit or security impact beyond local buffer overflow demonstrated**; patch 26 is source-tested, not rebuilt |
| [28 Local Linux `6.18.64` `/dev/xen/*` core Ring-0 bugs](02-outside-threat-model-worth-fixing/28-HIGH-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md) | *(Pass 4, Trace 21)* 8 Ring-0 `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` memory-corruption bugs (`0660 root:qubes`) |
| [29 Opt-in `sys-gui` → `vault`/`work` GUI agent overflows](02-outside-threat-model-worth-fixing/29-HIGH-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md) | *(Pass 4)* 32-bit `len + 1` clipboard integer overflow (4 GiB OOB write/leak) & `handle_window_flags()` stack buffer overflow |
| [30 Upstream QEMU LSI unplug UAF, `xen_pt` & stubdom](02-outside-threat-model-worth-fixing/30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md) | *(Pass 4)* `lsi53c895a` reentrant UAF (unplugged at `t=0s` on Qubes Linux HVMs), realize-time `xen_pt` UAF/DF, `double-buffer.c`, `host-libusb` |
| [31 dom0 `pacat`, `libxenvchan`, `vchan-socket-proxy`, `pciback`, `scsiback`, `qrexec` & QMP](02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md) | *(Pass 4, Traces 19 & 22)* Mixed non-QSB hardening and model-only candidates; **vchan-socket-proxy, libxl_qmp, and GUI clipboard have no linked fix** across dom0 daemons, `xen-pciback`, unloaded `xen-scsiback`, and `libxl_qmp` |

## 3. Community VPN guides and user-created VPN-qube forwarding

Folder: [`03-community-vpn-guides-leaks/`](03-community-vpn-guides-leaks/)

| File | In one sentence |
|---|---|
| [01 Four core VPN guides](03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | Live and source audit showing where guides #35168 and #19141 (GUI method) leak outside the tunnel |
| [02 Guides ranked by views](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) | 15 guides ranked by views (2 confirmed live, 2 re-reviewed, 11 first-pass source reviews) |
| [03 Upstream traffic into a user-created VPN qube](03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md) | **Not a VPN guide or default-install QSB:** Live 3→0 dummy-tunnel result; [review-only group-1 candidate](../verification/maintainer-triage/candidates/11320/README.md) has host-kernel netns tests, not a live Qubes fix. |

## Workarounds, defensive tests, and patches

- **[WORKAROUNDS.md](WORKAROUNDS.md)** — Plain-English "Am I affected?" checks, immediate zero-rebuild workarounds, and verification commands for Qubes OS 4.3.2.
- **[`reproducers/README.md`](../reproducers/README.md)** — Minimal, non-weaponized defensive ASan/UBSan/TSan/Xvfb/netns/pytest verification harnesses.
- **[`patches/fourth-pass/README.md`](../patches/fourth-pass/README.md)** & **[`patches/third-pass/README.md`](../patches/third-pass/README.md)** — Proposed changes with **different** evidence levels; see each patch index for exact application, model, and real-source test status. No patch is approved merely because it applies.
