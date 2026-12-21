# Bug-Class Checklist — X44-0091

Chunk: `X44-0091` (`r44`, class `G`, `xen/arch/x86/traps.c:1479-2689`, 27 functions)

Note on `scope.tsv` reachability: `scope.tsv` lists `xen/arch/x86/traps.c` as class `G` ("PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"). This chunk confirms PV64 stub domains reach the `#PF`, `#NM`, `#DB`, `#CP`, `asm_domain_crash_synchronous`, and (under FRED) `entry_from_pv` / `handle_eretu_event` / `entry_from_xen` paths. In addition, passed-through PCI devices in driver domains (`sys-net`, `sys-usb`) can potentially assert hardware PCI `SERR#`, reaching `do_nmi` -> `pci_serr_error` -> `nmi_hwdom_report` / `trigger_nmi_continuation` / `nmi_check_continuation` / `pci_serr_nmicont` on the BSP. Conversely, `do_early_page_fault`, `io_check_error`, `unknown_nmi_error`, `set_nmi_callback`, and `unset_nmi_callback` are boot-only, hardware-only, or internal/dead, and `check_ist_exit` is not built (`# CONFIG_DEBUG is not set`).

## (a) Sizes, counts, and indices from a guest
- `handle_gdt_ldt_mapping_fault` (`traps.c:1522-1550`): checked `offset` arithmetic (`addr - GDT_LDT_VIRT_START` in `fixup_page_fault:1702`). `GDT_LDT_VCPU_VA_SHIFT` is 17 (`128 KB` per vCPU: `64 KB` GDT + `64 KB` LDT). `vcpu_area` is compared against `curr->vcpu_id` (line 1536) and `offset` is masked to 16 bits (`0..65535`, line 1540) before passing to `handle_ldt_mapping_fault()` or masking into 16-bit `#GP` selector `regs->error_code` (line 1546). `pv_map_ldt_shadow_page()` (`pv/mm.c:67`) additionally checks `(offset >> 3) >= curr->arch.pv.ldt_ents` (`<= 8192`). No overflow or out-of-bounds index.
- `__page_fault_type` (`traps.c:1563-1664`): `l{4,3,2,1}_table_offset(addr)` masks to 9 bits (`0..511`), indexing a 4096-byte page-table page. No out-of-bounds index.
- `do_entry_CP` (`traps.c:2203-2235`): `ec = regs->error_code` is bounds-checked with `ec < ARRAY_SIZE(errors)` (line 2216) before indexing `errors[ec][0]`.
- `entry_from_pv` (`traps.c:2275-2482`): `vec` is `uint8_t` (`0..255`), matching `trap_ctxt[256]` (line 2341). `regs->fred_ss.insnlen` is 4-bit hardware-supplied instruction length subtracted from `regs->rip` (lines 2347, 2422).
- `handle_eretu_event` (`traps.c:2491-2587`): `gregs` pointer computed via `_p(regs->rsp - offsetof(struct cpu_user_regs, error_code))` (line 2500); verified against `entry-fred.S:42-53` (`POP_GPRS` leaves `%rsp` at `error_code` when `eretu` faults, so `gregs` aligns with `guest_cpu_user_regs()` and only `error_code` and later fields are read).
- Leads produced: none.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing site in `traps.c:1479-2689`:
  - `__page_fault_type` (`traps.c:1597,1606,1617,1628`): `l{4,3,2,1}t[l{4,3,2,1}_table_offset(addr)]` uses bitmask (`& 0x1ff`), inherently bounded in hardware without branch misprediction.
  - `do_entry_CP` (`traps.c:2216-2217`): `errors[ec]` is reachable only on supervisor CET `#CP` (not guest-controlled; `MSR_U_CET` disallowed to guests at `msr.c:442`, and guest-mode `#CP` immediately crashes the domain).
  - `entry_from_pv` (`traps.c:2341`): `curr->arch.pv.trap_ctxt[vec]` where `vec` is `uint8_t` (`0..255`) and `trap_ctxt` has 256 elements (type-bounded, no branch check to bypass).
  - `handle_DB` (`traps.c:2146-2151`): `bp` loops `0..3` over bit positions of `dbg`/`dr7` (no array indexing).
- Leads produced: none.

## (c) Guest memory read twice (double fetch), unchecked guest handles, `copy_{from,to}_guest`
- Checked the entire chunk `traps.c:1479-2689` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `get_guest`, `put_guest`, `guest_handle_okay`, and `raw_copy_*`.
- None of the 27 functions directly copies from/to guest handles. `handle_ldt_mapping_fault` delegates to `pv_map_ldt_shadow_page()` (`pv/mm.c:51`) which uses `guest_get_eff_kern_l1e()` (`get_unsafe` with `__addr_ok`), and `fixup_page_fault` delegates to `pv_ro_page_fault()` (`pv/ro-page-fault.c:433`).
- In `handle_PF` (`traps.c:1748`), `regs->error_code` is cached before `fixup_page_fault()` because `handle_gdt_ldt_mapping_fault()` can modify `regs->error_code` (line 1546).
- Leads produced: none.

## (d) Locking, RCU, races with vCPU or domain teardown, use-after-free
- `spurious_page_fault` / `__page_fault_type` (`traps.c:1563-1681`): wraps the 4-level CR3 walk in `local_irq_save()`/`local_irq_restore()` (lines 1676-1678) and bails out if `in_irq()` (line 1579), preventing IPI TLB shootdowns and therefore page-table reclamation during `map_domain_page()`. Every `map_domain_page()` is immediately paired with `unmap_domain_page()` before returning (lines 1596-1630).
- `do_nmi`, `pci_serr_error`, `pci_serr_nmicont`, `nmi_hwdom_report`, `trigger_nmi_continuation` (`traps.c:1852-2024`):
  - `do_nmi` uses `ACCESS_ONCE(nmi_callback)` (line 1956) and takes no locks in NMI context.
  - `pci_serr_cont` is set in `pci_serr_error` on `nmi_cpu` (BSP) after masking `SERR#` in port `0x61` (line 1880), and cleared in `pci_serr_nmicont` before re-enabling `SERR#` (lines 1859-1861); `trigger_nmi_continuation` uses lock-free `send_IPI_self(SPURIOUS_APIC_VECTOR)` + `apic_wait_icr_idle()`.
  - `nmi_hwdom_report` checks `!d || !d->vcpu || !d->vcpu[0] || !is_pv_domain(d)` (line 1870) and uses lock-free `set_bit` + `pv_raise_nmi` (`cmpxchgptr` + `NMI_SOFTIRQ`). `hardware_domain` is never torn down while the system runs.
- `handle_DB` (`traps.c:2071-2192`): operates on `current` and CPU-local hardware debug registers (`dr6`, `dr7`, `MSR_IA32_DEBUGCTLMSR`).
- `handle_eretu_event` (`traps.c:2491-2587`): copies `*cpu_regs_fred_info(gregs)` onto `*cpu_regs_fred_info(regs)` instead of `regs` onto `gregs` (line 2578). Because `cpu_info._fred` is per-CPU and not saved/restored across context switches (`domain.c:2111,2127` copy only `CTXT_SWITCH_STACK_BYTES` = `sizeof(struct cpu_user_regs)`), the guest frame's `fred_info.edata` retains stale data from whichever PV vCPU (including another domain or dom0) previously took a Ring-3 event on that pCPU. -> **LEAD X44-0091-02**.
- Leads produced: `X44-0091-02`.

## (e) Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grants)
- None of the 27 functions in `traps.c:1479-2689` directly acquires or releases page, domain, or grant references.
- Checked `pv_map_ldt_shadow_page()` called from `handle_ldt_mapping_fault` (`traps.c:1494`): verified `get_page_from_gfn` + `get_page_type(PGT_seg_desc_page)` drops `put_page` on type failure (`pv/mm.c:80-88`) and transfers ownership to the shadow LDT PTE freed by `pv_destroy_ldt()`.
- Checked `map_domain_page` / `unmap_domain_page` pairing in `__page_fault_type` (`traps.c:1596-1630`): all 4 levels unmap before any branch return.
- Leads produced: none.

## (f) Error paths that leave state half-updated
- `entry_from_pv` (`traps.c:2439-2467`): in `case 2: /* SYSENTER */`, line 2458 executes `regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);` and queues either `pv_inject_hw_exception(X86_EXC_GP, 0)` (when no `sysenter_callback_eip` is registered) or `pv_inject_callback(CALLBACKTYPE_sysenter)`. Neither `create_bounce_frame` (`entry.S:621-622`) nor `eretu_exit_to_guest` (`entry-fred.S:35-54`) restores `X86_EFLAGS_IF`, leaving hardware `RFLAGS.IF == 0` on return to Ring-3 PV64 guest execution (on both callback and `#GP` error paths). -> **LEAD X44-0091-01**.
- `handle_eretu_event` (`traps.c:2578-2584`): copies `ssx`, `csx`, `error_code`, and `entry_vector` from `regs` to `gregs`, but reverses the `cpu_regs_fred_info` copy at line 2578 (`*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs)`), leaving `gregs`'s `fred_info` (`edata`, e.g., `%cr2` for `#PF`) stale rather than updated with the ERETU fault's `edata`. -> **LEAD X44-0091-02**.
- `handle_eretu_event` (`traps.c:2533-2538`): also checked the `X86_EXC_GP` bad-return-state check against `gregs->rflags` (mask `0xffffffffffc2b02aUL`, which tests `MBS`, reserved bits, `IOPL`, and `VM`), `gregs->csx`, `gregs->ssx`, and `regs->fred_cs.sl`. Under `do_iret` (`pv/iret.c:83-85`) and `arch_set_info_guest` (`domain.c:1203,1275,1335-1339`), `VM`, `IOPL`, and reserved bits are sanitized; `VIF`/`VIP` are not rejected by ERETU hardware. For `#GP[0]` with bad metadata, `recover` redirects cleanly to `eretu_error_dom_crash` -> `asm_domain_crash_synchronous` (crashing only the offending domain).
- `do_device_not_available` (`traps.c:2048-2062`): if `vCR0.TS` is clear, crashes domain without modifying `ctrlreg[0]` or injecting `#NM`; otherwise clears hardware `CR0.TS` and `vCR0.TS` together before injecting `#NM`.
- Leads produced: `X44-0091-01`, `X44-0091-02`.

## (g) Hypercall continuations and preemption
- None of the 27 functions implements a hypercall continuation or guest-bounded loop.
- Checked all loops in the chunk:
  - `handle_DB` (`traps.c:2146`): fixed 4 iterations (`bp < 4`).
  - `asm_domain_crash_synchronous` (`traps.c:2258`): `for ( ; ; ) do_softirq();` after `__domain_crash(current->domain)`, which yields the CPU via `SCHEDULE_SOFTIRQ` (`vcpu_pause_nosync` / `domain_crash`) and never spins indefinitely.
  - `do_early_page_fault` (`traps.c:1843`): early boot only, unreachable after boot.
- Leads produced: none.

## (h) Checks existing only as `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths
- Checked every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, `WARN`, `domain_crash`, `fatal_trap`, and `panic` in `traps.c:1479-2689`:
  - `handle_PF` (`traps.c:1753,1771,1783,1798`): `PFEC_shstk` -> `panic` (unreachable by guests: `MSR_U_CET` is rejected with `#GP` at `msr.c:442`); `PFEC_reserved_bit` -> `panic` (unreachable by PV guests: `L{1,2,4}_DISALLOW_MASK` forbids reserved PTE bits at `mm.c:165-178`); SMEP/SMAP -> `fatal_trap` only when `!guest_mode(regs)`; Xen `#PF` without extable fixup -> `panic`.
  - `do_early_page_fault` (`traps.c:1833,1848`): `BUG_ON(smp_processor_id() != 0)` and `fatal_trap` — `__init` boot-only, unreachable.
  - `pci_serr_error` / `io_check_error` / `unknown_nmi_error` (`traps.c:1895,1911,1933`): `fatal_trap` only if `opt_nmi` is `"fatal"`; under Qubes release build (`NDEBUG`), `opt_nmi` defaults to `"dom0"` (`traps.c:64`).
  - `do_device_not_available` (`traps.c:2040,2044,2050-2051,2064`): `ASSERT_UNREACHABLE()` in release build is no-op, followed by `domain_crash` (line 2051) if `vCR0.TS` is clear in guest mode, or `extable_fixup`/`fatal_trap` in Xen mode.
  - `handle_DB` (`traps.c:2121,2153`): `WARN()` at line 2121 if `!guest_mode` with `EFLAGS.TF` outside SYSENTER window; `ASSERT_UNREACHABLE()` at line 2153 if an instruction breakpoint hits in Xen context (in release builds clears `dr7 = 0` to prevent livelock). Checked whether a PV64 guest can set `DR0..3` to Xen addresses: blocked by `breakpoint_addr_ok()` (`__addr_ok`, `pv/misc-hypercalls.c:65`). Checked whether `DR_ADDRESS_MASK` (`MSR_AMD64_DR0_ADDRESS_MASK`) can widen a guest address to match a Xen address: mask is 32-bit (`msr.c:670`), so upper 32 bits of canonical guest address (`0x00000000...` or `0xffff8800...`) cannot match Xen text (`0xffff82d0...`).
  - `do_entry_CP` (`traps.c:2228-2234`): guest-mode `#CP` calls `domain_crash` (not `panic`); Xen-mode `#CP` panics.
  - `check_ist_exit` (`traps.c:2271`): `ASSERT` only, not built under `# CONFIG_DEBUG is not set`.
  - `entry_from_pv` (`traps.c:2286,2294,2378,2470,2475,2481`): `fatal_trap` only if `!CONFIG_PV` (built `=y`), `fred_ss.nested` (hardware nested delivery failure), or unexpected event type/vector. Indirectly, **LEAD X44-0091-01** (`regs->eflags &= ~X86_EFLAGS_IF` on FRED `SYSENTER`) causes a debug-build `ASSERT(regs->eflags & X86_EFLAGS_IF)` panic in `pv_emulate_privileged_op()` (`pv/emul-priv-op.c:1382`) and a release-build pCPU hang.
  - `entry_from_xen` (`traps.c:2605,2667,2672,2678`): `fatal_trap` on `fred_ss.nested` or unexpected Ring-0 event type/vector.
- Leads produced: `X44-0091-01` (downstream debug ASSERT / release hang).

## (i) Uninitialized data copied to a guest (padding, partial structures, stale info)
- `handle_eretu_event` (`traps.c:2578`): reversed assignment `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);` leaves stale per-CPU `cpu_info._fred.edata` (from prior Ring-3 PV events of other vCPUs/domains, including dom0 `%cr2` page-fault addresses) in the guest frame, which `entry_from_pv()` (`traps.c:2358`) then injects into the PV guest's `arch.cr2` on `#PF` during `ERETU`. -> **LEAD X44-0091-02**.
- Checked all other guest-visible writes in the chunk:
  - `handle_ldt_mapping_fault` (`traps.c:1509-1516`): computes exact `ec` and `ldt_base + offset`.
  - `handle_DB` (`traps.c:2182-2183,2191`): merges via `x86_merge_dr6()` / `x86_adj_dr6_rsvd()` with guest CPU policy mask; no uninitialized bits.
  - `entry_from_pv` (`traps.c:2412-2415,2456-2460`): explicitly overwrites `ssx`, `csx`, `rcx`, `r11`, `rsp`, `rip` on `SYSCALL`/`SYSENTER` (clearing upper FRED metadata). Note that `create_bounce_frame` (`entry.S:573`, outside this chunk, covered by `X44-0014-04`) pushes 64-bit `ssx` for other events.
- Leads produced: `X44-0091-02`.

## (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- `CONFIG_PV32` is disabled in Qubes `xen/.config` (`# CONFIG_PV32 is not set`), so `is_pv_32bit_domain()` / `is_pv_32bit_vcpu()` evaluate to false (`pagefault_by_memadd` at `traps.c:1693` is always false; `pv_emulate_gate_op` at `traps.c:1453` is never taken).
- Checked PV64 vs HVM/PVH:
  - `handle_ldt_mapping_fault`, `handle_gdt_ldt_mapping_fault`, `do_device_not_available`, `entry_from_pv`, and `handle_eretu_event` apply to PV64 guests (Qubes HVM stub domains); HVM/PVH guests take VMExits rather than Ring-3 PV traps/ERETU.
  - `entry_from_pv` (`traps.c:2409-2435`): handles both 64-bit (`fred_ss.l == 1`) and 32-bit compat-mode (`fred_ss.l == 0`) `SYSCALL` from inside a PV64 guest (`CALLBACKTYPE_syscall` vs `CALLBACKTYPE_syscall32`), properly selecting `FLAT_USER_CS32`/`FLAT_USER_SS32` and `syscall32_callback_eip`.
  - `entry_from_pv` (`traps.c:2439-2467`): `SYSENTER` clears `X86_EFLAGS_IF` on Intel FRED (where `SYSENTER` is valid in 64-bit/compat mode), whereas AMD Long Mode raises `#UD` in hardware on `SYSENTER`. -> **LEAD X44-0091-01**.
  - `nmi_hwdom_report` (`traps.c:1870`): guards on `is_pv_domain(d)` (PVH dom0 is not yet supported there, noted `/* PVH fixme */`; Qubes dom0 is PV64).
  - `handle_gdt_ldt_mapping_fault` (`traps.c:1536`): rejects faults in another vCPU's GDT/LDT slot (`vcpu_area != curr->vcpu_id`).
- Leads produced: `X44-0091-01`.

## (k) XSM checks (stub domain / driver domain privilege escalation)
- Qubes builds with `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`).
- None of the 27 functions in `traps.c:1479-2689` performs a privileged hypercall or cross-domain admin operation requiring an `xsm_*` hook; they are hardware exception/interrupt/FRED-entry handlers operating on `current` (or forwarding hardware NMI reasons to `hardware_domain`).
- Leads produced: none.

## (l) Chunk's own XSA history (recurrence and fix completeness)
Checked all 15 XSAs in `xsa-history.tsv` touching `xen/arch/x86/traps.c` (plus XSA-202 affecting `EFLAGS.IF` on PV return):
- **XSA-7** (`73db9f65daca`, non-canonical callback RIP): `handle_ldt_mapping_fault` (`1507`) checks `is_canonical_address(curr->arch.pv.ldt_base + offset)`; `entry_from_pv` relies on canonical callbacks validated at registration; `handle_eretu_event` handles `#GP` on non-canonical RIP via `entry_FRED_R3`. Intact.
- **XSA-45** (`e2e6b7b627fe`, preemptible `new_guest_cr3`), **XSA-54** (`365c95f7de78`, `XSETBV`), **XSA-67** (`0771faba1637`, 64-bit `OUTS`), **XSA-193** (`f3fa3abf3e61`, canonical FS/GS base MSRs): code moved to `pv/emul-priv-op.c` / `mm.c`, outside this chunk's lines.
- **XSA-254** (`2213ffe1a2d8`, Meltdown/XPTI), **XSA-273** (`fd86a3c85610`, L1TF), **XSA-293** / **XSA-298** / **XSA-305** / **XSA-320**: `handle_PF` (`traps.c:1771`) retains the `PFEC_reserved_bit` fatal check defending against L1TF-vulnerable PTEs. (Note: FRED bypassing XPTI/SPEC_CTRL lives in `entry.S:184` and `entry-fred.S`, already covered in `X44-0014-02` / `EXP-U71-F02`.)
- **XSA-260** (`75d6828bc214`, `#DB` in hypervisor context / `MovSS` / `SYSENTER` TF) & **XSA-265** (`17bf51297220`, `#DB` faulting conditions): checked `handle_DB` (`traps.c:2071-2192`) in full. `DR6` reset to `X86_DR6_DEFAULT`, `SYSENTER` `EFLAGS.TF` window (`sysenter_entry..sysenter_eflags_saved`), instruction-breakpoint livelock check (`dr7 = 0`), and `gprintk` ratelimiting are all intact. Under FRED, `SYSENTER` enters `entry_FRED_R3` with hardware clearing `TF` atomically and `entry_from_pv` clears `regs->ssx` (clearing `fred_ss.swint`), so `XSA-260` does not recur via `SYSENTER`.
- **XSA-444** (`5d54282f984b`, AMD `DR_MASK` asymmetry): checked interaction with `handle_DB` (`2142-2161`); `MSR_AMD64_DR0..3_ADDRESS_MASK` is restricted to 32-bit masks (`msr.c:670`), so guest breakpoints cannot match Xen's canonical address range.
- **XSA-451** (`91f5f7a91549`, shadow stack in `fixup_exception_return`): checked `handle_eretu_event` (`traps.c:2584`) calling `fixup_exception_return(regs, recover, 0)`. Under FRED + CET-SHSTK, Ring-0 exceptions push the 3-slot LIP/CS/SSP frame on the supervisor shadow stack just like IDT (`stub_ra == 0`), so `fixup_exception_return` updates the shadow-stack `%rip` before `erets` cleanly.
- **XSA-202** (PV return with `EFLAGS.IF == 0`, historical fix in `entry.S:236,269`): **REGRESSED** by FRED `entry_from_pv()` `case 2: /* SYSENTER */` (`traps.c:2458`) paired with `eretu_exit_to_guest` bypassing `entry.S`'s `X86_EFLAGS_IF` enforcement. -> **LEAD X44-0091-01**.
- Leads produced: `X44-0091-01`.
