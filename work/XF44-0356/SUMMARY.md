# XF44-0356 Summary

Chunk: `X44-0356` | tree `r44` | original class `BOOT` | `xen/common/lzo.c:1-332;xen/common/numa.c:1-842` (1,174 lines, 23 functions).

## Counts

- Functions reviewed: 23 (1 in `xen/common/lzo.c`, 22 in `xen/common/numa.c`)
- Verdicts:
  - `unreachable`: 23
  - `clean`: 0
  - `lead`: 0
  - `not-built`: 0
- Leads: 0 (0 security, 0 `code-note`)
- Class changes: 5 (`BOOT -> D0`: `numa_disabled`, `valid_numa_range`, `numa_set_node`, `numa_add_cpu`, `dump_numa`; 0 moved to `G`)
- Ledger check: `OK X44-0356 rows=23` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0356 LEDGER.tsv`)

## Key findings

- No function in `xen/common/lzo.c` or `xen/common/numa.c` is reachable by an HVM/PVH qube, PV64 stub domain, or driver domain under Qubes OS defaults.
- Five non-`__init` functions in `xen/common/numa.c` are reachable at runtime by dom0 (`XENPF_cpu_hotadd`, `XENPF_mem_hotadd`, `XEN_SYSCTL_debug_keys`, all gated by `XSM_PRIV`) or physical serial console, so they are re-classed `BOOT -> D0` in `CLASS.md`.
- No memory-safety bugs were found in either file. Both files in `r44` are identical to newest upstream `/srv/qubes-lab/repos/xen` (`4.23-dev-636-g119f9b8f47`), and neither has entries in `xsa-history.tsv`.

## Model record (from session transcript)

- Source review, class check, ledger, and lane notes (`FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `LEDGER.tsv`, `LEDGER.times`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks).
