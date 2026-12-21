# XF44-0129 Summary (`X44-0129`: `xen/arch/x86/x86_64/mm.c:1-1378`)

## Function Verdict Counts

| Verdict | Count |
|---|---:|
| Total functions | 24 |
| `clean` | 3 (`free_compat_arg_xlat`, `pagefault_by_memadd`, `set_gpfn_from_mfn`) |
| `lead` | 1 (`subarch_memory_op`) |
| `unreachable` | 20 (3 boot-only `__init`, 14 dom0-only `XENPF_mem_hotadd` [2 also gated by `!CONFIG_PV32`], 1 dom0-only `vcpu_create`, 1 dom0/serial debug key `'0'` stack walker, 1 PV32+hotadd fault handler gated by `!CONFIG_PV32`) |
| `not-built` | 0 |

`ledger_check.py X44-0129 LEDGER.tsv`: `OK X44-0129 rows=24`.

## Leads by Confidence

- **Low defect / high trigger (1):** `LEAD X44-0129-01` (`xen/arch/x86/x86_64/mm.c:949`, `subarch_memory_op`): `XENMEM_machphys_mfn_list` has no privilege, XSM, or domain-type check and is not filtered by `hvm_memory_op`, letting any unprivileged 64-bit HVM/PVH qube or PV64 stubdom read host physical M2P superpage MFNs and host `max_page`/hole layout. Identical in `r43` and upstream `dev-qubes` (`119f9b8f47`). Cross-reference: same underlying defect already recorded from `hvm_memory_op` in `XF44-0007` (`LEAD X44-0007-01`, verified `confirmed-source` in `XV-001B`); no external submission exists in `docs/submissions.md` or `JUDGE-QUEUE`.

## Non-Security Notes (Out-of-Scope / Dom0-Only)

- `scope.tsv` lists generic `G06 memory ops` reachability; only 4 of 24 functions in `xen/arch/x86/x86_64/mm.c` are reachable from untrusted domains under Qubes defaults.
- Clear dom0-only/PV32 bugs observed in unreachable hotadd code (not security leads under Qubes threat model): `destroy_compat_m2p_mapping:234` (`emap = info->spfn` makes cleanup loop dead), `setup_m2p_table:424-426` (inverted 1G boundary check retains stale `l2_ro_mpt` across L3 boundary), `cleanup_frame_table:760` (`memset` assumes full range mapped on partial-map error), `handle_memadd_fault:1095,1098-1100` (inverted `_PAGE_PRESENT` check and bogus `/ sizeof(l2_pgentry_t)` on index), and `memory_add:1307-1313` (IOMMU unwind loop stops at `old_max` instead of `spfn` and returns `ret = 0`).

## Model Record

- Source review, ledger, checklist, duplicate/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred; no subagents were spawned.
