# 238-Repository Source Census, Cross-Boundary Entry-Point Inventory & 4-Property Compositional Verification (10 December 2026)

Machine-readable source census, automated cross-boundary entry-point extraction, and multi-capability (`1..8`-hop) compositional threat-model closure across all `238` audited repositories (`204` official Qubes OS, Whonix 18, Kicksecure, `QubesOS-contrib`, and Mirage repositories + `34` community repositories = `17,728` tracked text files / `1,898,458` lines at 10 December 2026 `origin/HEAD`):

- [`census_238_repos.json`](census_238_repos.json) — Complete 238-repository classification across Qubes OS threat-model tiers (`0` unclassified repositories; `82/82` cross-boundary repositories linked to verified patches, advisories, traces, or coverage ledgers).
- [`extracted_entrypoints.json`](extracted_entrypoints.json) & [`entry_points/`](entry_points/) — Source-extracted handler and invariant catalogs across `qubes-gui-daemon` (`MSG_*`), `qubes-core-qrexec` (`MSG_*` & `260` `qubes-rpc` policy services), `qubes-core-qubesdb` (`QDB_CMD_*`), `qubes-core-admin` (`115` `admin.*`/`internal.*`/`misc.*` API methods), `xen-4.19` (`188` guest- and `XSM_DM_PRIV`-reachable hypercalls, `DMOP`s, `HVMOP`s, emulators, and `xenstored` commands), stubdomain QEMU/`libxenvchan`, Linux `6.18.66-2` (`113` cross-VM driver entry points), `nftables`/`whonix-firewall`/`mirage`, `qubes-app-*` (`21` repos), and QWT/Windows PV drivers.
- [`qubes_threat_model_composition.py`](qubes_threat_model_composition.py) & [`test_qubes_threat_model_composition.py`](test_qubes_threat_model_composition.py) — Bitmask capability composition solver across `1..8` hops testing compound multi-bug interactions over four Qubes OS security properties:
  1. `P1` — Cross-domain code execution / privilege escalation
  2. `P2` — Unauthorized cross-domain data read / memory leak
  3. `P3` — Network / firewall / Tor / VPN fail-closed packet isolation
  4. `P4` — Trusted window border, `[qube-name]` title-bar, and global clipboard identity

  *Scope boundary:* Proves multi-hop closure across the modeled catalog and structural handler extractors (`0` post-fix violations across `P1`–`P4` for `1..8` hops); it is not a theorem-prover formal verification of all 30M+ lines of unmodeled upstream C in Xen, Linux, and QEMU.
