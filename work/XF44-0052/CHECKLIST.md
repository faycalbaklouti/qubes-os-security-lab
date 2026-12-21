# Bug-Class Review Checklist — Chunk X44-0052

Target: `xen/arch/x86/hvm/viridian/viridian.c:1-1232` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue)

## a. Sizes, counts, and indices from a guest
- Checked `cpuid_viridian_leaves()` (`viridian.c:118-246`): `guest_cpuid()` (`xen/arch/x86/cpuid.c:233-235`) constrains `leaf` to `0x40000000..0x400000ff` before subtracting `0x40000000`; `switch (leaf)` handles cases `0..6` and leaves other leaves zeroed.
- Checked `guest_wrmsr_viridian()` (`viridian.c:350-360`) and `guest_rdmsr_viridian()` (`viridian.c:433-443`): `HV_X64_MSR_CRASH_P0..P4` (`0x40000100..0x40000104`) subtract `HV_X64_MSR_CRASH_P0` with `BUILD_BUG_ON(HV_X64_MSR_CRASH_P4 - HV_X64_MSR_CRASH_P0 >= ARRAY_SIZE(vv->crash_param))`, constraining architectural `idx` to `0..4`.
- Checked `vpmask_set()` (`viridian.c:553-573`): loop executes at most `sizeof(mask) * 8 = 64` iterations and tests `if ( vp >= HVM_MAX_VCPUS ) break;` before `__set_bit(vp, vpmask->mask)`. All callers pass `vp` in `[0, 4032]` (`0` in `hvcall_flush:719` and `hvcall_ipi:853`, `64 * bank_pos` with `bank_pos <= 63` in `hv_vpset_to_vpmask:640-648`), so `vp++` cannot overflow `unsigned int`.
- Checked `hv_vpset_nr_banks()` (`viridian.c:602-605`) and `hv_vpset_to_vpmask()` (`viridian.c:607-662`): `hweight64(set->valid_bank_mask)` is bounded to `[0, 64]`; `size = sizeof(*set->bank_contents) * hv_vpset_nr_banks(set)` is bounded to `[0, 512]`, checked against `sizeof(*vpset)` (`16 + 512 = 528`) at lines 628-633. The bank loop (`viridian.c:640-651`) shifts a 64-bit `bank_mask` right by 1 per iteration and increments `bank` once per set bit, keeping `bank < hv_vpset_nr_banks(set) <= 64`.
- Checked `hvcall_flush()` (`viridian.c:687-733`), `hvcall_flush_ex()` (`viridian.c:735-785`), `hvcall_ipi()` (`viridian.c:808-858`), `hvcall_ipi_ex()` (`viridian.c:860-902`), and `send_ipi()` (`viridian.c:787-806`): fixed-size input structs (`24`, `32`, `16`, `24` bytes), compile-time `bank_offset`, explicit `vector < 0x10 || vector > 0xff` checks (`viridian.c:849, 891`), 12-bit `rep_count` copied into 12-bit `rep_complete`, and `bitmap_for_each(vp, vpmask->mask, currd->max_vcpus)` bounded by `currd->max_vcpus <= HVM_MAX_VCPUS`.
- Checked `viridian_load_vcpu_ctxt()` (`viridian.c:1156`, dom0-only): checks `vcpuid >= d->max_vcpus || d->vcpu[vcpuid] == NULL`.
- Checked `parse_viridian_version()` (`viridian.c:1178-1221`, boot `__init` only): bounds `i < 3` before writing `n[i]` and requires `i == 3`. Noted that `n[i]` is `unsigned int` while `simple_strtoul()` returns `unsigned long`, so values above `UINT_MAX` truncate before the `typeof(viridian_build)` check at line 1211 (boot command line only).
- Leads produced: None.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array and bitmap indexing sites in `viridian.c`:
  - `guest_rdmsr_viridian()` (`viridian.c:433-443`) and `guest_wrmsr_viridian()` (`viridian.c:350-360`): guest-controlled 32-bit MSR index `idx` (`regs->ecx`) is subtracted by `HV_X64_MSR_CRASH_P0` and used directly in `*val = vv->crash_param[idx]` (line 442) and `vv->crash_param[idx] = val` (line 359) without `array_access_nospec()` or `array_index_nospec()`. `viridian.c` does not include `<xen/nospec.h>`, whereas sibling MSR handlers in the same directory (`xen/arch/x86/hvm/viridian/synic.c:154,264` for `vv->sint[]`; `xen/arch/x86/hvm/viridian/time.c:366,391,471,495` for `vv->stimer[]`), `xen/arch/x86/msr.c:360,674` (DR masks), `xen/arch/x86/hvm/hvm.c:3595,3602,3612` (MTRR ranges), and `xen/arch/x86/hvm/vlapic.c:684` (x2APIC MSRs) all wrap guest MSR-derived array indices in `array_access_nospec()` / `array_index_nospec()`.
  - `vpmask_set()` (`viridian.c:565-567`): `__set_bit(vp, vpmask->mask)` follows `if ( vp >= HVM_MAX_VCPUS ) break;` without `array_index_nospec()`. In `hv_vpset_to_vpmask()`, `vp` is bounded to `0..4095` (at most +511 bytes into per-CPU `.bss.percpu` where `hypercall_vpset` resides), `__set_bit` is a bit-set store that does not return a read value, and Xen does not use `array_index_nospec` before `set_bit`/`__set_bit` elsewhere in the tree.
  - `hv_vpset_to_vpmask()` (`viridian.c:646`): `set->bank_contents[bank]` increments `bank` at most once per bit in 64-bit `valid_bank_mask`, so `bank` cannot exceed 63 even speculatively.
  - `send_ipi()` (`viridian.c:796-798`): `vp` is produced by `bitmap_for_each(..., currd->max_vcpus)` (`find_first_bit`/`find_next_bit`), bounded by `currd->max_vcpus`.
- Leads produced: `X44-0052-01`.

## c. Guest memory read twice (double fetch) and guest handle copy helpers
- Checked every guest memory read in `viridian.c`:
  - `hv_vpset_to_vpmask()` (`viridian.c:635`): single `hvm_copy_from_guest_phys(&set->bank_contents, bank_gpa, size)` copy into per-CPU `hypercall_vpset`, then reads only `set->bank_contents[bank]`.
  - `hvcall_flush()` (`viridian.c:705`), `hvcall_flush_ex()` (`viridian.c:753`), `hvcall_ipi()` (`viridian.c:835`), `hvcall_ipi_ex()` (`viridian.c:881`): each performs one `hvm_copy_from_guest_phys()` into stack-local `input_params` and checks `!= HVMTRANS_okay` before inspecting any field.
  - `enable_hypercall_page()` (`viridian.c:287-301`) and `viridian_map_guest_page()` (`viridian.c:1065-1072`): write only fixed hypercall stub bytes / `clear_page()` to the mapped guest page and never read guest-controlled data back from it.
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in `viridian.c`.
- Leads produced: None.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `vd->lock` (`viridian.c:497`): initialized in `viridian_domain_init()`; used only in `time.c:111-114` (`time_ref_count_thaw`) and `time.c:344-353` (`viridian_time_wrmsr` for `HV_X64_MSR_REFERENCE_TSC`). Never acquired inside `p2m_lock` or `vmap_lock`, and uses `spin_lock()` (IRQs enabled), so cross-CPU TLB flushes or p2m lookups inside `viridian_map_guest_page()` / `viridian_unmap_guest_page()` cannot deadlock on `vd->lock`.
- Checked unlocked `vd->guest_os_id` (`viridian.c:141,194,253,317,403`) and `vd->hypercall_gpa` (`viridian.c:265,274,322,407`): concurrent vCPU WRMSRs can race on these 64-bit fields, but `enable_hypercall_page()` copies `gmfn` into a local variable and uses a local `page` reference and per-CPU `__map_domain_page()`, storing no shared pointer in `vd`.
- Checked `vd->hypercall_flags` (`viridian.c:938,950,960,969,978`): modified only with atomic `test_and_set_bit()`.
- Checked `d->shutdown_lock` (`viridian.c:371-373`): acquired and released around `d->shutdown_code = SHUTDOWN_crash`.
- Checked per-CPU `hypercall_vpmask` (`viridian.c:546`) and `hypercall_vpset` (`viridian.c:600`): used only within synchronous, non-preemptible hypercall handlers (`hvcall_flush`, `hvcall_flush_ex`, `hvcall_ipi`, `hvcall_ipi_ex`, `hv_vpset_to_vpmask`).
- Checked teardown ordering: `viridian_vcpu_deinit()` (`viridian.c:515-524`) and `viridian_domain_deinit()` (`viridian.c:526-540`) check for `NULL` and use `XFREE()` (idempotent), called from `hvm_domain_relinquish_resources()` (`hvm.c:752`) after vCPUs are paused and `d->is_dying` is set, or from init error paths.
- Leads produced: None.

## e. Reference counts
- Checked `enable_hypercall_page()` (`viridian.c:275-303`): `get_page_from_gfn(d, gmfn, NULL, P2M_ALLOC)` takes 1 page ref; if `get_page_type(page, PGT_writable_page)` fails, `put_page(page)` releases it (line 281); on success, `unmap_domain_page(p)` and `put_page_and_type(page)` (lines 301-303) release both refs.
- Checked `viridian_map_guest_page()` (`viridian.c:1047-1078`) and `viridian_unmap_guest_page()` (`viridian.c:1080-1093`):
  - `if ( vp->ptr ) return;` prevents leaking a prior mapping/ref.
  - `get_page_from_gfn()` fail returns without put; `get_page_type()` fail calls `put_page(page)`; `__map_domain_page_global()` fail calls `put_page_and_type(page)`.
  - `viridian_unmap_guest_page()` resolves `page = mfn_to_page(domain_page_map_to_mfn(vp->ptr))` before calling `unmap_domain_page_global(vp->ptr)`, clears `vp->ptr = NULL`, and calls `put_page_and_type(page)`.
  - Noted that both `enable_hypercall_page()` and `viridian_map_guest_page()` pass `NULL` for `p2m_type_t *t` (allowing writes to guest-owned `p2m_ram_ro` ROM pages and omitting `paging_mark_dirty()`); grant mappings (`P2M_GRANT_TYPES`) return `NULL` from `get_page_from_mfn_and_type()` (`p2m.c:356-377`), and `CONFIG_MEM_SHARING` and `CONFIG_MEM_PAGING` are disabled in Qubes `xen/.config`.
- Leads produced: None.

## f. Error paths leaving state half-updated
- Checked `viridian_vcpu_init()` (`viridian.c:463-486`) and `viridian_domain_init()` (`viridian.c:488-513`): partial failures invoke `viridian_vcpu_deinit()` / `viridian_domain_deinit()`, which safely clean up zero-initialized sub-fields and free the struct with `XFREE()`.
- Checked `viridian_map_guest_page()` (`viridian.c:1055-1077`): on failure, `vp->ptr` remains `NULL` while `vp->msr.enabled` stays `1`; verified all dereference sites (`time.c:30`, `synic.c:31,51,69,331`) test `if ( !p )` / `if ( !ptr )` before dereferencing.
- Checked `hvcall_flush()` (`viridian.c:727-730`) and `hvcall_flush_ex()` (`viridian.c:779-782`): `-ERESTART` returns before updating `output->rep_complete`.
- Checked `viridian_load_domain_ctxt()` (`viridian.c:1114-1130`, dom0-only) and `viridian_load_vcpu_ctxt()` (`viridian.c:1149-1173`, dom0-only): validate entry length/padding before mutating state.
- Leads produced: None.

## g. Hypercall continuations and preemption
- Checked `viridian_hypercall()` (`viridian.c:1007-1008`): on `-ERESTART` from `hvcall_flush()` (`viridian.c:728`) or `hvcall_flush_ex()` (`viridian.c:780`), returns `HVM_HCALL_preempted` without modifying `regs`; `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:136-147`) preserves bit 31 of `regs->eax`, so guest re-execution re-enters `viridian_hypercall()`.
- Checked loop bounds: `vpmask_set()` <= 64 iterations; `hv_vpset_to_vpmask()` <= 64 banks; `send_ipi()` <= `currd->max_vcpus <= HVM_MAX_VCPUS (128)`; `hvcall_flush()` and `hvcall_flush_ex()` complete any `rep_count` in one `paging_flush_tlb()` call without looping `rep_count` times. No guest-controlled unbounded work exists in `viridian.c`.
- Leads produced: None.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every occurrence in `viridian.c`:
  - `viridian.c:118-119` (`cpuid_viridian_leaves`): guaranteed by `guest_cpuid()` (`cpuid.c:233-235`).
  - `viridian.c:312` (`guest_wrmsr_viridian`): guaranteed by `guest_wrmsr()` (`msr.c:613`).
  - `viridian.c:398` (`guest_rdmsr_viridian`): guaranteed by `guest_rdmsr()` (`msr.c:276`).
  - `viridian.c:467, 492` (`viridian_vcpu_init`, `viridian_domain_init`): guaranteed on fresh vCPU/domain allocation.
  - `viridian.c:631` (`hv_vpset_to_vpmask`): `ASSERT_UNREACHABLE()` is guarded by `offsetof + size > sizeof(*vpset)` where `size <= 512` and `sizeof(*vpset) == 528`.
  - `viridian.c:915` (`viridian_hypercall`): guaranteed by `hvm_hypercall()` (`hypercall.c:136`).
  - `viridian.c:1015` (`viridian_hypercall`): `ASSERT_UNREACHABLE()` on unexpected `rc`; every callee returns only `0`, `-EINVAL`, `-ERESTART`, or `-EOPNOTSUPP`.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls appear in `viridian.c`.
- Leads produced: None.

## i. Uninitialized data copied to a guest
- Checked `cpuid_viridian_leaves()` (`viridian.c:112-247`): `guest_cpuid()` initializes `*res = EMPTY_LEAF` (`cpuid.c:178`); leaf 3 designated-initializes `HV_PARTITION_PRIVILEGE_MASK mask` (all 64 bits covered by bitfields including `Reserved1..8`) and assigns full 64-bit `u.mask = mask` before reading `u.lo` and `u.hi`.
- Checked `guest_rdmsr_viridian()` (`viridian.c:392-461`): every non-exception path assigns `*val`; `HV_X64_MSR_CRASH_CTL` designated-initializes `HV_CRASH_CTL_REG_CONTENTS ctl = { .u.CrashNotify = 1 }` (zeroing all 63 reserved bits).
- Checked `viridian_hypercall()` (`viridian.c:913, 1022-1032`): `union hypercall_output output = {};` zero-initializes all fields including `rsvd1` and `rsvd2` before returning via `regs->rax`/`regs->rdx`.
- Checked `viridian_save_domain_ctxt()` (`viridian.c:1100`) and `viridian_save_vcpu_ctxt()` (`viridian.c:1138`, dom0-only): both zero-initialize `ctxt = {}` including padding.
- Leads produced: None.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked `viridian_hypercall()` (`viridian.c:917-933, 1022-1032`): handles `X86_MODE_64BIT` and `X86_MODE_32BIT` explicitly (`(regs->rdx << 32) | regs->eax`, `(regs->rbx << 32) | regs->ecx`, `(regs->rdi << 32) | regs->esi` with 32-bit unsigned `eax`/`ecx`/`esi` zero-extended; returns `output.raw >> 32` in `rdx` and `(uint32_t)output.raw` in `rax`). Other modes (`16BIT`, `REAL`) fall to `out` with `rc = 0` without writing `rax`/`rdx` (`VM86` rejected in `hvm_hypercall()`).
- Checked PV/HVM/PVH reachability under Qubes defaults: PV domains cannot satisfy `is_viridian_domain(d)` (`hvm.h:524-525`). `qubes-core-admin/templates/libvirt/xen.xml:79-84` emits `<viridian/>` for `vm.virt_mode != 'pv'`, and `tools/libs/light/libxl_x86.c:471-474` invokes `hvm_set_viridian_features()` only when `info->type == LIBXL_DOMAIN_TYPE_HVM`, enabling `HVM_PARAM_VIRIDIAN` on every HVM qube (`sys-net`, `sys-usb`, HVM AppVMs/Standalones) while leaving `HVM_PARAM_VIRIDIAN == 0` on PVH qubes.
- Checked cross-vCPU effects: `hvcall_flush()`/`hvcall_flush_ex()` flush only `current->domain` vCPUs via `paging_flush_tlb()`; `send_ipi()` targets only `currd->vcpu[vp]` (`vp < currd->max_vcpus`) when `vlapic_enabled(vlapic)` holds.
- Leads produced: None.

## k. XSM checks (stub domain / driver domain)
- Checked all entry points into `viridian.c`: guest CPUID/MSR/hypercall entry points act solely on `current` / `current->domain`; HVM save/restore callbacks (`viridian_save_domain_ctxt`, `viridian_load_domain_ctxt`, `viridian_save_vcpu_ctxt`, `viridian_load_vcpu_ctxt`) are reachable only via `XEN_DOMCTL_gethvmcontext`/`gethvmcontext_partial`/`sethvmcontext` behind `xsm_domctl(XSM_PRIV, d, op)` (`xen/include/xsm/dummy.h:151-175`); init/deinit functions run only during privileged domain lifecycle.
- Checked `HVMOP_set_param(HVM_PARAM_VIRIDIAN)` (`xen/arch/x86/hvm/hvm.c:4137, 4179-4239`): gated by `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`dummy.h:548-553`), permitting a stub domain to set `HVM_PARAM_VIRIDIAN` once from `0` to a valid `HVMPV_*` mask on its target HVM domain (under Qubes defaults, HVM domains already have `HVM_PARAM_VIRIDIAN` set non-zero by libxl, so `hvm_allow_set_param` returns `-EEXIST` for any different value; `d->arch.hvm.viridian` and `v->arch.hvm.viridian` are allocated unconditionally in `hvm_domain_initialise()`/`hvm_vcpu_initialise()`).
- Leads produced: None.

## l. Chunk's own XSA history (`XSA-472`, `XSA-475`)
- **XSA-472** (`45729a510a35`, CVE-2025-58143; sibling commits `3a7b4f2897a3` and `5776a2e9db01`): added `vd->lock` (`viridian.c:497`, `time.c:111,344`) to serialize concurrent `HV_X64_MSR_REFERENCE_TSC` page map/unmap operations, plus `NULL` checks on `rt->ptr` and `vv->simp.ptr`. Checked all other page mapping sites in `viridian.c`: `enable_hypercall_page()` (`viridian.c:272-304`) uses only local `page` and temporary `__map_domain_page()` without storing a shared pointer in `vd`; `viridian_map_guest_page()` (`viridian.c:1047-1078`) and `viridian_unmap_guest_page()` (`viridian.c:1080-1093`) balance references and are serialized by `vd->lock` (`reference_tsc`) or per-vCPU execution (`vp_assist`, `simp`).
- **XSA-475** (`36e90c4ef1f2`, CVE-2025-58147; `cc64c245023c`, CVE-2025-58148): replaced `ASSERT(vp < HVM_MAX_VCPUS)` with `if ( vp >= HVM_MAX_VCPUS ) break;` in `vpmask_set()` (`viridian.c:565-566`), and replaced `for_each_vp(vpmask, vp)` with `bitmap_for_each(vp, vpmask->mask, currd->max_vcpus)` in `send_ipi()` (`viridian.c:796`). Checked all other `vpmask` and `d->vcpu[]` indexing in `viridian.c`: `hv_vpset_to_vpmask()` checks `offsetof + size <= sizeof(*vpset)` and iterates at most 64 banks; `vpmask_set()` bounds every `__set_bit()` to `< HVM_MAX_VCPUS`; `send_ipi()` bounds every `currd->vcpu[vp]` access to `< currd->max_vcpus`.
- Leads produced: None.
