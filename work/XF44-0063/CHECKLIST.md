# Bug-Class Audit Checklist — Chunk X44-0063 (`xen/arch/x86/hvm/vmx/vvmx.c:1493-2828`)

Scope: 23 functions (`nvmx_switch_guest` through `start_nested_vmx`), tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue).
Note on `scope.tsv` reachability: `scope.tsv` marks `vvmx.c` as class `G` with note "HVM/PVH emulation and VM exit handling ... reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default". Checking against the code confirms:
- Three entry points in this chunk are reached by every HVM/PVH qube on Intel VMX hosts even under Qubes defaults:
  1. `nvmx_switch_guest` (`vvmx.c:1494`, called unconditionally from `entry.S:86` on every VMX vmentry, exits early because `nv_guestmode`, `nv_vmentry_pending`, and `nv_vmexit_pending` are 0);
  2. `nvmx_handle_vmx_insn` (`vvmx.c:2066`, called from `vmx_vmexit_handler` at `vmx.c:4670` on any guest VMX opcode, returns `#UD` immediately at line 2072 because `!nestedhvm_enabled(curr->domain)`);
  3. `nvmx_msr_read_intercept` (`vvmx.c:2161`, called from `vmx_msr_read_intercept` at `vmx.c:3498` on RDMSR `0x480..0x491`, returns `0` -> `#GP` immediately at line 2169 because `!nestedhvm_enabled(d) || !d->arch.cpuid->basic.vmx`).
- All remaining runtime functions in this chunk (`nvmx_handle_vmxon/vmxoff/vmresume/vmlaunch/vmptrld/vmptrst/vmclear/vmread/vmwrite/invept/invvpid`, `vvmcs_launched`, `set_vvmcs_launched`, `clear_vvmcs_launched`, `nvmx_vmresume`, `nvmx_hap_walk_L1_p2m`, `nvmx_idtv_handling`, `nvmx_n2_vmexit_handler`, `nvmx_set_cr_read_shadow`) are gated on `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled(d)`), which is **off by default** in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `vmx`/`svm`, `libxl_create.c:468` defaults `nested_hvm` to `false`, and `HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `hvm.c:4166`).
- `start_nested_vmx` (`vvmx.c:2813`) is `__init` and only called at boot from `nestedhvm_setup` (`nestedhvm.c:159`).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `decode_vmx_inst` call sites and `decode.len` usage in `nvmx_handle_vmxon` (`1541`), `nvmx_handle_vmptrld` (`1768`), `nvmx_handle_vmptrst` (`1845-1851`), `nvmx_handle_vmclear` (`1871`), `nvmx_handle_vmread` (`1933, 1952`), `nvmx_handle_vmwrite` (`1976`), `nvmx_handle_invept` (`2018`), `nvmx_handle_invvpid` (`2046`). `decode_vmx_inst` (`vvmx.c:435`) sets `size = 1 << (info.fields.addr_size + 1)` (2, 4, or 8 bytes based on address-size override prefix `0x67` / mode rather than operand size).
- Checked `vmcs_encoding` width and truncation in `nvmx_handle_vmread` (`1943`) and `nvmx_handle_vmwrite` (`1986-2005`): 64-bit register value is truncated to `u32` in `get_vvmcs_safe`/`set_vvmcs_safe`, while `nvmx_handle_vmwrite` switches on the full 64-bit `vmcs_encoding & ~VMCS_HIGH(0)` at line `1994`.
- Checked I/O port and size arithmetic in `nvmx_n2_vmexit_handler` (`2527-2538`): `port` is `u16`, `size = (qual & 7) + 1` (1..8, safe), `port >> 15` is 0 or 1, `(port & 0x7fff) >> 3` is `0..4095` (within 4 KiB page), wraparound `if ( !++port )` sets `nv_vmexit_pending = 1`.
- Checked `vector` shift in `nvmx_n2_vmexit_handler` (`2453, 2467`): `vector = intr_info & INTR_INFO_VECTOR_MASK` (0..255). Note `1 << vector` is signed 32-bit UB if `vector >= 31` for `X86_ET_HW_EXC` (hardware exceptions are vectors 0..31, with 31 reserved; `1U << vector` or `vector < 32` is safer; hardware never delivers `X86_ET_HW_EXC` with vector >= 32, and vector 31 is reserved).
- Checked `nvmx_hap_walk_L1_p2m` (`2361`): `(gfn << PAGE_SHIFT) + (L2_gpa & ~PAGE_MASK)` — `gfn` is `unsigned long` (64-bit) bounded by L1 EPT entry physical width checked in `nept_rsv_bits_check`.
- Checked `nvmx_set_cr_read_shadow` (`2774-2789`): `cr` restricted by `switch` to `0` or `4`, both in bounds of `guest_cr[5]`.
- Checked `nvmx_n2_vmexit_handler` LMSW bit masking (`2727-2739`): `val` is masked to 4 bits (`0xf`), and line `2738` writes `(guest_cr0 & cr0_gh_mask) | (val & ~cr0_gh_mask)`, dropping bits 63:4 of `guest_cr0` not set in `cr0_gh_mask`.
- Leads produced: **X44-0063-02**, **X44-0063-04**, **X44-0063-09**, **X44-0063-11**.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in the chunk:
  - `nvmx->iobitmap[port >> 15]` (`vvmx.c:2530`): `port` is `u16`, so `port >> 15` is algebraically bounded to `{0, 1}` by the width of `u16` (no conditional bounds check to mispredict).
  - `bitmap[(port & 0x7fff) >> 3]` (`vvmx.c:2532`): masked to `0..4095` within a 4 KiB page (no branch-based bounds check; however `bitmap` itself can be NULL — see lead X44-0063-03).
  - `v->arch.hvm.guest_cr[cr]` / `v->arch.hvm.nvcpu.guest_cr[cr]` (`vvmx.c:2804-2810`): `cr` comes only from hardcoded constants `0` or `4` in `vmx_update_guest_cr` (`vmx.c:1733, 1781`), not guest-controlled.
  - `reg_read` / `reg_write` (`vvmx.c:365, 372`): calls `decode_gpr` (`x86_emulate.h:720`) which masks `modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1` (explicit nospec stand-in).
- Leads produced: none.

### (c) Double fetch, guest memory access, and copy helpers
- Checked `nvmx_handle_vmxon` (`1557`): copies 4-byte `nvmcs_revid` once via `hvm_copy_from_guest_phys` into a private stack variable.
- Checked `nvmx_handle_vmptrld` (`1790-1812`): maps guest frame permanently with `hvm_map_guest_frame_rw`, checks `vvmcs->revision_id` directly from the guest-writable mapped page (`1798-1801`). Because L1 owns that guest page and can mutate it concurrently from another vCPU on non-shadowed vVMCS (or before VMCS shadowing takes effect), this is a shared guest-writable buffer:
  - In `nvmx_n2_vmexit_handler` (`2520-2532`), `__n2_exec_control(v)` re-reads `CPU_BASED_VM_EXEC_CONTROL` from guest-mapped `nv_vvmcx` (when VMCS shadowing is absent, `get_vvmcs_virtual` reads live guest RAM directly!). A concurrent L1 vCPU can toggle `CPU_BASED_ACTIVATE_IO_BITMAP` in `nv_vvmcx` after `nvmx_vmresume` skipped mapping `iobitmap`, causing `nvmx_n2_vmexit_handler` to dereference NULL `nvmx->iobitmap[port >> 15]` (and similarly `_shadow_io_bitmap` in `nvmx_update_exec_control`).
- Checked `nvmx_handle_vmwrite` (`1971, 1976`), `nvmx_handle_invept` (`2015, 2018`), `nvmx_handle_invvpid` (`2043, 2046`): `decode_vmx_inst` calls `hvm_copy_from_guest_linear(poperandS, base, size, 0, &pfinfo)` where `size` can be 2 or 4 bytes (`addr_size` 0 or 1), leaving upper bytes of uninitialized `unsigned long operand` / `eptp` / `vpid` untouched. For `nvmx_handle_vmwrite`, this copies 4-6 uninitialized Xen stack bytes into the vVMCS where L1 can read them via `VMREAD`.
- Checked `nvmx_handle_vmptrst` (`1845, 1851`): passes `&gpa` to `decode_vmx_inst` (unnecessary guest read of the destination operand before storing) and writes only `decode.len` (2/4/8) bytes via `hvm_copy_to_guest_linear`.
- Checked `nvmx_handle_vmread` (`1952`): writes `decode.len` (2/4/8) bytes via `hvm_copy_to_guest_linear`.
- Leads produced: **X44-0063-02**, **X44-0063-03**, **X44-0063-09**, **X44-0063-10**.

### (d) Locking, RCU, races with vCPU/domain teardown, and use-after-free
- Checked VMCS shadowing lifetime across `nvmx_handle_vmxoff` (`1588`), `nvmx_handle_vmptrld` (`1784-1828`), and `nvmx_handle_vmclear` (`1887-1895`):
  - `nvmx_handle_vmclear` properly calls `nvmx_clear_vmcs_pointer(v, nvcpu->nv_vvmcx)` before `nvmx_purge_vvmcs(v)`.
  - `nvmx_handle_vmxoff` (`1588`) and `nvmx_handle_vmptrld` (`1785`, switching to a different GPA) call `nvmx_purge_vvmcs(v)` **without** calling `nvmx_clear_vmcs_pointer(v, nvcpu->nv_vvmcx)` first. `nvmx_purge_vvmcs` unmaps `nv_vvmcx` (calling `put_page` via `hvm_unmap_guest_frame`) and clears `v->arch.hvm.vmx.vmcs_shadow_maddr = 0`, while leaving `SECONDARY_EXEC_ENABLE_VMCS_SHADOWING` set and `VMCS_LINK_POINTER` in hardware L1 VMCS still pointing to the unpinned physical MFN (and never `__vmpclear`ing that shadow VMCS!). If the new `VMPTRLD` fails (`1806` or `1822`) or after `VMXOFF` (and re-`VMXON` or even without re-`VMXON` since hardware executes shadowed `VMREAD`/`VMWRITE` without exiting!), the hardware VMCS still links the freed/reused physical page as a shadow VMCS, allowing L1 to read/write host physical memory after the page is ballooned (`XENMEM_decrease_reservation`) and reallocated to Xen or another domain.
- Checked `nvmx_handle_vmxon` (`1572-1577`): executes `__vmpclear(v->arch.hvm.vmx.vmcs_pa)`, `copy_domain_page`, and `__vmptrld(v->arch.hvm.vmx.vmcs_pa)` with interrupts enabled and without `vmcs_lock` while `this_cpu(current_vmcs)` still holds `vmcs_pa`. If an interrupt/NMI or remote IPI (`__vmx_clear_vmcs`) runs during the cleared window, or if an interrupt triggers a path checking `current_vmcs`, hardware has no current VMCS loaded.
- Checked `nvmx_hap_walk_L1_p2m` (`2353-2379`): calls `vmx_vmcs_enter(v)` / `vmx_vmcs_exit(v)` and mutates `nvmx->ept.exit_reason`/`exit_qual` without checking `v == current` or locking `nvmx->ept` when invoked via `paging_gva_to_gfn`.
- Leads produced: **X44-0063-01**, **X44-0063-06**, **X44-0063-13**.

### (e) Reference counts (`get_page`/`put_page`, domain refs, guest frame maps)
- Checked `nvmx_handle_vmptrld` (`1790-1818`): every failure path (`!writable` at `1815`, wrong `revision_id` at `1803`) calls `hvm_unmap_guest_frame(vvmcx, 1)` which balances `put_page`. On success, the ref is released in `nvmx_purge_vvmcs` (`843`) or `nvmx_domain_relinquish_resources` (`199`).
- Checked `nvmx_handle_vmclear` (`1901-1918`): `hvm_map_guest_frame_rw(..., 0, &writable)` is balanced by `hvm_unmap_guest_frame(vvmcs, 0)` at line `1918` for both writable and read-only paths.
- Checked `nvmx_msr_read_intercept` (`2211-2216`): `map_domain_page` is balanced by `unmap_domain_page(vmcs)` at `2216` (no page ref taken).
- Checked `nvmx_vmresume` (`1660-1671`): `map_io_bitmap_all` and `_map_msr_bitmap` map frames permanently; on failure of `_map_io_bitmap(B)` or `_map_msr_bitmap`, previously mapped `iobitmap[0]`/`iobitmap[1]` remain tracked in `nvmx->iobitmap[]` and are freed later by `nvmx_purge_vvmcs` (no permanent leak, though partially updated state).
- Leads produced: none (refcount leak/underflow clean; the unpinned hardware shadow VMCS reference after `put_page` is tracked under (d) as **X44-0063-01**).

### (f) Error paths that leave state half-updated
- Checked `nvmx_handle_vmlaunch` (`1746-1755`): calls `nvmx_vmresume(v)` (which sets `nvcpu->nv_vmentry_pending = 1` at `1673`) BEFORE calling `set_vvmcs_launched(...)` (`1751`). If `set_vvmcs_launched` returns `-ENOMEM`, `nvmx_handle_vmlaunch` returns `X86EMUL_UNHANDLEABLE` without clearing `nvcpu->nv_vmentry_pending`. On return to `.Lvmx_do_vmentry`, `nvmx_switch_guest` sees `nv_vmentry_pending == 1` and performs `virtual_vmentry` anyway without advancing L1 RIP or recording the VMCS as launched.
- Checked `nvmx_handle_vmptrld` (`1784-1825`): purges old vVMCS at `1785` before validating the new `gpa`'s mapping/writability/revision ID (`1790-1824`). Per Intel SDM, `VMPTRLD` failure should not clear `VMCS_LINK_POINTER` without disabling VMCS shadowing (and fails to clear VMCS shadowing at all, see **X44-0063-01**).
- Checked `nvmx_handle_vmwrite` (`1986-2005`): 64-bit `vmcs_encoding` succeeds in `set_vvmcs_safe` (truncated to `u32`) while skipping `unmap_io_bitmap`/`unmap_msr_bitmap` (`1994-2005`), leaving stale bitmap pointers cached.
- Leads produced: **X44-0063-01**, **X44-0063-04**, **X44-0063-07**.

### (g) Hypercall continuations, preemption, and unbounded work
- No hypercall continuations in this chunk (all functions are VMX exit/entry/init handlers).
- Checked unbounded guest-controlled work and memory allocation in `vvmcs_launched` (`1595-1613`), `set_vvmcs_launched` (`1615-1631`), `clear_vvmcs_launched` (`1633-1649`): `set_vvmcs_launched` allocates one uncharged Xen heap `struct vvmcs_list` (24 bytes + allocator overhead) per distinct guest MFN passed to `VMPTRLD`+`VMLAUNCH` without `VMCLEAR`. There is no cap on list length, `VMXOFF` does not purge `launched_list`, and `vvmcs_launched`/`clear_vvmcs_launched` walk the list linearly (`O(N)`) with no preemption on every `VMLAUNCH`/`VMRESUME`/`VMCLEAR`. A domain with `nested_virt` enabled can allocate tens/hundreds of thousands of Xen heap nodes per vCPU and stall the pCPU in linear scans.
- Checked `nvmx_n2_vmexit_handler` I/O loop (`2529-2538`): bounded to at most `size <= 8` iterations.
- Leads produced: **X44-0063-05**.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `vvmx.c:1657`: `ASSERT(vvmcx_valid(v))` in `nvmx_vmresume` — safe, both callers (`nvmx_handle_vmresume:1689`, `nvmx_handle_vmlaunch:1725`) explicitly check `!vvmcx_valid(v)` before calling.
- `vvmx.c:2090-2091`: `ASSERT_UNREACHABLE(); domain_crash(curr->domain);` in `nvmx_handle_vmx_insn` when `nestedhvm_vcpu_in_guestmode(curr)` — safe, L2 VMX opcodes are intercepted by `nvmx_n2_vmexit_handler` (`2487-2498`) which returns `1` (`goto out` in `vmx.c:4309`).
- `vvmx.c:2142-2143`: `ASSERT_UNREACHABLE(); domain_crash(curr->domain);` in `nvmx_handle_vmx_insn` default case — safe, caller `vmx.c:4659-4670` only dispatches the exact 11 exit reasons handled in the switch.
- `vvmx.c:2030`: `__invept(INVEPT_ALL_CONTEXT, 0)` in `nvmx_handle_invept` — `__invept` executes `BUG()` on VMfail (`vmx.h:422`)! If a host lacks `INVEPT_ALL_CONTEXT` (note `vmcs.c:399` requires `VMX_EPT_INVEPT_ALL_CONTEXT` for EPT, so EPT-capable hosts have it, *except* `nvmx_handle_invept` does not verify `cpu_has_vmx_ept` before calling `__invept` — though `start_nested_vmx` requires `caps.hap`, which on VMX requires `cpu_has_vmx_ept`). Still, host-wide `INVEPT_ALL_CONTEXT` affects all domains on the pCPU.
- `vvmx.c:2375`: `BUG()` in `nvmx_hap_walk_L1_p2m` default case — safe because `nept_translate_l2ga` only returns the 4 handled enum values (and itself `BUG()`s on internal inconsistency).
- `vvmx.c:2512`: `domain_crash(v->domain)` when `CPU_BASED_ACTIVATE_MSR_BITMAP` is set in L2 but `nvmx->msrbitmap` is NULL (triggerable by L1 mutating `nv_vvmcx` in memory without VMCS shadowing or after 64-bit VMWRITE; crashes own domain only, whereas the I/O bitmap path at `2530` lacks even this check and dereferences NULL in Xen!).
- `vvmx.c:2639`: `ASSERT(qual.cr == 0)` for `CLTS`/`LMSW` — hardware-guaranteed by Intel SDM.
- `vvmx.c:2744`: `ASSERT_UNREACHABLE()` for `VMX_CR_ACCESS_TYPE_MOV_FROM_CR` on CR0/CR4 — hardware never exits on `MOV from CR0/CR4`.
- `vvmx.c:2480` & `2760-2764`: `case VMX_EXIT_REASONS_FAILED_VMENTRY:` in `nvmx_n2_vmexit_handler` can never match because hardware sets bit 31 ORed with the basic exit reason (e.g. `0x80000021`), so L2 failed vmentry falls into `default: domain_crash(v->domain)` (and many valid L2 exit reasons such as `EXIT_REASON_VMFUNC`, `EXIT_REASON_PML_FULL`, `EXIT_REASON_XSAVES`, `EXIT_REASON_XRSTORS`, `EXIT_REASON_INVPCID`, `EXIT_REASON_APIC_WRITE`, `EXIT_REASON_EOI_INDUCED` also hit `default: domain_crash`).
- Leads produced: **X44-0063-03**, **X44-0063-08**, **X44-0063-10**.

### (i) Uninitialised data copied to a guest
- `nvmx_handle_vmwrite` (`vvmx.c:1971, 1976`): `unsigned long operand;` is uninitialized. When L1 uses a memory operand with `addr_size` 0 or 1 (e.g. `0x67` address-size override prefix in 64-bit mode, or 32-bit protected mode), `decode_vmx_inst` copies only 2 or 4 bytes into `&operand`, leaving 4 or 6 upper bytes as uninitialized Xen hypervisor stack contents. `set_vvmcs_safe` stores the full 64-bit `operand` into the vVMCS, and L1 reads the leaked Xen stack bytes back via `VMREAD`.
- `nvmx_msr_read_intercept` (`vvmx.c:2214, 2323`): leaks unmasked host MSR bits (`MSR_IA32_VMX_BASIC[63:32]` and `MSR_IA32_VMX_MISC`) to nested-virt L1 guests.
- `nvmx_handle_vmread` (`vvmx.c:1930`): `u64 value = 0;` is properly initialized.
- `nvmx_handle_vmptrst` (`vvmx.c:1842, 1849`): `gpa` is initialized to 0 and overwritten with `nvcpu->nv_vvmcxaddr` before copying `decode.len` (2, 4, or 8 bytes, always `<= sizeof(gpa)`).
- Leads produced: **X44-0063-02**, **X44-0063-12**.

### (j) 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- PV domains never reach VMX (`vvmx.c` is HVM/PVH VMX-only). Under Qubes defaults, PVH AppVMs and HVM qubes both run on VMX with `nested_virt = 0`, so both hit the `#UD`/`#GP` early returns in `nvmx_handle_vmx_insn` and `nvmx_msr_read_intercept` and the no-op early return in `nvmx_switch_guest`.
- 32-bit protected-mode / 16-bit protected-mode L1 guests (allowed by `nvmx_handle_vmx_insn:2073-2074` when `!hvm_long_mode_active(curr)`): `decode_vmx_inst` computes `size = 1 << (info.fields.addr_size + 1)` (2 or 4 bytes), directly triggering the uninitialized stack disclosure in `nvmx_handle_vmwrite` (**X44-0063-02**) and truncated `VMPTRST`/`VMREAD` (**X44-0063-09**).
- Other vCPUs: `nvmx_hap_walk_L1_p2m` (`2341-2382`) can be invoked on `v != current` via `paging_gva_to_gfn`, where it calls `vmx_vmcs_enter(v)` (which pauses `v`) and mutates `nvmx->ept.exit_reason`/`exit_qual` without synchronization (**X44-0063-13**). Multi-vCPU L1 guests sharing a vVMCS page in memory (without VMCS shadowing) can also race `nvmx_n2_vmexit_handler` against `CPU_BASED_ACTIVATE_IO_BITMAP` (**X44-0063-03**).
- Leads produced: **X44-0063-02**, **X44-0063-03**, **X44-0063-09**, **X44-0063-13**.

### (k) XSM checks for stub domains and driver domains
- No XSM hooks exist or are needed inside this chunk: all functions operate on `current` (except `nvmx_hap_walk_L1_p2m` and `nvmx_set_cr_read_shadow`, which operate on a caller-supplied vCPU of the target domain). Stub domains are PV64 and do not execute VMX; driver domains (`sys-net`, `sys-usb`) are HVM/PVH with `nested_virt = 0` under Qubes defaults.
- Leads produced: none.

### (l) Chunk's own XSA history re-check
- **XSA-75** (`4e87bc5b03e0`, CVE-2013-4551 — VMLAUNCH/VMRESUME permission check before using uninitialized state): Re-checked `nvmx_handle_vmx_insn` (`2071-2085`), `nvmx_handle_vmlaunch` (`1725`), `nvmx_handle_vmresume` (`1689`). Privilege, `nestedhvm_enabled`, `CR4.VMXE`, `nvmx_vcpu_in_vmx`, and `vvmcx_valid` are checked before touching vVMCS. Complete at the fixed site.
- **XSA-156** (`573279cde1c4` — Notify VM Exit): Re-checked `nvmx_n2_vmexit_handler` (`2477`): `EXIT_REASON_NOTIFY` passes through to L0 (`break;`). Note as the commit message itself records, if L2 triggers an invalid-context notify VM exit, L0 crashes the L1 domain (`vmx.c:4843`), which is by design since VM Notify is not exposed to L1.
- **XSA-173** (`5dbd60e16a1f` — `gfn_valid` maxphysaddr check): Re-checked `nvmx_handle_vmxon` (`1551`), `nvmx_handle_vmptrld` (`1772`), `nvmx_handle_vmclear` (`1881`). All three validate `(gpa & ~PAGE_MASK) || !gfn_valid(v->domain, ...)`. Complete at those sites.
- **XSA-278** (`35cd5ba36751` — VT-x instructions usable when nested virt disabled): Re-checked `nvmx_handle_vmx_insn` (`2071-2079`) and `nvmx_msr_read_intercept` (`2169-2170`). Both check `!nestedhvm_enabled(...)` unconditionally before touching any `nvmx` field. Fix is complete for non-nested domains (default Qubes configuration). However, **analogous lifecycle-cleanup defects remain inside the nested-VMX-enabled paths** (`nvmx_handle_vmxoff` and `nvmx_handle_vmptrld` leaving VMCS shadowing enabled after purging `nv_vvmcx`, **X44-0063-01**).
- **XSA-304** (`183f354e1430` — nested EPT livelock with NX superpages): Touched `nvmx_vcpu_initialise` (outside this chunk's line range). Note that enabling `nested_virt` disables the CVE-2018-12207 (`IF_PSCHANGE_MC`) mitigation for that domain (`vvmx.c:69-73`), reinforcing why nested virt is not security-supported by Xen or enabled in Qubes.
- Leads produced: **X44-0063-01** (related lifecycle bug class to XSA-278, only when `nested_virt` is enabled).
