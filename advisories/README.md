# Qubes OS 4.3.2 Security Advisories — Sorted by Official Qubes Threat Model

All findings below were audited against **latest upstream Qubes OS `main` / `master` HEAD (2026-11-29)** on a dedicated remote AWS Qubes OS 4.3.2 test environment (`Xen 4.19.5`, `m8i.8xlarge`), with concrete **real-life impact** written as supporting material for Qubes Security Bulletins (QSBs) and upstream security pull requests.

## How Findings Are Classified (Official Qubes Threat Model)

Per the official Qubes OS security model ([Qubes Security Bulletins](https://www.qubes-os.org/security/qsb/), [Project Security Center](https://doc.qubes-os.org/en/latest/project-security/security.html), [Passwordless Root in Qubes](https://doc.qubes-os.org/en/latest/user/security-in-qubes/vm-sudo.html)):

1. **[`in-threat-model-qsb/`](in-threat-model-qsb/)** — **Official QSB Threat-Model Candidates**
   Vulnerabilities that breach Qubes OS's core inter-domain isolation boundaries: untrusted qube -> dom0, untrusted qube -> vault/other qube, global clipboard integrity across qubes, qrexec policy enforcement, or NetVM/firewall fail-open isolation. These are the exact bug classes the Qubes Security Team publishes as QSBs.
2. **[`defense-in-depth-and-in-vm/`](defense-in-depth-and-in-vm/)** — **Outside Official QSB Threat Model (Still Worth Fixing Upstream)**
   Genuine, verified security and reliability bugs outside Qubes's cross-qube QSB boundary — including intra-VM root vs. non-root flaws (since standard Qubes VMs grant passwordless root, though hardened/sysmaint qubes do care), dom0-local admin/XML/boot/kernel-suspend inputs, and backup/template/update tooling defects. Sorted separately for clarity while still fully patched and tested.
3. **[`community-vpn-guides/`](community-vpn-guides/)** — **Community VPN NetVM Forum Guides & Hardened Reference Configs**
   Real-world IPv4/IPv6/DNS/boot-race/netns-clobbering leak vectors found in the top Qubes OS Forum VPN ProxyVM setup guides (`19141`, `38632`, `35168`, `19061`), paired with fail-closed nftables/systemd/dom0 rules.

---

## Directory Index

### 1. In Qubes Official QSB Threat Model (`advisories/in-threat-model-qsb/`)

| Advisory | Component(s) | Severity | Real-Life Cross-Boundary Impact | Status |
|---|---|---|---|---|
| [QSB-01](in-threat-model-qsb/QSB-01-gui-daemon-dom0-clipboard-injection-and-memory-leak.md) | `qubes-gui-daemon` (dom0) | **MEDIUM** | Cross-qube stale clipboard injection into subsequent pastes; unbounded VM-driven dom0 `qubes-guid` memory leak; >10 MB clipboard image killing destination GUI daemon; any qube killing dom0 `icon-receiver` for all qubes via `2048x2048` icon | Patch & ASan/pytest DAG active |
| [QSB-02](in-threat-model-qsb/QSB-02-split-gpg-vault-stack-oob-and-trustdb-pollution.md) | `qubes-app-linux-split-gpg`, `split-gpg2`, `gpg-sign` | **MEDIUM** | Untrusted client -> vault `gpg-server` stack buffer overflow & framing desync on split reads (`multiplex.c:91-92`); persistent cross-client vault `trustdb.gpg` poisoning via `--trusted-key`; `split-gpg2` curve allow-list & post-`Filtered` bugs | **Patched & ASan/pytest verified** (`6707eea`, `dcb9db5`, `af069f3`) |
| [QSB-03](in-threat-model-qsb/QSB-03-qubes-firewall-fail-open-and-nmhook-leaks.md) | `qubes-core-agent-linux` (R4.3 networking/firewall) | **HIGH** | `systemctl stop/restart qubes-firewall` deletes enforcement tables -> fail-open `policy accept` bypassing dom0 `qvm-firewall` killswitches; ignored `qubes-firewall-user-script` failures enabling `ip_forward`; `qubes-nmhook` ignoring `down`/`dns-change`; `qubes-ipv6-disabled.nft` never loaded (**F9 live-reproduced on AWS Qubes 4.3.2**) | Patch & test DAG active |
| [QSB-04](in-threat-model-qsb/QSB-04-qubesdb-dom0-daemon-oob-and-framing-desync.md) | `qubes-core-qubesdb` (dom0 & VM) | **MEDIUM** | Untrusted guest vchan -> dom0 `qubesdb-daemon` empty-RM heap underflow (`db-core.c:165`), OOM NULL `memcpy` (`db-core.c:145`), and `WATCH`/`UNWATCH`/`OK` protocol framing desync | **Patched & ASan/UBSan verified** (`8364db1`) |
| [QSB-05](in-threat-model-qsb/QSB-05-qrexec-policy-lockout-and-uuid-loopback-bypass.md) | `qubes-core-qrexec` (dom0 & VM) | **MEDIUM** | Non-atomic `!<name>.policy` Admin Replace locking out all system-wide qrexec calls; `uuid:<self>` loopback policy guard bypass; dom0 daemon NULL deref, signaled policy slot leak, and OOB error-log read | Patch & ASan/pytest DAG active |
| [QSB-06](in-threat-model-qsb/QSB-06-u2f-ctap2-disable-policy-bypass.md) | `qubes-app-u2f` (`sys-usb`) | **MEDIUM** | Admin `/etc/qubes/ctap2-disable` silently ignored across all four `sys-usb` qrexec services whenever `ctap1-disable` is also set (`elif` logic bug) | **Patched & pytest verified** (`6199b24`) |

### 2. Defense-in-Depth & In-VM / Dom0-Local Hardening (`advisories/defense-in-depth-and-in-vm/`)

| Advisory | Component(s) | Severity | Why Outside QSB Model / Real-Life Impact | Status |
|---|---|---|---|---|
| [DID-01](defense-in-depth-and-in-vm/DID-01-gui-agent-in-vm-root-stack-overflow-and-clipboard-wipe.md) | `qubes-gui-agent-linux` | **HIGH (in-VM)** | Intra-VM boundary (standard Qubes VMs grant passwordless root, though hardened/sysmaint qubes separate root): non-root X11 app stack buffer overflow in root `qubes-gui` (`vmside.c:2684-2711`), format-8 X property heap OOB reads, clipboard-wipe `CurrentTime` bypass, PipeWire UAF & AudioVM XID dropped to dom0 | Patch & ASan/UBSan DAG active |
| [DID-02](defense-in-depth-and-in-vm/DID-02-u2f-in-vm-hidemu-oob-and-usb-proxy-identity.md) | `qubes-app-u2f`, `qubes-app-linux-usb-proxy` | **MEDIUM (in-VM)** | Intra-VM hidraw -> `qctap-proxy` negative-offset heap OOB read on `<64`-byte reports & channel wedge; USB device name overwritten by serial in UI & detach exit-status masking | **Patched & pytest verified** (`6199b24`, `01acd24`) |
| [DID-03](defense-in-depth-and-in-vm/DID-03-libvirt-kernel-stubdom-dom0-stability.md) | `qubes-core-libvirt`, `qubes-linux-kernel`, `qubes-vmm-xen-stubdom-linux` | **MEDIUM (dom0-local)** | Dom0-local XML/hardware inputs (not directly guest-triggerable): `libvirtd` double-free/UAF & silent stubdom drop on `<emulator type>`, `xen-pciback` NULL-deref dom0 kernel panic on suspend, `vchan-socket-proxy` `EAGAIN` `insiz=-1` wrap | Patch & ASan/UBSan DAG active |
| [DID-04](defense-in-depth-and-in-vm/DID-04-backup-restore-gpt-and-salt-update-hardening.md) | `qubes-core-admin-client`, `qubes-core-agent-linux`, `qubes-linux-utils`, `qubes-mgmt-salt-dom0-update` | **MEDIUM (tooling/admin)** | Paranoid backup restore cleanup aborting on first RPC error; `tar2qfile` silent exit-0 on corrupt header/OOM; `qvm-template` raw prefix key path confinement; `gptfixer` exit-0 on I/O error & `-DNDEBUG` validation drop; Salt `dnf-cleancache` failure masking | **All 4 patched & verified** (`e602ba5`, `1dc2f83`, `6541d3f`, `7cf56a0`) |

### 3. Community VPN Gateway Guides (`advisories/community-vpn-guides/`)

| Advisory | Covered Forum Guides | Severity | Real-Life Leak Impact |
|---|---|---|---|
| [VPN-GUIDES-01](community-vpn-guides/VPN-GUIDES-01-forum-sys-vpn-leak-audit.md) | Forum `19141` (WireGuard 4.2/4.3), `38632` (OpenVPN 4.2/4.3), `35168` (WireGuard netns), `19061` (Legacy ProxyVM) | **HIGH** | Cleartext IPv6 leaks on IPv4-only tunnels; GUI killswitch permitting ISP DNS & ICMP leaks; uplink re-attach clobbering netns `wg0` default route; lowercase `type=oneshot` + `sleep 2s` boot-race forwarding window; flowtable offload bypassing post-connection killswitches |

*(Pending lanes — `qubes-core-admin` and `sys-whonix`/`whonix-firewall` — will be sorted into these exact folders immediately upon completion.)*
