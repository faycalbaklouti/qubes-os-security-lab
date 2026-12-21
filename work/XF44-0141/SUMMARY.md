# Summary — Lane XF44-0141 (Chunk X44-0141)

- **Chunk:** `X44-0141` (`r44`, class `G`, priority `G07 ioreq and dm_op`)
- **Scope:** `xen/include/xen/ioreq.h:1-151` (151 lines, 4 functions)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 4 |
| `clean` | 3 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 1 |

Per-function summary:
1. `ioreq_mmio_first_byte` (`lines 60-65`, `built=yes`): `clean` — 64-bit unsigned address computation on Xen stack-local `ioreq_t`; callers validate power-of-2 `size in {1, 2, 4, 8}`, `count >= 1`, and clamp multi-rep MMIO within a single 4 KiB GFN so `(count - 1UL) * size <= off <= addr` when `df == 1`.
2. `ioreq_mmio_last_byte` (`lines 67-74`, `built=yes`): `clean` — widens `p->size` to `unsigned long` before `p->count * size`; caller GPA (`<= 52` bits), `size in {1, 2, 4, 8}`, and `count >= 1` bounds prevent overflow/underflow and keep `first <= last`.
3. `ioreq_needs_completion` (`lines 76-81`, `built=yes`): `clean` — side-effect-free predicate evaluated strictly on Xen-private `current->io.req` (never on the stub-domain-shared `iopage`).
4. `arch_vcpu_ioreq_completion` (`lines 118-122`, `built=no`): `not-built` — `#else` stub under `#ifdef CONFIG_ARCH_VCPU_IOREQ_COMPLETION`; Qubes x86_64 builds enable `CONFIG_HVM=y` and `CONFIG_INTEL_VMX=y`, selecting `CONFIG_ARCH_VCPU_IOREQ_COMPLETION=y` (`xen/arch/x86/hvm/Kconfig:27-30`) and compiling out-of-line `xen/arch/x86/hvm/ioreq.c:34` instead.

## Leads by Confidence

None (`0` leads).

## `scope.tsv` Reachability Check and Tree Comparison

- `scope.tsv` class `G` is accurate: HVM and PVH qubes reach `ioreq_mmio_first_byte`, `ioreq_mmio_last_byte`, and `ioreq_needs_completion` directly during MMIO/PIO emulation and resume. None of the four inline functions defined in `xen/include/xen/ioreq.h` run on the `dm_op` hypercall path or read from the stub-domain-writable shared `iopage` (the header only declares `ioreq_server_dm_op()` and related `ioreq_server_*` prototypes).
- `r44`'s `xen/include/xen/ioreq.h` is byte-identical to upstream `QubesOS/xen` `dev-qubes` (`4.23-unstable`), and differs from `r43` (Xen 4.19.6) only in lines `115-123` (`#ifdef CONFIG_ARCH_VCPU_IOREQ_COMPLETION` guard and `#else` inline stub).

## Models Used (from session transcript)

- **Preparation, source audit of all 4 functions, caller/invariant tracing, `LEDGER.tsv` & `LEDGER.times`, `r43`/`dev-qubes`/XSA/tracker checks:** `ai-gateway/gemini/gemini-4-neon`
- **Final `tools/` reference check, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `ledger_check.py` gate verification, and `STATUS` (after automatic retry-engine fallback):** `ai-gateway/gemini/gemini-4-carbon`
- **Proof folders to publish / queue items:** none (internal defensive source audit with 0 leads; no VMs started).
