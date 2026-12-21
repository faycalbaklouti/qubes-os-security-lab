# Summary — XF43-0008 (Chunk X43-0008)

- **Chunk:** `X43-0008` (`r43`, class `G`, `xen/arch/x86/x86_64/domain.c:1-143`, 143 lines)
- **Ledger gate:** `OK X43-0008 rows=2` (`python3 /srv/lanes/xenwave/ledger_check.py X43-0008 LEDGER.tsv`)

## Counts

| Metric | Count |
|---|---:|
| functions | 2 |
| clean | 2 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0
- Unknown: 0

Total leads: 0 (`No leads`).

## Key audit notes

- Both compiled functions (`runstate_area_populate` lines 16-29 and `compat_vcpu_op` lines 32-133) were audited sequentially in source order (`LEDGER.times` records each completion timestamp) and across all bug classes a-l (`CHECKLIST.md`).
- Qubes `release4.3` patches 513 (`0513-xsa552-4.19-1.patch`) and 514 (`0514-xsa552-4.19-2.patch`) are present and complete in `r43` (the sole difference from `r44` in this file).
- `scope.tsv` class `G` is confirmed accurate for HVM/PVH guests and HVM driver domains (`sys-net`, `sys-usb`) invoking 32-bit hypercalls (`hvm_hypercall` -> `call_handlers_hvm32`); PV64 stub domains do not reach `compat_vcpu_op` (`CONFIG_PV32` is unset).

## Model record (from session transcript)

- **Source review, bug-class pass, and verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred; no submitted code or public prose was written).
