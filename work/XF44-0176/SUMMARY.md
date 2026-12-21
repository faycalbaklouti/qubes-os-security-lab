# Summary — Chunk X44-0176 (r44)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 25 |
| `clean` | 20 |
| `lead` | 0 |
| `unreachable` | 4 |
| `not-built` | 1 |

Breakdown by file:
- `xen/arch/x86/bhb-thunk.S` (2): 2 `clean`
- `xen/arch/x86/bitops.c` (4): 4 `clean`
- `xen/arch/x86/delay.c` (1): 1 `clean`
- `xen/arch/x86/extable.c` (9): 4 `clean`, 4 `unreachable` (`cmp_ex`, `swap_ex`, `sort_exception_table`, `sort_exception_tables` — boot-only because `CONFIG_LIVEPATCH` is not set), 1 `not-built` (`stub_selftest` — `CONFIG_SELF_TESTS` is not set)
- `xen/arch/x86/flushtlb.c` (9): 9 `clean`

## Leads by Confidence

None (0 leads).

## Notes on `scope.tsv` Reachability

- `xen/arch/x86/delay.c`: classified `G`, though almost all callers are boot/shutdown/SMP/hardware; the only guest-triggerable caller under Qubes defaults is `iommu_read_log()` (`xen/drivers/passthrough/amd/iommu_init.c:334`) with a fixed `udelay(1)` retry on AMD IOMMU faults from a passthrough device.
- `xen/arch/x86/extable.c`: 4 of 9 functions (`cmp_ex`, `swap_ex`, `sort_exception_table`, `sort_exception_tables`) are boot-only under Qubes defaults (`CONFIG_LIVEPATCH` is off), and 1 (`stub_selftest`) is not compiled (`CONFIG_SELF_TESTS` is off).
- `xen/arch/x86/bhb-thunk.S`, `xen/arch/x86/bitops.c`, `xen/arch/x86/flushtlb.c`: class `G` matches the code.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0176 LEDGER.tsv`: `OK X44-0176 rows=25`
- Full source-order review recorded incrementally in `LEDGER.tsv` and `LEDGER.times`, followed by a 12-class bug-class pass in `CHECKLIST.md` and `r43` comparison in `FINDINGS.md`.

## Model Record

- Source audit, caller tracing, bug-class pass, `r43` comparison, and deliverable drafting (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
