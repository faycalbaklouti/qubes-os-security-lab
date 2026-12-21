# Bug-Class Audit Checklist: X44-0048 (`xen/arch/x86/hvm/svm/svm.c:2499-3074`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main`).
Chunk range: `xen/arch/x86/hvm/svm/svm.c:2499-3074` (1 function: `svm_vmexit_handler` at lines 2500-3064; trailing editor comments at lines 3066-3074).

## `scope.tsv` Reachability Check

`scope.tsv` assigns `xen/arch/x86/hvm/svm/svm.c` class `G` with reachability note:
> HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default

Checked against `r44` code and Qubes OS defaults:
- On AMD hosts, `svm_vmexit_handler` is entered from `svm_asm_do_resume` (`xen/arch/x86/hvm/svm/entry.S:158`) on every VMEXIT from every HVM qube (including driver domains such as `sys-net` and `sys-usb`) and every PVH qube.
- Clarifications relative to the note:
  - `svm_vmexit_handler` runs only on AMD SVM hosts (Intel hosts use `vmx_vmexit_handler`).
  - PV64 stub domains (`stubdom-linux`) do not execute `svm_vmexit_handler` (they are PV domains).
  - Under Qubes OS `r44` `xen/.config` and `qubes-core-admin/templates/libvirt/xen.xml`, the following branches inside `svm_vmexit_handler` are off by default and unreachable without dom0 configuration or a different build: `vcpu_guestmode` (`nestedhvm_enabled`, disabled in `xen.xml` and `libxl_create.c:437`), `VMEXIT_EXCEPTION_PF` and `VMEXIT_INVLPG` (`# CONFIG_SHADOW_PAGING is not set`, HAP/NPT always active), `VMEXIT_EXCEPTION_UD` (`# CONFIG_HVM_FEP is not set`), `VMEXIT_EXCEPTION_BP` and `VMEXIT_IDTR_READ..VMEXIT_TR_WRITE` and `vm_event_is_enabled()` / `debugger_attached` hooks (dom0 introspection/gdbsx only), `TRACE`/`TRACE_TIME` (`# CONFIG_TRACEBUFFER is not set`), and `perfc_incra`/`perfc_incr` (`# CONFIG_PERF_COUNTERS is not set`).

---

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `perfc_incra(vmexits, exit_reason < VMEXIT_NPF ? exit_reason : exit_reason - VMEXIT_NPF + VMEXIT_NPF_PERFC)` (`svm.c:2624-2627`): `CONFIG_PERF_COUNTERS` is disabled in `r44` `xen/.config`; even when enabled, `exit_reason` is `uint64_t` and `perfc_incra` (`xen/include/xen/perfc.h:65-67`) performs an unsigned bounds check `(y) <= PERFC_LAST_vmexits - PERFC_vmexits`, with `VMEXIT_BUS_LOCK = 165 < VMEXIT_NPF_PERFC = 166` and `SVM_PERF_EXIT_REASON_SIZE = 167` (`asm/perfc_defn.h:10-11`).
- Checked `exit_reason == VMEXIT_INVALID` (`svm.c:2616`): `enum VMEXIT_EXITCODE` has `VMEXIT_INVALID = -1` (signed `int`), which sign-extends to `0xffffffffffffffffULL` when compared with `uint64_t exit_reason`, matching the AMD APM encoding.
- Checked `vmcb->guest_ins_len & 0xf` (`svm.c:2732,2977`): masked to `0..15` (`MAX_INST_LEN == 15`), matching `sizeof(vmcb->guest_ins) == 15` (`vmcb.h:497`) and `svm_get_insn_bytes()` (`svm.c:809-822`).
- Checked `vmcb->ei.io.nrip - vmcb->rip` (`svm.c:2877`) and `vmcb->nextrip - vmcb->rip` (`svm.c:2895`, plus `svm_vmexit_do_cr_access` at `svm.c:1651`): passed as `unsigned int inst_len` to `__update_guest_eip()` (`svm.c:77-100`), which checks `inst_len == 0` and `inst_len > MAX_INST_LEN` (15) and calls `svm_crash_or_fault()` on out-of-range length.
- Checked `VMEXIT_IDTR_READ ... VMEXIT_TR_WRITE` index arithmetic (`svm.c:3014-3033`): `VMEXIT_IDTR_READ` through `VMEXIT_TR_WRITE` are contiguous values `102..109` (`vmcb.h:250-257`); `E2D(e)` yields `1..4` (`VM_EVENT_DESC_IDTR..TR`, checked by `BUILD_BUG_ON`) and `write` extracts bit 2 (`0` for `102..105`, `1` for `106..109`).
- Checked `vlapic` TPR masking/shifting (`svm.c:2537-2538,3061-3062`): `(intr.fields.tpr & 0x0F) << 4` preserves low 4 bits of `APIC_TASKPRI`; `(vlapic_get_reg(...) & 0xFF) >> 4` produces a 4-bit value `0..15` for the 8-bit `intr.fields.tpr` field.
- Checked `vmcb->ei.*` bitfield layouts (`vmcb.h:431-475`) against AMD64 APM Vol 2 encodings for `exc`, `io`, `mov_cr`, `npf`, and `task_switch` (compiled layout check confirmed exact bit offsets: `task_switch.iret` bit 36, `jmp` bit 38, `ev` bit 44, `rf` bit 48; `io.bytes` bits 4-6, `port` bits 16-31; `mov_cr.gpr` bits 0-3, `mov_insn` bit 63).
- Checked `VMEXIT_TASK_SWITCH` `errcode` conversion (`svm.c:2833`): `vmcb->ei.task_switch.ev ? vmcb->ei.task_switch.ec : -1` passed to `int32_t errcode` in `hvm_task_switch()`; hardware exception error codes only occupy the low 16 bits.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/table indexing in `svm_vmexit_handler` (`svm.c:2500-3064`):
  - `perfc_incra(vmexits, ...)` (`svm.c:2624-2627`): compiled out (`# CONFIG_PERF_COUNTERS is not set`); index derived from hardware `vmcb->exitcode`.
  - `switch (exit_reason)` (`svm.c:2639-3053`): jump-table dispatch on hardware-produced `vmcb->exitcode` (not an arbitrary guest integer index); `svm_vmexit_handler` runs after `stgi` (`entry.S:157`) and `svm_vmexit_cond_ibpb` / `DO_OVERWRITE_RSB` / `svm_vmexit_spec_ctrl` (`entry.S:117-150`).
  - Downstream `hvm_mov_from_cr()` (`hvm.c:2237`) uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` for the CR index passed from `svm_vmexit_do_cr_access`.
- Leads produced: none.

### c. Guest memory read twice (double fetch) / unchecked guest handles
- Checked all guest memory accesses originating in `svm_vmexit_handler`:
  - No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in this chunk.
  - Guest instruction bytes fetched via `svm_get_insn_len()` (`svm.c:2671,2694,2841,2907,2914,2967`) use hardware NextRIP on modern AMD CPUs (`NDEBUG` + `cpu_has_svm_nrips`), falling back to `x86_decode_insn()` when `nrip_len == 0` or `> MAX_INST_LEN`; `svm_get_task_switch_insn_len()` (`svm.c:2827`) decodes once via `hvmemul_insn_fetch()` and routes `0` to `svm_crash_or_fault()`.
  - `ns_vmcb = nv->nv_vvmcx` (`svm.c:2554,2563-2564`) points directly into mapped L1 guest RAM (`hvm_map_guest_frame_rw()` in `nestedsvm.c:37`). `svm.c:2563-2564` reads and overwrites `ns_vmcb->exitinfo1` directly in L1 guest memory, and `nestedsvm_check_intercepts()` (`svm.c:2565`) reads `ns_vmcb->exitinfo1` and `ns_vmcb->_iopm_base_pa` from that same guest-writable page (`nestedsvm.c:917,925-926`), while `nsvm_vmcb_prepare4vmrun()` (`nestedsvm.c:365-369,388-397,576`) reads `ns_vmcb->_general2_intercepts` multiple times (first into `svm->ns_general2_intercepts`, then into `n2vmcb->_general2_intercepts`, then in `svm_vmcb_isvalid()`). That guest-writable mapping interacts with `VMEXIT_VMRUN`/`VMEXIT_VMLOAD`/`VMEXIT_VMSAVE` reaching `svm_vmexit_handler` in `vcpu_guestmode`.
- Leads produced: `X44-0048-01` (secondary multi-vCPU trigger path for `VMEXIT_VMRUN` via double fetch of `ns_vmcb->_general2_intercepts`).

### d. Locking, RCU, teardown races, and use-after-free / lifetime
- Checked execution context and locking in `svm_vmexit_handler` (`svm.c:2500-3064`):
  - Entered with interrupts enabled (`sti` at `entry.S:83`, `stgi` at `entry.S:157`).
  - Operates on `v = current`, `v->arch.hvm.svm.vmcb`, and `vcpu_vlapic(v)` (all per-vCPU, owned by `current`).
  - `p2m_pt_handle_deferred_changes()` (`svm.c:2979` -> `p2m-pt.c:531-533`) acquires and releases `p2m_lock(p2m)` internally.
  - Checked `vmcb` local pointer across `nestedsvm_vmexit_n2n1()` (`svm.c:2581`): `nestedsvm_vmexit_n2n1()` switches `v->arch.hvm.svm.vmcb` from `nv_n2vmcx` to `nv_n1vmcx`; every case after line 2581 jumps to `out:` (or `BUG()`), and `out:` (`svm.c:3056`) immediately returns because local `vcpu_guestmode` is still `true`, so the stale local `vmcb` pointer is never dereferenced after the switch.
  - Checked lifetime of `nv->nv_vvmcx` (`ns_vmcb`) across L2 exits in `svm_vmexit_handler` (`svm.c:2554,2563-2564,2951-2956`): when `vcpu_guestmode == 1`, `svm_vmexit_handler` allows `VMEXIT_VMLOAD` (`svm.c:2951`) and `VMEXIT_VMSAVE` (`svm.c:2954`) to invoke `svm_vmexit_do_vmload()`/`svm_vmexit_do_vmsave()` -> `nsvm_get_nvmcb_page()` -> `nestedsvm_vmcb_map(v, regs->rax)`. If `regs->rax != nv->nv_vvmcxaddr`, `nestedsvm_vmcb_map()` unmaps `nv->nv_vvmcx` (`hvm_unmap_guest_frame()`) and sets `nv->nv_vvmcx = NULL` before attempting to map `regs->rax`. On mapping failure, `nv->nv_vvmcx` remains `NULL` while `vcpu_guestmode` stays active, leading to an unchecked NULL pointer dereference of `ns_vmcb->exitinfo1` at `svm.c:2563` on the next L2 VMEXIT (or immediately inside `nsvm_vmcb_prepare4vmexit()` if L1 intercepts `#GP`).
- Leads produced: `X44-0048-01`.

### e. Reference counts
- Checked all refcounted operations reachable from `svm_vmexit_handler`:
  - `svm_vmexit_handler` does not directly call `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant ops.
  - Checked callee `nsvm_get_nvmcb_page()` / `svm_vmexit_do_vmload()` / `svm_vmexit_do_vmsave()` (`svm.c:2138-2226`): every acquired `page` from `get_page_from_gfn()` has a matching `put_page(page)` on both error (`svm.c:2155`) and success (`svm.c:2189,2224`) paths; `hvm_map_guest_frame_rw()` in `nestedsvm_vmcb_map()` is paired with `hvm_unmap_guest_frame()` on remap/unwritable/reset paths (`nestedsvm.c:29,44,113`, `nestedhvm.c:36`).
  - Checked `svm_do_nested_pgfault()` (`svm.c:1565-1636`): `hvm_hap_nested_page_fault()` puts both `p2m` and `hostp2m` gfns on `out_put_gfn:` (`hvm.c:2058-2060`), and note `svm.c:1605,1630` use `p2m_get_gfn_type_access` with `q=0` (unlocked lookup, no ref taken).
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked `cached_insn_len` in `VMEXIT_EXCEPTION_PF` (`svm.c:2731-2734`) and `VMEXIT_NPF` (`svm.c:2976-2987`): unconditionally cleared back to `0` on all paths (including `rc < 0`, `rc == 0`, `rc > 0`).
- Checked `nv->nv_vmswitch_in_progress` (`svm.c:2580-2582`): set to `1` before `nestedsvm_vmexit_n2n1()` and unconditionally cleared to `0` immediately after.
- Checked `vmcb->event_inj` forwarding (`svm.c:2634-2637`): explicitly cleared in `VMEXIT_TASK_SWITCH` (`svm.c:2820`) before emulation; combined properly in `svm_inject_event()` (`svm.c:1278-1284`) when a second hardware exception is injected.
- Checked `VMEXIT_VMLOAD` / `VMEXIT_VMSAVE` error path (`svm.c:2951-2956` -> `svm.c:2179-2186,2214-2221` -> `nestedsvm.c:26-46`): when `nestedsvm_vmcb_map()` fails on an unmapped/read-only `regs->rax != nv->nv_vvmcxaddr`, it has already unmapped `nv->nv_vvmcx` and set `nv->nv_vvmcx = NULL` / `nv->nv_vvmcxaddr = INVALID_PADDR`, leaving an active nested L2 vCPU (`nv_guestmode == 1`) with `nv->nv_vvmcx == NULL`.
- Non-security state observations noted during this pass (guest-only impact, no host breakout/crash):
  - `svm.c:2563-2564`: `exitinfo1 = ns_vmcb->exitinfo1; ns_vmcb->exitinfo1 = vmcb->exitinfo1;` saves `ns_vmcb->exitinfo1` into `exitinfo1` and never restores it when `nestedsvm_check_intercepts()` returns `NESTEDHVM_VMEXIT_HOST` (the local `exitinfo1` is dead and overwritten at line 2578), leaving L1's guest-RAM virtual VMCB `exitinfo1` overwritten.
  - `svm.c:2595-2602`: if `nestedsvm_vmexit_n2n1()` ever returned `NESTEDHVM_VMEXIT_ERROR` (currently `nsvm_vmcb_prepare4vmexit()` always returns `0` at `nestedsvm.c:1107`), `svm_vmexit_handler` would jump to `out:` after already exiting guest mode without injecting `VMEXIT_INVALID`.
  - `svm.c:2657-2691` (`VMEXIT_EXCEPTION_DB`): unlike `vmx_vmexit_handler` (`vmx.c:4390`), `svm_vmexit_handler` does not call `__restore_debug_registers()`, and `svm_inject_event()` (`svm.c:1256`) only calls it when `regs->eflags & X86_EFLAGS_TF`. If `flag_dr_dirty == 0` and a single-stepped instruction clears `TF` (e.g., `POPF` or `SYSCALL` via `SFMASK`), the subsequent `MOV %dr6` triggers `VMEXIT_DR6_READ` -> `__restore_debug_registers()` which overwrites hardware-updated `vmcb->_dr6` with stale `v->arch.dr6`, dropping `DR6.BS` inside the guest (guest debugging bug only).
- Leads produced: `X44-0048-01`.

### g. Hypercall continuations and preemption
- Checked `VMEXIT_VMMCALL` (`svm.c:2913-2921`): advances RIP via `__update_guest_eip(regs, insn_len)` only when `hvm_hypercall(regs) == HVM_HCALL_completed`; on `HVM_HCALL_preempted`, RIP stays on `vmmcall` so continuation re-executes after `entry.S` processes pending softirqs (`entry.S:39-40,161-164`).
- Checked loops and work per VMEXIT in `svm_vmexit_handler`: no loops exist inside `svm_vmexit_handler`; every VMEXIT returns to `.Lsvm_do_resume` (`entry.S:159`), which checks `irq_stat.softirq_pending` and runs `do_softirq()` before re-entering the guest (including for `VMEXIT_BUS_LOCK`, `VMEXIT_EXCEPTION_AC`, `VMEXIT_EXCEPTION_DB`, and `VMEXIT_PAUSE`).
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every `BUG()` and `BUG_ON()` directly in `svm_vmexit_handler`:
  - `svm.c:2569` (`case NESTEDHVM_VMEXIT_CONTINUE: BUG();`): `nestedsvm_check_intercepts()` (`nestedsvm.c:1210-1278`) never returns `NESTEDHVM_VMEXIT_CONTINUE`.
  - `svm.c:2594` (`default: BUG();` on `nestedsvm_vmexit_n2n1()` return): `nestedsvm_vmexit_n2n1()` (`nestedsvm.c:1281-1299`) returns only `DONE`, `ERROR`, or `FATALERROR`.
  - `svm.c:2916` (`BUG_ON(vcpu_guestmode);` in `case VMEXIT_VMMCALL:`): `nestedsvm_check_intercepts()` (`nestedsvm.c:1268-1270`) unconditionally returns `NESTEDHVM_VMEXIT_INJECT` for `VMEXIT_VMMCALL`, so `vcpu_guestmode` cannot reach line 2916.
- Checked `BUG()` / `ASSERT()` in direct callees reached from `svm_vmexit_handler`:
  - `svm.c:2565` calls `nestedsvm_check_intercepts(v, regs, exit_reason)` -> `nsvm_vmcb_guest_intercepts_exitcode(v, regs, exitcode)` (`nestedsvm.c:851-933`), which hits `default: BUG();` (`nestedsvm.c:904`) on `VMEXIT_RDPRU` (`142`, unconditionally enabled in `n1vmcb->_general2_intercepts` at `vmcb.c:67` and OR'd into `n2vmcb` at `nestedsvm.c:396-397`, missing from `case VMEXIT_VMRUN ... VMEXIT_XSETBV:` `128..141` at `nestedsvm.c:888`) and on `VMEXIT_EXCEPTION_CP` (`85`, missing from `case VMEXIT_EXCEPTION_DE ... VMEXIT_EXCEPTION_XF:` `64..83` at `nestedsvm.c:876`).
  - `nestedsvm.c:1250` (`BUG()` in `nestedsvm_check_intercepts` on `VMEXIT_NPF` when host shadow paging + guest shadow paging): unreachable in Qubes (`# CONFIG_SHADOW_PAGING is not set`, and `start_nested_svm` requires `hap`).
  - `nestedsvm.c:1313` / `763` (`ASSERT(nv->nv_vvmcx != NULL)`): compiled out in release builds (`# CONFIG_DEBUG is not set`); when `nv->nv_vvmcx` is NULL from `X44-0048-01`, release builds proceed directly to NULL dereference in `svm.c:2563` or `nestedsvm.c:973`.
- Checked `domain_crash()` paths (`svm.c:2591,2606,2611,2620,2984,3051`): only crash the calling guest domain (`v->domain`), and `svm_crash_or_fault()` (`svm.c:69-75`) injects `#UD` when `vmcb_get_cpl(vmcb) != 0` so guest userspace cannot crash its own kernel.
- Leads produced: `X44-0048-01`, `X44-0048-02`.

### i. Uninitialised data copied to a guest
- Checked all data returned to the guest by `svm_vmexit_handler`:
  - Register writes: `VMEXIT_CPUID` (`hvm_vmexit_cpuid()` overwrites all 4 GPRs `rax/rbx/rcx/rdx` with `res.a/b/c/d`), `VMEXIT_IOIO` (`handle_pio()` initializes `data = ~0` on read at `io.c:106` and zero-extends 32-bit reads), `VMEXIT_MSR` (`svm_do_msr_access()` initializes `msr_content = 0` at `svm.c:2049`), `VMEXIT_CR*` (`hvm_mov_from_cr()` initializes `val = 0` at `hvm.c:2229`), `VMEXIT_RDTSC/RDTSCP` (`msr_split()` writes both `rax` and `rdx` and `regs->rcx = tsc_aux`).
  - `vmcb` writes: `svm.c:2564` writes hardware `vmcb->exitinfo1` (L2's own exit info) into `ns_vmcb->exitinfo1`; no Xen stack padding or host memory is copied to guest memory.
- Leads produced: none.

### j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked 32-bit/compat register sanitization (`svm.c:2516-2517`): calls `hvm_sanitize_regs_fields(regs, !(vmcb_get_efer(vmcb) & EFER_LMA) || !(vmcb->cs.l))`, truncating `rax,rbx,rcx,rdx,rsi,rdi,rbp,rsp,rip,rflags` to 32 bits in legacy, real, and compatibility modes before any exit handler runs (matching `vmx_vmexit_handler` at `vmx.c:4191`).
- Checked PV vs HVM vs PVH: PV domains never run `svm_vmexit_handler`; both HVM and PVH domains run `svm_vmexit_handler` (PVH has no QEMU stubdom, so PIO/MMIO to unmapped ranges completes internally or returns `~0`/discard).
- Checked state of other vCPUs: `hvm_maybe_deassert_evtchn_irq()` (`svm.c:2629` -> `irq.c:294-302`) reads `d->vcpu[0]`'s `evtchn_upcall_pending` (safe while any vCPU of `d` executes); `svm_vmexit_handler` touches only `current` otherwise.
- Leads produced: none.

### k. XSM checks for stub domains and driver domains
- Checked `r44` `xen/.config`: `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`).
- Checked privileged operations reachable by driver domains (`sys-net`, `sys-usb` — HVM domains with PCI passthrough) in `svm_vmexit_handler`:
  - `VMEXIT_INVD` / `VMEXIT_WBINVD` (`svm.c:2779-2782` -> `svm_wbinvd_intercept()` at `svm.c:2267-2271`): gated by `cache_flush_permitted(current->domain)` (only domains with IOMMU/MMIO/passthrough devices; executes `WBINVD` via `FLUSH_CACHE_EVICT`, never `INVD`, so host dirty cache lines are written back rather than discarded).
  - `VMEXIT_VMMCALL` (`svm.c:2913-2921`): delegates hypercall privilege and XSM checks to `hvm_hypercall()` and individual hypercall handlers.
  - `VMEXIT_MSR` / `VMEXIT_IOIO` / `VMEXIT_CR*` / `VMEXIT_XSETBV`: gated by CPL/IOPM/MSRPM/feature policy; no XSM bypass in `svm_vmexit_handler`.
  - PV64 stub domains do not execute `svm_vmexit_handler`.
- Leads produced: none.

### l. Chunk's own XSA history (`xsa-history.tsv` for `xen/arch/x86/hvm/svm/svm.c`)
Checked all 12 XSAs listed in `xsa-history.tsv` for `svm.c` against `svm_vmexit_handler` (`svm.c:2500-3064`):
- **XSA-27** (`b3e024f31f5b`, NPT page-table walking on type change): `VMEXIT_NPF` (`svm.c:2978-2986`) calls `p2m_pt_handle_deferred_changes(vmcb->ei.npf.gpa)` when `PFEC_page_present` is set, crashes domain on `rc < 0`, retries on `rc > 0`, and falls through to `svm_do_nested_pgfault` on `rc == 0`. Complete at this site.
- **XSA-110** (`28b4baacd599`, do not crash guest on user-mode unexpected VMEXIT / bad insn len): `svm.c:3045-3052` routes `default:`, `unexpected_exit_type:`, and `crash_or_fault:` through `svm_crash_or_fault(v)` (`svm.c:69-75`), which injects `#UD` when `vmcb_get_cpl(vmcb) != 0` and only calls `domain_crash()` at CPL 0. Complete at this site.
- **XSA-156** (`bd2239d9fa97`, always intercept `#AC` and `#DB` to prevent guest infinite-fault host lockup): `HVM_TRAP_MASK` (`hvm.h:592-594`) includes `X86_EXC_DB` and `X86_EXC_AC`; `svm_vmexit_handler` handles `VMEXIT_EXCEPTION_DB`/`VMEXIT_ICEBP` (`svm.c:2656-2691`) and `VMEXIT_EXCEPTION_AC` (`svm.c:2751-2754`) and returns via `.Lsvm_do_resume` (`entry.S:39-40`) where `do_softirq()` preempts the vCPU. Complete at this site.
- **XSA-191** (`04beafa8e6c6`, non-present segments in HVM): `svm_vmexit_handler` delegates task switches and emulation to `hvm_task_switch()` and `hvm_emulate_one_insn()`. No raw segment dereference in chunk.
- **XSA-196** (`920edccd41db`, SVM software interrupt injection / `svm_emul_swint_injection`): `VMEXIT_ICEBP` (`svm.c:2670-2687`) passes `X86_ET_PRIV_SW_EXC` and `insn_len`, `VMEXIT_EXCEPTION_BP` (`svm.c:2693-2718`) passes `X86_ET_SW_EXC` and `insn_len`, and `VMEXIT_TASK_SWITCH` (`svm.c:2795-2828`) distinguishes hardware exceptions (`insn_len = 0`) from `INT3`/`INTO`/`INT n` (`svm_get_task_switch_insn_len()`) and clears forwarded `vmcb->event_inj.raw = 0`. Complete at this site.
- **XSA-260** (MOV SS / STI shadow `#DB` privilege escalation) & **XSA-269** (`ea0c08bc77fe`, vPMU WRMSR) & **XSA-267** (`488efc29e4e9`, `#NM` in Xen / lazy FPU removal) & **XSA-293** (`eccc170053e4`, `CR4.FSGSBASE`) & **XSA-348** (`e6ebd394385d`, avoiding recursive `{svm,vmx}_do_resume`) & **XSA-444** (`5d54282f984b`, AMD DR_MASK context-switch asymmetry): verified `VMEXIT_EXCEPTION_NM` is no longer intercepted (eager FPU), `svm_vmexit_handler` does not call `svm_do_resume()` (returns to `entry.S:159`), and `VMEXIT_MSR`/`VMEXIT_DR*` delegate to fixed helpers.
- **XSA-454** (`6a98383b0877`, clear upper halves of GPRs on entry from 32-bit code): verified `svm.c:2516-2517` calls `hvm_sanitize_regs_fields(regs, !(vmcb_get_efer(vmcb) & EFER_LMA) || !(vmcb->cs.l))` immediately after copying `rax/rip/rsp/rflags` from `vmcb` and before any handler uses `regs`. Complete at this site.
- Leads produced: none.
