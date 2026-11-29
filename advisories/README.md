# Qubes OS 4.3.2 Security Audit & Verified Patches — Most Critical Issues First

Audited against **latest upstream Qubes OS `main` / `master` HEAD (2026-11-29)** across **21 Qubes OS / Whonix repositories** plus the **top ~20 Qubes OS Forum VPN/NetVM guides**, verified on a live remote AWS **Qubes OS 4.3.2 (`Xen 4.19.5`)** environment.

> **How to browse this repository:**
> 1. **Most critical issues are always listed first** — filenames are prefixed `01-HIGH-...`, `02-HIGH-...`, `03-MEDIUM-...` so GitHub's file browser shows the highest-impact real issues at the very top.
> 2. **Every row states its exact Proof Level** (`LIVE QUBES 4.3.2 CONFIRMED`, `ASAN/UBSAN CONFIRMED`, `PYTEST/GNUPG CONFIRMED`, or `HARNESS/SOURCE CONFIRMED`) so you can immediately separate live/runtime-verified findings from source-only traces.
> 3. **Sorted strictly by Official Qubes OS Threat Model:** `01-in-qubes-threat-model-qsb/` (official QSB scope) vs `02-outside-threat-model-worth-fixing/` (in-VM & dom0-local hardening still worth fixing) vs `03-community-vpn-guides-leaks/` (forum VPN guides).
> 4. **Defensive only:** Includes verified minimal patches, deterministic regression tests, and [immediate defensive workarounds](advisories/WORKAROUNDS.md) — no weaponized exploit scripts.

---

## 1. Inside Official Qubes OS QSB Threat Model (`advisories/01-in-qubes-threat-model-qsb/`)
*Cross-qube, untrusted-qube -> dom0/vault, global clipboard integrity, firewall fail-open, and Tor/Whonix isolation breaches.*

| # | Sev | Proof Level | Component | Real-World Impact | Advisory | Verified Patch |
|---|---|---|---|---|---|---|
| 1 | **HIGH** | **LIVE QUBES 4.3.2 + PYTEST + LIVE NFT** | `qubes-core-agent-linux` (R4.3 firewall) | `systemctl stop/restart qubes-firewall` deletes enforcement tables -> `policy accept` bypasses dom0 `sys-vpn` killswitches; broken user killswitch scripts silently enable `ip_forward=1`; `qubes-nmhook` ignores WireGuard `down`/`dns-change`; `qubes-ipv6-disabled.nft` is never loaded | [01-HIGH-qubes-firewall](advisories/01-in-qubes-threat-model-qsb/01-HIGH-qubes-firewall-fail-open-and-nmhook-leaks.md) | [firewall-leaks.patch](patches/qubes-core-agent-linux-firewall-leaks.patch) (**37/37 + LIVE NFT PASS**) |
| 2 | **HIGH** | **PYTEST CONFIRMED (REAL CORE-ADMIN)** | `qubes-core-admin-addon-whonix` + `whonix-firewall` | `anon-whonix` can be attached to clearnet `sys-firewall` silently leaking IP+DNS; `80-whonix.policy` lets `OpenURL` launch a clearnet DispVM; `whonix-default-gw` ignored for inherited gateways correlating identities; template updates fall back to clearnet `sys-net` | [02-HIGH-qubes-whonix](advisories/01-in-qubes-threat-model-qsb/02-HIGH-qubes-whonix-netvm-dispvm-and-gateway-leaks.md) | [addon-whonix.patch](patches/qubes-core-admin-addon-whonix.patch) (**4/4 PASS**) |
| 3 | **MEDIUM** | **C HARNESS + LIVE XORG CONFIRMED** | `qubes-gui-daemon` (dom0) | Untrusted qube injects stale clipboard into later trusted pastes; unbounded VM-driven dom0 `qubes-guid` memory leak (6.4 MB / 100 msgs); >10 MB clipboard image kills destination GUI daemon; any qube kills dom0 `icon-receiver` via `2048x2048` icon | [03-MEDIUM-gui-daemon](advisories/01-in-qubes-threat-model-qsb/03-MEDIUM-gui-daemon-dom0-clipboard-injection-and-memory-leak.md) | Patch DAG active |
| 4 | **MEDIUM** | **ASAN STACK-OOB + REAL GNUPG CONFIRMED** | `qubes-app-linux-split-gpg`, `split-gpg2`, `gpg-sign` | Untrusted client triggers stack buffer overflow & framing desync in vault `gpg-server` (`multiplex.c:91-92`, 8x pointer scaling); `--trusted-key` permanently marks attacker keys `TRUST_ULTIMATE` in vault `trustdb.gpg` for all clients; `split-gpg2` curve/state bugs | [04-MEDIUM-split-gpg](advisories/01-in-qubes-threat-model-qsb/04-MEDIUM-split-gpg-vault-stack-oob-and-trustdb-pollution.md) | [split-gpg](patches/qubes-app-linux-split-gpg.patch) · [split-gpg2](patches/qubes-app-linux-split-gpg2.patch) · [gpg-sign](patches/qubes-app-linux-gpg-sign.patch) (**ASan+32/32 PASS**) |
| 5 | **MEDIUM** | **LIVE QUBES 4.3.2 DOM0 CONFIRMED** | `qubes-core-admin` & `core-admin-linux` (dom0) | Any untrusted qube writing 310 digits to XenStore `memory/meminfo` freezes dom0 `qmemmand` & blocks starting new qubes; cyclic backend block `parent` causes dom0 `qubesd` `RecursionError`; updated qube emitting `nan` aborts `qubes-vm-update`; `ConnectTCP` octal `+022` bypasses `deny +22` | [05-MEDIUM-core-admin](advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-core-admin-dom0-qmemman-block-vmupdate-dos.md) | Patch DAG active |
| 6 | **MEDIUM** | **ASAN + UBSAN CONFIRMED** | `qubes-core-qubesdb` (dom0 & VM) | Untrusted empty `QDB_CMD_RM` triggers heap underflow (`db-core.c:165`); OOM value replace runs `memcpy(NULL,...)` after freeing old value; `WATCH`/`UNWATCH`/`OK` bodies desync vchan framing | [06-MEDIUM-qubesdb](advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-qubesdb-dom0-daemon-oob-and-framing-desync.md) | [qubesdb.patch](patches/qubes-core-qubesdb.patch) (**14/14 ASan+UBSan PASS**) |
| 7 | **MEDIUM** | **LIVE DOM0 + HARNESS CONFIRMED** | `qubes-core-qrexec` (dom0 & VM) | Non-atomic `!<name>.policy` Admin Replace can lock out ALL qrexec calls system-wide; `uuid:<self>` bypasses loopback policy guard; dom0 daemon NULL deref, signaled policy slot leak, and OOB error-log read | [07-MEDIUM-qrexec](advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-qrexec-policy-lockout-and-uuid-loopback-bypass.md) | Patch DAG running |
| 8 | **MEDIUM** | **PYTEST CONFIRMED** | `qubes-app-u2f` (`sys-usb`) | Admin `/etc/qubes/ctap2-disable` is silently ignored across all 4 `sys-usb` qrexec services whenever `ctap1-disable` is also enabled (`elif` bug) | [08-MEDIUM-u2f-ctap2](advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-u2f-ctap2-disable-policy-bypass.md) | [u2f.patch](patches/qubes-app-u2f.patch) (**92/92 PASS**) |

---

## 2. Outside Official QSB Threat Model — Still Worth Fixing Upstream (`advisories/02-outside-threat-model-worth-fixing/`)
*Intra-VM root/non-root bugs (standard Qubes VMs use passwordless root, though hardened/sysmaint qubes enforce separation), dom0-local admin/XML/boot/kernel-suspend bugs, and backup/update hardening.*

| # | Sev | Proof Level | Component | Real-World Impact | Advisory | Verified Patch |
|---|---|---|---|---|---|---|
| 1 | **HIGH (in-VM)** | **SOURCE CONFIRMED** | `qubes-gui-agent-linux` | Non-root X11 app inside a qube overflows 12-slot stack array in root-running `qubes-gui` (`vmside.c:2684-2711`); format-8 X property heap OOB reads; clipboard-wipe 60s timer bypassed via `CurrentTime`; PipeWire UAF & AudioVM XID dropped back to dom0 | [01-HIGH-IN-VM-gui-agent](advisories/02-outside-threat-model-worth-fixing/01-HIGH-IN-VM-gui-agent-root-stack-overflow-and-clipboard-wipe.md) | Patch DAG active |
| 2 | **MEDIUM (dom0-local)** | **SOURCE + FAULT-INJ CONFIRMED** | `qubes-core-libvirt`, `qubes-linux-kernel`, `qubes-vmm-xen-stubdom-linux` | Dom0 `libvirtd` double-free/UAF & silent stubdomain drop on `<emulator type>`; `xen-pciback` NULL drvdata panics dom0 on suspend (`CONFIG_PANIC_ON_OOPS=y`); `vchan-socket-proxy` `EAGAIN` wraps `insiz=-1` to `SIZE_MAX` | [02-MEDIUM-libvirt-kernel-stubdom](advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-libvirt-kernel-stubdom-dom0-stability.md) | Patch DAG running |
| 3 | **MEDIUM (in-VM)** | **PYTEST CONFIRMED** | `qubes-app-u2f`, `qubes-app-linux-usb-proxy` | Short (`<64`-byte) UHID write triggers negative-offset heap OOB read in `hidemu.py` (leaking up to 56 heap bytes); `usb-proxy` displays serial as device name & masks detach exit codes | [03-MEDIUM-u2f-usb-in-vm](advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-u2f-in-vm-hidemu-oob-and-usb-proxy-identity.md) | [u2f](patches/qubes-app-u2f.patch) · [usb-proxy](patches/qubes-app-linux-usb-proxy.patch) (**92/92 + 18/18 PASS**) |
| 4 | **MEDIUM (tooling)** | **ASAN + PYTEST CONFIRMED** | `core-admin-client`, `core-agent-linux`, `linux-utils`, `salt-dom0-update` | Paranoid restore `finally` aborts leaving untrusted DispVM/storage access active; `tar2qfile` silently exits 0 on corrupt header/OOM; `qvm-template` raw prefix key path escape; `gptfixer` exits 0 on I/O error & drops validation under `-DNDEBUG`; Salt masks failed `dnf expire-cache` | [04-MEDIUM-backup-gpt-salt](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-backup-restore-gpt-and-salt-update-hardening.md) | [admin-client](patches/qubes-core-admin-client.patch) · [core-agent](patches/qubes-core-agent-linux.patch) · [linux-utils](patches/qubes-linux-utils.patch) · [salt](patches/qubes-mgmt-salt-dom0-update.patch) (**ALL GREEN**) |
| 5 | **MEDIUM (dom0-local)** | **LIVE DOM0 + HARNESS CONFIRMED** | `qubes-core-admin`, `core-admin-linux` | Dotted qube name as `guivm`/`audiovm` bricks `qubesd` on boot; `\x0b`/`\x0c` permanently poisons `app.save()`; `qubes-dom0-update` masks download failure via `sed`; canonical PTY `Ctrl-U` truncates backup passphrases | [05-MEDIUM-core-admin-local](advisories/02-outside-threat-model-worth-fixing/05-MEDIUM-core-admin-dom0-persistence-and-backup-pty.md) | Patch DAG active |

---

## 3. Popular Qubes OS Forum VPN / NetVM Guides Leak Audit (`advisories/03-community-vpn-guides-leaks/`)

| # | Sev | Proof Level | Audited Guides | Real-World Deanonymization Impact | Advisory |
|---|---|---|---|---|---|
| 1 | **HIGH** | **SOURCE + R4.3 CODE VERIFIED** | Forum `#19141` (37.5k views), `#19061` (27.1k views), `#38632` (4.1k views), `#35168` | GUI killswitch leaks DNS & ICMP to ISP; IPv4-only tunnels leak ISP IPv6 prefix; uplink re-attach clobbers netns `wg0` default route; lowercase `type=oneshot` + `sleep 2s` opens 2s cleartext boot window; `flowtable qubes-accel` bypasses late killswitches | [01-HIGH-forum-vpn-leaks](advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) |
| 2 | *Active* | *Fable 5.2 auditing* | Top 19 additional Forum NetVM guides by views (`#20438` VLESS 27.6k, `#25107` Mullvad App 23.6k, `#23694` ProtonVPN 20.7k, `#19072` MAC anon 16.4k, `#13749` sys-dns 12.9k, `#39005` Amnezia WG, `#19004` Tailscale, `#19902` transparent proxy, `#23804` IVPN, `#31735` clearnet leaks) | Popularity-weighted leak audit queued | *Pending* |

---

## Quick Links
- **[Immediate Defensive Workarounds](advisories/WORKAROUNDS.md)** — Mitigations deployable today on Qubes OS 4.3.2
- **[Verified Patches & Test Logs](patches/)** — 11 repositories independently verified fixed (ASan/UBSan/pytest/live Qubes nftables)
- **[Full Technical Audit Reports](audit/)** — Raw per-repository reviews (`phase1/`, `phase2/`)
- **[AWS Qubes OS 4.3.2 Lab Docs & Scripts](docs/aws-qubes-lab.md)** — Reproducible remote AWS `m8i.8xlarge` + nested KVM + Xen 4.19.5 lab
- **[AGENTS.md](AGENTS.md)** — Standing workspace engineering, direct-model-routing, and verification rules
