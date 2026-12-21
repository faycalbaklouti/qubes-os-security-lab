# Summary — Lane XF44-0031 (Chunk X44-0031)

- **Chunk**: `X44-0031` (`r44`, class `G`, priority `G02 HVM emulation`, `xen/arch/x86/hvm/emulate.c:1-1473`)
- **Review mode**: Defensive source review only (no lab tests, no PoC or exploit code).

## Function Counts (`LEDGER.tsv`)

| Category | Count | Details |
|---|---:|---|
| Total functions | 32 | All 32 functions in `chunks/X44-0031.tsv` (`built=yes`) |
| `clean` | 22 | Verified clean across all 12 bug classes |
| `lead` | 8 | Map to 7 distinct defects in `FINDINGS.md` (`linear_read`, `linear_write`, and `hvmemul_linear_to_phys` share multi-site defects) |
| `unreachable` | 2 | `set_context_data` (dom0-only `vm_event`, off in Qubes), `hwdom_fixup_p2m` (`is_hardware_domain(currd)` dom0-only) |
| `not-built` | 0 | All 32 functions are compiled in the Qubes `xen/.config` build |

`ledger_check.py` result: `OK X44-0031 rows=32`.

## Leads by Confidence

| Lead ID | Location | Defect | Trigger (Qubes defaults) | Summary |
|---|---|---|---|---|
| `X44-0031-01` | `xen/arch/x86/hvm/emulate.c:452` | high | high | Unpatched XSA-510 (in both `r44` and shipped `r43` `xen-4.19.6-9`): missing `case X86EMUL_RETRY:` in `hvmemul_do_io()` hits `BUG()` (host panic) when `g2m_portio_{read,write}` (or `subpage_mmio_*` / `vpci_*`) returns `X86EMUL_RETRY` on stubdom unmap race |
| `X44-0031-02` | `xen/arch/x86/hvm/emulate.c:550` | medium | high | `hvmemul_do_io_addr()` miscomputes `count` when `EFLAGS.DF=1` and acquires `ram_gmfn - 1` instead of `ram_gmfn + 1` on page-straddling accesses (and spuriously at `page_off == 0`, underflowing GFN 0) |
| `X44-0031-03` | `xen/arch/x86/hvm/emulate.c:506` | medium | low | `hvmemul_acquire_page()` omits `case -EPERM:` from `check_get_page_from_gfn()` on `p2m_mmio_direct`, hitting `ASSERT_UNREACHABLE()` on debug builds (safe fallthrough to `X86EMUL_UNHANDLEABLE` on Qubes release builds; same variant in `grant_table.c:515`) |
| `X44-0031-04` | `xen/arch/x86/hvm/emulate.c:993` | medium | low | AMD `CLZERO` (`0f01.c:236`, exposed by default on AMD CPUs) calls `ops->rep_stos()` without clearing `EFLAGS.DF`, hitting `ASSERT(offset >= (reps - 1) * bytes_per_rep)` on debug builds when `base < 56` and zeroing `[base - 56, base + 8)` instead of `[base, base + 64)` on release builds |
| `X44-0031-05` | `xen/arch/x86/hvm/emulate.c:1077` | medium | low | `hvmemul_phys_mmio_access()` MMIO cache keyed only by `(start_gla, dir)` hits `ASSERT((offset + chunk) <= cache->size)` (deterministic single-vCPU `0x66 POPW seg` with GDT at `RSP` on MMIO) and `ASSERT_UNREACHABLE()` (2-vCPU RAM->MMIO PTE flip) on debug builds, and returns zero-filled bytes in release builds |
| `X44-0031-06` | `xen/arch/x86/hvm/emulate.c:1297` | medium | low | `linear_read()` (`:1297-1298`) and `linear_write()` (`:1357-1358`) use wrapping unsigned comparisons `addr + bytes <= start + cache->skip || addr >= start + cache->size`, bypassing the MMIO cache guard on 64-bit wraparound and reaching `ASSERT(offset == cache->size)` at `:1086` on a 2-vCPU MMIO->RAM PTE flip |
| `X44-0031-07` | `xen/arch/x86/hvm/emulate.c:910` | medium | low | `hvmemul_linear_to_phys()` (`:910`), `linear_read()` (`:1276`), and `linear_write()` (`:1347`) omit 32-bit truncation when advancing `addr` across a page boundary in compatibility mode (`ctxt.addr_size < 64`), walking 64-bit addresses (`0x100000000` / `0xfffffffffffff000`) under 4-level paging |

## `scope.tsv` Reachability Check

`scope.tsv` marks `xen/arch/x86/hvm/emulate.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). That classification is accurate overall, with two refinements for lines 1-1473:
1. A compromised PV64 stub domain also participates in the attack surface via `XSM_DM_PRIV` domctls (`XEN_DOMCTL_ioport_mapping`, `XEN_DOMCTL_memory_mapping`) racing against its HVM driver domain's `hvmemul_do_io()` path (`X44-0031-01`).
2. Two functions in lines 1-1473 are not guest-reachable under Qubes defaults: `set_context_data` (dom0-only `vm_event`) and `hwdom_fixup_p2m` (`is_hardware_domain(currd)` dom0-only).

## Model Record

All steps in this lane (metadata inspection, source-order function review and ledger logging, 12-class bug sweep, upstream/`r43`/tracker duplicate checks, `xenidx.py` variant checks, and writing `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`) were performed by:
- `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
