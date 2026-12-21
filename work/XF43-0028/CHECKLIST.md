# Bug-Class Audit Checklist: X43-0028 (`xen/arch/x86/pv/ro-page-fault.c:1-417`, `r43`)

All 9 functions of `xen/arch/x86/pv/ro-page-fault.c` (`r43`, Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9, including patch `0301`) were checked against each bug class below.

## a. Sizes, counts, and indices from a guest
- `ptwr_emulated_read` (`ro-page-fault.c:33-48`): checked `unsigned int bytes`, `rc = bytes`, and `addr + bytes - rc` (line 43). `__copy_from_guest_pv()` returns remaining uncopied bytes `rc <= bytes`, so `bytes - rc` cannot underflow. `__addr_ok(addr)` (line 40) excludes Xen VA space; sequential `rep movsb` in `copy_from_guest_ll()` faults on non-canonical `1UL << 47` before reaching `HYPERVISOR_VIRT_START`, and wrap past `0xffffffffffffffff` lands at guest VA `0`.
- `ptwr_emulated_insn_fetch` (`ro-page-fault.c:50-63`): checked `bytes` and `offset + bytes - rc` (line 58). For `bytes > 0` (`1..15`), `copy_from_guest_pv()` bounds `rc <= bytes`. For `bytes == 0` (branch-target validation called from `x86_emulate.c:320,2828` with `p_data == NULL`), `copy_from_guest_pv(NULL, offset, 0)` returns `0` even when `access_ok(offset, 0)` is false (passing `NULL` to `memset(NULL, 0, 0)` at `usercopy.c:138`), returning `X86EMUL_OKAY` on non-canonical or Xen-range targets. **Lead: `X43-0028-03`**.
- `ptwr_emulated_update` (`ro-page-fault.c:69-214`): checked alignment and page check `((addr ^ ptwr_ctxt->cr2) & PAGE_MASK) || (addr & (bytes - 1))` (lines 85-86), sub-word shift `offset = (addr & (sizeof(full) - 1)) * 8` (line 99), and bitmask `(((intpte_t)1 << (bytes * 8)) - 1) << offset` (lines 112-120). `intpte_t` is `u64` (unsigned, `asm/x86_64/page.h:61`); callers bound `bytes` to `{1, 2, 4, 8}`, so when `bytes != sizeof(val)` (`bytes` in `{1, 2, 4}`), `bytes * 8 <= 32` and `offset <= 64 - bytes * 8` with no shift UB or truncation. Checked `map_domain_page(mfn) + (addr & ~PAGE_MASK)` (line 178): `map_domain_page()` returns `void *`, `addr` is 8-byte aligned inside the page (`<= 4088`).
- `ptwr_emulated_write` (`ro-page-fault.c:216-232`): checked `(bytes > sizeof(val)) || (bytes & (bytes - 1)) || !bytes` (line 222); strictly permits `{1, 2, 4, 8}` before `memcpy(&val, p_data, bytes)`.
- `ptwr_emulated_cmpxchg` (`ro-page-fault.c:234-256`): checked `(bytes > sizeof(new)) || (bytes & (bytes - 1))` (line 241). Does not explicitly check `!bytes` (unlike line 222), but every `ops->cmpxchg` call site in `x86_emulate/` (`x86_emulate.c:1025,5183,8409`, `0fc7.c:179`) passes `bytes` in `{1, 2, 4, 8, 16}` (with `16` rejected by `bytes > sizeof(new)`).
- `ptwr_do_page_fault` (`ro-page-fault.c:267-295`), `mmio_ro_do_page_fault` (`ro-page-fault.c:316-340`), `pv_emul_is_mem_write` (`ro-page-fault.c:17-22`): no guest-controlled sizes, counts, or indices.
- `pv_ro_page_fault` (`ro-page-fault.c:342-407`): checked `addr_size` and `sp_size` derivation at lines 346-352; hardcodes `BITS_PER_LONG` for PV64 without reading `regs->cs`. **Lead: `X43-0028-02`**.

## b. Guest-controlled array indices and speculative hardening
- Checked all array/pointer indexing and speculation guards across `ro-page-fault.c:1-417`: no direct array indexing in this file.
- `ptwr_emulated_read` (line 41), `ptwr_emulated_insn_fetch` (line 54), and `ptwr_emulated_update` (line 103) use `__copy_from_guest_pv()` / `copy_from_guest_pv()`, which execute `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` in `r43/xen/.config`).
- `ptwr_do_page_fault` (line 281) calls `page_lock(page)`, which wraps `page_lock_unsafe()` in `lock_evaluate_nospec()` (`asm/mm.h:403`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`).
- `pv_ro_page_fault` (line 360) calls `guest_get_eff_kern_l1e(addr)` (`pv/mm.h:26-27`), which checks `__addr_ok(linear)` and uses `l1_linear_offset(linear)` masked to the 512 GiB `LINEAR_PT_VIRT_START` slot.
- `mfn_to_page(mfn)` at lines 125 and 324 is gated on `mfn_valid(mfn)` (at `ptwr_do_page_fault:277` and `mmio_ro_do_page_fault:322`).
- Leads produced: none.

## c. Guest memory double fetch, TOCTOU, and guest copy helpers
- `ptwr_emulated_read` (`ro-page-fault.c:40-41`): checks `__addr_ok(addr)` before `__copy_from_guest_pv()`. Ignores `seg` (base treated as 0), which stays confined to guest VA space.
- `ptwr_emulated_insn_fetch` (`ro-page-fault.c:54`): uses `copy_from_guest_pv()` (`access_ok()`-checked). Concurrent modification of guest instruction bytes between hardware `#PF` and fetch is bounded by `pv_emul_is_mem_write`, `(addr ^ cr2) & PAGE_MASK`, and `get_page_from_l1e()`. For `bytes == 0`, see **Lead: `X43-0028-03`**.
- `ptwr_emulated_update` (`ro-page-fault.c:103-121, 178-211`): for sub-word writes, copies 8 bytes of `full` from guest VA via `copy_from_guest_pv()`, merges into local `val`/`old`, validates `nl1e = l1e_from_intpte(val)` on the private copy, and updates `*pl1e` under `page_lock(page)` (comparing `old` atomically via `paging_cmpxchg_guest_entry()` when `p_old != NULL`, or reading `ol1e = *pl1e` and writing `nl1e` under `page_lock` when `p_old == NULL`).
- `pv_ro_page_fault` (`ro-page-fault.c:360-371`): reads `pte = guest_get_eff_kern_l1e(addr)` once; concurrent guest modification of the mapping at `addr` before emulation is re-validated in `ptwr_do_page_fault()` (`get_page_from_mfn` + `page_lock` + `PGT_l1_page_table` check) and `mmio_ro_do_page_fault()` (`dom_io` ownership check, dom0-only).
- Leads produced: `X43-0028-03` (for `bytes == 0` in `ptwr_emulated_insn_fetch`).

## d. Locking, RCU, teardown races, and use-after-free
- `ptwr_do_page_fault` (`ro-page-fault.c:277-293`): pins `page` with `get_page_from_mfn(l1e_get_mfn(pte), current->domain)`, acquires `page_lock(page)` (atomically verifies `PGT_validated` and non-zero `PGT_count_mask` and bumps type count at `mm.c:2058-2063`, blocking `_put_page_type` from dropping the last type ref at `mm.c:2880`), checks `PGT_l1_page_table` inside the lock, emulates, and unlocks before `put_page(page)`.
- Verified lock-order invariant (`mm.c:2008`, `asm/mm.h:394-397`): inside `page_lock(page)` (`PGT_l1_page_table`), `ptwr_emulated_update` never locks a second page and `put_page_from_l1e(ol1e/nl1e, d)` only calls `put_page_and_type` on `_PAGE_RW` (`PGT_writable_page`) entries, which cannot be `page` itself. Concurrent `ptwr_do_page_fault` / `do_mmu_update` locking a `PGT_writable_page` immediately unlocks it without taking other locks.
- `mmio_ro_do_page_fault` (`ro-page-fault.c:322-331`): checks `dom_io` ownership under a temporary `page_get_owner_and_reference()` / `put_page()`; `dom_io` ownership is static, and function is restricted to `is_hardware_domain(currd)`.
- Leads produced: none.

## e. Reference counts on every success and error path
- `ptwr_emulated_update` (`ro-page-fault.c:137-213`):
  - non-present `nl1e` failing `pv_l1tf_check_l1e` (line 139): returns `X86EMUL_RETRY` with no ref taken.
  - `get_page_from_l1e` error (line 146 non-PAE): returns `X86EMUL_UNHANDLEABLE` with no ref taken.
  - `get_page_from_l1e` PAE fixup (lines 147-163): `get_page_from_l1e` failed (0 refs taken), `_PAGE_PRESENT` cleared, `p_old` is NULL, `put_page_from_l1e(ol1e, d)` drops old PTE ref at line 211.
  - `get_page_from_l1e` returning `0` or `_PAGE_RW ... _PAGE_RW | PAGE_CACHE_ATTRS` (lines 165-171): holds ref on RAM `nl1e` (0 refs on IOMEM `nl1e`, matching `is_iomem_page()` early return in `put_page_from_l1e()` at `mm.c:1200`).
  - cmpxchg failure (lines 192-197): calls `unmap_domain_page(pl1e)` and `put_page_from_l1e(nl1e, d)` before returning `X86EMUL_CMPXCHG_FAILED`.
  - success (lines 208-213): calls `unmap_domain_page(pl1e)` and `put_page_from_l1e(ol1e, d)`.
- `ptwr_do_page_fault` (`ro-page-fault.c:277-294`): `get_page_from_mfn()` paired with `put_page(page)` at line 292 on both locked and unlocked paths; `page_lock()` paired with `page_unlock()` at line 289.
- `mmio_ro_do_page_fault` (`ro-page-fault.c:325-328`): `page_get_owner_and_reference()` paired with `if (owner) put_page(page)`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `ptwr_emulated_update` (`ro-page-fault.c:85-213`): all early error returns occur before `*pl1e` is modified; on cmpxchg failure `*pl1e` is unchanged and `*p_old` receives the actual entry bits for guest CMPXCHG semantics.
- Multi-write instructions emulated through `ptwr_emulate_ops` (e.g., `ENTER` with up to 31 pushes): each individual store is validated and refcount-balanced independently before committing.
- `ptwr_emulated_insn_fetch` (`ro-page-fault.c:54`) with `bytes == 0`: allows near `CALL` (`0xe8`/`0xff /2`) with a non-canonical target to commit its stack write to the L1 PTE and update `regs->rip` to the non-canonical address before `iretq` faults `#GP` (or injects `#DB` if `EFLAGS.TF` is set). **Lead: `X43-0028-03`**.

## g. Hypercall continuations, preemption, and unbounded work
- Entry is `#PF` (`do_page_fault` -> `fixup_page_fault` -> `pv_ro_page_fault`), not a hypercall; `ro-page-fault.c` has no loops.
- Checked `x86_emulate` multi-step work under `ptwr_emulate_ops`: `.rep_stos` / `.rep_movs` are NULL, so `REP STOS`/`REP MOVS` execute one iteration per `#PF` (`x86_emulate.c:2221`); `ENTER` is capped at `imm2 & 31` (`x86_emulate.c:2337`); scatter/gather checks `local_events_need_delivery()`.
- `pv_ro_page_fault` (lines 384-403): non-`#PF` emulation exceptions return `EXCRET_fault_fixed` without advancing `rip`, allowing retry, but `do_page_fault` runs with IRQs enabled and returns through `test_all_events` (preemptible).
- `ptwr_emulated_update` (line 139): `pv_l1tf_check_l1e(d, nl1e)` calls `domain_crash(d)` under `!CONFIG_SHADOW_PAGING` and returns `X86EMUL_RETRY`; because `d == current->domain`, the domain is descheduled on exit with no retry loop.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- `ptwr_emulated_update` lines 128-132: all five `ASSERT()` conditions (`_PAGE_PRESENT && !_PAGE_RW`, `mfn_valid`, `PGT_l1_page_table`, `PGT_count_mask != 0`, `page_get_owner == d`) are enforced before the call by `pv_ro_page_fault:363`, `ptwr_do_page_fault:277,281,283`, and `page_lock_unsafe` (`mm.c:2060`).
- `ptwr_emulated_update` line 169 (`ASSERT(!(ret & ~(_PAGE_RW | PAGE_CACHE_ATTRS)))`): guaranteed by `get_page_from_l1e()` (`mm.c:880,952,965,969`).
- `ptwr_emulated_update` lines 202-203 (`if ( !UPDATE_ENTRY(...) ) BUG();`): `update_intpte()` (`pv/mm.h:69-99`) always returns `true`; in debug builds (`PTE_UPDATE_WITH_CMPXCHG`), `pv/mm.h:93` `BUG_ON` cannot fire while `page_lock(page)` is held.
- `pv_l1tf_check_l1e()` (`shadow.h:212`, called at line 139): calls `domain_crash(d)` on the faulting domain itself when `!CONFIG_SHADOW_PAGING` (intentional L1TF defense).
- Checked `x86emul_get_fpu()` (`x86_emulate.c:351`) and `far_call` (`x86_emulate.c:2047`): NULL `.get_fpu` and `.read_segment` in `ptwr_emulate_ops` return `X86EMUL_UNHANDLEABLE` before hitting any `ASSERT`/`BUG`.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- `ro-page-fault.c` does not copy any C structures directly to guest memory.
- `ptwr_emulated_write` (line 220) zero-initializes `intpte_t val = 0;`; `ptwr_emulated_cmpxchg` (line 238) zero-initializes `intpte_t old = 0, new = 0;` and copies only `bytes` back to `p_old` (line 253).
- `pv_ro_page_fault` (lines 347-352) zero-initializes all remaining fields of `struct x86_emulate_ctxt ctxt`.
- Leads produced: none.

## j. 32-bit compat translation, PV vs HVM/PVH differences, and other vCPUs
- `CONFIG_PV32` is disabled in Qubes (`# CONFIG_PV32 is not set` in `r43/xen/.config` and `r44/xen/.config`), so `is_pv_32bit_domain(d)` is compile-time `false`, compiling out the PV32 PAE fixup at `ro-page-fault.c:147-163` (**Lead: `X43-0028-01`**, active when `CONFIG_PV32=y`).
- PV64 guests (HVM stub domains under Qubes defaults) can load a 32-bit or 16-bit compatibility code segment (e.g., `FLAT_USER_CS32` via `lretq` or `HYPERVISOR_iret` with `cs & 3 != 3`) while `TF_kernel_mode` remains set; `pv_ro_page_fault()` (`ro-page-fault.c:346-352`) ignores `regs->cs` and hardcodes `addr_size = 64, sp_size = 64, lma = true` (**Lead: `X43-0028-02`**).
- HVM and PVH guests do not reach `pv_ro_page_fault()`.
- Concurrent vCPU page-table updates and code modifications were checked under classes c and d (`page_lock(page)` serializes PTE updates; `pv_emul_is_mem_write` and `get_page_from_l1e` guard instruction races).
- Leads produced: `X43-0028-01`, `X43-0028-02`.

## k. XSM and privilege checks (stub domains and driver domains)
- `mmio_ro_do_page_fault()` (`ro-page-fault.c:316-340`, including Qubes patch `0301` lines 336-339) is gated by `is_hardware_domain(currd)` at both `traps.c:1574` and `ro-page-fault.c:366`. Under Qubes defaults, only trusted dom0 is the hardware domain; neither PV64 stub domains nor non-dom0 driver domains (`sys-net`, `sys-usb`) can reach it.
- `ptwr_do_page_fault()` (`ro-page-fault.c:277`) pins `page` against `current->domain`, and `ptwr_emulated_update()` (`ro-page-fault.c:144`) passes `(nl1e, d, d)` to `get_page_from_l1e()`, preventing foreign-domain page mappings (`mm.c:981` refuses foreign pages when `pg_owner == l1e_owner`) and checking `iomem_access_permitted(d, mfn, mfn)` for MMIO.
- Checked `scope.tsv` reachability note (`PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64`): matches the 8 `pv_ro_page_fault`/`ptwr_*`/`pv_emul_is_mem_write` functions (a PV64 stub domain can self-enable `VMASST_TYPE_writable_pagetables` via `HYPERVISOR_vm_assist`), whereas `mmio_ro_do_page_fault` is dom0-only (`is_hardware_domain`).
- Leads produced: none.

## l. Chunk XSA history (XSA-273 and XSA-551)
- **XSA-273** (`06e8b622d3f3` + `3ac0b20bc3` / `2de083a118`, L1TF PV PTE checks): checked the exact fix site at `ro-page-fault.c:137-173`. The fix is **incomplete**: `pv_l1tf_check_l1e(d, nl1e)` only runs when `_PAGE_PRESENT` is initially clear (line 137), whereas the PV32 PAE upper-half fixup branch at lines 146-163 strips `_PAGE_PRESENT` via `l1e_remove_flags(nl1e, _PAGE_PRESENT)` after `get_page_from_l1e()` fails and writes the resulting non-present PTE directly into `*pl1e` at line 202 without calling `pv_l1tf_check_l1e(d, nl1e)`. **Lead: `X43-0028-01`**.
- **XSA-551** (`CVE-2026-142568`, upstream `2bd1a40c2a34`, `stable-4.19` `43da705865`, PV emulation `addr_size` and `cpu_policy`): **not applied** in `r43` (Xen 4.19.6-9) or `r44` (Xen 4.22.0-1). In `ro-page-fault.c`, `ctxt.cpu_policy` is already initialized at line 357 (so the NULL `cpu_policy` host crash from `emul-priv-op.c:pv_emulate_sw_interrupt` does not occur here), but `pv_ro_page_fault()` (`ro-page-fault.c:346-352`) still lacks the `pv_emul_read_descriptor(regs->cs, ...)` validation and compat-mode `addr_size`/`sp_size` computation. Furthermore, even with `xsa551.patch`, `ptwr_emulated_insn_fetch`/`read`/`write`/`cmpxchg` ignore segment bases/limits and `sp_size` is taken from `CS` rather than `SS`. **Lead: `X43-0028-02`**.
