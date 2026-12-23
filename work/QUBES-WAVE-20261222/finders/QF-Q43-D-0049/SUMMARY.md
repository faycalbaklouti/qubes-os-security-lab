# Audit Summary: Q43-D-0049 (`qubes-core-admin/qubes/firewall.py:1-662`)

- **Chunk**: `Q43-D-0049` (`r43`, class `R43D`, `qubes-core-admin/qubes/firewall.py:1-662`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `high`)
- **Ledger check**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0049 LEDGER.tsv` -> `OK Q43-D-0049 rows=45` (exit 0)

## Function Verdict Counts
- **Total functions**: 45
- **clean**: 42
- **lead**: 3
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence

### High Confidence (3)
1. **LEAD Q43-D-0049-01** (`qubes-core-admin/qubes/firewall.py:516`, `Firewall.clone`): Clones rules only in memory without calling `self.save()`, so named disposables lose inherited firewall rules and revert to `action=accept` after `qubesd` restart or reboot (and cloned `expire=` rules never schedule expiry). Duplicate status: already reported (`ADV:04-HIGH-named-disposable-loses-inherited-firewall`, `QubesOS/qubes-issues#11318`, `QubesOS/qubes-core-admin#1000`); still unfixed in `r43` and `r44`.
2. **LEAD Q43-D-0049-02** (`qubes-core-admin/qubes/firewall.py:531`, `Firewall.load` / `Firewall.clone:516`): Loading or cloning rules containing `expire=` never schedules the `asyncio` `_expire_rules` timer, so temporary allow rules stay enforced indefinitely in `sys-firewall` after `qubesd` restart, reboot, or disposable creation. Duplicate status: already reported (`ADV:05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart`, `QubesOS/qubes-issues#11319`, `QubesOS/qubes-core-admin#999`); still unfixed in `r43` and `r44`.
3. **LEAD Q43-D-0049-03** (`qubes-core-admin/qubes/firewall.py:637`, `Firewall.save`): Schedules temporary rule expiration via monotonic `loop.call_later()`, which pauses during host suspend/resume while `suspend_post` does not reconcile expired rules, leaving expired temporary allow rules active in `sys-firewall` after resume. Duplicate status: already reported (`QubesOS/qubes-core-admin#1036`); still unfixed in `r43` and `r44`.

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.

## Notes on `r43` vs `r44` Delta
- The `+59/-3` line delta between `r43` and `r44` is the legacy Qubes <4.0 v1 XML loader (`Rule.from_xml_v1` and `Firewall.load_v1`, removed in `r44`). Those functions are reachable only from dom0-owned `firewall.xml` files (not untrusted qubes under Qubes 4.3 defaults), though they contain dom0-only legacy migration bugs (`netmask=0` coerced to `32` via `DstHost.__init__` `prefixlen or 32`, IPv6 defaulting to `/32`, and XML comments in `policy="deny"` v1 files turning into `action=accept`) documented in `CHECKLIST.md`.
