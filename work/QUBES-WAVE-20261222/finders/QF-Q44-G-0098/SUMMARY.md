# Summary: Q44-G-0098 (`qubes-core-admin/qubes/firewall.py:1-579`)

- **Chunk:** `Q44-G-0098` (`r44`, class `G`, `qubes-core-admin/qubes/firewall.py:1-579`, 579 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0098 LEDGER.tsv` -> `OK Q44-G-0098 rows=42`

## Function Verdicts
- **Total functions:** 42
- **clean:** 37
- **lead:** 5 (`DstHost.__init__`, `Firewall.clone`, `Firewall.load`, `Firewall.save`, `Firewall.qdb_entries`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (5 total)

### High (3)
1. **LEAD Q44-G-0098-01** (`qubes-core-admin/qubes/firewall.py:150`, **NEW**, also in `r43`): `DstHost.__init__` validates CIDR prefix lengths in decimal but stores raw `untrusted_value` with leading zeros intact; `nftables` lexes leading-zero prefixes as octal (verified with `nft --debug=netlink -c`: `/032` -> `/26`, `/024` -> `/20`, `/010` -> `/8`, `/0100` -> `/64`, `/064` -> `/52`; `/08` causes `nft` syntax error), creating silent subnet widening and `ipaddress` vs `nft` conntrack desync.
2. **LEAD Q44-G-0098-03** (`qubes-core-admin/qubes/firewall.py:469`, **DUPLICATE — open/unfixed `#11318`/`#1000`**, also in `r43`): `Firewall.clone` never saves `firewall.xml`, so named disposables lose inherited restrictive rules on `qubesd` restart and fail open to `load_defaults()` (`action=accept`).
3. **LEAD Q44-G-0098-04** (`qubes-core-admin/qubes/firewall.py:484`, **PARTIALLY DUPLICATE — open/unfixed `#11319`/`#999`/`#1036` + new secondary findings**, also in `r43`): Temporary `expire=` rules survive `qubesd` restart (`Firewall.load`), disposable clone (`Firewall.clone`), host S3 suspend/resume (`loop.call_later` monotonic clock), and `firewall-changed` reload exceptions (`fire_event` runs before `call_later`); additionally, `Firewall.save` never cancels prior `TimerHandle`s, allowing repeated `admin.vm.firewall.Set` calls to multiply timer/`fsync` chains in `qubesd`.

### Medium (1)
4. **LEAD Q44-G-0098-02** (`qubes-core-admin/qubes/firewall.py:136`, **NEW**, also in `r43`): `DstHost.__init__` enforces no maximum length on `dsthost` or zero-padded CIDR strings, allowing `admin.vm.firewall.Set` callers (`@tag:backup-restore-mgmt` under `85-admin-backup-restore.policy:19` or delegated admin) to store rules `>= QDB_MAX_DATA` (3072 bytes) that fail `untrusted_qdb.write` after `rm(base_dir)` and abort `sys-firewall` startup via uncaught `qubesdb.Error` in `on_domain_qdb_create`.

### Low (1)
5. **LEAD Q44-G-0098-05** (`qubes-core-admin/qubes/firewall.py:578`, **NEW**, also in `r43`): `Firewall.qdb_entries` evaluates `rule.expire.expired` twice (line 573 and via `rule.rule` at line 578), allowing a microsecond expiry TOCTOU to place `None` in `entries[key]`, raising `TypeError` in `untrusted_qdb.write` after wiping QubesDB and before signaling `sys-firewall` or scheduling the next expiry timer (sibling double-evaluation in `qubes/api/admin.py:2346-2348`).
