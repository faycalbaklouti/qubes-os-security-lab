# Advisories

> **Third review pass (1–2 December 2026):** Seven newly discovered default-install Qubes OS 4.3.2 vulnerabilities survived opposite-family adversarial verification and concrete live/sanitizer proof, and are now published in [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md). Eight additional third-pass non-QSB / opt-in / hardening pages (`18` through `25`) were added to [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/). Every finding, downgrade, and retraction is recorded in the [third-pass ledger](../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) (and earlier history in the [second-pass ledger](../verification/adversarial-review/07-second-pass-hostile-review.md)).

The findings are sorted into three folders by how they relate to the Qubes threat model. Inside each folder, file names start with a rank and a severity so GitHub lists the most serious issues first.

New here? Start with [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md) (default-install issues, most critical first), then open [WORKAROUNDS.md](WORKAROUNDS.md) to check and protect your own Qubes OS 4.3.2 system today.

## 1. Inside the Qubes threat model (QSB candidates)

Folder: [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md)

Only issues affecting **default Qubes OS 4.3.2 installations** (`latest + security-testing`) that were confirmed by two independent model families (hunter + opposite-family skeptical verifier) and backed by live lab traces and/or deterministic sanitizer/Xvfb proof plus verified minimal upstream patches. None is an official Qubes Security Bulletin.

| File | Severity | In one sentence |
|---|---|---|
| [01 dom0 kernel `xen-blkback` UAF](01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md) | **HIGH** | Any Linux qube can free a `struct xenbus_device` (`kmalloc-1k`) in dom0 while dom0 event-channel IRQ bindings still reference it, causing post-free atomic writes to freed dom0 kernel memory *(bounded DoS/integrity risk; no RCE demonstrated)* |
| [02 GUI colored border bypass](01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md) | **HIGH** | Any qube can display borderless `override_redirect` windows in dom0 with zero colored security border (`0/1264` -> `1264/1264` border pixels), letting it spoof dom0 or trusted-qube dialogs |
| [03 Paranoid backup restore tag forgery & duplicate IP](01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) | **HIGH** | A qube restored with `--paranoid-mode` retains `backup-restore-mgmt` + `tag-created-vm-with`, letting it mint new VMs with forged `created-by-dom0`/`backup-restore-in-progress`/`anon-gateway` tags and overwrite another running qube's firewall via duplicate IP |
| [04 Named disposable loses inherited firewall](01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md) | **HIGH** | A named disposable inheriting `drop` rules from its template silently reverts to `0 accept` after `qubesd` restarts or dom0 reboots because `firewall.xml` is never written to disk |
| [05 Expiring firewall rules survive `qubesd` restart](01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md) | **MEDIUM** | Temporary `expire=` firewall rules (including GUI *"Allow full access for X min"*) never expire in `sys-firewall` after `qubesd` restarts or `Firewall.clone()`, while `qvm-firewall` and the GUI hide the rule and show `drop` |
| [06 Upstream NetVM injection into ProxyVM tunnels](01-in-qubes-threat-model-qsb/06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md) | **MEDIUM** | Missing `iifgroup 2` in stock `qubes-ipv4.nft`/`qubes-ipv6.nft` `forward` (`policy accept`) and `dnat-dns` lets a compromised upstream NetVM inject NAT-masqueraded packets into a downstream ProxyVM/VPN tunnel |
| [07 Runtime firewall tightening misses high ports & ICMP/GRE](01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md) | **MEDIUM** | Tightening a running qube's firewall fails to drop active TCP/UDP connections (ASCII string port range comparison) and skips all portless protocols (`ICMP`, `ICMPv6`, `GRE`, `IPIP`, `6in4`) |

## 2. Outside the threat model, still worth fixing

Folder: [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/)

Real bugs that are not default-install bulletin material: they require opt-in features (`sys-gui*`, `RemoteVM`, IPv6, custom policies), leak userspace pointers without demonstrated code execution, stay inside one qube, require a dom0/root action, or affect reliability/hardening. Each page states explicitly why it is non-QSB. Pages `01`–`17` are from the first/second passes; pages `18`–`25` are newly confirmed in the third pass.

| File | In one sentence |
|---|---|
| [01 `qubes.StartApp` and preloaded disposables](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) | Disposables preloaded before you tighten their template's firewall keep the old rules (shown live, Trace 09), and the `qubes.StartApp` check fails for app IDs over 37 characters |
| [02 Paranoid restore (`net.fake-ip` & second-pass archive)](02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) | Archived second-pass note on paranoid restore (superseded for `XSW-01` by Folder 01 advisory `03-HIGH` above) and unvalidated `net.fake-ip` values (non-QSB) |
| [03 Firstboot, Whonix and Kicksecure, dom0 fixes](02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md) | The firstboot USB-keyboard choice is ignored, plus items that need dom0 actions; the U2F policy claim is retracted |
| [04 Clipboard](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md) | A qube you once copied from can later refill the clipboard for the next paste; shown only in a test harness |
| [05 Firewall stop and restart](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) | Stopping or restarting `qubes-firewall` lets blocked qubes reach the network (shown live, Trace 01); it needs root in the firewall qube |
| [06 qmemman and QubesDB](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | A bad memory value stops dom0 memory balancing, and the QubesDB daemon has no size limits; availability only |
| [07 Split-GPG](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md) | A client qube can change the vault's stored trust data or hit a header bug; both limited, neither shown live (header bug fixed upstream in 2.0.88) |
| [08 Xen fixes](02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md) | Bugs in Xen 4.19.6-6 and its dom0 tools: five in non-default or dom0-only paths, one unreachable, one unverified, one retracted |
| [09 GUI agent](02-outside-threat-model-worth-fixing/09-LOW-gui-agent-in-qube-memory-safety.md) | An app inside a qube can corrupt memory in that qube's root-owned display helper |
| [10 dom0 stability](02-outside-threat-model-worth-fixing/10-LOW-dom0-libvirt-kernel-stubdom-stability.md) | A dom0 panic on suspend with a half-initialised PCI device, and two parsing bugs |
| [11 dom0 `qubesd`](02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md) | A bad name or control character can stop `qubesd` from starting or saving |
| [12 Backup and tools](02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md) | Backup restore, disk tools and Salt updates report errors as success |
| [13 U2F and USB](02-outside-threat-model-worth-fixing/13-LOW-u2f-proxy-and-usb-proxy.md) | A "disable" switch that is ignored, and robustness bugs |
| [14 Split-GPG2](02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) | Small gaps in what Split-GPG2 and the signing helper accept |
| [15 Whonix](02-outside-threat-model-worth-fixing/15-LOW-whonix-wrong-netvm-safety-rails.md) | Safety rails against connecting an anonymous qube to the wrong network |
| [16 qrexec](02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md) | An interrupted policy save can block all inter-qube calls |
| [17 QubesDB cleanup](02-outside-threat-model-worth-fixing/17-INFO-qubesdb-daemon-cleanup.md) | Two first-pass claims refuted, a few clean-ups kept |
| [18 QubesDB dom0 stack/ASLR leak](02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) | *(Third pass, live-proven Trace 15)* Uninitialized 72-byte `struct qdb_hdr` leaks `29/48` dom0 userspace residual stack/ASLR bytes to guests over vchan; userspace info-leak only, no RCE |
| [19 Opt-in `sys-gui*` device backend-domain check & `devices_denied`](02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md) | *(Third pass)* Missing `backend_domain` check in `admin.vm.device.*` under opt-in `sys-gui*`, `devices_denied` skipped on `mode='auto-attach'`, and `tag-created-vm-with` `PROTECTED_TAG_PREFIXES` gap |
| [20 Opt-in qrexec policy (`RemoteVM`, `GuiVM`, `@dispvm:`)](02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md) | *(Third pass)* `RemoteVM`/`GuiVM` `policy.Ask` targeting `vault` and `@dispvm:` source/ask bugs in opt-in/custom setups; explicitly records `H02-05` mid-restore auto-boot refuted |
| [21 dom0 `appicons_create()` path traversal](02-outside-threat-model-worth-fixing/21-MEDIUM-dom0-appicons-path-traversal.md) | *(Third pass, live-proven)* Untrusted icon name traversal in `qubes-desktop-linux-common` lets a guest overwrite/re-tint another qube's icon (such as `vault`) inside dom0 |
| [22 Xen 4.19.6 `guest_physmap_add_page()` M2P race](02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md) | *(Third pass, ASan/UBSan Trace 17)* Missing page reference in PV `gnttab_transfer()`/`memory_exchange()` M2P update; needs two cooperating PV stubdomains plus a nested allocation race |
| [23 GUI daemon `_NET_FRAME_EXTENTS`, `MapNotify` uninit, `mic` QDB](02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md) | *(Third pass, Xvfb/MSan Trace 16)* Stale `_NET_FRAME_EXTENTS` panel overlap, uninitialized `transient_for` in `process_xevent_mapnotify`, and untrusted QubesDB mic indicator spoofing |
| [24 Opt-in IPv6 `ip6 nexthdr` PadN firewall bypass](02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md) | *(Third pass, kernel netns)* Opt-in IPv6 per-port/protocol rules match `ip6 nexthdr` instead of `meta l4proto`, bypassed by prepending an IPv6 Destination Options (`PadN`) header |
| [25 `qvm-template`, U2F CTAP 2.1, and defense-in-depth](02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md) | *(Third pass)* `qvm-template` disabled-repo GPG key handling, `qubes-app-u2f` CTAP 2.1 validation gaps, and minor verified hardening items across `qrexec`, RPC filecopy, proxies, and Salt |

## 3. Community VPN guides

Folder: [`03-community-vpn-guides-leaks/`](03-community-vpn-guides-leaks/)

Audits of popular Qubes Forum guides for VPN, DNS, and proxy qubes. These are not bugs in Qubes OS code; they are gaps between what a community guide configures and what users assume it protects.

| File | In one sentence |
|---|---|
| [01 Four core VPN guides](03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | Live and source audit of four widely used VPN guides, showing where #35168 and #19141 (GUI method) leak traffic outside the tunnel |
| [02 Guides ranked by views](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) | 15 guides ranked by views: 2 confirmed live (#35168 Trace 05, #19141 Traces 06–08), 2 re-reviewed (#38632 source-only; #19061 retracted), and 11 first-pass source reviews |

## Workarounds, reproducers, and patches

- **[WORKAROUNDS.md](WORKAROUNDS.md)** — Plain-English "Am I affected?" checks, immediate workarounds, and post-mitigation checks for Qubes OS 4.3.2 users.
- **[`reproducers/README.md`](../reproducers/README.md)** — Minimal, non-weaponized demonstrative PoCs and sanitizer/unit harnesses for every third-pass finding.
- **[`patches/third-pass/README.md`](../patches/third-pass/README.md)** — Minimal upstream `git format-patch` patches verified with `git apply --check` / `git am` and pre-fix FAIL -> post-fix PASS logs.
