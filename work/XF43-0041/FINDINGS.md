# Findings — Chunk X43-0041 (`xen/arch/x86/mm.c:4367-5523`, tree `r43`)

## LEAD X43-0041-01 | xen/arch/x86/mm.c:4727 | get_mfn_from_pfn() leaks RCU domain lock on nr_pfns > 2048 and allocation failure

- **Path from attacker to the line:**
  - Hypercall `__HYPERVISOR_memory_op` (`cmd = XENMEM_get_mfn_from_pfn`, value 29) -> `do_memory_op()` (`xen/common/memory.c:1873`) -> `arch_memory_op()` (`xen/arch/x86/mm.c:4975-4976`) -> `get_mfn_from_pfn()` (`xen/arch/x86/mm.c:4705-4758`).
  - Note: gated by `if ( !is_hardware_domain(current->domain) ) return -EPERM;` (`mm.c:4715`), so direct invocation requires dom0 (hardware domain).
- **What is controlled and what goes wrong:**
  - The caller supplies `struct xen_get_mfn_from_pfn` (`cmd_info.domid`, `cmd_info.nr_pfns`, `cmd_info.pfn_list`).
  - `get_mfn_from_pfn()` acquires an RCU domain reference via `rcu_lock_domain_by_any_id(cmd_info.domid)` at line 4721, then returns directly without calling `rcu_unlock_domain(d)` (which is only at the `out:` label on line 4755) if `cmd_info.nr_pfns > 2048` (line 4727) or `xmalloc_array()` returns `NULL` (line 4731):
    ```c
    // xen/arch/x86/mm.c:4721-4731 (Qubes patch 1200)
    d = rcu_lock_domain_by_any_id(cmd_info.domid);
    if ( d == NULL )
        return -ESRCH;

    /* sanity check for security */
    if (cmd_info.nr_pfns > 2048 )
        return -ENOMEM;

    pfns = xmalloc_array(xen_pfn_t, cmd_info.nr_pfns);
    if (pfns == NULL)
        return -ENOMEM;
    ```
  - Consequences:
    - `shown`: Returning at line 4727 or 4731 skips `rcu_unlock_domain(d)` at line 4755, permanently leaking a reference count on `d` (via `rcu_lock_domain` / `get_domain`).
    - `inferred`: The target domain `d` can never finish destruction (zombie domain leaking all of its memory) after a single failed call, and repeated calls can eventually overflow the domain reference count or exhaust RCU/domain state.
- **Preconditions under Qubes defaults:**
  - `current->domain` must be `hardware_domain` (dom0 in Qubes OS); untrusted AppVMs, PV64 stub domains, and HVM driver domains (`sys-net`, `sys-usb`) are rejected with `-EPERM` at `mm.c:4715`.
  - Under Qubes defaults, `XENMEM_get_mfn_from_pfn` is built into Xen via Qubes patch `1200-hypercall-XENMEM_get_mfn_from_pfn.patch`, but nothing in default dom0 invokes it unless optional Intel GVT-g (`xengt`) is enabled and configured.
  - Could not establish whether any out-of-tree dom0 GVT-g userspace/kernel code lets a guest control `nr_pfns` past 2048.
- **Decisive observation for a lab test:**
  - From dom0, invoke `XENMEM_get_mfn_from_pfn` targeting a throwaway domain `d` with `nr_pfns = 2049`, observe `-ENOMEM`, then destroy `d` and check `xl list` / Xen debug-key `q` domain dump for `d` remaining stuck as a zombie with an elevated reference count (`refcnt > 0`).
- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): `get_mfn_from_pfn` does not exist upstream; it is an out-of-tree Qubes patch (`qubes-vmm-xen/1200-hypercall-XENMEM_get_mfn_from_pfn.patch`).
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c`.
  - Tracker (`/srv/qubes-lab/tracker`): already documented as `C-02` in `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:33,172-174`. Not listed in `docs/submissions.md` (no upstream PR/issue submitted).
- **Other tree (`r44`) comparison:**
  - Identical defective code exists in `r44` at `/srv/lanes/xenwave/trees/r44/xen/arch/x86/mm.c:4702-4755` (`nr_pfns > 2048` at line 4723-4724 and `pfns == NULL` at line 4727-4728).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:get_mfn_from_pfn -k 10`: checked top hits `map_domain_gfn` (`guest_walk.c:533-576`, calls `put_page` on all error paths), `dbg_hvm_va2mfn` (`gdbsx.c:31-52`, calls `put_gfn` on `INVALID_MFN` at line 47), `get_page_from_mfn` (`asm/mm.h:416-428`), `xen_map_to_mfn` (`mm.c:5470-5523`, balanced unlocks/unmaps). No matching RCU leak found.
  - `xenidx.py query --tree r43 "early return skips rcu_unlock_domain or put_gfn leaking p2m lock" -k 10`: checked `rcu_lock_remote_domain_by_id` (`xen/common/domain.c:978-990`, unlocks on `EPERM` at line 985) and all `arch_memory_op` arms (`mm.c:4778-4965`, all unlock `d` on every error path). No other variant found.
- **Optional features / Qubes defaults:**
  - `1200-hypercall-XENMEM_get_mfn_from_pfn.patch`: applied by default in `qubes-vmm-xen/xen.spec.in:170` (`Patch1200`) on both R4.3 and R4.4; compiled unconditionally into Xen.
  - Intel GVT-g (`xengt` / `xen-gvt` in `xen.spec.in:80,171-172`): experimental/opt-in dom0 feature, not enabled in default Qubes installations; unprivileged guests cannot enable it.
- **Ratings:**
  - `defect: high` — unambiguous RCU domain reference leak on two direct error return paths.
  - `trigger under Qubes defaults: low` — direct hypercall is restricted to `hardware_domain` (dom0), which is trusted and does not invoke `XENMEM_get_mfn_from_pfn` under default Qubes OS settings.

---

## LEAD X43-0041-02 | xen/arch/x86/mm.c:4742 | get_mfn_from_pfn() leaks P2M read lock on INVALID_MFN by skipping put_gfn()

- **Path from attacker to the line:**
  - Hypercall `__HYPERVISOR_memory_op` (`cmd = XENMEM_get_mfn_from_pfn`, value 29) -> `do_memory_op()` (`xen/common/memory.c:1873`) -> `arch_memory_op()` (`xen/arch/x86/mm.c:4975-4976`) -> `get_mfn_from_pfn()` (`xen/arch/x86/mm.c:4705-4758`) -> `get_gfn_query()` (`xen/arch/x86/include/asm/p2m.h:505`) -> `p2m_get_gfn_type_access(..., locked=true)` (`xen/arch/x86/mm/p2m.c:280-293`).
  - Gated by `is_hardware_domain(current->domain)` at `mm.c:4715` (dom0 only directly; indirectly reachable from an HVM/PVH guest only if dom0 runs an Intel GVT-g `xengt` mediator that forwards guest-supplied PFNs into `XENMEM_get_mfn_from_pfn`).
- **What is controlled and what goes wrong:**
  - `cmd_info.domid` selects a translated domain `d` (any HVM or PVH qube), and `cmd_info.pfn_list[i]` contains a GFN `pfn` that resolves to `INVALID_MFN` (e.g., an unpopulated GFN).
  - For any translated domain (`paging_mode_translate(d)`), `get_gfn_query(d, pfn, &t)` calls `p2m_get_gfn_type_access()` (`p2m.c:291`), which unconditionally acquires `gfn_lock(p2m, gfn, 0)` (`p2m_read_lock` / `mm_read_lock(&p2m->lock)`) before querying `p2m->get_entry()` and holds that lock until `put_gfn(d, pfn)` is called, even when `INVALID_MFN` is returned.
  - When `pfns[i] == mfn_x(INVALID_MFN)`, `get_mfn_from_pfn()` jumps straight to `out:` and skips `put_gfn(d, pfn)` on line 4746:
    ```c
    // xen/arch/x86/mm.c:4739-4747 (Qubes patch 1200)
    for(i=0; i < cmd_info.nr_pfns; i++){
        pfn = pfns[i];
        pfns[i] = mfn_x(get_gfn_query(d, pfn, &t));
        if(pfns[i] == mfn_x(INVALID_MFN)){
            rc = -EINVAL;
            goto out;
        }
        put_gfn(d, pfn);
    }
    ```
  - Consequences:
    - `shown`: `p2m_put_gfn()` / `gfn_unlock()` is never called for `pfn`, permanently leaking the read lock on `p2m->lock` for domain `d` (and leaving `mm_lock_level` elevated on the executing pCPU).
    - `inferred`: Any subsequent `p2m_write_lock` on `d` (e.g., EPT update, memory ballooning, grant map/unmap, or domain destruction) spins forever, deadlocking the host pCPU (and blocking other CPUs/domains or triggering watchdog/lock-order panic).
- **Preconditions under Qubes defaults:**
  - Direct caller must be `hardware_domain` (dom0), which is trusted.
  - Only becomes guest-triggerable if an administrator enables the non-default experimental Intel GVT-g (`xengt`) mediator in dom0 and a guest supplies an unmapped GFN that `xengt` translates via `XENMEM_get_mfn_from_pfn`.
- **Decisive observation for a lab test:**
  - From dom0, call `XENMEM_get_mfn_from_pfn` on a throwaway HVM/PVH domain `d` passing a single unmapped GFN (e.g., `0xffffffffUL`), observe `-EINVAL`, and then attempt any operation taking `p2m_write_lock(d)` (such as `xl destroy d`); the pCPU/operation hangs permanently on `p2m->lock` (or trips `ASSERT` on lock level in debug builds).
- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): out-of-tree Qubes patch (`1200-hypercall-XENMEM_get_mfn_from_pfn.patch`).
  - `xsa-history.tsv`: `-`.
  - Tracker (`/srv/qubes-lab/tracker`): already documented as `C-02` in `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:33,172-174`. Not in `docs/submissions.md`.
- **Other tree (`r44`) comparison:**
  - Identical defective code exists in `r44` at `/srv/lanes/xenwave/trees/r44/xen/arch/x86/mm.c:4736-4744`.
- **Variants (`xenidx.py`):**
  - Checked `xenidx.py similar r43:xen/arch/x86/mm.c:get_mfn_from_pfn` and `xenidx.py query` hits plus an exhaustive grep of every `get_gfn_query(` caller in `r43/xen/arch/x86/`: `gdbsx.c:45-49` (`dbg_hvm_va2mfn`), `hvm/grant_table.c:49-52`, `domctl.c:1050-1056`, `domain.c:1020-1026`, `hvm/dom0_build.c:456`, `cpu/mcheck/vmce.c:532`, `mm/shadow/multi.c:3698-3703`. All upstream callers properly invoke `put_gfn()` on `INVALID_MFN`; only Qubes patch `1200` has this leak.
- **Optional features / Qubes defaults:**
  - `1200-hypercall-XENMEM_get_mfn_from_pfn.patch`: compiled unconditionally in `qubes-vmm-xen/xen.spec.in:170`.
  - Intel GVT-g (`xengt` / `xen-gvt` in `xen.spec.in:80,171-172`): off under Qubes defaults; guests cannot enable it.
- **Ratings:**
  - `defect: high` — deterministic permanent P2M read lock leak leading to host deadlock on a single `INVALID_MFN` lookup.
  - `trigger under Qubes defaults: low` — direct hypercall is dom0-only (`is_hardware_domain`), and default Qubes OS does not run Intel GVT-g `xengt`.

---

## LEAD X43-0041-03 | xen/arch/x86/mm.c:5191 | subpage_mmio_write_emulate() writes to page base addr instead of addr + offset, bypassing subpage R/O protection at offset 0

- **Path from attacker to the line:**
  - **HVM driver domain path (e.g., `sys-usb` with XHCI PCI passthrough when Xen is booted with `dbgp=xhci,share=yes`):**
    Guest MMIO store to a writable offset in a subpage-RO MMIO page -> Intel VMX EPT violation -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:2024-2026`, passes `subpage_mmio_write_accept(mfn, gla)` at `mm.c:5210-5230`) -> `hvm_emulate_one_mmio()` (`xen/arch/x86/hvm/emulate.c:2872-2905`) -> `x86_emulate()` -> `mmio_ro_emulated_write()` (`xen/arch/x86/mm.c:5233-5255`) -> `subpage_mmio_write_emulate()` (`xen/arch/x86/mm.c:5156-5207`).
  - **PV hardware domain path (`dbgp=xhci` default `share=hwdom` or `share=yes`):**
    dom0 write `#PF` on read-only L1 PTE -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:366-369`) -> `mmio_ro_do_page_fault()` (`pv/ro-page-fault.c:339`) -> `mmio_ro_emulated_write()` (`mm.c:5233-5255`) -> `subpage_mmio_write_emulate()` (`mm.c:5156-5207`).
- **What is controlled and what goes wrong:**
  - The attacker (an HVM driver domain `sys-usb` owning the shared XHCI controller) controls the MMIO write `offset` (any naturally aligned offset in the 4 KiB page whose 8-byte granule is NOT marked R/O in `entry->ro_elems`), the write length `len` (`1`, `2`, `4`, or `8`), and the 1–8 byte payload `*data`.
  - `subpage_mmio_write_emulate()` checks `entry->ro_elems` at `offset / MMIO_RO_SUBPAGE_GRAN` (which passes because `offset` is in a writable part of the page), obtains the page-base ioremap pointer `addr = subpage_mmio_map_page(entry)` (`ioremap(mfn_to_maddr(entry->mfn), PAGE_SIZE)` at `mm.c:5139`), and then writes `data` directly to `addr` **without adding `offset`**:
    ```c
    // xen/arch/x86/mm.c:5170-5201 (Qubes patch 0301)
    if ( test_bit(offset / MMIO_RO_SUBPAGE_GRAN, entry->ro_elems) )
    {
     write_ignored:
        gprintk(XENLOG_WARNING,
                "ignoring write to R/O MMIO 0x%"PRI_mfn"%03x len %u\n",
                mfn_x(mfn), offset, len);
        return;
    }

    addr = subpage_mmio_map_page(entry);
    if ( !addr )
    ...
    switch ( len )
    {
    case 1:
        writeb(*(const uint8_t*)data, addr);
        break;
    case 2:
        writew(*(const uint16_t*)data, addr);
        break;
    case 4:
        writel(*(const uint32_t*)data, addr);
        break;
    case 8:
        writeq(*(const uint64_t*)data, addr);
        break;
    ```
  - Consequences:
    - `shown`: Every allowed emulated write to any non-zero offset in the subpage-RO MMIO page overwrites bytes `0..(len-1)` (page offset `0`) of the hardware MMIO page instead of `addr + offset`.
    - `shown`: Whenever byte offset `0` of that page is part of the Xen-protected R/O range (`entry->ro_elems` bit 0 is set — for example when the XHCI DbC register block begins at page offset `0` or spans a 4 KiB boundary so `mfn_end` has `[0, PAGE_OFFSET(end)]` marked R/O at `mm.c:5107`), an untrusted HVM driver domain completely bypasses the subpage R/O bitmap and writes arbitrary 1/2/4/8-byte values directly into Xen's protected XHCI DbC hardware registers at offset `0..7` of that page.
    - `inferred`: If the DbC register block crosses a 4 KiB boundary such that a DMA address register (`DCERSTBA`, `DCERDP`, `DCCP`) or control register (`DCCTRL`) sits at offset `0` of `mfn_end`, `sys-usb` can overwrite Xen's XHCI DbC DMA/control registers, corrupting or redirecting Xen's XHCI debug console DMA; even when offset `0` is not R/O, every write to a non-zero register on that page corrupts the register at offset `0` and drops the intended write.
- **Preconditions under Qubes defaults:**
  - `CONFIG_XHCI=y` is enabled in Qubes `xen/.config:120`, and Qubes R4.3 ships the unfixed draft patch `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` in `qubes-vmm-xen` `release4.3`.
  - Reaching `subpage_mmio_write_emulate()` requires Xen to be booted with `dbgp=xhci` (`dbc->enable = true` in `xen/drivers/char/xhci-dbc.c:1416-1428`), which is **not** set on the default Qubes Xen command line.
  - Reaching it from an untrusted HVM driver domain (`sys-usb`) specifically requires `dbgp=xhci,share=yes` (`XHCI_SHARE_ANY`, `xhci-dbc.c:1399-1400`) on an Intel VMX host (on AMD SVM, `LEAD X43-0041-05` rejects the access earlier) and PCI passthrough of that XHCI controller to `sys-usb`.
  - R/O bypass requires offset `0` of a subpage-RO page to fall inside the protected DbC register block (`PAGE_OFFSET(bar + xhc_dbc_offset) == 0` or `mfn_start != mfn_end` so `mfn_end` starts with R/O bytes `[0, PAGE_OFFSET(end)]`).
- **Decisive observation for a lab test:**
  - On Qubes R4.3 (Intel VMX) with a subpage-RO MMIO page whose bytes `[0x000, 0x040)` are marked R/O (`ro_elems[0..7] = 1`) and `[0x100, 0x108)` are writable (`ro_elems[32] = 0`), issue a 4-byte or 8-byte MMIO write of a sentinel value to offset `0x100` from the guest (or dom0): observe that the hardware MMIO value at offset `0x000` changes to the sentinel value while offset `0x100` remains unchanged, with no `"ignoring write to R/O MMIO"` warning logged.
- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): **fixed upstream** in commit `38d07809794e` (`x86/mm: account for the offset when performing subpage r/o MMIO access`, 2025-04-09, adding `addr += offset;`) and later refactored to `write_mmio(addr + offset, data, len)` in `eb627dd6ea`. Qubes R4.3 still carries the pre-fix patch `0301` without backporting `38d07809794e`.
  - `xsa-history.tsv`: `-`.
  - Tracker (`/srv/qubes-lab/tracker`): already documented as `C-01` in `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:32,154-156` and covered in `work/EXP-U16-ver/proof/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm/README.md`. Not listed in `docs/submissions.md`.
- **Other tree (`r44`) comparison:**
  - **Fixed in `r44`**: `/srv/lanes/xenwave/trees/r44/xen/arch/x86/mm.c:5201` calls `write_mmio(addr + offset, data, len)`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:subpage_mmio_write_emulate -k 10` and `xenidx.py query --tree r43 "emulated MMIO write to ioremapped page ignoring offset or subpage read-only bitmap" -k 10`: checked `mmio_ro_emulated_write` (`mm.c:5233-5255`, see `X43-0041-04` and `X43-0041-05`), `mmcfg_intercept_write` (`mm.c:5257-5286`, properly masks `offset &= 0xfff` and passes `offset` to `pci_mmcfg_write`), `ptwr_emulated_write` (`pv/ro-page-fault.c:216-232`, passes `offset` to `ptwr_emulated_update`), `hvmemul_linear_mmio_write` (`hvm/emulate.c:1219-1226`, forwards `gla`), `subpage_mmio_map_page` (`mm.c:5131-5154`, returns page-base ioremap). No other MMIO write helper omits `+ offset`.
- **Optional features / Qubes defaults:**
  - `CONFIG_XHCI=y`: enabled in `xen/.config:120` (from `qubes-vmm-xen` `config`).
  - `dbgp=xhci` / `dbgp=xhci,share=yes`: disabled by default (`dbc->enable = false` in `xen/drivers/char/xhci-dbc.c:1427`); requires explicit dom0 Xen boot command-line option (`dbgp=xhci,share=yes` for `XHCI_SHARE_ANY`; default when `dbgp=xhci` is given without `share=` is `XHCI_SHARE_HWDOM = 0` at `xhci-dbc.c:237`). Unprivileged guests cannot enable or change this option.
- **Ratings:**
  - `defect: high` — direct subpage R/O bypass at offset 0 and unconditional MMIO write misdirection, confirmed fixed by upstream Xen commit `38d07809794e`.
  - `trigger under Qubes defaults: low` — `dbgp=xhci,share=yes` is off by default in Qubes OS and cannot be enabled by a guest; high impact only on systems where XHCI DbC console sharing with `sys-usb` is explicitly configured.

---

## LEAD X43-0041-04 | xen/arch/x86/mm.c:5243 | mmio_ro_emulated_write() omits upper bound check on bytes > 8 before calling subpage_mmio_write_emulate()

- **Path from attacker to the line:**
  - HVM driver domain path (`dbgp=xhci,share=yes` on Intel VMX): EPT violation -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:2025-2026`) -> `hvm_emulate_one_mmio()` (`xen/arch/x86/hvm/emulate.c:2883,2905`) -> `x86_emulate()` -> `mmio_ro_emulated_write()` (`xen/arch/x86/mm.c:5233-5255`) -> `subpage_mmio_write_emulate()` (`xen/arch/x86/mm.c:5156-5207`).
  - PV hardware domain path (`dbgp=xhci`): `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:369`) -> `mmio_ro_do_page_fault()` (`pv/ro-page-fault.c:339`) -> `mmio_ro_emulated_write()` (`mm.c:5233-5255`).
- **What is controlled and what goes wrong:**
  - `mmio_ro_emulated_write()` checks only power-of-two natural alignment, non-zero `bytes`, and `offset == mmio_ro_ctxt->cr2`, omitting an upper bound `bytes <= MMIO_RO_SUBPAGE_GRAN` (`8`):
    ```c
    // xen/arch/x86/mm.c:5242-5252 (Qubes patch 0301)
    /* Only allow naturally-aligned stores at the original %cr2 address. */
    if ( ((bytes | offset) & (bytes - 1)) || !bytes ||
         offset != mmio_ro_ctxt->cr2 )
    {
        gdprintk(XENLOG_WARNING, "bad access (cr2=%lx, addr=%lx, bytes=%u)\n",
                mmio_ro_ctxt->cr2, offset, bytes);
        return X86EMUL_UNHANDLEABLE;
    }

    subpage_mmio_write_emulate(mmio_ro_ctxt->mfn, PAGE_OFFSET(offset),
                               p_data, bytes);
    ```
  - Meanwhile `subpage_mmio_write_emulate()` (`mm.c:5188-5206`) assumes `mmio_ro_emulated_write()` already constrained `len` to `{1, 2, 4, 8}` and hits `ASSERT_UNREACHABLE()` on any larger power-of-two `len` (such as 16, 32, or 64 bytes):
    ```c
    default:
        /* mmio_ro_emulated_write() already validated the size */
        ASSERT_UNREACHABLE();
        goto write_ignored;
    ```
  - Consequences:
    - `shown`: Contract mismatch between `mmio_ro_emulated_write()` and `subpage_mmio_write_emulate()`; `mmio_ro_emulated_write()` allows any power-of-two `bytes` (`16`, `32`, `64`, ...) rather than enforcing `bytes <= 8` (compare `mmcfg_intercept_write` at `mm.c:5270`, which enforces `bytes > 4`, and `ptwr_emulated_write` at `pv/ro-page-fault.c:222`, which enforces `bytes > sizeof(val)`).
    - `inferred`: If any emulated store wider than 8 bytes reaches `ops->write`, a debug Xen build panics at `ASSERT_UNREACHABLE()` (`mm.c:5204`). In `r43`, both `hvm_ro_emulate_ops_mmio` (`hvm/emulate.c:2880`) and `mmio_ro_emulate_ops` (`pv/ro-page-fault.c:301`) leave `.get_fpu`, `.cmpxchg`, and `.blk` NULL, blocking SIMD/FPU/`cmpxchg16b`/`movdir64b` stores before `.write` is invoked; furthermore Qubes ships release builds (`!CONFIG_DEBUG`) where `ASSERT_UNREACHABLE()` compiles out and falls through to `goto write_ignored`.
- **Preconditions under Qubes defaults:**
  - Requires `dbgp=xhci` (off by default); furthermore with current `x86_emulate_ops` lacking `.get_fpu`/`.cmpxchg`/`.blk`, no instruction in `x86_emulate` was found that reaches `mmio_ro_emulated_write()` with `bytes > 8`, and Qubes builds without `CONFIG_DEBUG`.
- **Decisive observation for a lab test:**
  - In a debug build (`CONFIG_DEBUG=y`) or unit harness invoking `mmio_ro_emulated_write()` with `bytes = 16` at a 16-byte aligned writable offset `offset == cr2`, execution reaches `ASSERT_UNREACHABLE()` at `mm.c:5204`.
- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): **fixed upstream** by commit `8dbd9966f82f` (`x86: constrain sub-page access length in mmio_ro_emulated_write()`, 2025-04-28), which added `if ( bytes <= 8 )` before calling `subpage_mmio_write_emulate()`. Not backported to Qubes `r43`.
  - `xsa-history.tsv`: `-`.
  - Tracker (`/srv/qubes-lab/tracker`): not separately tracked (`subpage_mmio_write_emulate` hits only cover `C-01` and AMD SVM `8f36bde2b2`). Not in `docs/submissions.md`.
- **Other tree (`r44`) comparison:**
  - **Fixed in `r44`**: `mmio_ro_emulated_write()` was moved to `xen/arch/x86/pv/ro-page-fault.c:341` (PV-only) and checks `if ( bytes <= sizeof(data) )` before calling `subpage_mmio_write_emulate()`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:mmio_ro_emulated_write -k 8`: checked `mmcfg_intercept_write` (`mm.c:5270`, checks `bytes > 4`), `ptwr_emulated_write` (`pv/ro-page-fault.c:222`, checks `bytes > sizeof(val)`), `hvmemul_write` (`hvm/emulate.c:1468-1514`, handles arbitrary lengths). None share the missing upper bound.
- **Optional features / Qubes defaults:**
  - `dbgp=xhci` (default off; dom0 Xen boot command line only); `CONFIG_DEBUG` (disabled in Qubes `xen/.config`).
- **Ratings:**
  - `defect: medium` — real missing length check violating `subpage_mmio_write_emulate()`'s documented precondition, fixed upstream in `8dbd9966f82f`.
  - `trigger under Qubes defaults: low` — `dbgp=xhci` is off by default, current `x86_emulate_ops` tables omit `.get_fpu`/`.cmpxchg`/`.blk` preventing `bytes > 8` stores from reaching `.write`, and Qubes builds with `!CONFIG_DEBUG`.

---

## LEAD X43-0041-05 | xen/arch/x86/mm.c:5212 | subpage_mmio_write_accept() and mmio_ro_emulated_write() rely on gla/cr2 which is ~0UL on AMD SVM, crashing HVM guests on subpage RO-MMIO writes

- **Path from attacker to the line:**
  - On AMD SVM hosts with `dbgp=xhci,share=yes`: HVM driver domain (`sys-usb`) writes to any writable offset in a subpage-RO MMIO page -> NPT fault -> `svm_do_nested_pgfault()` (`xen/arch/x86/hvm/svm/svm.c:1617`, passes `gla = ~0UL`) -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:2024-2026`) -> `subpage_mmio_write_accept(mfn, ~0UL)` (`xen/arch/x86/mm.c:5210-5230`) -> `hvm_emulate_one_mmio(mfn_x(mfn), ~0UL)` (`xen/arch/x86/hvm/emulate.c:2886`) -> `mmio_ro_emulated_write()` (`xen/arch/x86/mm.c:5233-5255`) -> returns `X86EMUL_UNHANDLEABLE` -> `hvm_hap_nested_page_fault()` returns `0` -> `domain_crash(v->domain)` (`svm.c:1659`).
  - Also reachable on Intel VMX when `!q.gla_valid` (`xen/arch/x86/hvm/vmx/vmx.c:3824` sets `gla = ~0ULL`).
- **What is controlled and what goes wrong:**
  - AMD NPT exits do not provide the faulting guest linear address, so `svm_do_nested_pgfault()` passes `gla = ~0UL` (`svm.c:1617`).
  - `subpage_mmio_write_accept()` derives the subpage offset from `gla` instead of `gpa`, testing `ro_elems[0xfff / 8]` (bit 511) regardless of the actual faulting offset:
    ```c
    // xen/arch/x86/mm.c:5210-5220 (Qubes patch 0301)
    bool subpage_mmio_write_accept(mfn_t mfn, unsigned long gla)
    {
        unsigned int offset = PAGE_OFFSET(gla);
        const struct subpage_ro_range *entry;

        entry = subpage_mmio_find_page(mfn);
        if ( !entry )
            return false;

        if ( !test_bit(offset / MMIO_RO_SUBPAGE_GRAN, entry->ro_elems) )
    ```
  - Even when bit 511 is clear so `subpage_mmio_write_accept()` returns `true`, `hvm_emulate_one_mmio()` stores `mmio_ro_ctxt.cr2 = ~0UL`, and `mmio_ro_emulated_write()` unconditionally fails `offset != mmio_ro_ctxt->cr2`:
    ```c
    // xen/arch/x86/mm.c:5243-5249
    if ( ((bytes | offset) & (bytes - 1)) || !bytes ||
         offset != mmio_ro_ctxt->cr2 )
    {
        gdprintk(XENLOG_WARNING, "bad access (cr2=%lx, addr=%lx, bytes=%u)\n",
                mmio_ro_ctxt->cr2, offset, bytes);
        return X86EMUL_UNHANDLEABLE;
    }
    ```
  - Consequences:
    - `shown`: On AMD SVM, every HVM write to a subpage-RO MMIO page (even to a legitimate writable offset) either fails `subpage_mmio_write_accept()` (if bit 511 is R/O) or fails `mmio_ro_emulated_write()` with `X86EMUL_UNHANDLEABLE`, causing `hvm_hap_nested_page_fault()` to return `0` and `svm_do_nested_pgfault()` (`svm.c:1659`) to execute `domain_crash(v->domain)`.
    - `shown`: This crashes only the faulting HVM domain itself (it does not allow bypassing R/O protection or affecting other domains or Xen on AMD SVM, though if dom0 were PVH on AMD SVM it would crash dom0; Qubes dom0 is PV).
- **Preconditions under Qubes defaults:**
  - Requires AMD SVM hardware, opt-in `dbgp=xhci,share=yes` on the Xen command line (off by default), and an HVM domain (`sys-usb`) accessing the shared XHCI MMIO page.
- **Decisive observation for a lab test:**
  - On an AMD SVM host running Qubes R4.3 with `dbgp=xhci,share=yes` and the XHCI controller passed through to an HVM qube, the first guest write to a writable register on the subpage-RO MMIO page logs `bad access (cr2=ffffffffffffffff, ...)` (if bit 511 is writable) followed by `SVM violation gpa ...` and `domain_crash` of that HVM qube.
- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): **fixed upstream** by commit `8f36bde2b2a1` (`x86/hvm: fix handling of accesses to partial r/o MMIO pages`, 2025-04-09), which removed `subpage_mmio_write_accept()` / `hvm_emulate_one_mmio()` and converted HVM partial R/O MMIO handling into an HVM MMIO ops handler keyed on GPA. Not backported to Qubes `r43`.
  - `xsa-history.tsv`: `-`.
  - Tracker (`/srv/qubes-lab/tracker`): already documented and proved in `work/EXP-U16-ver/proof/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm/README.md` and `work/DOCS-PROOFS-09-A2/docs.patch`. Not in `docs/submissions.md`.
- **Other tree (`r44`) comparison:**
  - **Fixed in `r44`**: `subpage_mmio_write_accept()` is removed from `xen/arch/x86/mm.c` (only a stale prototype remains at `asm/mm.h:549`), and HVM accesses use the GPA-based HVM MMIO handler (`xen/arch/x86/hvm/mmio.c:subpage_mmio_write`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:subpage_mmio_write_accept -k 8` and `xenidx.py query --tree r43 "nested page fault gla invalid or ~0UL on AMD SVM compared with emulated write offset" -k 8`: checked `mmcfg_intercept_write` (`mm.c:5257-5286`, also compares `offset != mmio_ctxt->cr2`, reachable on HVM only by PVH dom0; removed from HVM upstream in `81f91e128f`), `pv_ro_page_fault` (`pv/ro-page-fault.c:342-407`, PV `#PF` always supplies a valid `%cr2`), `ptwr_do_page_fault` (PV-only). No other guest-reachable SVM `gla = ~0UL` mismatch found in this chunk.
- **Optional features / Qubes defaults:**
  - `CONFIG_XHCI=y`: enabled in `xen/.config:120`.
  - `dbgp=xhci,share=yes`: off under Qubes defaults (`xhci-dbc.c:1427`); dom0 boot command line only; guests cannot enable it.
- **Ratings:**
  - `defect: high` — completely breaks HVM subpage RO-MMIO emulation on AMD SVM, crashing the HVM guest on the first write; confirmed fixed upstream by `8f36bde2b2a1`.
  - `trigger under Qubes defaults: low` — requires opt-in `dbgp=xhci,share=yes` on AMD hardware and only crashes the faulting HVM guest itself (no cross-domain or Xen compromise).
