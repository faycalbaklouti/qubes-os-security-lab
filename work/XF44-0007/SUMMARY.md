# Summary for XF44-0007 (Chunk X44-0007)

- **Chunk:** `X44-0007` | tree `r44` | class `G` | `xen/arch/x86/hvm/hypercall.c:1-228`
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0007 LEDGER.tsv` -> `OK X44-0007 rows=5`

## Counts

| Metric | Count |
|---|---:|
| Functions | 5 |
| Clean | 4 |
| Lead | 1 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- **Low defect / high trigger under Qubes defaults (1):**
  - `LEAD X44-0007-01` (`xen/arch/x86/hvm/hypercall.c:26`, `hvm_memory_op`): `hvm_memory_op()` only denylists `XENMEM_machphys_mapping`, leaving `XENMEM_machphys_mfn_list` reachable for any unprivileged 64-bit HVM or PVH guest via `do_memory_op()` -> `arch_memory_op()` -> `subarch_memory_op()` (`xen/arch/x86/x86_64/mm.c:949-987`), which has no XSM or domain-type/privilege check and returns the host physical MFNs backing Xen's M2P superpages. Unchanged in `r43` and upstream `dev-qubes`.

## Scope Note Audit

- `scope.tsv` correctly classifies `xen/arch/x86/hvm/hypercall.c` as class `G` (reachable from HVM and PVH guests, including HVM driver domains such as `sys-net` and `sys-usb`). As a minor precision note, PV64 stub domains use `xen/arch/x86/pv/hypercall.c` rather than `xen/arch/x86/hvm/hypercall.c`.

## Model Record

- **Source review, bug-class checklist, duplicate/variant checks, and deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (xhigh reasoning; 100% of assistant turns in session transcript; no refusal fallbacks occurred). No submitted code or public prose was written.
