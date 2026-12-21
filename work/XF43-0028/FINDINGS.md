# Findings: X43-0028 (`xen/arch/x86/pv/ro-page-fault.c`, `r43`)

## LEAD X43-0028-01 | xen/arch/x86/pv/ro-page-fault.c:162 | PV32 PAE upper-half PTE write strips _PAGE_PRESENT without pv_l1tf_check_l1e() (incomplete XSA-273 fix)

### Consequences
- On a Xen build with `CONFIG_PV32=y` and an L1TF-affected host (`d->arch.pv.check_l1tf == true`), a PV32 guest kernel can write a non-present L1 PTE containing an unowned host physical address `< l1tf_safe_maddr` (and/or reserved bits) directly into a live L1 page table without triggering `pv_l1tf_check_l1e()` (`shown`).
- Neither shadow-mode forcing (`CONFIG_SHADOW_PAGING=y`) nor `domain_crash(d)` (`CONFIG_SHADOW_PAGING=n`) fires for the resulting non-present L1 PTE, bypassing the XSA-273 L1TF mitigation for PV32 guests (`shown`).
- On L1TF-vulnerable hardware where the host L1D cache holds data at the chosen physical address, speculative translation through that non-present L1 PTE can leak host or other-domain L1D cache lines to the PV32 guest (`inferred`).
- Under Qubes OS defaults (`# CONFIG_PV32 is not set` in both `r43` and `r44`), `is_pv_32bit_domain(d)` is compile-time `false` and this branch is compiled out (`shown`).

### Attacker path and call chain
1. PV32 guest enables writable pagetables via `HYPERVISOR_vm_assist(VMASST_CMD_enable, VMASST_TYPE_writable_pagetables)` (`xen/common/domain.c:2080-2092`, permitted by `PV32_VM_ASSIST_MASK` at `xen/arch/x86/include/asm/domain.h:774`).
2. PV32 guest kernel already holds a present L1 PTE in one of its L1 page tables mapping an owned MFN `M` (so the low 32 bits in the L1 page have `_PAGE_PRESENT` set).
3. PV32 guest kernel executes a 4-byte store (`bytes == 4`) to the upper half (`addr & 4 != 0`) of that read-only L1 page table entry, taking a write `#PF`:
   - `do_page_fault()` (`xen/arch/x86/traps.c:1598`) -> `fixup_page_fault()` (`xen/arch/x86/traps.c:1538, 1562-1578`) -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:342, 360-371`) -> `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:267, 281-286`) -> `x86_emulate()` -> `ptwr_emulated_write()` (`xen/arch/x86/pv/ro-page-fault.c:216, 231`) -> `ptwr_emulated_update()` (`xen/arch/x86/pv/ro-page-fault.c:69, 94-213`).

### Guest-controlled inputs and defect
The PV32 guest controls the 4-byte value `val` written to `unaligned_addr` (`unaligned_addr & 4 != 0`) and chose the existing lower 32 bits of the present PTE (`full & 0xffffffff`, including the low 20 bits of the PFN and `_PAGE_PRESENT = 1`). When `bytes == 4`, `ptwr_emulated_update()` merges the new upper 32 bits with the existing lower 32 bits (lines 94-121). Because `_PAGE_PRESENT` is set in the merged `nl1e`, line 137 skips `pv_l1tf_check_l1e(d, nl1e)` and calls `get_page_from_l1e(nl1e, d, d)` at line 144. When the combined MFN is not owned by `d` (e.g., an owned MFN above 4 GiB with the upper 32 bits overwritten to `0`, or an owned MFN below 4 GiB with upper bits set to an unowned host MFN `< l1tf_safe_maddr`) or contains disallowed/reserved flags, `get_page_from_l1e()` returns a negative error (`-EBUSY`, `-EPERM`, or `-EINVAL`). The `default:` branch then strips `_PAGE_PRESENT` at line 162 and proceeds to write `nl1e` into `*pl1e` at line 202 without calling `pv_l1tf_check_l1e(d, nl1e)`:

```c
/* xen/arch/x86/pv/ro-page-fault.c:134-164 */
    /* Check the new PTE. */
    nl1e = l1e_from_intpte(val);

    if ( !(l1e_get_flags(nl1e) & _PAGE_PRESENT) )
    {
        if ( pv_l1tf_check_l1e(d, nl1e) )
            return X86EMUL_RETRY;
    }
    else
    {
        switch ( ret = get_page_from_l1e(nl1e, d, d) )
        {
        default:
            if ( !is_pv_32bit_domain(d) || (bytes != 4) ||
                 !(unaligned_addr & 4) || p_old ||
                 !(l1e_get_flags(nl1e) & _PAGE_PRESENT) )
            {
                gdprintk(XENLOG_WARNING, "could not get_page_from_l1e()\n");
                return X86EMUL_UNHANDLEABLE;
            }
            /*
             * If this is an upper-half write to a PAE PTE then we assume that
             * the guest has simply got the two writes the wrong way round. We
             * zap the PRESENT bit on the assumption that the bottom half will
             * be written immediately after we return to the guest.
             */
            gdprintk(XENLOG_DEBUG, "ptwr_emulate: fixing up invalid PAE PTE %"
                     PRIpte"\n", l1e_get_intpte(nl1e));
            l1e_remove_flags(nl1e, _PAGE_PRESENT);
            break;
```

```c
/* xen/arch/x86/pv/ro-page-fault.c:175-204 */
    nl1e = adjust_guest_l1e(nl1e, d);

    /* Checked successfully: do the update (write or cmpxchg). */
    pl1e = map_domain_page(mfn) + (addr & ~PAGE_MASK);
    ...
    else
    {
        ol1e = *pl1e;
        if ( !UPDATE_ENTRY(l1, pl1e, ol1e, nl1e, mfn, v, 0) )
            BUG();
    }
```

### Preconditions under Qubes defaults
- Requires `CONFIG_PV32=y` and a PV32 guest domain. Under Qubes OS defaults, `CONFIG_PV32` is disabled (`# CONFIG_PV32 is not set` in `r43/xen/.config` and `r44/xen/.config`), so this code path is compiled out and unreachable in Qubes OS.
- On upstream Xen builds with `CONFIG_PV32=y`: requires an L1TF-affected CPU with `opt_pv_l1tf_domu` active (`d->arch.pv.check_l1tf == true`, `!paging_mode_sh_forced(d)`), a PV32 guest that enables `VMASST_TYPE_writable_pagetables` (unprivileged self-hypercall), and a guest-owned MFN whose low 20 PFN bits combined with a chosen upper 32-bit word form an unowned physical address `< l1tf_safe_maddr` (non-zero).
- Could not establish whether any non-default Qubes build enables `CONFIG_PV32`.

### Decisive observation for a lab test
On an upstream x86 Xen build with `CONFIG_PV32=y` and `pv-l1tf=domu` active (without shadow mode forced yet), when a PV32 guest with `VMASST_TYPE_writable_pagetables` enabled performs a 4-byte write to the upper half (`+4`) of a present L1 PTE that produces an unowned MFN with `0 < maddr < l1tf_safe_maddr`:
1. The store succeeds (`EXCRET_fault_fixed`) without printing `d<id> L1TF-vulnerable L1e ... - Shadowing` or `... - Crashing`, without forcing shadow mode, and without crashing the domain.
2. Reading back the L1 PTE shows `_PAGE_PRESENT == 0` with the unowned L1TF-unsafe MFN bits intact in the live L1 page table.

### Duplicate search
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): `git log -L 135,175:xen/arch/x86/pv/ro-page-fault.c` shows lines 138-165 (`163: l1e_remove_flags(nl1e, _PAGE_PRESENT);`) unchanged since XSA-273 (`06e8b622d3`) and its refactor (`3ac0b20bc3`, `2de083a118`); still unfixed.
- `xsa-history.tsv`: lists `XSA-273` (`06e8b622d3f3`) for `xen/arch/x86/pv/ro-page-fault.c`; this defect is an omission in that exact XSA-273 fix.
- Tracker grep (`ssh aws` `/srv/qubes-lab/tracker`): grepped for `fixing up invalid PAE PTE`, `l1e_remove_flags`, `ptwr_emulated_update`, and `ro-page-fault.c`; `XF44-0089` reviewed `r44`'s copy and did not report this defect; no tracker advisory, issue, or lane covers it.

### Comparison with r44
`r44` (`xen/arch/x86/pv/ro-page-fault.c:138-164`) has the exact same code.

### Variants
- Direct grep across `r43/xen/arch/x86/` for `remove_flags.*_PAGE_PRESENT`: `xen/arch/x86/pv/ro-page-fault.c:162` is the sole site in the hypervisor that clears `_PAGE_PRESENT` on a guest PTE.
- Checked all `pv_l1tf_check_*` call sites (`mm.c:1334, 1440, 1578, 1780, 2250, 2314, 2377, 2439`, `ro-page-fault.c:139`): all `mm.c` sites reject failed `get_page_from_l<N>e()` rather than stripping `_PAGE_PRESENT`.
- `xenidx.py similar r43:xen/arch/x86/pv/ro-page-fault.c:ptwr_emulated_update -k 15`: checked `mod_l1_entry` (`mm.c:2156-2260`), `mod_l2_entry` (`mm.c:2264-2325`), `do_mmu_update` (`mm.c:3989-4366`), `__do_update_va_mapping` (`mm.c:4473-4572`), and `replace_grant_pv_mapping` (`pv/grant_table.c:188-322`); none has the PAE `_PAGE_PRESENT`-stripping fixup.
- `xenidx.py query --tree r43 "remove _PAGE_PRESENT from guest PTE without L1TF check" -k 15`: checked `pv_l1tf_check_pte`, `unadjust_guest_l3e`, `adjust_guest_l1e`, `adjust_guest_l2e`, `demote_l2_table`/`demote_l4_table`, `clear_iommu_pte_present`; no additional variants.

### Optional features, modes, and parameters
- `CONFIG_PV32`: Qubes default is disabled (`# CONFIG_PV32 is not set` in `/srv/qubes-lab/repos/qubes-vmm-xen/config` line 23, `r43/xen/.config`, and `r44/xen/.config`); guest cannot change it. Upstream Xen x86 default is enabled (`CONFIG_PV32=y`).
- `VMASST_TYPE_writable_pagetables`: guest-controllable via `HYPERVISOR_vm_assist(VMASST_CMD_enable, VMASST_TYPE_writable_pagetables)` (`xen/common/domain.c:2080-2092`, allowed in `PV32_VM_ASSIST_MASK` at `xen/arch/x86/include/asm/domain.h:774`).
- `pv-l1tf` (`opt_pv_l1tf_domu` / `d->arch.pv.check_l1tf`): enabled by default on L1TF-affected Intel CPUs (`xen/arch/x86/spec_ctrl.c`); guest cannot change it.

### Ratings
- `defect: high` — clear omission in the XSA-273 fix that allows a PV32 guest to install an arbitrary non-present L1TF-vulnerable L1 PTE directly into its active page tables, bypassing `pv_l1tf_check_l1e()`.
- `trigger under Qubes defaults: low` — Qubes OS disables `CONFIG_PV32` in its Xen hypervisor build (`# CONFIG_PV32 is not set`), compiling out the vulnerable branch.

---

## LEAD X43-0028-02 | xen/arch/x86/pv/ro-page-fault.c:346 | pv_ro_page_fault() hardcodes 64-bit addr_size/sp_size for PV64 without reading or validating regs->cs (unpatched XSA-551 hunk)

### Consequences
- In `r43` (and `r44`), `pv_ro_page_fault()` never calls `pv_emul_read_descriptor(regs->cs, ...)` and unconditionally sets `ctxt.addr_size = 64`, `ctxt.sp_size = 64`, `ctxt.lma = true` for any PV64 domain (`shown`).
- When a PV64 guest kernel executes in a 32-bit or 16-bit compatibility code segment (e.g., `FLAT_USER_CS32` or a custom GDT/LDT descriptor with `L=0` while `TF_kernel_mode` remains set) and faults on a read-only L1 page table write, `x86_emulate()` decodes and commits the instruction as 64-bit (wrong operand/address/stack sizes, failing to zero upper 32 bits of `regs->rip`, and skipping CS descriptor checks such as `L && DB`) (`shown`).
- Unlike `pv_emulate_sw_interrupt()` (`emul-priv-op.c:1414`, outside this chunk) and `pv_emulate_gate_op()` (`emul-gate-op.c:161`), `pv_ro_page_fault()` already populates `ctxt.cpu_policy = currd->arch.cpu_policy` (line 357) and a valid non-zero `addr_size` (64), so this hunk alone does not trigger the XSA-551 NULL `cpu_policy` host crash (`shown`).
- Even with upstream `xsa551.patch` applied, `ptwr_emulated_insn_fetch()`, `ptwr_emulated_read()`, `ptwr_emulated_write()`, and `ptwr_emulated_cmpxchg()` still ignore segment bases and limits (`cs.base`/`cs.limit` discarded, `fs`/`gs`/`ds`/`es`/`ss` bases ignored) and `sp_size` is derived from `CS` rather than `SS` (`shown`).

### Attacker path and call chain
1. PV64 guest (in Qubes defaults, a compromised HVM stub domain) enables writable pagetables via `HYPERVISOR_vm_assist(VMASST_CMD_enable, VMASST_TYPE_writable_pagetables)` (`xen/common/domain.c:2080-2092`, permitted by `PV64_VM_ASSIST_MASK` at `xen/arch/x86/include/asm/domain.h:782`).
2. PV64 guest kernel switches `CS` to a 32-bit or 16-bit compatibility code segment while keeping `TF_kernel_mode` set (e.g., via `lretq` to `FLAT_USER_CS32` or `HYPERVISOR_iret` with `iret_saved.cs = FLAT_USER_CS32 & ~3` at `xen/arch/x86/pv/iret.c:67,82`, which skips `toggle_guest_mode(v)` because `(iret_saved.cs & 3) != 3` and then forces RPL 3).
3. Guest executes a write instruction to a read-only L1 page table page:
   - `do_page_fault()` (`xen/arch/x86/traps.c:1598`) -> `fixup_page_fault()` (`xen/arch/x86/traps.c:1538, 1562-1578`: `guest_kernel_mode(v, regs)` is true via `TF_kernel_mode`) -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:342-371`) -> `ptwr_do_page_fault()` (`ro-page-fault.c:267, 286`) -> `x86_emulate()`.

### Guest-controlled inputs and defect
The PV64 guest controls `regs->cs` (selector pointing to a 32-bit or 16-bit code descriptor in GDT/LDT), `regs->rip`, instruction bytes, and guest registers. `pv_ro_page_fault()` ignores `regs->cs` completely and assumes 64-bit execution mode:

```c
/* xen/arch/x86/pv/ro-page-fault.c:342-358 */
int pv_ro_page_fault(unsigned long addr, struct cpu_user_regs *regs)
{
    l1_pgentry_t pte;
    const struct domain *currd = current->domain;
    unsigned int addr_size = is_pv_32bit_domain(currd) ? 32 : BITS_PER_LONG;
    struct x86_emulate_ctxt ctxt = {
        .regs      = regs,
        .addr_size = addr_size,
        .sp_size   = addr_size,
        .lma       = addr_size > 32,
    };
    int rc;
    bool mmio_ro;

    /* Not part of the initializer, for old gcc to cope. */
    ctxt.cpu_policy = currd->arch.cpu_policy;
```

### Preconditions under Qubes defaults
- Attacker runs kernel-mode code in a PV64 domain. Under Qubes OS defaults, every HVM qube (including `sys-net` and `sys-usb` when HVM, and standard HVM AppVMs) runs a PV64 Linux stub domain (`LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2314,2326`, `CONFIG_PV=y` in `r43/xen/.config`).
- XSM is disabled (`# CONFIG_XSM is not set`); `VMASST_TYPE_writable_pagetables` is self-enabled by the guest.
- No host crash or cross-domain escape was established from `pv_ro_page_fault()` alone because `ctxt.cpu_policy` is set, `addr_size` is 64, and PTE updates still go through `get_page_from_l1e(nl1e, d, d)`.

### Decisive observation for a lab test
In a PV64 guest on `r43` (`xen-hypervisor-4.19.6-9`) with `VMASST_TYPE_writable_pagetables` enabled, executing a 32-bit instruction with a 64-bit-only encoding difference (e.g., `0x48 0x89 ...` where `0x48` is `DEC %eax` in 32-bit compat mode vs REX.W in 64-bit mode, or a `PUSH` subtracting 8 instead of 4 from `%rsp`) while `TF_kernel_mode` is set and `CS = FLAT_USER_CS32` against a read-only L1 page table causes `pv_ro_page_fault()` to emulate it with 64-bit semantics (e.g., 8-byte stack decrement / REX.W decode) instead of 32-bit compat semantics.

### Duplicate search
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes` 4.23-unstable): `git log -L 415,445:xen/arch/x86/pv/ro-page-fault.c` shows XSA-551 is not yet merged in `dev-qubes` either, while upstream Xen security advisory **XSA-551** (`CVE-2026-142568`, `2bd1a40c2a34`, `stable-4.19` `43da705865`) explicitly fixed this exact `pv_ro_page_fault()` defect.
- `xsa-history.tsv`: lists `XSA-551:2bd1a40c2a34(+6)` for `xen/arch/x86/pv/ro-page-fault.c`; `meta/r43/patches.tsv` confirms `r43` (4.19.6-9) does NOT include XSA-551.
- Tracker grep (`ssh aws` `/srv/qubes-lab/tracker`): tracked as missing XSA-551 in `EXP-U24-ver/proof/.../xsa-table-549.md:551`, `E-lab-freshness/advisories-since.md:25`, and noted in `XF44-0089/SUMMARY.md`.

### Comparison with r44
`r44` (`xen/arch/x86/pv/ro-page-fault.c:419-426`) has the exact same unpatched code (XSA-551 is not in `r44` 4.22.0-1).

### Variants
- `xenidx.py similar r43:xen/arch/x86/pv/ro-page-fault.c:pv_ro_page_fault -k 15` and `xenidx.py query --tree r43 "PV x86_emulate_ctxt addr_size without reading CS descriptor" -k 15`:
  - `pv_emulate_privileged_op` (`xen/arch/x86/pv/emul-priv-op.c:1333-1366`): checked; reads `regs->cs` via `pv_emul_read_descriptor()`, but lacks the `(lma && (ar & _SEGMENT_L) && (ar & _SEGMENT_DB))` check (also part of unpatched XSA-551).
  - `pv_emulate_sw_interrupt` (`xen/arch/x86/pv/emul-priv-op.c:1414-1450`): checked; missing both `cpu_policy` and `addr_size` (the host-crash part of unpatched XSA-551, outside this chunk).
  - `pv_emulate_gate_op` (`xen/arch/x86/pv/emul-gate-op.c:161-203`): checked; missing `cpu_policy` (PV32-only, compiled out in Qubes, also part of XSA-551).
  - `hvm_emulate_init_per_insn` (`xen/arch/x86/hvm/emulate.c:3003-3054`): checked; reads HVM CS/SS descriptors properly.

### Optional features, modes, and parameters
- `CONFIG_PV`: enabled (`CONFIG_PV=y` in `/srv/qubes-lab/repos/qubes-vmm-xen/config:22` and `r43/xen/.config`); HVM stub domains run as PV64 (`tools/libs/light/libxl_dm.c:2314,2326`; `qubes-core-admin/qubes/vm/qubesvm.py:263,1135`); guest cannot disable.
- `VMASST_TYPE_writable_pagetables`: guest-controllable via `HYPERVISOR_vm_assist()` (`xen/common/domain.c:2080-2092`, allowed in `PV64_VM_ASSIST_MASK` at `xen/arch/x86/include/asm/domain.h:782`).

### Ratings
- `defect: medium` — confirmed defect fixed upstream in XSA-551 (`2bd1a40c2a34` / `43da705865`), missing in Qubes `r43` and `r44`, though within `ro-page-fault.c` itself it causes wrong compat-mode guest emulation rather than a host crash.
- `trigger under Qubes defaults: high` — any PV64 stub domain under Qubes defaults can self-enable `VMASST_TYPE_writable_pagetables`, enter a 32-bit/16-bit CS while `TF_kernel_mode` is set, and hit `pv_ro_page_fault()`.

---

## LEAD X43-0028-03 | xen/arch/x86/pv/ro-page-fault.c:54 | ptwr_emulated_insn_fetch() returns X86EMUL_OKAY for bytes == 0 on non-canonical near-CALL targets and passes NULL to memset(..., 0)

### Consequences
- When `x86_emulate()` validates the target address of a near `CALL` (`0xe8` via `jmp_rel` at `x86_emulate.c:320`, or `0xff /2` at `x86_emulate.c:2828`) by calling `ops->insn_fetch(target_ip, NULL, 0, ctxt)`, `ptwr_emulated_insn_fetch()` passes `(NULL, offset, 0)` to `copy_from_guest_pv()` (`shown`).
- For a non-canonical or Xen-range `target_ip`, `copy_from_guest_pv()` (`usercopy.c:135-139`) fails `access_ok(offset, 0)`, invokes `memset(NULL, 0, 0)` (C undefined behavior, though `xen/lib/memset.c:15-22` exits immediately without dereferencing `NULL`), and returns `n = 0`, causing `ptwr_emulated_insn_fetch()` to return `X86EMUL_OKAY` instead of rejecting the branch or raising `#GP(0)` (`shown`).
- `x86_emulate()` then commits the stack push to the read-only L1 page table (updating the PTE if the return address is a valid PTE, e.g., an even Linux PV64 kernel text address `0xffffffff81xxxxxx`, which is non-present and L1TF-safe) and writes the non-canonical `target_ip` into `regs->rip`, violating x86 fault semantics (if `EFLAGS.TF` is set, Xen injects `#DB` with non-canonical `regs->rip` instead of `#GP`; otherwise `iret_exit_to_guest` at `entry.S:244` traps `#GP` via `_ASM_PRE_EXTABLE(.Lft0, handle_exception)` and delivers `#GP` to the guest after the PTE write already committed) (`shown`).
- No host crash, memory corruption, or cross-domain escape occurs (`inferred`, confirmed by tracing `xen/lib/memset.c:15-23` and `entry.S:237-246, 920-950`).

### Attacker path and call chain
1. PV64 guest enables `VMASST_TYPE_writable_pagetables` via `HYPERVISOR_vm_assist()` (`xen/common/domain.c:2080-2092`).
2. PV64 guest kernel executes a near `CALL` (`0xe8 rel32` or `0xff /2 call *%rax`, or races code modification on another vCPU after a write `#PF`) with `%rsp - 8` pointing to an aligned entry on a read-only L1 page table page and the target `RIP` set to a non-canonical address (e.g., `0x4141414141414141`):
   - `do_page_fault()` (`traps.c:1598`) -> `fixup_page_fault()` (`traps.c:1577`) -> `pv_ro_page_fault()` (`ro-page-fault.c:342, 371`) -> `ptwr_do_page_fault()` (`ro-page-fault.c:267, 286`) -> `x86_emulate()`:
     - `pv_emul_is_mem_write()` (`ro-page-fault.c:17-22`) -> `x86_insn_is_mem_write()` (`x86_emulate/util.c:186, 243`) returns `true`.
     - `x86_emulate.c:320` (`jmp_rel` for `0xe8`) or `x86_emulate.c:2828` (`case 2` for `0xff /2`) calls `ops->insn_fetch(target_ip, NULL, 0, ctxt)`.
     - `ptwr_emulated_insn_fetch()` (`ro-page-fault.c:50-63`) -> `copy_from_guest_pv(NULL, (void *)offset, 0)` (`usercopy.c:132-140`) returns `0` -> `ptwr_emulated_insn_fetch()` returns `X86EMUL_OKAY`.

### Guest-controlled inputs and defect
Guest controls the target `offset` (`%rax` or `rip + rel32`) and instruction bytes. Unlike `emul-priv-op.c:1289-1291` (`if ( !bytes ) return X86EMUL_UNHANDLEABLE;`) and `hvmemul_insn_fetch()` (`hvm/emulate.c:1437-1441`, which runs segment/canonical checks on `bytes == 0`), `ptwr_emulated_insn_fetch()` has no `!bytes` check and relies on `copy_from_guest_pv()` returning non-zero `rc`, which is impossible when `bytes == 0`:

```c
/* xen/arch/x86/pv/ro-page-fault.c:50-63 */
static int cf_check ptwr_emulated_insn_fetch(
    unsigned long offset, void *p_data, unsigned int bytes,
    struct x86_emulate_ctxt *ctxt)
{
    unsigned int rc = copy_from_guest_pv(p_data, (void *)offset, bytes);

    if ( rc )
    {
        x86_emul_pagefault(PFEC_insn_fetch, offset + bytes - rc, ctxt);
        return X86EMUL_EXCEPTION;
    }

    return X86EMUL_OKAY;
}
```

```c
/* xen/arch/x86/usercopy.c:132-140 */
unsigned int copy_from_guest_pv(void *to, const void __user *from,
                                unsigned int n)
{
    if ( access_ok(from, n) )
        n = __copy_from_guest_pv(to, from, n);
    else
        memset(to, 0, n);
    return n;
}
```

### Preconditions under Qubes defaults
- PV64 domain (e.g., any HVM qube's PV64 Linux stub domain under Qubes defaults, `CONFIG_PV=y`) with `VMASST_TYPE_writable_pagetables` enabled by the guest.
- Return address pushed onto the L1 PTE must pass `ptwr_emulated_update()` (for example, any even guest kernel text address `0xffffffff81xxxxxx`, which has `_PAGE_PRESENT == 0` and passes `is_l1tf_safe_maddr()`).
- If hardware checks target canonicalness before stack `#PF` on a single vCPU for `0xff /2`, a 2-vCPU race replacing the faulting instruction bytes or an `0xe8` crossing into non-canonical space reaches the emulator check.

### Decisive observation for a lab test
In a PV64 guest with `VMASST_TYPE_writable_pagetables` enabled (and optionally `EFLAGS.TF` set), emulating a near `CALL` to a non-canonical target with `%rsp - 8` pointing to an L1 PTE overwrites that L1 PTE with the return address and commits the non-canonical `regs->rip` (delivering `#DB` with non-canonical `RIP` if `TF=1`, or `#GP` from Xen's `.Lft0: iretq` pre-extable with the L1 PTE already modified and `%rsp` decremented by 8), instead of failing before modifying the PTE.

### Duplicate search
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes` 4.23-unstable): `git log -L 50,65:xen/arch/x86/pv/ro-page-fault.c` shows `ptwr_emulated_insn_fetch()` unchanged since `7b99e72585` / `d5905b4dde`; still unfixed.
- `xsa-history.tsv`: no XSA covers `ptwr_emulated_insn_fetch()` with `bytes == 0`.
- Tracker grep (`ssh aws` `/srv/qubes-lab/tracker`): `XF44-0089/CHECKLIST.md:22` and `XF44-0089/LEDGER.tsv:4` noted the `bytes == 0` non-canonical behavior on `r44` and marked it clean because `iret_to_guest` recovers safely; not filed as a lead or advisory elsewhere.

### Comparison with r44
`r44` (`xen/arch/x86/pv/ro-page-fault.c:51-64`) has the exact same implementation.

### Variants
- `xenidx.py similar r43:xen/arch/x86/pv/ro-page-fault.c:ptwr_emulated_insn_fetch -k 15` and `xenidx.py query --tree r43 "insn_fetch callback with zero bytes for branch target check" -k 15`:
  - `xen/arch/x86/pv/emul-priv-op.c:1280-1310` (`insn_fetch`): checked; explicitly guards `if ( !bytes ) return X86EMUL_UNHANDLEABLE;` at lines 1290-1291.
  - `xen/arch/x86/pv/emul-gate-op.c:135-137` (`read_mem` / `fetch`): checked; rejects `bytes == 0` via unsigned wrap `limit < bytes - 1` (`bytes - 1 == UINT_MAX`).
  - `xen/arch/x86/hvm/emulate.c:1422-1466` (`hvmemul_insn_fetch`): checked; explicitly routes `!bytes` to `__hvmemul_read()` which enforces canonicalness and CS limit checks.

### Optional features, modes, and parameters
- `CONFIG_PV`: enabled (`CONFIG_PV=y` in `/srv/qubes-lab/repos/qubes-vmm-xen/config:22` and `r43/xen/.config`); HVM stub domains run PV64 under Qubes defaults (`tools/libs/light/libxl_dm.c:2314,2326`); guest cannot change.
- `VMASST_TYPE_writable_pagetables`: guest-controllable via `HYPERVISOR_vm_assist()` (`xen/common/domain.c:2080-2092`, allowed in `PV64_VM_ASSIST_MASK` at `xen/arch/x86/include/asm/domain.h:782`).

### Ratings
- `defect: low` — genuine missing `!bytes` / canonical-target validation (and `memset(NULL, 0, 0)` UB), inconsistent with `emul-priv-op.c:1290` and `hvmemul_insn_fetch()`, but impact is confined to guest-visible emulation fault semantics with no host crash or isolation break.
- `trigger under Qubes defaults: high` — reachable by any PV64 stub domain under Qubes defaults after self-enabling `VMASST_TYPE_writable_pagetables`.
