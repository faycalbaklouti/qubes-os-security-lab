# Bug-Class Checklist: X44-0089

Chunk: `xen/arch/x86/pv/ro-page-fault.c:1-490`, `xen/arch/x86/pv/traps.c:1-222` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main`).

## a. Sizes, counts, and indices from a guest
- `ro-page-fault.c:223` (`ptwr_emulated_write`): rejects `bytes > 8`, non-power-of-two, and `bytes == 0`; `bytes` restricted to `{1, 2, 4, 8}`.
- `ro-page-fault.c:242` (`ptwr_emulated_cmpxchg`): checks `bytes > 8 || (bytes & (bytes - 1))` without `!bytes`; checked all `ops->cmpxchg` callers in `x86_emulate/` (`x86_emulate.c:1028,5201,8323`, `0fc7.c:172`), none passes `bytes == 0`.
- `ro-page-fault.c:86-87,100-121` (`ptwr_emulated_update`): enforces same-page and natural alignment (`addr & (bytes - 1)`). For `bytes` in `{1, 2, 4}` on `uint64_t intpte_t`, `bytes * 8` is in `{8, 16, 32}` and `offset` is at most `(8 - bytes) * 8`, so shifts stay within 64 bits.
- `ro-page-fault.c:323,331,336` (`mmcfg_intercept_write`): enforces `bytes` in `{1, 2, 4}`, alignment, `offset == cr2`, and `offset &= 0xfff`. Casts `p_data` to `uint32_t *`; `.get_fpu` and `.read_segment` are `NULL`, so all reachable `ops->write` callers pass an 8-byte `unsigned long *`.
- `ro-page-fault.c:352,360` (`mmio_ro_emulated_write`): enforces non-zero power-of-two `bytes`, alignment, `offset == cr2`, and `bytes <= 8` (`MMIO_RO_SUBPAGE_GRAN == 8`).
- `traps.c:31,38-39,52` (`pv_inject_event`): `vector` is `uint8_t` indexing 256-entry `trap_ctxt` (`pv/domain.c:353`); all `X86_ET_HW_EXC` callers pass `vector < 32`, avoiding shift UB in `1u << vector`. `vector_name()` (`arch/x86/traps.c:1080`) bounds-checks `vec < ARRAY_SIZE(names)`.
- Leads: none.

## b. Guest-controlled array indices without nospec
- `traps.c:52` (`pv_inject_event`): `trap_ctxt[vector]` is indexed by `uint8_t` (`0..255`) into an array of `X86_IDT_VECTORS` (256) entries, so every index is in bounds.
- `ro-page-fault.c:282` (`ptwr_do_page_fault`): `page_lock()` wraps `page_lock_unsafe()` in `lock_evaluate_nospec()` (`asm/mm.h:399`).
- `ro-page-fault.c:42,55,104`: guest reads route through `copy_from_guest_ll()` with `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`).
- Leads: none.

## c. Double fetch and guest memory copy
- `ro-page-fault.c:41-42` (`ptwr_emulated_read`): checks `__addr_ok(addr)` before `__copy_from_guest_pv()`; sequential `rep movsb` cannot cross from guest VA into Xen VA without faulting on non-canonical space.
- `ro-page-fault.c:55` (`ptwr_emulated_insn_fetch`): calls `copy_from_guest_pv()` (`access_ok()`-checked). For `bytes == 0` branch target validation (`call` `0xe8`/`0xff /2`), returns `X86EMUL_OKAY` even on non-canonical targets; `iret_to_guest` (`entry.S:275,962`) traps `#GP` back to the guest.
- `ro-page-fault.c:104` (`ptwr_emulated_update`): sub-word merge reads `full` via `copy_from_guest_pv()`; concurrent guest modification of VA `addr` cannot bypass safety because the merged `nl1e` is validated by `pv_l1tf_check_l1e()` / `get_page_from_l1e()`, cmpxchg compares against `*pl1e`, and plain write reads `ol1e = *pl1e` under `page_lock()`.
- `ro-page-fault.c:433` (`pv_ro_page_fault`): `guest_get_eff_kern_l1e()` checks `__addr_ok(linear)` before `get_unsafe()`.
- Leads: none.

## d. Locking, RCU, teardown races, and UAF
- `ro-page-fault.c:282-291` (`ptwr_do_page_fault`): pins `page` via `get_page_from_mfn()` and holds `page_lock(page)` across `PGT_l1_page_table` check and `x86_emulate()`. Nested `#PF` during `copy_from_guest_pv()` occurs in Xen mode (`!guest_kernel_mode()`), skipping `pv_ro_page_fault()` (`arch/x86/traps.c:1707`) and resolving via `extable_fixup()`, preventing reentrant `page_lock()`.
- `ro-page-fault.c:332` (`mmcfg_intercept_write`): `pci_conf_write_intercept()` takes `pcidevs_lock()` (`arch/x86/pci.c:94`).
- `ro-page-fault.c:363` (`mmio_ro_emulated_write`): `subpage_ro_ranges` is populated only before `SYS_STATE_smp_boot` (`arch/x86/mm.c:5082`).
- `traps.c:170-182,196-212` (`nmi_softirq`, `pv_raise_nmi`): `cmpxchgptr(v_ptr, NULL, v)` in `pv_raise_nmi:200` returns `-EBUSY` if `nmi_softirq` has not yet cleared `*v_ptr = NULL`, preventing an NMI from raising `NMI_SOFTIRQ` and having `*v_ptr` clobbered to `NULL`. Target `hardware_domain->vcpu[0]` is never torn down while running.
- Leads: none.

## e. Reference counts
- `ro-page-fault.c:278-293` (`ptwr_do_page_fault`): `get_page_from_mfn()` is paired with `put_page()` on every path; `page_lock()` is paired with `page_unlock()`.
- `ro-page-fault.c:145-212` (`ptwr_emulated_update`): `get_page_from_l1e()` ref is released via `put_page_from_l1e(nl1e, d)` on `cmpxchg` failure (line 196) or replaced via `put_page_from_l1e(ol1e, d)` on success (line 212). `map_domain_page(mfn)` is paired with `unmap_domain_page(pl1e)` at lines 195 and 209.
- `ro-page-fault.c:398-401` (`mmio_ro_do_page_fault`): `page_get_owner_and_reference()` immediately pairs with `put_page()` when `owner != NULL`.
- Leads: none.

## f. Error paths leaving state half-updated
- `traps.c:157-166` (`set_guest_nmi_trapbounce`) and `traps.c:142-151` (`set_guest_machinecheck_trapbounce`): `pv_inject_hw_exception()` sets `tb->flags = TBF_EXCEPTION | TBF_INTERRUPT` when `TI_GET_IF(ti)` is set; clearing only `TBF_EXCEPTION` (`tb->flags &= ~TBF_EXCEPTION`) leaves `TBF_INTERRUPT` set when returning `false` (`null_trap_bounce`), skipping `create_bounce_frame()` cleanup.
- `traps.c:200-208` (`pv_raise_nmi`): rolls back `*v_ptr = NULL` when `v->arch.nmi_pending` was already set.
- `ro-page-fault.c:193-198` (`ptwr_emulated_update`): cleans up mapping and `nl1e` ref on `cmpxchg` failure.
- Leads: `X44-0089-01`.

## g. Hypercall continuations and preemption
- Neither file implements hypercall continuations or guest-controlled loops; each `#PF` emulates one instruction and returns `EXCRET_fault_fixed` or `0`.
- Leads: none.

## h. ASSERT-only checks, BUG, BUG_ON, domain_crash, and panic paths
- `traps.c:163` (`set_guest_nmi_trapbounce`) and `traps.c:148` (`set_guest_machinecheck_trapbounce`): stale `TBF_INTERRUPT` in `curr->arch.pv.trap_bounce.flags` reaches `ASSERT(!curr->arch.pv.trap_bounce.flags)` at `xen/arch/x86/pv/emul-priv-op.c:1411` on any subsequent emulated privileged instruction returning `X86EMUL_OKAY` (crashes debug builds; compiled out in Qubes release builds).
- `ro-page-fault.c:129-133` (`ptwr_emulated_update`): `ASSERT` invariants are established by `pv_ro_page_fault:436` and `ptwr_do_page_fault:278-284`.
- `ro-page-fault.c:203-204` (`ptwr_emulated_update`): `BUG()` if `UPDATE_ENTRY` returns false; `update_intpte()` (`pv/mm.h:72-98`) always returns `true`.
- `ro-page-fault.c:140` (`ptwr_emulated_update`): `pv_l1tf_check_l1e()` calls `domain_crash(d)` (offending PV guest only, intentional L1TF mitigation when `CONFIG_SHADOW_PAGING` is off).
- `traps.c:35-49` (`pv_inject_event`): `ASSERT` checks on `vector`/`type`/`error_code` hold for all callers (`domain.h:732-777`, `emul-priv-op.c:1424`, `emul-gate-op.c:210,252`, `ro-page-fault.c:459`).
- `traps.c:174` (`nmi_softirq`): `BUG_ON(*v_ptr == NULL)` protected by `cmpxchgptr` in `pv_raise_nmi:200`.
- Leads: `X44-0089-01`.

## i. Uninitialised data copied to a guest
- `ro-page-fault.c:221,239,349,420`: local buffers (`val`, `old`, `new`, `data`, `ctxt`) are zero-initialized; no uninitialized stack bytes are returned to guest memory or registers.
- `traps.c:25-136`: `pv_inject_event` and `pv_inject_callback` write only internal `trap_bounce` fields later consumed by `create_bounce_frame()`.
- Leads: none.

## j. 32-bit compat, PV/HVM/PVH differences, and other vCPUs
- `CONFIG_PV32` is disabled in `r44` `xen/.config`; the PAE upper-half fixup at `ro-page-fault.c:148-164` is dead code.
- `ro-page-fault.c:419-425` (`pv_ro_page_fault`): hardcodes `addr_size = 64` for PV64 domains without inspecting `regs->cs` descriptor `L`/`DB` bits (covered by upstream XSA-551; see class `l`).
- `ro-page-fault.c:34,217,235` (`ptwr_emulated_{read,write,cmpxchg}`): ignore `seg` base for `%fs`/`%gs`, remaining confined to the faulting PV guest's VA space and validated L1 page.
- `traps.c:101-136` (`pv_inject_callback`): PV64 FRED-only path (`opt_fred` defaults on AMD non-shim hosts, off on Intel).
- Leads: none.

## k. XSM and privilege checks
- `ro-page-fault.c:439` (`pv_ro_page_fault`) and `arch/x86/traps.c:1719`: `mmio_ro_do_page_fault`, `mmcfg_intercept_write`, and `mmio_ro_emulated_write` are gated on `is_hardware_domain(currd)` (dom0 only). `mmcfg_intercept_write:332` also invokes `pci_conf_write_intercept()` -> `xsm_pci_config_permission()`.
- `ro-page-fault.c:278` (`ptwr_do_page_fault`) and `145` (`ptwr_emulated_update`): enforce `current->domain` ownership via `get_page_from_mfn()` and `get_page_from_l1e()`.
- Leads: none.

## l. Chunk XSA history
- `XSA-273` (`06e8b622d3f3`, `ro-page-fault.c:138-142`): `pv_l1tf_check_l1e()` guards non-present PTE writes in `ptwr_emulated_update()`. The PV32 PAE fixup at line 163 zaps `_PAGE_PRESENT` after `get_page_from_l1e()` fails without re-running `pv_l1tf_check_l1e()`, but `CONFIG_PV32` is disabled in Qubes builds.
- `XSA-551` (`CVE-2026-142568`, `ro-page-fault.c:419-430`): `r44` (and `r43`) already set `ctxt.cpu_policy = currd->arch.cpu_policy` at line 430 (so the NULL `cpu_policy` crash does not occur here), but the upstream XSA-551 patch adding `pv_emul_read_descriptor(regs->cs, ...)` and CS-based `addr_size` setup is not yet applied in `r44` or `r43` (guest-only emulation inaccuracy in `ro-page-fault.c`, no host impact).
- `XSA-446` (`a48bb129f1b9`, `traps.c:184-190`): `entry_int80`/`entry_int82` gate setup moved out of `pv_trap_init()` into static interrupt-gate IDT entries; `pv_trap_init()` only registers `NMI_SOFTIRQ`.
- Leads: none.
