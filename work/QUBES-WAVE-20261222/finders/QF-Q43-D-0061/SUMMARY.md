# Audit Summary — Chunk Q43-D-0061

- **Chunk:** `Q43-D-0061` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/ext/r3compatibility.py:1-185`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Mechanical ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0061 LEDGER.tsv` -> `OK Q43-D-0061 rows=5` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 5
- **clean:** 1 (`R3Compatibility.write_services`)
- **lead:** 4 (`R3Compatibility.on_domain_qdb_create`, `R3Compatibility.on_domain_started`, `R3Compatibility.on_firewall_changed`, `R3Compatibility.write_iptables_qubesdb_entry` — covering 2 distinct leads in `FINDINGS.md`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md` — 2 leads total)
- **high (0):** none
- **medium (2):**
  1. `LEAD Q43-D-0061-01` (`qubes-core-admin/qubes/ext/r3compatibility.py:85`): Local dom0 timestamp (`datetime.datetime.now().ctime()`) written to `/qubes-iptables-header` bypasses `anon-timezone` (passively on any non-`qubes-firewall` VM because `on_domain_qdb_create` omits `vm.provides_network`, and actively on StandaloneVM/TemplateVM via `qubes.FeaturesRequest` `qubes-firewall=0`, defeating the one-way `anon-timezone` latch in `core_features.py:208-212`). `r43`-only (removed in `r44`).
  2. `LEAD Q43-D-0061-02` (`qubes-core-admin/qubes/ext/r3compatibility.py:84`): Missing `firewallvm.is_running()` guard (`AttributeError` on stopped/crashed `netvm`) and single-key `QDB_MAX_DATA` (3072-byte) overflow (`qubesdb.Error` at lines 165-167) abort `Firewall.save()` (`qubes/firewall.py:635`) before `loop.call_later(..., self._expire_rules)` (leaving temporary allow rules open indefinitely) and kill starting VMs in `domain-spawn` (`qubesvm.py:1548-1586`) behind non-`qubes-firewall` NetVMs (such as `qubes-mirage-firewall`) or StandaloneVM/TemplateVM NetVMs that clear `qubes-firewall=0`. `r43`-only (removed in `r44`).
- **low (0):** none
