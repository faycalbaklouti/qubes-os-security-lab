# Summary — XF44-0179 (`X44-0179`)

Chunk: `X44-0179` (`r44`, class `G`, 1475 lines, 53 functions across 8 x86 header files: `xen/arch/x86/include/asm/{domain,endbr,flushtlb,fsgsbase,idt,invpcid,io,iocap}.h`).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 53 |
| clean | 40 |
| lead | 2 |
| unreachable | 8 |
| not-built | 3 |

`ledger_check.py X44-0179 LEDGER.tsv` passed (`OK X44-0179 rows=53`). All 53 functions were reviewed in source order with per-function timestamps recorded in `LEDGER.times`.

## Leads by Confidence

### High defect / Medium trigger under Qubes defaults
1. **`LEAD X44-0179-01` — `xen/arch/x86/include/asm/flushtlb.h:27` (`tlbflush_current_time`)**
   - `tlbflush_current_time()` returns `0` during a 32-bit `tlbflush_clock` wrap (`pre_flush()` transitions `0xffffffff -> 0` before `new_tlbflush_clock_period()` completes remote TLB flushes and increments `tlbflush_clock` to `1`). While `NEED_FLUSH()` explicitly forces a flush on `curr_time == 0`, `accumulate_tlbflush()` (`xen/include/xen/mm.h:607`) checks only `page->tlbflush_timestamp <= tlbflush_current_time()` without handling `0`, skipping `filtered_flush_tlb_mask()` for every free page with a non-zero timestamp (`1..0xffffffff`). A PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) that drops a writable PTE without flushing its TLB and frees the page before wrap can retain a live stale writable TLB entry after `alloc_heap_pages()` / `alloc_xenheap_pages()` reallocates the page during the `tlbflush_clock == 0` window.
   - Present in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`). Not a duplicate in `/srv/qubes-lab/tracker`.

### High defect / Low trigger under Qubes defaults
2. **`LEAD X44-0179-02` — `xen/arch/x86/include/asm/iocap.h:43` (`ioports_deny_access`)**
   - `ioports_deny_access()` (and variant `iomem_deny_access()` in `xen/include/xen/iocap.h:40-46`) calls `memory_type_changed(d)` only when `!is_iommu_enabled(d) && !cache_flush_permitted(d)`, intended to invalidate EPT memory types back to forced-WB (`epte_get_entry_emt()`). However, `memory_type_changed()` (`xen/arch/x86/hvm/mtrr.c:791`) checks `if ( cache_flush_permitted(d) && ... )` first and immediately returns, making the call a dead no-op and leaving stale non-WB EPT entries in place for non-IOMMU Intel EPT HVM domains after capability revocation.
   - Present in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`). Not a duplicate in `/srv/qubes-lab/tracker`.

## Cross-Chunk Notes (Not Duplicated as Leads)
- `domain.h:37-39` (`is_hvm_pv_evtchn_domain`): interacts with `hvm_set_callback_via()` (`xen/arch/x86/hvm/irq.c:458`) allowing an HVM guest to leave vector mode after `PHYSDEVOP_map_pirq` and self-deadlock on `d->arch.hvm.irq_lock`; already recorded in `/srv/qubes-lab/tracker/work/XF44-0040/FINDINGS.md` as `LEAD X44-0040-03` (root cause in `hvm/irq.c`, outside this chunk).
- `fsgsbase.h:72-78` (`read_gs_base`): external caller `pv/emul-priv-op.c:555` (`read_segment`) calls `read_gs_base()` without checking `opt_fred` (unlike `emul-priv-op.c:930`, `domain.c:1983`, `pv/domain.c:533`), causing wrong GS base on emulated `%gs:` instructions in a PV64 guest under FRED (guest-local emulation inaccuracy only; `read_gs_base()` itself is clean).

## Models Used (from Session Transcript)

- Source review, caller/input tracing, bug-class checklist, duplicate/variant checks, and report drafting (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks occurred).
- No patches, upstream PRs, issues, mails, or user-facing tracker prose were written or queued (source review only).
