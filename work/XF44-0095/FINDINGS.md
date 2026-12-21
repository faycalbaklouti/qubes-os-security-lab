# Findings: X44-0095 (`xen/common/compat/grant_table.c:1-358`, r44)

## LEAD X44-0095-01 | xen/common/compat/grant_table.c:198 | XLAT_gnttab_setup_table_HNDL_frame_list writes error status to `(_s_)->status` after `(_d_)->status` is already copied, returning `GNTST_okay` on frame truncation or copy fault

### Path from attacker to line
1. Unprivileged HVM or PVH guest vCPU in 32-bit, 16-bit, or real mode (`hvm_guest_x86_mode(curr) != X86_MODE_64BIT`, CPL 0 or real mode) executes `VMCALL`/`VMMCALL` for `__HYPERVISOR_grant_table_op` (20) (or invokes it inside `compat_multicall`).
2. `xen/arch/x86/hvm/hypercall.c:174-176` (`hvm_hypercall()`) sets `curr->hcall_compat = true` and invokes `call_handlers_hvm32()` (or `hvm/hypercall.c:213`, `hvm_do_multicall_call()`).
3. Generated `call_handlers_hvm32` (`xen/include/hypercall-defs.c:253`) calls `hvm_grant_table_op(cmd, uop, count)`.
4. `xen/arch/x86/hvm/hypercall.c:41-64` (`hvm_grant_table_op()`): `cmd == GNTTABOP_setup_table` (2) passes the allowlist (line 47), and since `current->hcall_compat` is `true`, line 63 calls `compat_grant_table_op(cmd, uop, count)`.
5. `xen/common/compat/grant_table.c:105` (`CASE(setup_table)`): `guest_handle_okay(h, 1)` succeeds (`paging_mode_external(current->domain)` is `true`).
6. `xen/common/compat/grant_table.c:164-184`: `count == 1`, `__copy_from_guest(&cmp.setup, uop, 1)` reads the guest's `struct compat_gnttab_setup_table`, `compat_handle_okay()` passes, `XLAT_gnttab_setup_table(nat.setup, &cmp.setup)` translates into `COMPAT_ARG_XLAT_VIRT_BASE`, and `gnttab_setup_table()` fills `nat.setup->frame_list.p[0..nr_frames-1]` and sets `nat.setup->status = GNTST_okay`, returning `rc = 0`.
7. `xen/common/compat/grant_table.c:188-215`: `XLAT_gnttab_setup_table(&cmp.setup, nat.setup)` expands and runs `XLAT_gnttab_setup_table_HNDL_frame_list(&cmp.setup, nat.setup)` (lines 195-207), then `__copy_to_guest(uop, &cmp.setup, 1)` copies `cmp.setup` back to the guest.

### What the attacker controls and what goes wrong
The guest controls `cmp.setup.dom` (`DOMID_SELF`), `cmp.setup.nr_frames` (`1..min(max_grant_frames, 1021)`), `cmp.setup.frame_list` (32-bit guest linear pointer), and whether its grant table frames are mapped in p2m (unmapped grant frames yield `INVALID_M2P_ENTRY` = `~0UL` from `mfn_to_gfn()`, or a frame mapped via `XENMEM_add_to_physmap` at a GFN `>= 0x100000000ULL` exceeds 32 bits).

In `xen/common/compat/grant_table.c:186-216`:
```c
            if ( rc == 0 )
            {
#define XLAT_gnttab_setup_table_HNDL_frame_list(_d_, _s_) \
                do \
                { \
                    if ( (_s_)->status == GNTST_okay ) \
                    { \
                        for ( i = 0; i < (_s_)->nr_frames; ++i ) \
                        { \
                            compat_pfn_t frame = (_s_)->frame_list.p[i]; \
                            if ( frame != (_s_)->frame_list.p[i] ) \
                            { \
                                (_s_)->status = GNTST_address_too_big; \
                                break; \
                            } \
                            if ( __copy_to_compat_offset((_d_)->frame_list, \
                                                         i, &frame, 1) ) \
                            { \
                                (_s_)->status = GNTST_bad_virt_addr; \
                                break; \
                            } \
                        } \
                    } \
                } while (0)
                XLAT_gnttab_setup_table(&cmp.setup, nat.setup);
#undef XLAT_gnttab_setup_table_HNDL_frame_list
                if ( unlikely(__copy_to_guest(uop, &cmp.setup, 1)) )
                    rc = -EFAULT;
                else
                    i = 1;
            }
```

From `xen/tools/compat-xlat-header.py` applied to `r44`'s `xen/include/public/grant_table.h` and `xen/include/xlat.lst`, `XLAT_gnttab_setup_table(_d_, _s_)` expands to:
```c
#define XLAT_gnttab_setup_table(_d_, _s_) do { \
    (_d_)->dom = (_s_)->dom; \
    (_d_)->nr_frames = (_s_)->nr_frames; \
    (_d_)->status = (_s_)->status; \
    XLAT_gnttab_setup_table_HNDL_frame_list(_d_, _s_); \
} while (0)
```

Because `struct gnttab_setup_table` declares `status` before `frame_list`, `XLAT_gnttab_setup_table(&cmp.setup, nat.setup)` copies `(&cmp.setup)->status = (nat.setup)->status` (`GNTST_okay` = `0`) **before** expanding `XLAT_gnttab_setup_table_HNDL_frame_list(&cmp.setup, nat.setup)`. Inside `XLAT_gnttab_setup_table_HNDL_frame_list`:
- Line 198 assigns `(_s_)->status = GNTST_address_too_big;` (writing to `nat.setup->status`, not `(_d_)->status` / `cmp.setup.status`) and breaks out of the loop.
- Line 204 assigns `(_s_)->status = GNTST_bad_virt_addr;` (again writing to `nat.setup->status`, not `(_d_)->status` / `cmp.setup.status`) and breaks out of the loop.
- `nat.setup->status` is never read again. Line 212 copies `&cmp.setup` (whose `status` is still `GNTST_okay`) back to the guest and returns `rc = 0`.

Consequences:
- **Silent error suppression (`shown`)**: Both `GNTST_address_too_big` (when any frame number does not fit in 32-bit `compat_pfn_t`, including unmapped HVM/PVH grant frames returning `INVALID_M2P_ENTRY` or GFNs `>= 4 GiB`) and `GNTST_bad_virt_addr` (when `__copy_to_compat_offset` faults on an unmapped or read-only `frame_list` address) are lost; Xen returns `rc == 0` and `cmp.setup.status == GNTST_okay` while stopping the loop at index `i`, leaving `frame_list[i..nr_frames-1]` unwritten (stale/uninitialized guest memory).
- **Threat-model impact note (`shown`)**: This is an ABI/functional correctness bug that misleads the calling 32-bit guest itself (as commit `1043dfb165` described: *"we may misguide the guest into writing grant entries into a page that it actually uses for other purposes"*). It does not corrupt Xen memory, leak another domain's data, gain privilege, or crash the host under the Qubes threat model (so it is a non-security functional bug, not a guest-to-Xen breakout).

### Preconditions under Qubes defaults
- Domain type: any HVM or PVH guest issuing `GNTTABOP_setup_table` in 32-bit/16-bit/real mode (all Qubes AppVMs default to PVH; HVM qubes and PCI driver domains run HVM).
- Config: `CONFIG_COMPAT=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_HVM=y` (all enabled in Qubes `xen/.config`).
- XSM: dummy policy (`CONFIG_XSM` is off); `xsm_grant_setup(XSM_TARGET, curr->domain, d)` permits any guest calling with `dom = DOMID_SELF`.
- Could not establish: none; all macro expansions, struct layouts, and callers were verified directly from `r44` sources.

### Decisive observation for a lab test
Run an HVM or PVH 32-bit guest (or a 64-bit HVM/PVH guest temporarily entering 32-bit compatibility mode) that invokes `HYPERVISOR_grant_table_op(GNTTABOP_setup_table, &op, 1)` with `op.dom = DOMID_SELF`, `op.nr_frames = 1`, and either (a) `op.frame_list` pointing to an unmapped/read-only guest virtual address, or (b) `op.frame_list` initialized to a sentinel value (`0xdeadbeef`) when the grant frame has a `>= 4 GiB` GFN (or unmapped `INVALID_M2P_ENTRY` in p2m). Observe:
- Before fix: hypercall returns `rc = 0`, `op.status == GNTST_okay` (`0`), and in case (b) `frame_list[0]` still contains the untouched sentinel `0xdeadbeef` (neither written nor rejected).
- After fixing lines 198 and 204 to write `(_d_)->status` (or copying `status` after the loop): hypercall returns `rc = 0` with `op.status == GNTST_bad_virt_addr` (`-5`) in case (a) and `op.status == GNTST_address_too_big` (`-11`) in case (b).

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, QubesOS/xen `dev-qubes`):
  - `git blame -L 185,218 xen/common/compat/grant_table.c` shows line 198 (`(_s_)->status = GNTST_address_too_big;`) was introduced by commit `1043dfb165c` (Jan Beulich, 2022-12-05) and line 204 (`(_s_)->status = GNTST_bad_virt_addr;`) by commit `519b2f205a6` (Jan Beulich, 2012-12-06; `break;` added by `5488cc3a4d7`, 2022-12-02). Lines 188-216 are unchanged at HEAD (`119f9b8f47`); **not fixed upstream**.
- `xsa-history.tsv`: `xen/common/compat/grant_table.c` lists only `XSA-24` (`3376d387cd50`) and `XSA-226` (`ca617570542e`); neither relates to `XLAT_gnttab_setup_table_HNDL_frame_list`.
- Tracker and queue (`/srv/qubes-lab/tracker/`, `JUDGE-QUEUE/`): `grep -rnE "GNTST_address_too_big|XLAT_gnttab_setup_table|compat_grant_table_op"` found no prior advisory, issue, PR, or lead for this defect (`EXP-U67/covered-clean.md:83` marked `compat_grant_table_op` clean without noticing the `(_s_)->status` dead store).

### Comparison with `r43`
- `diff -u trees/r43/xen/common/compat/grant_table.c trees/r44/xen/common/compat/grant_table.c` differs only in commit `a0094dc136` (MISRA C Rule 13.6 refactor of `CASE(name)` at lines 78-89). Lines 185-213 of `r43` are **byte-for-byte identical** to lines 188-216 of `r44`. `r43` (Qubes OS 4.3, Xen 4.19.6) has the exact same bug.

### Variants checked
- `xenidx.py similar r44:xen/common/compat/grant_table.c:compat_grant_table_op -k 20`: top hits are native `do_grant_table_op` (`grant_table.c:3703`), `hvm_grant_table_op` (`hvm/hypercall.c:41`), and native `gnttab_*` helpers (`gnttab_setup_table`, `gnttab_copy`, `gnttab_get_status_frames`, etc.), none of which use `XLAT_*_HNDL_*` reverse translation.
- `xenidx.py query --tree r44 "compat translation XLAT macro sets error status on source struct instead of destination struct copied to guest" -k 15`: checked `xen/common/compat/xlat.c` (`xlat_start_info`, `xlat_vcpu_runstate_info`: in-place field narrowing, no status fields), `xen/common/compat/memory.c` (`compat_memory_op`: `XLAT_memory_reservation_HNDL_extent_start` translates input only and updates local `split`/`end_extent`; `XLAT_mem_acquire_resource_HNDL_frame_list` translates input only and copies outputs outside `XLAT_*`), and `xen/arch/x86/x86_64/cpu_idle.c` (`copy_from_compat_state`, `compat_set_cx_pminfo`: returns `-EFAULT` directly from `_HNDL_` macros).
- Direct grep of all `#define XLAT_.*_HNDL_` macros across the entire `r44/xen/` tree (checked `hvm.c`, `dm.c`, `x86_64/compat/mm.c`, `cpufreq.c`, `cpu_idle.c`, `pv/shim.c`, `compat/memory.c`, `compat/grant_table.c`, `argo.c`, `sched/compat.c`):
  - `xen/common/compat/grant_table.c:188-211` is the **only** `XLAT_*_HNDL_*` macro in Xen that mutates `(_s_)->status`.
  - Notably, `xen/arch/x86/pv/shim.c:780-802` avoids this exact bug by copying `frame_list` and setting `nat.status = GNTST_bad_virt_addr;` **before** invoking `XLAT_gnttab_setup_table(&cmp, &nat)`.
  - Historical note: commit `519b2f205a6` originally wrote the same `(_s_)->status = GNTST_bad_virt_addr;` bug in `GNTTABOP_get_status_frames` too, which was incidentally eliminated when commit `432ffda15f` removed reverse `XLAT_gnttab_get_status_frames` translation.

### Optional features, modes, and parameters
- `CONFIG_COMPAT=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_HVM=y`: enabled by Qubes `qubes-vmm-xen/config` (`xen/.config`); fixed at hypervisor build time (guest cannot change).
- Guest virtualization mode (`pvh` / `hvm`): Qubes defaults to `pvh` for AppVMs (`qubes-core-admin/qubes/vm/qubesvm.py:268`) and `hvm` for PCI driver domains / HVM qubes (`qubesvm.py:187-192,263`, `templates/libvirt/xen.xml:38-55`); guest cannot change domain type, but both HVM and PVH reach `hvm_grant_table_op()`.
- Guest 32-bit/16-bit/real execution mode (`hvm_guest_x86_mode(curr) != X86_MODE_64BIT`): any HVM or PVH guest kernel controls its own GDT/CS/CR0/EFER and can switch a vCPU into 32-bit compatibility or protected mode at will.
- `gnttab_max_frames`: Qubes sets `gnttab_max_frames=2048` on Xen command line (`qubes-vmm-xen/xen.spec.in:773,783`; default 64 in `grant_table.c:108`); guest cannot change it, and `nr_frames = 1` suffices to trigger.

### Ratings
- `defect: high` — Unambiguous code bug: `XLAT_gnttab_setup_table(&cmp.setup, nat.setup)` copies `(_d_)->status = (_s_)->status` before executing `XLAT_gnttab_setup_table_HNDL_frame_list`, where lines 198 and 204 write error codes to dead source `(_s_)->status` instead of `(_d_)->status`, silently reporting `GNTST_okay` to 32-bit callers on both error paths.
- `trigger under Qubes defaults: high` — Any default PVH AppVM or HVM qube/driver domain can invoke `GNTTABOP_setup_table` in 32-bit mode and deterministically trigger both dead-store error paths (note: impact is functional/ABI misreporting to the calling guest, not a guest-to-Xen security breakout).

---

## LEAD X44-0095-02 | xen/common/compat/grant_table.c:87 | Unchecked 64-bit handle arithmetic on 32-bit HVM/PVH grant-table handles crosses 4 GiB, reaching PAE `guest_l3_table_offset` OOB read (indices 4..51) and truncating `cnt_uop` on continuation

### Path from attacker to line
1. Unprivileged HVM or PVH guest kernel puts a vCPU into 32-bit PAE paging mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`, so `GUEST_PAGING_LEVELS == 3` and `hvm_guest_x86_mode(curr) == X86_MODE_32BIT`) or 32-bit IA-32e compatibility mode (`CS.L=0, CS.D=1`, 4-level paging), at CPL 0.
2. Guest invokes `__HYPERVISOR_grant_table_op` (20) via `VMCALL`/`VMMCALL` (or `compat_multicall`) with `ebx = GNTTABOP_copy` (5) (or `GNTTABOP_setup_table` (2)), `ecx = uop` near `4 GiB` (e.g., `0xfffffff0`), and `edx = count` (`1..0x7fffffff` for `GNTTABOP_copy`, or `nr_frames` up to `1021` with `frame_list` near `4 GiB` for `GNTTABOP_setup_table`).
3. `xen/arch/x86/hvm/hypercall.c:174-176` (`hvm_hypercall()`) disables `hvmemul_cache`, sets `curr->hcall_compat = true`, and calls `call_handlers_hvm32()` -> `hvm_grant_table_op()` (`hvm/hypercall.c:41-64`) -> `compat_grant_table_op()` (`xen/common/compat/grant_table.c:63`).
4. `xen/common/compat/grant_table.c:87` (`CASE(copy)` / `CASE(setup_table)`): `guest_handle_okay(h, count)` expands (`xen/arch/x86/include/asm/guest_access.h:41-43`) to `(paging_mode_external(current->domain) || array_access_ok(...))`, which short-circuits to `true` for all HVM/PVH domains without verifying that `(uint64_t)uop + count * sizeof(...) <= (1ULL << 32)`. Likewise `compat_handle_okay(cmp.setup.frame_list, cmp.setup.nr_frames)` at line 169 short-circuits to `true` (`xen/include/xen/compat.h:96-99`).
5. For `GNTTABOP_copy`, line 256 calls `__copy_from_guest_offset(&cmp.copy, uop, i, 1)` (`xen/include/xen/guest_access.h:148-155`), computing 64-bit `(unsigned long)uop + i * 24` without wrapping or checking `< 4 GiB`; for `GNTTABOP_setup_table`, line 201 calls `__copy_to_compat_offset((_d_)->frame_list, i, &frame, 1)` (`xen/include/xen/compat.h:101-106`), computing 64-bit `(unsigned long)(_d_)->frame_list.c + i * 4`.
6. Both enter `copy_from_user_hvm()` / `copy_to_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3453-3494`) -> `__hvm_copy()` (`hvm.c:3359,3401`, which also increments `addr += count` in 64-bit) -> `hvm_translate_get_page()` (`hvm.c:3258`) -> `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1632,1683`) -> `hap_gva_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:28-81`) -> `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:221-226`).
7. On preemption in `GNTTABOP_copy`, lines 287-288 compute 64-bit `cnt_uop = uop + i * 24` and line 343 passes `cnt_uop` to `hypercall_create_continuation(__HYPERVISOR_grant_table_op, "ihi", cmd, cnt_uop, count - i)` (`xen/arch/x86/hypercall.c:76-88`).

### What the attacker controls and what goes wrong
In `xen/common/compat/grant_table.c:81-90,253-295,339-345`:
```c
#define CASE(name)                                                  \
    case GNTTABOP_ ## name:                                         \
    {                                                               \
        XEN_GUEST_HANDLE_PARAM(gnttab_ ## name ## _compat_t) h =    \
            guest_handle_cast(uop, gnttab_ ## name ## _compat_t);   \
                                                                    \
        if ( unlikely(!guest_handle_okay(h, count)) )               \
            rc = -EFAULT;                                           \
    }                                                               \
        break
...
        case GNTTABOP_copy:
            for ( n = 0; n < COMPAT_ARG_XLAT_SIZE / sizeof(*nat.copy) && i < count && rc == 0; ++i, ++n )
            {
                if ( unlikely(__copy_from_guest_offset(&cmp.copy, uop, i, 1)) )
                    rc = -EFAULT;
                ...
            }
...
                copy = guest_handle_cast(uop, gnttab_copy_compat_t);
                guest_handle_add_offset(copy, i);
                cnt_uop = guest_handle_cast(copy, void);
...
    if ( rc > 0 )
    {
        ASSERT(i < count);
        ASSERT(!guest_handle_is_null(cnt_uop));
        rc = hypercall_create_continuation(__HYPERVISOR_grant_table_op,
                                           "ihi", cmd, cnt_uop, count - i);
    }
```

And in the downstream 3-level PAE walker (`xen/arch/x86/mm/hap/guest_walk.c:75-81`, `xen/arch/x86/mm/guest_walk.c:220-226`, `xen/arch/x86/include/asm/guest_pt.h:90,174`):
```c
    top_map = map_domain_page(top_mfn);
#if GUEST_PAGING_LEVELS == 3
    top_map += (cr3 & ~(PAGE_MASK | 31));
#endif
    walk_ok = guest_walk_tables(v, p2m, ga, &gw, *pfec,
                                top_gfn, top_mfn, top_map);
```
```c
    /* xen/arch/x86/mm/guest_walk.c:220-226 (PAE) */
    if ( !hvmemul_read_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e)) )
    {
        gw->l3e = ((guest_l3e_t *)top_map)[guest_l3_table_offset(va)];
        hvmemul_write_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e));
    }
```
```c
/* xen/arch/x86/include/asm/guest_pt.h:90,174 */
#define GUEST_L3_PAGETABLE_ENTRIES        4
#define guest_l3_table_offset(a) l3_table_offset(a) /* ((a) >> 30) & 511 */
```

Consequences:
1. **Host physical out-of-bounds read past `top_map` into `top_mfn + 1` in 32-bit PAE mode (`shown`, shared root cause with `XF44-0066-01` / `XF44-0020-01`)**: For HVM/PVH guests, `map_domain_page(top_mfn)` (`xen/arch/x86/domain_page.c:72-78`) returns Xen's direct map `mfn_to_virt(top_mfn)`. With `cr3 & 0xfe0 == 0xfe0` (last 32-byte PAE PDPT slot in the guest's CR3 page), any linear address `va >= 0x100000000UL` passed from `compat_grant_table_op()` makes `guest_l3_table_offset(va) = (va >> 30) & 511` evaluate to `>= 4`, reading `*(uint64_t *)(mfn_to_virt(top_mfn) + 0xfe0 + 8 * idx)` past the end of `top_mfn` into host physical page `top_mfn + 1`. Unlike `compat_poll` (`XF44-0020`, capped at 128 ports -> index `4` only), `compat_grant_table_op(GNTTABOP_copy)` accepts `count` up to `INT_MAX` (`0x7fffffff`), allowing `(unsigned long)uop + i * 24` to reach up to `0x0000000c_ffffffffUL` (~52 GiB) and index `guest_l3_table_offset(va)` across `4..51` (reading up to 384 bytes into `top_mfn + 1`, or reaching `top_mfn + 1` even when `cr3 & 0xfe0 < 0xfe0`).
   - **Host Xen `#PF` crash (`inferred`)**: if `top_mfn` borders an unmapped direct-map hole / end of host physical RAM, dereferencing `mfn_to_virt(top_mfn + 1)` triggers a Ring 0 page fault in Xen.
   - **Cross-domain / Xen memory information oracle (`inferred`)**: if `top_mfn + 1` belongs to Xen heap, dom0, or another qube, `guest_walk_tables_3_levels()` treats the OOB QWORD as a PAE PDPTE (checking `_PAGE_PRESENT` and `GUEST_L3_PAGETABLE_RSVD`, and when valid walking the guest's own L2/L1 tables at GFN `gw->l3e >> 12`), leaking bits of the adjacent host page via hypercall return status and accessed guest sentinel pages.
2. **Silent 32-bit truncation of `cnt_uop` on hypercall continuation (`shown`)**: In 32-bit IA-32e compatibility mode (4-level paging, where linear addresses `>= 4 GiB` are valid guest mappings), if `GNTTABOP_copy` advances `uop + i * 24 >= 0x100000000UL` and preempts, line 343 passes 64-bit `cnt_uop` to `hypercall_create_continuation()`, which writes `regs->rcx = cnt_uop` (`xen/arch/x86/hypercall.c:83`) or `mcs->call.args[1] = cnt_uop` (`hypercall.c:45`). On re-entry, `hvm_hypercall()` (`hvm/hypercall.c:175`) reads 32-bit `regs->ecx` (and `compat_multicall`'s `xlat_multicall_entry()` at `xen/common/compat/multicall.c:20` truncates `args[1]` to `uint32_t`), silently wrapping the resumed array pointer modulo `2^32`.

### Preconditions under Qubes defaults
- Domain type: any unprivileged HVM or PVH qube (default PVH AppVM, HVM qube, or HVM driver domain `sys-net`/`sys-usb`).
- Guest CPU mode: guest kernel switches a vCPU to 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`, with `CR3` at page offset `0xfe0` or lower for multi-GiB `i`) for consequence 1, or 32-bit compatibility mode (4-level paging) for consequence 2. Both are controlled purely by guest CPL 0 code.
- Config: `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_GRANT_TABLE=y` (all enabled in Qubes `xen/.config`).
- XSM: dummy policy (`CONFIG_XSM` is off); `GNTTABOP_copy` and `GNTTABOP_setup_table` are permitted for every guest.
- Could not establish: whether host E820 layout on a given physical machine leaves a guest-allocatable `top_mfn` adjacent to an unmapped direct-map boundary (affects host crash vs mapped-page OOB read).

### Decisive observation for a lab test
1. **Consequence 1 (PAE OOB read)**: In an HVM or PVH guest with a vCPU in 32-bit PAE paging mode and `CR3 = (top_gfn << 12) | 0xfe0`, map guest linear page `0xfffff000` and issue `HYPERVISOR_grant_table_op(GNTTABOP_copy, 0xfffffff0, 1)` (or `GNTTABOP_setup_table` with `frame_list = 0xfffffffc`, `nr_frames = 2`). Under an instrumented hypervisor asserting `guest_l3_table_offset(va) < GUEST_L3_PAGETABLE_ENTRIES` in `guest_walk_tables_3_levels()`, observe the assertion trip with `va == 0x100000000UL` and `guest_l3_table_offset(va) == 4` (or `4..51` for large `count` in `GNTTABOP_copy`), reading `mfn_to_virt(top_mfn) + 0x1000`.
2. **Consequence 2 (continuation truncation)**: In a 64-bit HVM/PVH guest temporarily entering 32-bit compatibility mode (4-level paging), map linear pages spanning `0xfffff000` through `0x100010000` and invoke `HYPERVISOR_grant_table_op(GNTTABOP_copy, 0xfffffff0, 1024)` (entries with `len = 0` so each completes quickly until preemption). Observe `regs->rcx` after preemption exceeds `0xffffffff` while re-entry reads truncated `regs->ecx` (`< 4 GiB`), writing status entries to wrapped low addresses instead of `>= 0x100000000UL`.

### Duplicate search
- **Known duplicate in this wave (PAE OOB root cause)**: `grep` of `/srv/qubes-lab/tracker/` confirmed that the root cause in `xen/arch/x86/include/asm/guest_pt.h:174` (`guest_l3_table_offset`) and the unchecked 32-bit HVM/PVH compat handle 4 GiB crossing are already reported in `XF44-0066` (`LEAD X44-0066-01`, `guest_pt.h:174`) and `XF44-0020` (`LEAD X44-0020-01`, `compat_poll`, which explicitly noted `compat_grant_table_op` as a variant). Recorded here for chunk completeness because `compat_grant_table_op` both widens the PAE OOB reach from index `4` (`compat_poll`) to indices `4..51` (`GNTTABOP_copy` with large `count`) and exhibits the 32-bit `cnt_uop` continuation truncation at line 343.
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):
  - `git blame -L 80,95 -L 253,295 -L 339,346 xen/common/compat/grant_table.c` and `git log -n 5 -- xen/arch/x86/include/asm/guest_pt.h xen/arch/x86/mm/guest_walk.c`: **neither** the 4 GiB check in `compat_grant_table_op`/`guest_handle_okay` nor `guest_l3_table_offset` in `guest_pt.h:174` is fixed upstream.
- `xsa-history.tsv`: `XSA-24` and `XSA-226` on `compat/grant_table.c`, and `XSA-173`/`XSA-176` on `guest_pt.h`/`guest_walk.c`, did not address 32-bit HVM/PVH linear-address 4 GiB wraparound or `guest_l3_table_offset` masking.

### Comparison with `r43`
- `diff -u trees/r43/xen/common/compat/grant_table.c trees/r44/xen/common/compat/grant_table.c`: only the MISRA refactor of `CASE(name)` differs (`guest_handle_okay` behavior is identical); `GNTTABOP_copy`, `GNTTABOP_setup_table`, and continuation creation are identical in `r43`. `r43` (Qubes OS 4.3, Xen 4.19.6) is affected identically.

### Variants checked
- `xenidx.py similar r44:xen/common/compat/grant_table.c:compat_grant_table_op -k 20`: checked `do_grant_table_op()` (`xen/common/grant_table.c:3703-3881`, called directly from `compat_grant_table_op:138` for `map_grant_ref`, `unmap_grant_ref`, `swap_grant_ref` with `current->hcall_compat == true`): those forwarded commands ALSO advance `uop` via `guest_handle_add_offset(map/unmap/swap, rc)` (`grant_table.c:3733,3749,3838`) and `__copy_from_guest` with `guest_handle_okay` bypassed by `paging_mode_external()`, sharing the same 4 GiB crossing (for `GNTTABOP_map_grant_ref`, `sizeof = 32` -> up to `64 GiB`, PAE L3 indices `4..64`) and 32-bit continuation truncation at `grant_table.c:3876`.
- `xenidx.py query --tree r44 "32-bit compat hypercall guest handle arithmetic crossing 4 GiB without bounds check and continuation pointer truncation" -k 15`: checked `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:105-196`), `hypercall_create_continuation()` (`xen/arch/x86/hypercall.c:26-104`), and `compat_memory_op()` (`xen/common/compat/memory.c:107,181,282,390,460`, where `compat_handle_okay()` is likewise bypassed by `paging_mode_external()`).

### Optional features, modes, and parameters
- `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_GRANT_TABLE=y`: enabled in Qubes `qubes-vmm-xen/config` (`xen/.config`); fixed at build time.
- Guest virtualization mode (`pvh` / `hvm`): Qubes defaults to `pvh` for AppVMs (`qubes-core-admin/qubes/vm/qubesvm.py:268`) and `hvm` for PCI driver domains / HVM qubes (`qubesvm.py:263`, `templates/libvirt/xen.xml:38-55`); both use HAP (`paging_mode_external() == true`) and dispatch non-64-bit hypercalls through `hvm_grant_table_op()` -> `compat_grant_table_op()`.
- Guest 32-bit PAE paging / 32-bit IA-32e compatibility mode: controlled entirely by the untrusted guest kernel (CR0, CR3, CR4, EFER, GDT/CS).
- Nested HVM: not required (`nestedhvm_is_n2(v)` is false by default; normal HAP hostmode hits `hap_gva_to_gfn_3_levels()` directly).

### Ratings
- `defect: high` — Unchecked 64-bit linear-address arithmetic on 32-bit HVM/PVH guest handles deterministically crosses `0x100000000UL`, triggering a non-speculative Xen out-of-bounds read into adjacent host physical page `top_mfn + 1` in `guest_walk_tables_3_levels()` (shared root cause with `XF44-0066-01` / `XF44-0020-01`, with expanded OOB reach up to index `51`) and truncating `cnt_uop` on 32-bit hypercall continuation re-entry.
- `trigger under Qubes defaults: high` — Every default PVH AppVM and HVM qube/driver domain can switch a vCPU into 32-bit PAE mode (or 32-bit compatibility mode) at CPL 0 and invoke `GNTTABOP_copy` / `GNTTABOP_setup_table` with `uop` near `4 GiB`.
