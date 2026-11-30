# Qubes OS 4.3 Security Audit, Live Reproductions & Verified Fixes

Everything in this repository was tested against **latest upstream Qubes OS code** and a **live, fully updated Qubes OS 4.3.2 (`latest + security-testing`)** lab on AWS (`qubes-core-dom0-4.3.53`, `qubes-core-agent-networking-4.3.48`, `xen-runtime-4.19.6-6`), then **hostilely challenged by two independent adversarial verifier models** (`anthropic/claude-fable-5-2` and `google/gemini-4-carbon`).

> **How this repository is organized (most important real issues first):**
> 1. **Strict QSB bar (`advisories/01-in-qubes-threat-model-qsb/`):** Only real, realistically triggerable issues with **clear impact in common Qubes OS 4.3 installations** that survived adversarial review. Unexploitable, synthetic-only, and dom0-misconfiguration items were removed or moved out.
> 2. **Hardening outside QSB scope (`advisories/02-outside-threat-model-worth-fixing/`):** Real bugs worth fixing upstream that sit outside Qubes's official cross-qube QSB threat model (intra-VM bugs, dom0 admin/local bugs, backup/update tooling).
> 3. **Popular Community VPN Guides (`advisories/03-community-vpn-guides-leaks/`):** IP and DNS leaks in the most-viewed Qubes Forum VPN/DNS/Proxy guides (>200,000 combined views across 15 audited guides).
> 4. **Live PoCs, Verbatim `tcpdump` Traces & Workarounds:** Every real issue includes step-by-step reproduction commands ([`advisories/WORKAROUNDS.md`](advisories/WORKAROUNDS.md)) and clean verbatim console captures + playable asciinema `.cast` recordings ([`traces/`](traces/)).

---

## 1. Real QSB-Grade Issues (Common Qubes OS 4.3 Installations)
*Survived both Fable 5.2 and Gemini 4 Carbon adversarial review. Sorted most impactful first.*

| # | Severity | Component (Verified on Qubes 4.3.2 + `security-testing`) | What Goes Wrong in Plain English | Live Trace / Proof | Advisory & Verified Fix |
|---|---|---|---|---|---|
| 1 | **MEDIUM** | **Split-GPG** (`qubes-app-linux-split-gpg`) | A compromised client qube can overflow stack memory in your GPG vault by sending a split message header, or permanently mark its own key as ultimately trusted (or overwrite the trust model) in the vault's `trustdb.gpg` for every other qube. | [Trace (.txt)](traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt) · [Replay (.cast)](traces/02-split-gpg-stack-oob-and-trustdb-poisoning.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/01-MEDIUM-split-gpg-vault-crash-and-trust-poisoning.md) · [Patch](patches/qubes-app-linux-split-gpg.patch) |
| 2 | **MEDIUM** | **GUI Daemon** (`qubes-gui-dom0-4.3.18`) | An untrusted qube you copied from earlier can hold back its reply and silently overwrite your Qubes global clipboard right before you paste into `vault` or another trusted qube. | [Trace (.txt)](traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt) · [Replay (.cast)](traces/03-gui-daemon-stale-clipboard-and-memory-leak.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/02-MEDIUM-gui-daemon-stale-clipboard-injection.md) · [Patch](patches/qubes-gui-daemon.patch) |
| 3 | **MEDIUM** | **Qubes Firewall** (`qubes-core-agent-networking-4.3.48`) | Stopping or restarting `qubes-firewall` inside `sys-firewall` deletes the firewall enforcement tables, letting a `drop`-locked qube leak real ICMP, UDP, DNS, and HTTP (`200 OK`) traffic straight out `sys-net`. Reproduced live with `tcpdump` (including 9 packets escaping mid-restart). | [Live `tcpdump` (.txt)](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) · [Replay (.cast)](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/03-MEDIUM-qubes-firewall-stop-and-restart-ip-leak.md) · [Patch](patches/qubes-core-agent-linux-firewall-leaks.patch) |
| 4 | **MEDIUM (DoS)** | **Dom0 Memory Manager & QubesDB** (`qubes-core-dom0-4.3.53`, `qubes-db-dom0-4.3.3`) | Any compromised qube in a default install can write a 310-digit number to its own memory counter and freeze `dom0`'s memory manager (blocking new qubes from starting), or write unlimited entries to `qubesdb-daemon` in `dom0` until `dom0` runs out of RAM. *(Note: Qubes XSA policy classifies DoS-only issues as borderline/non-QSB.)* | [Live `dom0` Trace (.txt)](traces/04-qmemman-310-digit-dom0-freeze.txt) · [Replay (.cast)](traces/04-qmemman-310-digit-dom0-freeze.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/04-MEDIUM-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) · [core-admin Patch](patches/qubes-core-admin.patch) |

---

## 2. Popular Community VPN / DNS / Proxy Guides (Real IP & DNS Leaks)
*Audited the top-viewed NetVM guides on `forum.qubes-os.org` (>200,000 combined views across 15 audited guides) against Qubes OS 4.3 nftables.*

| # | Risk | Guides Affected | What Leaks in Plain English | Live `tcpdump` Proof & Report |
|---|---|---|---|---|
| 1 | **HIGH** | Mullvad App (`#25107`), `sys-dns` (`#13749`), Mullvad WG (`#21172`), Transparent Proxy (`#19902`), ProxyVM (`#19061`), WireGuard (`#19141`), Amnezia (`#39005`), ProtonVPN (`#23694`), IVPN (`#23804`), OpenVPN (`#38632`) | Several top guides use old `iptables` / `PR-QBS` commands that fail silently on Qubes 4.2/4.3 (leaving `qubes-firewall` `active` while leaking full HTTP & DNS traffic — reproduced live with `tcpdump`!), or actively restore ISP DNS whenever Mullvad disconnects, or allow clearnet traffic before the VPN starts. | [Live `tcpdump` Trace](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) · [Core VPN Guide Audit](advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) · [Top-20 by Views Audit](advisories/03-community-vpn-guides-leaks/02-HIGH-top-20-forum-netvm-guides-by-views.md) |

---

## 3. Outside Official QSB Scope — Hardening & Stability Fixes Still Worth Applying
*Valid bugs with verified fixes that require an already-privileged actor (dom0 admin / inside the same VM) or are opt-in/stability defects rather than cross-qube QSBs.*

| # | Scope | Component | Plain-English Summary | Advisory & Patch |
|---|---|---|---|---|
| 1 | In-VM (root vs app) | `qubes-gui-agent-linux` | A non-root X11 app inside a qube can overflow a stack buffer in root-running `qubes-gui` or bypass the 60-second clipboard auto-wipe timer (standard Qubes VMs use passwordless root, so this matters mainly in hardened/split-user VMs). | [Advisory](advisories/02-outside-threat-model-worth-fixing/01-HIGH-IN-VM-gui-agent-root-stack-overflow-and-clipboard-wipe.md) · [Patch](patches/qubes-gui-agent-linux.patch) |
| 2 | Dom0 Misconfig Hardening | `qubes-core-admin-addon-whonix` | Adds safety rails in `dom0` to warn/block accidentally setting a Whonix-Workstation's NetVM to clearnet `sys-firewall`, preserves custom Whonix gateways, and tightens `@dispvm` rules in `80-whonix.policy`. | [Advisory](advisories/02-outside-threat-model-worth-fixing/06-HARDENING-whonix-addon-clearnet-netvm-guard.md) · [Patch](patches/qubes-core-admin-addon-whonix.patch) |
| 3 | Opt-in / In-VM | `qubes-app-u2f` & `qubes-app-linux-usb-proxy` | Opt-in `/etc/qubes/ctap2-disable` is ignored when `ctap1-disable` is also set (`elif` bug); intra-VM short HID write OOB read; `usb-import` attach loop fix. | [Advisory](advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-u2f-in-vm-hidemu-oob-and-usb-proxy-identity.md) · [u2f Patch](patches/qubes-app-u2f.patch) · [usb-proxy Patch](patches/qubes-app-linux-usb-proxy.patch) |
| 4 | Dom0 / Stubdom Stability | `qubes-core-libvirt`, `qubes-linux-kernel`, `qubes-vmm-xen-stubdom-linux` | Fixes `libvirt` XML double-free, `xen-pciback` suspend NULL dereference, and `vchan-socket-proxy` `EAGAIN` underflow / `rootfs/init` argument parsing. | [Advisory](advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-libvirt-kernel-stubdom-dom0-stability.md) · [libvirt](patches/qubes-core-libvirt.patch) · [kernel](patches/qubes-linux-kernel.patch) · [stubdom](patches/qubes-vmm-xen-stubdom-linux.patch) |
| 5 | Dom0 Admin & Tooling | `qubes-core-admin`, `core-admin-linux`, `core-admin-client`, `core-qrexec`, `core-qubesdb`, `core-agent-linux`, `linux-utils`, `salt-dom0-update`, `split-gpg2`, `gpg-sign` | Fixes dotted `guivm`/`audiovm` boot crash, XML control-char save corruption, `qubes-dom0-update` masked download failures, `qubes-vm-update` `nan` crash, paranoid backup restore cleanup, `qrexec-policy-exec --path` crash, `split-gpg2` curve/backpressure bugs, and daemon hygiene. | [Admin Local](advisories/02-outside-threat-model-worth-fixing/05-MEDIUM-core-admin-dom0-persistence-and-backup-pty.md) · [Backup/GPT/Salt](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-backup-restore-gpt-and-salt-update-hardening.md) · [qrexec](advisories/02-outside-threat-model-worth-fixing/07-HARDENING-qrexec-policy-and-daemon.md) · [qubesdb](advisories/02-outside-threat-model-worth-fixing/08-HARDENING-qubesdb-daemon-hygiene.md) · [All 20 Patches](patches/) |

---

## 4. Transparent Adversarial Reviews & Deep TCB Coverage
- **[Fable 5.2 Adversarial Review](verification/01-fable-5-2-adversarial-qsb-review.md)** — Hostile Qubes Security Team review that challenged every advisory, caught 2 patch regressions (both fixed and re-tested in real `nft` netns & pytest), and removed overstated claims.
- **[Fable 5.2 Max Adversarial Outside-Threat-Model & VPN Review](verification/03-fable-5-2-adversarial-did-and-vpn-review.md)** — Challenged all folder-02 and forum VPN claims; caught IPv6-disabled `custom-forward` break, `RequiresMountsFor=/rw` boot ordering, XML whitespace preservation, and refuted false VPN claims (`#20438`, `#19004`) — all fixed.
- **[Gemini 4 Carbon Adversarial C/Boundary Review](verification/02-gemini-4-carbon-c-boundary-review.md)** — Independent C/boundary audit that caught 4 more patch regressions (all fixed and re-tested) and discovered the unbounded `qubesdb-daemon` dom0 memory growth bug.
- **[Deep Qubes OS TCB & Microarchitectural Audit](audit/)** — Xen 4.19.6-6 hypervisor, all 80 Qubes Xen patches, microarchitectural mitigations, Linux `drivers/xen/`, `vchan-xen`, and stubdom QEMU `hw/xen/`.
- **[Step-by-Step Live `tcpdump` PoCs & Immediate Workarounds](advisories/WORKAROUNDS.md)** — Copy-pasteable 3-terminal leak tests + safe workarounds.
- **[Verbatim Console Traces & Playable Asciinema `.cast` Recordings](traces/)** — Real outputs captured from live upgraded Qubes OS 4.3.2 (`latest + security-testing`).
- **[AWS Qubes OS 4.3.2 Lab Setup](docs/aws-qubes-lab.md)** — Reproducible remote AWS nested-KVM Xen 4.19.6 test environment.
