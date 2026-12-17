# EXP-U67-01: x86 `GNTTABOP_cache_flush` overruns page boundary via unaligned `flush_area_local` on Xen 4.18-4.20 (including Qubes R4.3 `4.19.6-9`)

## Security Grounds

1. **Attacker and control:** The kernel of any unprivileged x86 PV guest (on Qubes OS R4.3, any PV qube or a compromised PV device-model stubdomain such as `*-dm` for HVM qubes). The guest needs no PCI devices, no I/O memory permissions (`cache_flush_permitted(d)` is not checked), and no cooperating peer domain; it only calls `HYPERVISOR_grant_table_op(GNTTABOP_cache_flush, ...)` on one of its own MFNs with an arbitrary non-zero `offset` (`1 <= offset <= 4095`) and `length` (`1 <= length <= PAGE_SIZE - offset`).
2. **Boundary crossed:** Unprivileged PV guest kernel -> Xen hypervisor Ring 0 virtual address space (hypervisor memory-access boundary). `CLFLUSH`/`CLFLUSHOPT` executes in Ring 0 without an exception-table fixup entry (`xen/arch/x86/flushtlb.c:292-296`) across `[v, v + PAGE_SIZE)`, reaching up to `PAGE_SIZE - 1` bytes past the mapped page into the adjacent virtual page (`mfn + 1` in the x86_64 directmap on release builds, or `MAPCACHE_VIRT_START + pfn_to_paddr(idx + 1)` on debug builds).
3. **Precondition:** Xen x86 hypervisor 4.18 through 4.20 (including upstream `stable-4.19` `f671f965a5`, `stable-4.20` `fd2ecf4e2b`, and shipped Qubes OS R4.3 `xen-hypervisor-4.19.6-9`, `qubes-vmm-xen` `release4.3` `60777e8`), with at least one unprivileged PV domain (in default Qubes OS R4.3, every HVM qube such as `sys-net` or `sys-usb` runs a PV Linux stubdomain, and PV qubes are supported). On release builds (`debug=n`), faulting requires the target page `mfn` to sit immediately below an unmapped directmap page (such as the top page of a non-2MiB-aligned E820 usable RAM region, or the top of physical RAM where Xen allocates top-down to DomUs). On debug builds (`debug=y`), `map_domain_page()` uses the per-domain mapcache (`MAPCACHE_VIRT_START`), where adjacent slots are unmapped (`_PAGE_NONE`) whenever `idx + 1` is unused. Not affected: Xen 4.21+, `4.22.0`, `stable-4.22`, and `staging` (upstream commit `5642a6055c` disabled `GNTTABOP_cache_flush` on x86).
4. **What was shown (evidence tier: source analysis + live benign nested-KVM reachability verification; crash trigger not executed in this lane):**
   - Full source verification of `_cache_flush()` (`xen/common/grant_table.c:3586-3662`), `clean_and_invalidate_dcache_va_range()` (`xen/arch/x86/include/asm/flushtlb.h:188-199`), `flush_area_local()` and `cache_flush()` (`xen/arch/x86/flushtlb.c:238-302`), `map_domain_page()` (`xen/arch/x86/domain_page.c:62-166`), and x86 directmap construction (`xen/arch/x86/setup.c:1511-1630`) across `4.19.6-9`, `stable-4.19`, and `stable-4.20`.
   - Live benign nested-KVM Xen runs on `aws` (`boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `ksm=0`) confirming that an unprivileged PV64 guest with zero hardware capabilities reaches `GNTTABOP_cache_flush` and gets `rc=0` on both Qubes R4.3 `4.19.6-9` release (`build-id=975d0bc1a5cf6fcf154a5e4967a019885444b1f6`) and debug (`build-id=0170220af689a388f8f5a3fc6ccf0414268597dd`), whereas `stable-4.22` (`59e7e39179`, `build-id=890ef68729800276824aa0cb203a67a0c35b1cdd`) and `staging` (`bc0508cfb9`, `build-id=19242c398c6482f316e147334e8ea3f01ee7ff01`) return `-38` (`-ENOSYS`).
   - Read-only bare-metal inspection of Qubes OS 4.3.2 host `perf2bm` (`boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`) showing real UEFI E820 usable RAM ranges ending at non-2MiB-aligned 4 KiB boundaries (`0x5c016fff`, `0x5d298fff`, `0x9929bfff`, `0x9eefffff`) directly adjacent to reserved holes, which `xen/arch/x86/setup.c:1604-1623` maps at 4 KiB granularity with an unmapped next L1 entry.
   - **Honest scope note:** No crash-inducing hypercall payload was executed in this lane; the Ring-0 `#PF` host-crash consequence is established by deterministic code-path analysis and handed to the independent Claude Opus 5.5 verifier (`EXP-U67-ver`) for confirmation and severity adjudication. Under Xen Project security policy, a guest-triggered Ring-0 `#PF` host crash on supported release builds is a Xen security issue (DoS); under Qubes OS internal classification rules (`EXP-RULES.md` / D4.2), host DoS without demonstrated cross-qube confidentiality/integrity impact is classified as `bug` on Qubes and `sec` on Xen.

---

## Root Cause Analysis

In `xen/common/grant_table.c` (Qubes R4.3 `4.19.6-9` lines 3595-3657; identical logic in `stable-4.19` `f671f965a5` and `stable-4.20` `fd2ecf4e2b`):

1. `_cache_flush()` validates that the requested byte range fits within one 4 KiB page:
   - `cflush->offset < PAGE_SIZE`, `cflush->length <= PAGE_SIZE`, `cflush->offset + cflush->length <= PAGE_SIZE` (`grant_table.c:3595-3597`).
   - Example valid input: `offset = 4095`, `length = 1`, `op = GNTTAB_CACHE_CLEAN`.
2. `_cache_flush()` maps the single target page and adds the guest-controlled sub-page offset:
   - `v = map_domain_page(mfn);` (`grant_table.c:3639`)
   - `v += cflush->offset;` (`grant_table.c:3640`)
3. For `GNTTAB_CACHE_CLEAN` (or `GNTTAB_CACHE_CLEAN | GNTTAB_CACHE_INVAL`), `_cache_flush()` invokes `clean_dcache_va_range(v, cflush->length)` or `clean_and_invalidate_dcache_va_range(v, cflush->length)` (`grant_table.c:3642-3647`).
4. On x86 (`xen/arch/x86/include/asm/flushtlb.h:188-199`), both helpers ignore sub-page length and round `size` up to a full page order:
   ```c
   static inline int clean_and_invalidate_dcache_va_range(const void *p,
                                                          unsigned long size)
   {
       unsigned int order = get_order_from_bytes(size);
       /* sub-page granularity support needs to be added if necessary */
       flush_area_local(p, FLUSH_CACHE|FLUSH_ORDER(order));
       return 0;
   }
   ```
   For any `1 <= size <= 4096`, `get_order_from_bytes(size)` returns `0`.
5. `flush_area_local()` (`xen/arch/x86/flushtlb.c:238-253`) computes `sz = 1UL << (0 + PAGE_SHIFT) = 4096` and calls `cache_flush(va, 4096)` with the **unaligned** pointer `va = page_base + offset`.
6. `cache_flush(addr, size)` (`xen/arch/x86/flushtlb.c:273-302`) computes `end = addr + 4096`, aligns `addr` down to the cache-line size (typically 64 bytes), and executes `clflush` / `clflushopt` for every cache line while `addr < end`. There is no `_ASM_EXTABLE` fixup on the `clflush` instruction.
   - Because `addr = page_base + offset` and `end = page_base + offset + 4096`, whenever `offset >= 1` (`end > page_base + 4096`), the loop crosses `page_base + 4096` and executes `clflush` on virtual addresses up to `page_base + 4096 + offset - 1` inside the **next** virtual page.
7. Why the next virtual page can be unmapped (causing a fatal Ring-0 `#PF` panic):
   - **Release builds (`NDEBUG`, `CONFIG_DEBUG=n`):** `map_domain_page(mfn)` (`xen/arch/x86/domain_page.c:71-74`) returns the x86_64 directmap address `mfn_to_virt(mfn)`. In `xen/arch/x86/setup.c:1511-1630`, Xen maps E820 `E820_RAM` ranges into the directmap at 2 MiB superpage granularity where aligned, and maps any trailing non-2MiB-aligned tail (`map_e < end`, lines 1604-1623) at 4 KiB L1 granularity **only up to the exact E820 usable RAM end** (leaving reserved/ACPI/MMIO holes unmapped in the L1 table). Real UEFI hosts (`perf2bm`: `0x5c016fff`, `0x5d298fff`, `0x9929bfff`, `0x9eefffff`) and nested KVM boots (`0x5ffdefff`) have non-2MiB-aligned E820 usable RAM boundaries, and pages at tail chunks are passed to `init_boot_pages()` -> Xen domain heap allocator -> PV guest allocation. If a PV guest owns the last MFN before an unmapped directmap hole, `clflush` at `mfn_to_virt(mfn) + PAGE_SIZE` hits a non-present PTE in Ring 0 and immediately panics Xen (`FATAL PAGE FAULT`).
   - **Debug builds (`CONFIG_DEBUG=y`):** `map_domain_page(mfn)` allocates a single 4 KiB slot `idx` in `MAPCACHE_VIRT_START` (`domain_page.c:161-165`), leaving adjacent unused slot `idx + 1` empty (`l1e_empty()`). Any `offset >= 1` immediately crosses into slot `idx + 1` and faults on `clflush`.
   - **Adjacent-page side effect even when mapped:** Even when `mfn + 1` is mapped in the directmap, `GNTTABOP_cache_flush` flushes cache lines belonging to `mfn + 1` (which may belong to Xen or another domain) without holding any reference or ownership check on `mfn + 1`, and without requiring `cache_flush_permitted(d)`.
8. Note on reachability by domain type:
   - `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:41-64`) whitelists only 8 `GNTTABOP_*` commands and excludes `GNTTABOP_cache_flush` (returning `-ENOSYS` to HVM and PVH guests).
   - PV guests (64-bit native via `do_grant_table_op` and 32-bit compat via `compat_grant_table_op`) reach `case GNTTABOP_cache_flush:` directly.
   - On Qubes OS R4.3, every HVM qube with a device model uses a Linux PV stubdomain (`*-dm`), and users may also run PV qubes.

---

## Affected vs Unaffected Versions

| Tree / Release | Commit / Tag | Status |
|---|---|---|
| Qubes OS R4.3 `xen-hypervisor-4.19.6-9` | `RELEASE-4.19.6` (`54ee7c511a`) + `qubes-vmm-xen` `release4.3` (`60777e8`) | **Affected** (`GNTTABOP_cache_flush` active on x86; benign live `pv64` call returns `0`) |
| Upstream Xen `stable-4.19` | `f671f965a5` | **Affected** (carries XSA-519/520, not `5642a6055c`; x86 `flushtlb.h:188-199` unchanged) |
| Upstream Xen `stable-4.20` | `fd2ecf4e2b` | **Affected** (x86 `flushtlb.h` still uses `flush_area_local(p, FLUSH_CACHE|FLUSH_ORDER(order))`) |
| Upstream Xen `4.21+`, `4.22.0`, `stable-4.22`, `staging` | `5642a6055c` (2025-05-05), `59e7e39179`, `bc0508cfb9` | **Not affected** (`CONFIG_HAS_GRANT_CACHE_FLUSH` is Arm-only; x86 returns `-ENOSYS`, confirmed live) |

Note on commit `5642a6055c` (`"x86/gnttab: do not implement GNTTABOP_cache_flush"`): upstream removed `GNTTABOP_cache_flush` from x86 in May 2025 (Xen 4.21+) citing incomplete remote-pCPU cache flushing and lack of x86 users, without noticing the Ring-0 page-boundary overrun and without backporting the removal to `stable-4.19` or `stable-4.20`.

---

## Duplicate Check (2026-12-17 UTC)

Checked against:
- Live `https://xenbits.xen.org/xsa/` (all 550 advisories through `XSA-552`):
  - `XSA-519` (`"Arm: multiple issues with GNTTABOP_cache_flush"`): RO grant invalidation + Arm32 size underflow — distinct.
  - `XSA-520` (`"gnttab: cache-flush handling may cause page reference leak"`): missing `put_page()` when `!owner->grant_table` — distinct.
  - `XSA-437` / `XSA-447`: Arm32 cache flush — distinct.
  - No XSA covers x86 `clean_and_invalidate_dcache_va_range` / `flush_area_local` unaligned page-boundary overrun.
- `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `verification/xen-recheck-2026-12-12/`, `JUDGE-QUEUE/{items,claimed,done,held}`, `GITHUB-SNAPSHOT/INDEX.json`: zero duplicates.
