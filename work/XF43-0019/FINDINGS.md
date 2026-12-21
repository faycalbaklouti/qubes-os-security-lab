# Findings — X43-0019 (`xen/arch/x86/hvm/hvm.c:2872-4246`)

## LEAD X43-0019-01 | xen/arch/x86/hvm/hvm.c:3620 | Wrong `array_index_nospec()` bound (`88` instead of `11`) on `uint64_t *fixed_range_base` in `hvm_msr_read_intercept()`

- **Path from attacker to the line**:
  - Guest executes `RDMSR` with `ECX` set to an attacker-chosen MSR index.
  - Intel VT-x: `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4527`) -> `hvm_msr_read_intercept(regs->ecx, &msr_content)` (`xen/arch/x86/hvm/hvm.c:3554`).
  - AMD SVM: `svm_vmexit_handler()` -> `svm_do_msr_access()` (`xen/arch/x86/hvm/svm/svm.c:2098`) -> `hvm_msr_read_intercept(regs->ecx, &msr_content)` (`xen/arch/x86/hvm/hvm.c:3554`).
  - Emulated `RDMSR`: `hvmemul_read_msr()` (`xen/arch/x86/hvm/emulate.c:2413`) -> `hvm_msr_read_intercept(reg, val)` (`xen/arch/x86/hvm/hvm.c:3554`).
  - Reaches `hvm.c:3620-3621` (`MSR_MTRRfix16K_80000` / `MSR_MTRRfix16K_A0000`) and `hvm.c:3627-3628` (`MSR_MTRRfix4K_C0000...MSR_MTRRfix4K_F8000`).

- **What the attacker controls and what goes wrong**:
  - The guest controls the 32-bit `msr` operand (`regs->ecx`).
  - In `xen/arch/x86/include/asm/mtrr.h:17,35-39`, `fixed_ranges` is an 88-byte array of `uint8_t` (`mtrr_type`), which holds `NUM_FIXED_MSR` (`11`) 64-bit MSR values:
    ```c
    typedef u8 mtrr_type;
    #define NUM_FIXED_RANGES 88
    #define NUM_FIXED_MSR 11
    struct mtrr_state {
        struct mtrr_var_range *var_ranges;
        mtrr_type fixed_ranges[NUM_FIXED_RANGES];
    ```
  - In `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3562,3615-3629`), `fixed_ranges` is cast to `uint64_t *fixed_range_base` (11 elements), but both `array_index_nospec()` calls pass `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (`88`) instead of `NUM_FIXED_MSR` (`11`):
    ```c
    fixed_range_base = (uint64_t *)v->arch.hvm.mtrr.fixed_ranges;
    ...
    case MSR_MTRRfix16K_80000:
    case MSR_MTRRfix16K_A0000:
        if ( !d->arch.cpuid->basic.mtrr )
            goto gp_fault;
        index = msr - MSR_MTRRfix16K_80000;
        *msr_content = fixed_range_base[array_index_nospec(index + 1,
                                   ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges))];
        break;
    case MSR_MTRRfix4K_C0000...MSR_MTRRfix4K_F8000:
        if ( !d->arch.cpuid->basic.mtrr )
            goto gp_fault;
        index = msr - MSR_MTRRfix4K_C0000;
        *msr_content = fixed_range_base[array_index_nospec(index + 3,
                                   ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges))];
        break;
    ```
  - Consequences:
    - `shown`: Architecturally, the `switch` case ranges restrict `index + 1` to `1..2` and `index + 3` to `3..10` (all `< 11`), so no architectural out-of-bounds read occurs. However, `array_index_nospec()` clamps the speculative index against `88` instead of `11`, allowing speculative indices `11..87` on `uint64_t *fixed_range_base`, i.e. reads up to `87 * 8 = 696` bytes from `v->arch.hvm.mtrr.fixed_ranges` (`616` bytes past the end of `fixed_ranges`). In `struct hvm_vcpu` (`asm/hvm/vcpu.h:157-174`) and `struct arch_vcpu` (`asm/domain.h:620-679`), the 616 bytes following `fixed_ranges` span host pointers and state in `v->arch` (`cr3`, `xsave_area`, `paging`, `msrs`) and potentially beyond the end of `struct vcpu`.
    - `inferred`: Whether a guest can convert the speculatively loaded `*msr_content` into a measurable microarchitectural side channel depends on downstream speculative execution in the caller (`vmx_vmexit_handler` / `svm_do_msr_access`), which stores `*msr_content` into `regs->rax`/`regs->rdx` before VM-entry; no concrete disclosure gadget after `*msr_content` is shown here.

- **Preconditions under Qubes defaults**:
  - Any HVM or PVH qube (AppVM, `sys-net`, `sys-usb`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes `r43/xen/.config`, so `array_index_nospec()` is active and emits a mask against `88` rather than `11`.
  - `d->arch.cpuid->basic.mtrr` must be set (true by default for HVM/PVH guests on x86 hosts with MTRRs).
  - Could not establish from source review alone whether a guest can reliably observe the speculatively loaded value through a microarchitectural side channel on target CPUs.

- **Decisive observation for a lab test**:
  - Disassembling `hvm_msr_read_intercept` in the built Qubes `xen-syms` binary will show the branchless `array_index_nospec` mask comparing `index + 1` / `index + 3` against `88` (`0x58` / `0x57`) instead of `11` (`0xb` / `0xa`) before indexing `(uint64_t *)fixed_ranges` with scale `* 8`. A patch changing both bounds to `NUM_FIXED_MSR` (or `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges) / sizeof(*fixed_range_base)`) will change the compiled mask bound to `11`.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present unchanged at `xen/arch/x86/hvm/hvm.c:3597-3598,3604-3605`. Introduced by commit `f178a00c3017` (`x86/hvm: block speculative out-of-bound accesses`, 2019-02-12); no later fix commit in `git log -L :hvm_msr_read_intercept:xen/arch/x86/hvm/hvm.c`.
  - `xsa-history.tsv`: not covered by any listed XSA (XSA-273/speculative hardening series introduced the flawed bound).
  - Tracker (`/srv/qubes-lab/tracker`): already tracked from the `r44` review wave as `X44-0037-01` in `work/XV-004/VERIFY.md:166-167`.

- **Other tree (`r44`)**:
  - Same code present in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/hvm.c:3595-3596,3602-3603`.

- **Variants**:
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_msr_read_intercept` top hits checked: `vmx_msr_read_intercept` (`vmx.c:3336`), `hvm_msr_write_intercept` (`hvm.c:3667` -> `LEAD X43-0019-02`), `svm_msr_read_intercept` (`svm.c:1708` -> see `osvw.raw` unhardened index at `svm.c:1878`), `nvmx_msr_read_intercept` (`vvmx.c:2163`, nested VMX off by default), `hvmemul_read_msr` (`emulate.c:2408`).
  - `xenidx.py query --tree r43 "array_index_nospec with wrong array element size or byte array cast to uint64_t"` and grep of all `array_index_nospec` sites under `xen/arch/x86/hvm/` (`vmsi.c`, `hpet.c`, `vioapic.c`, `dm.c`, `vlapic.c`, `hvm.c`): all other sites match the indexed pointer's element type (`var_range_base` uses `2 * VCNT`, `hpet.timers` uses `ARRAY_SIZE`, `vlapic` uses `PAGE_SIZE` / `sizeof(readable) * 8` for bitmaps). No other wrong-element-size `array_index_nospec` found in `xen/arch/x86/hvm/`.

- **Optional features / modes / parameters**:
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: Qubes default `=y` (`r43/xen/.config`); guest cannot change it.
  - `CPUID.01H:EDX.MTRR` (`d->arch.cpuid->basic.mtrr`): Qubes default enabled for HVM/PVH guests whenever host CPU has MTRRs (`xen/include/public/arch-x86/cpufeatureset.h:94` marked `S` / standard default); guest cannot change it.

- **Ratings**:
  - `defect: high` — the `array_index_nospec()` bound is objectively 8x too large (`ARRAY_SIZE` of a `u8[88]` array passed to index a `uint64_t *` pointer).
  - `trigger under Qubes defaults: low` — any HVM/PVH guest reaches the line with an arbitrary `msr` value, but the defect is speculative-only (architecturally bounded by `switch`) and no downstream Spectre v1 disclosure gadget consuming `*msr_content` was demonstrated.

---

## LEAD X43-0019-02 | xen/arch/x86/hvm/hvm.c:3752 | Missing `array_index_nospec()` on guest-controlled MTRR write indices in `hvm_msr_write_intercept()`

- **Path from attacker to the line**:
  - Guest executes `WRMSR` with attacker-chosen `ECX` (`msr`) and `EDX:EAX` (`msr_content`).
  - Intel VT-x: `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4542`) -> `hvm_msr_write_intercept(regs->ecx, msr_fold(regs), true)` (`xen/arch/x86/hvm/hvm.c:3667`).
  - AMD SVM: `svm_vmexit_handler()` -> `svm_do_msr_access()` (`xen/arch/x86/hvm/svm/svm.c:2103`) -> `hvm_msr_write_intercept(...)`.
  - Emulated `WRMSR`: `hvmemul_write_msr()` (`xen/arch/x86/hvm/emulate.c:2426`) -> `hvm_msr_write_intercept(...)`.
  - Reaches `hvm.c:3752-3755` (`MSR_MTRRfix16K_*`), `hvm.c:3760-3763` (`MSR_MTRRfix4K_*`) -> `mtrr_fix_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:408-429`), and `hvm.c:3768-3773` (`MSR_IA32_MTRR_PHYSBASE/MASK`) -> `mtrr_var_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:431-472`).

- **What the attacker controls and what goes wrong**:
  - The guest controls both the 32-bit `msr` index (`regs->ecx`) and the 64-bit `msr_content` (`regs->edx:eax`).
  - Unlike `hvm_msr_read_intercept()` immediately above it (`hvm.c:3620-3639`), neither `hvm_msr_write_intercept()` nor its MTRR setter callees apply `array_index_nospec()` to the `msr`-derived indices:
    ```c
    /* xen/arch/x86/hvm/hvm.c:3748-3774 */
    case MSR_MTRRfix16K_80000:
    case MSR_MTRRfix16K_A0000:
        if ( !d->arch.cpuid->basic.mtrr )
            goto gp_fault;
        index = msr - MSR_MTRRfix16K_80000 + 1;
        if ( !mtrr_fix_range_msr_set(v->domain, &v->arch.hvm.mtrr,
                                     index, msr_content) )
            goto gp_fault;
        break;
    case MSR_MTRRfix4K_C0000...MSR_MTRRfix4K_F8000:
        if ( !d->arch.cpuid->basic.mtrr )
            goto gp_fault;
        index = msr - MSR_MTRRfix4K_C0000 + 3;
        if ( !mtrr_fix_range_msr_set(v->domain, &v->arch.hvm.mtrr,
                                     index, msr_content) )
            goto gp_fault;
        break;
    case MSR_IA32_MTRR_PHYSBASE(0)...MSR_IA32_MTRR_PHYSMASK(MTRR_VCNT_MAX - 1):
        if ( !d->arch.cpuid->basic.mtrr )
            goto gp_fault;
        index = msr - MSR_IA32_MTRR_PHYSBASE(0);
        if ( ((index / 2) >=
              MASK_EXTR(v->arch.hvm.mtrr.mtrr_cap, MTRRcap_VCNT)) ||
             !mtrr_var_range_msr_set(v->domain, &v->arch.hvm.mtrr,
                                     msr, msr_content) )
            goto gp_fault;
        break;
    ```
  - Inside `mtrr_fix_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:413,422`) and `mtrr_var_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:438-446,464`), the unchecked `row` / `index` is immediately used to read `fixed_range_base[row]` / `var_range_base[index]` and branch on equality against attacker-controlled `msr_content`:
    ```c
    if ( fixed_range_base[row] != msr_content )
    ...
    if ( var_range_base[index] == msr_content )
        return 1;
    ```
  - Consequences:
    - `shown`: Architecturally, the `switch` cases and `(index / 2) >= VCNT` check bound `row` to `1..10` and `index` to `0..(2 * VCNT - 1)` (`0..15` for guests, since `hvm_vcpu_cacheattr_init` allocates `MTRR_VCNT = 8` pairs at `mtrr.c:111,123`). Under speculative misprediction of the `switch` or `VCNT` branch, however, there is no `array_index_nospec()` barrier, so `fixed_range_base[row]` and `var_range_base[index]` can speculatively load arbitrary 64-bit words at an attacker-chosen 32-bit unsigned index (`0..0xffffffff`, up to +32 GiB from `v->arch.hvm.mtrr.fixed_ranges` or the heap-allocated `v->arch.hvm.mtrr.var_ranges`) and execute a branch dependent on comparing the loaded 64-bit value against attacker-controlled `msr_content`.
    - `inferred`: Whether that comparison branch (`fixed_range_base[row] != msr_content` / `var_range_base[index] == msr_content`) yields a practical speculative leak oracle (e.g., via branch/cache timing differences when guessing 64-bit values or via speculative follow-on memory accesses in `mtrr_*_msr_set`) was not tested on hardware.

- **Preconditions under Qubes defaults**:
  - Any HVM or PVH qube (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `d->arch.cpuid->basic.mtrr` enabled by default).
  - Could not establish practical exploitability of the speculative compare-and-branch gadget on Qubes bare-metal CPUs from source review alone.

- **Decisive observation for a lab test**:
  - Disassembling `hvm_msr_write_intercept`, `mtrr_fix_range_msr_set`, and `mtrr_var_range_msr_set` in Qubes `xen-syms` will show direct indexed loads from `fixed_range_base[row]` and `var_range_base[index]` without any `array_index_nospec` clamping mask (unlike `hvm_msr_read_intercept` right above it). Adding `array_index_nospec(index, NUM_FIXED_MSR)` and `array_index_nospec(index, 2 * VCNT)` (or clamping inside `mtrr_{fix,var}_range_msr_set`) closes the hardening gap.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present unchanged at `xen/arch/x86/hvm/hvm.c:3726-3747` and `xen/arch/x86/hvm/mtrr.c:412-450`. Commit `f178a00c3017` hardened `hvm_msr_read_intercept` but did not update `hvm_msr_write_intercept` or `hvm/mtrr.c`.
  - `xsa-history.tsv`: not covered by any listed XSA.
  - Tracker (`/srv/qubes-lab/tracker`): already tracked from the `r44` review wave as `X44-0037-02` (and `X44-0041-02`) in `work/XV-004/VERIFY.md:169-170`.

- **Other tree (`r44`)**:
  - Same code present in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/hvm.c:3724-3750` and `xen/arch/x86/hvm/mtrr.c:412-450`.

- **Variants**:
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_msr_write_intercept` top hits checked: `svm_msr_write_intercept` (`svm.c:1900`), `hvm_msr_read_intercept` (`hvm.c:3554` -> `LEAD X43-0019-01`), `vmx_msr_write_intercept` (`vmx.c:3559`), `hvmemul_write_msr` (`emulate.c:2421`), `svm_msr_read_intercept` (`svm.c:1708`).
  - `xenidx.py query --tree r43 "MTRR or MSR write indexing array from guest MSR number without array_index_nospec"` hits checked: `vmx_write_guest_msr`, `guest_rdmsr_xen`, `guest_wrmsr_xen`, `guest_wrmsr_viridian`, `guest_wrmsr` (none index arrays directly from raw `msr` without bounds/switch-only constants except `svm_msr_read_intercept` at `xen/arch/x86/hvm/svm/svm.c:1878`, which computes `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]` without `array_index_nospec`, outside this chunk).

- **Optional features / modes / parameters**:
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: Qubes default `=y` (`r43/xen/.config`); guest cannot change it.
  - `CPUID.01H:EDX.MTRR` (`d->arch.cpuid->basic.mtrr`): Qubes default enabled (`cpufeatureset.h:94`); guest cannot change it.

- **Ratings**:
  - `defect: medium` — clear Spectre-v1 hardening omission inconsistent with `hvm_msr_read_intercept` on the exact same guest-controlled MTRR MSR indices.
  - `trigger under Qubes defaults: low` — reachable by any HVM/PVH guest, but speculative-only with no demonstrated disclosure channel beyond a speculative 64-bit equality branch.

---

## LEAD X43-0019-03 | xen/arch/x86/hvm/hvm.c:3973 | `hvm_latch_shinfo_size()` allows runtime `has_32bit_shinfo` toggling without locking or event-channel bounds checks

- **Path from attacker to the line**:
  - Path 1 (hypercall): HVM/PVH guest calls `HVMOP_set_param` (`do_hvm_op` -> `hvmop_set_param` `hvm.c:4444` -> `hvm_set_param` `hvm.c:4265` with `index == HVM_PARAM_CALLBACK_IRQ`) -> `hvm_latch_shinfo_size(d)` (`xen/arch/x86/hvm/hvm.c:3963`).
  - Path 2 (MSR): HVM/PVH guest writes the Xen hypercall page MSR (`guest_wrmsr_xen` `xen/arch/x86/traps.c:1003` -> `init_hypercall_page` `xen/arch/x86/domain.c:192` -> `hvm_init_hypercall_page` `hvm.c:3990`) -> `hvm_latch_shinfo_size(d)` (`xen/arch/x86/hvm/hvm.c:3963`).

- **What the attacker controls and what goes wrong**:
  - An HVM/PVH guest controls its execution mode (64-bit long mode vs 32-bit compatibility/protected mode) on any of its vCPUs and can invoke `hvm_latch_shinfo_size(d)` arbitrarily many times while the domain is running:
    ```c
    /* xen/arch/x86/hvm/hvm.c:3963-3986 */
    static void hvm_latch_shinfo_size(struct domain *d)
    {
        if ( current->domain == d )
        {
            d->arch.has_32bit_shinfo = (hvm_guest_x86_mode(current) != 8);
            ...
            update_domain_wallclock_time(d);
        }
    }
    ```
  - `d->arch.has_32bit_shinfo` is overwritten with no lock, no one-shot check, and no check against already-allocated 2-level event channel ports (`d->valid_evtchns`), even though `BITS_PER_EVTCHN_WORD(d)` (`xen/include/xen/sched.h:66`) and `max_evtchns(d)` (`xen/common/event_channel.h:8`) depend directly on `has_32bit_shinfo(d)` (4096 ports when false vs 1024 ports when true).
  - Consequences:
    - `shown`: If a domain with `d->max_evtchn_port >= 1024` allocates a 2-level event channel port `>= 1024` while in 64-bit mode (`has_32bit_shinfo == 0`) and then invokes `hvm_latch_shinfo_size(d)` from 32-bit mode (`has_32bit_shinfo = 1`), `max_ports` shrinks from `4096` to `1024`. Subsequent calls to `evtchn_2l_is_pending()` (`xen/common/event_2l.c:76`, reachable via `SCHEDOP_poll` -> `evtchn_port_poll` `xen/include/xen/event.h:295`) or `evtchn_2l_is_masked()` (`xen/common/event_2l.c:87`, reachable via `pirq_guest_eoi` `xen/arch/x86/irq.c:1546`) hit `ASSERT(port < max_ports)` and panic a debug Xen host.
    - `shown`: On release builds (`CONFIG_DEBUG` unset), `evtchn_2l_is_pending` and `evtchn_2l_is_masked` guard with `port < max_ports` / `port >= max_ports`, while `evtchn_2l_set_pending()` (`event_2l.c:32-37`), `evtchn_2l_clear_pending()` (`event_2l.c:48`), and `evtchn_2l_unmask()` (`event_2l.c:61-64`) perform bitops for `port` in `1024..4095` past `compat_shared_info.evtchn_pending[32]` / `evtchn_mask[32]` and `port / 32` (`32..127`) past `compat_vcpu_info.evtchn_pending_sel`. Byte offset analysis shows those bitops still stay inside the guest's own 4 KB `d->shared_info` page (`0x800 + 511 = 0x9ff < 0x1000`, `0x880 + 511 = 0xa7f < 0x1000`) and 64-byte `vcpu_info` (`4 + 15 = 19 < 64`), so they corrupt only the guest's own shared structures rather than adjacent Xen heap memory.
    - `shown`: `d->arch.has_32bit_shinfo` is mutated concurrently without synchronization against `shared_info()` / `vcpu_info()` / `update_domain_wallclock_time()` readers, though all struct variants share the same 4 KB `shared_info` page and 64-byte `vcpu_info` (`BUILD_BUG_ON(sizeof(*info) != sizeof(info->compat))` at `xen/common/domain.c:1633`).

- **Preconditions under Qubes defaults**:
  - Any HVM or PVH guest can reach `hvm_latch_shinfo_size(d)` and toggle `has_32bit_shinfo`.
  - Reaching `port >= 1024` requires `d->max_evtchn_port >= 1024`, which is **not** true under Qubes defaults because `libxl` sets `b_info->event_channels = 1023` by default (`tools/libs/light/libxl_create.c:312-313,707`) and neither `qubes-core-admin` nor `qubes-core-libvirt` overrides it.
  - Triggering the `ASSERT(port < max_ports)` host crash additionally requires `CONFIG_DEBUG=y`, which is **off** in Qubes (`r43/xen/.config`: `# CONFIG_DEBUG is not set`).

- **Decisive observation for a lab test**:
  - On a debug Xen build with a test HVM domain configured with `max_event_channels >= 1024` (e.g. `2048`), allocating 2-level event channel port `1024` in 64-bit mode, switching a vCPU to 32-bit compatibility mode to call `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ, ...)`, and polling port `1024` via `SCHEDOP_poll` will hit `Assertion 'port < max_ports' failed at common/event_2l.c:76`.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present unchanged at `xen/arch/x86/hvm/hvm.c:3930-3955` (only style cleanup `dd05f7c8dd` replacing `8` with `X86_MODE_64BIT`).
  - `xsa-history.tsv`: not covered by any listed XSA.
  - Tracker (`/srv/qubes-lab/tracker`): already tracked from the `r44` review wave as `X44-0037-03` in `work/XV-004/VERIFY.md:172-174`.

- **Other tree (`r44`)**:
  - Same logic present in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/hvm.c:3927-3952`.

- **Variants**:
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_latch_shinfo_size` and `xenidx.py query --tree r43 "changing has_32bit_shinfo or 32-bit shared_info mode dynamically at runtime"` checked: `switch_compat()` (`xen/arch/x86/pv/domain.c:231-302`) only permits setting `has_32bit_shinfo = 1` when `domain_tot_pages(d) == 0` (before any guest execution) and only on PV32 (which is off in Qubes). `update_runstate_area()` (`xen/common/domain.c:1728`) uses a latched per-registration flag `runstate_guest_area_compat` rather than `has_32bit_shinfo` for physical runstate areas. No other runtime `has_32bit_shinfo` writer exists in `r43`.

- **Optional features / modes / parameters**:
  - `max_event_channels` (`b_info->event_channels`): Qubes/libxl default `1023` (`tools/libs/light/libxl_create.c:312-313`; not overridden by `qubes-core-admin` or `qubes-core-libvirt`); guest cannot change it.
  - 2-level event channel ABI (`evtchn_2l_init`): Xen default at domain creation (`xen/common/event_channel.c:1553`); guest controls whether it switches to FIFO via `EVTCHNOP_init_control` or stays on 2-level (and can reset back to 2-level via `EVTCHNOP_reset`).
  - `CONFIG_DEBUG`: Qubes default unset (`r43/xen/.config`); guest cannot change it.

- **Ratings**:
  - `defect: medium` — runtime toggling of `has_32bit_shinfo` breaks the 2-level event channel `port < max_ports` invariant (`ASSERT` crash on debug builds and out-of-field writes inside guest `shared_info`/`vcpu_info` on release builds).
  - `trigger under Qubes defaults: low` — default `max_evtchn_port = 1023` prevents allocating port `>= 1024`, and `CONFIG_DEBUG` is disabled in Qubes release Xen, so no host crash or Xen memory corruption occurs under Qubes defaults.

---

## LEAD X43-0019-04 | xen/arch/x86/hvm/hvm.c:4115 | `hvm_s3_resume()` clears `is_s3_suspended` and unpauses the domain without `domain_lock(d)`, racing with `hvm_s3_suspend()`

- **Path from attacker to the line**:
  - Compromised PV64 stub domain (`current->domain->target == d`) calls `HVMOP_set_param` on its target HVM domain `d` with `index == HVM_PARAM_ACPI_S_STATE` and `value == 3` (suspend) or `value == 0` (resume):
  - `do_hvm_op()` -> `hvmop_set_param()` (`xen/arch/x86/hvm/hvm.c:4444`) -> `hvm_set_param()` (`hvm.c:4254`) -> `hvm_allow_set_param()` (`hvm.c:4174,4214-4219`, allowed because `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` passes `XSM_DM_PRIV` at `xen/include/xsm/dummy.h:94` and `d != current->domain`) -> `hvm_set_param()` (`hvm.c:4314-4317`) -> `hvm_s3_suspend(d)` (`hvm.c:4077`) / `hvm_s3_resume(d)` (`hvm.c:4113`).

- **What the attacker controls and what goes wrong**:
  - `hvm_s3_suspend()` (`xen/arch/x86/hvm/hvm.c:4077-4111`) publishes `d->arch.hvm.is_s3_suspended = true` at line `4085` **before** resetting vCPUs, emulated devices, and `d->vcpu[0]`, holding `domain_lock(d)` across lines `4082-4110`:
    ```c
    static void hvm_s3_suspend(struct domain *d)
    {
        struct vcpu *v;

        domain_pause(d);
        domain_lock(d);

        if ( d->is_dying || (d->vcpu == NULL) || (d->vcpu[0] == NULL) ||
             test_and_set_bool(d->arch.hvm.is_s3_suspended) )
        {
            domain_unlock(d);
            domain_unpause(d);
            return;
        }

        for_each_vcpu ( d, v )
        {
            int rc;

            vlapic_reset(vcpu_vlapic(v));
            rc = vcpu_reset(v);
            ASSERT(!rc);
        }

        vpic_reset(d);
        vioapic_reset(d);
        pit_reset(d);
        rtc_reset(d);
        pmtimer_reset(d);
        hpet_reset(d);

        hvm_vcpu_reset_state(d->vcpu[0], 0xf000, 0xfff0);

        domain_unlock(d);
    }
    ```
  - `hvm_s3_resume()` (`xen/arch/x86/hvm/hvm.c:4113-4123`) does **not** acquire `domain_lock(d)`:
    ```c
    static void hvm_s3_resume(struct domain *d)
    {
        if ( test_and_clear_bool(d->arch.hvm.is_s3_suspended) )
        {
            struct vcpu *v;

            for_each_vcpu( d, v )
                hvm_set_guest_tsc(v, 0);
            domain_unpause(d);
        }
    }
    ```
  - If `hvm_s3_resume(d)` runs concurrently with `hvm_s3_suspend(d)` after line `4085` and before line `4110`, `test_and_clear_bool(is_s3_suspended)` succeeds immediately, `hvm_s3_resume` calls `hvm_set_guest_tsc(v, 0)` and `domain_unpause(d)` (dropping `d->pause_count` back to `0`) while `hvm_s3_suspend` is still holding `domain_lock(d)` and executing `vcpu_reset()`, `hpet_reset()`, `rtc_reset()`, `vioapic_reset()`, and `hvm_vcpu_reset_state()`.
  - Consequences:
    - `shown`: **Host AB-BA deadlock**: `hvm_s3_suspend()` holds `domain_lock(d)` while calling `vcpu_reset(v)` (`hvm.c:4097` -> `vcpu_pause(v)` at `xen/common/domain.c:1515`) and `hvm_vcpu_reset_state(d->vcpu[0], ...)` (`hvm.c:4108` -> `hvm_update_guest_cr()` / `hvm_set_segment_register()` -> `vmx_vmcs_enter(v)` -> `vcpu_pause(v)` at `xen/arch/x86/hvm/vmx/vmcs.c:864`). Normally `v` is already paused by line `4081`, so `vcpu_pause(v)` does not wait; once a concurrent `hvm_s3_resume()` calls `domain_unpause(d)`, an unpaused vCPU of `d` can resume execution on another pCPU and enter a path waiting on `domain_lock(d)` (e.g., `map_guest_area`, `vcpu_op`, SIPI reset) while `hvm_s3_suspend` holds `domain_lock(d)` and spins forever in `vcpu_pause(v)` (`vcpu_sleep_sync`), deadlocking two pCPUs and triggering a host NMI watchdog panic.
    - `shown`: **Unlocked device/HPET state corruption**: `hpet_reset(d)` (`xen/arch/x86/hvm/hpet.c:773-780`) calls `hpet_deinit(d)` followed by `hpet_set(domain_vhpet(d))` (`hpet.c:708-737`), which runs `memset(h, 0, sizeof(HPETState))` and `rwlock_init(&h->lock)` without holding `h->lock`. If an unpaused vCPU of `d` concurrently accesses HPET MMIO (holding `h->lock` or linking `h->pt[i]` into `tm_list`), `memset(h, 0, ...)` zeroes the live rwlock and active periodic-timer list links (`h->pt[i]`), corrupting Xen timer lists and leading to a host null-pointer dereference/crash. Likewise `rtc_reset`, `vpic_reset`, `vioapic_reset`, and `pit_reset` mutate device/timer state assuming `d` remains paused.
    - `shown`: On AMD SVM, `hvm_vcpu_reset_state()` calls `svm_set_segment_register()` (`xen/arch/x86/hvm/svm/svm.c:692`), which asserts `ASSERT(v == current || !vcpu_runnable(v))` and directly writes the VMCB of a potentially running vCPU.

- **Preconditions under Qubes defaults**:
  - Requires two concurrent callers invoking `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 3)` and `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 0)` on the same target HVM domain `d`.
  - Under Qubes OS defaults, HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs) run with a PV64 Linux stub domain (`qubes-core-admin/templates/libvirt/xen.xml:195-197`), which passes `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)`. However, `libxl` hardcodes `dm_config->b_info.max_vcpus = 1` for stub domains (`tools/libs/light/libxl_dm.c:2329`), and `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)` is synchronous (no preemption continuation). Thus a single-vCPU Qubes stub domain cannot race `hvm_s3_suspend` against `hvm_s3_resume` alone; triggering the race requires either (a) a stub domain configured with `>= 2` vCPUs, or (b) a compromised 1-vCPU stub domain racing its S3 suspend/resume hypercall against a concurrent dom0 S3 resume (`libxl_domain_s3_resume`) for the same HVM domain.
  - Could not establish whether any Qubes configuration or user setting spawns a multi-vCPU stub domain or triggers dom0 S3 resume concurrently with a live stub domain during host suspend/resume.

- **Decisive observation for a lab test**:
  - In a test setup with an HVM domain `d` and two concurrent callers permitted by `XSM_TARGET` (e.g., a 2-vCPU stub domain or stubdom + dom0) issuing `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 3)` and `0` in a tight loop while `d` runs vCPUs performing HPET MMIO / `domain_lock`-taking hypercalls, observe `d`'s `pause_count` dropping to `0` while `hvm_s3_suspend` still holds `domain_lock(d)` (leading to a host watchdog hang in `vcpu_sleep_sync` / `domain_lock`, `svm_set_segment_register` assertion on debug AMD, or HPET timer-list crash). Wrapping `hvm_s3_resume`'s body in `domain_lock(d)` / `domain_unlock(d)` (or moving `is_s3_suspended = true` after resets under `domain_lock`) eliminates the race.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present unchanged at `xen/arch/x86/hvm/hvm.c:4043-4089`. `hvm_s3_resume` has had no locking since original commit `509529e991` (`x86 hvm: Xen interface and implementation for virtual S3`).
  - `xsa-history.tsv`: XSA-45 (`4939f9a6dee4`) touched `hvm_s3_suspend` for `vcpu_reset()` return code, but did not address `hvm_s3_resume` synchronization.
  - Tracker (`/srv/qubes-lab/tracker`): already tracked from the `r44` review wave as `X44-0037-04` in `work/XV-004/VERIFY.md:175-177`.

- **Other tree (`r44`)**:
  - Identical code present in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/hvm.c:4040-4086`.

- **Variants**:
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_s3_resume` and `xenidx.py query --tree r43 "domain suspend or resume unpausing domain without domain_lock racing with reset"` checked: `domain_resume()` (`xen/common/domain.c:1127-1152`) properly wraps its state update with `domain_pause(d)` + `spin_lock(&d->shutdown_lock)` + `domain_unpause(d)`. `hvm_do_resume`, `svm_do_resume`, and `vmx_do_resume` are per-vCPU resume hooks on context switch, not cross-domain S3 resume. No other unserialized suspend/resume pair found.

- **Optional features / modes / parameters**:
  - HVM stub domain (`device_model_stubdomain`): Qubes default enabled (`type="stubdom-linux"`) for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-197`); guest cannot change it.
  - Stub domain vCPU count (`dm_config->b_info.max_vcpus`): Qubes/libxl default `1` (`tools/libs/light/libxl_dm.c:2329`); guest/stubdom cannot change it.
  - XSM policy: Qubes default `CONFIG_XSM` unset (`r43/xen/.config`, `qubes-vmm-xen/xen.spec.in:25-26`), so dummy XSM (`XSM_TARGET` allows `src->target == target`) applies; guest/stubdom cannot change it.

- **Ratings**:
  - `defect: high` — missing `domain_lock(d)` in `hvm_s3_resume()` paired with setting `is_s3_suspended` before resets in `hvm_s3_suspend()` produces a direct host deadlock and unlocked device/timer-list corruption.
  - `trigger under Qubes defaults: low` — Qubes stub domains are hardcoded to 1 vCPU (`libxl_dm.c:2329`), so a compromised stub domain cannot self-race both hypercalls and must instead race against a concurrent dom0 S3 resume call (or run in a non-default multi-vCPU stubdom setup).

---

## LEAD X43-0019-05 | xen/arch/x86/hvm/hvm.c:4174 | `hvm_allow_set_param()` grants stub domains write access to toolstack-only HVM params and permits re-setting active `ioreq_gfn` bitmaps via `new_value == value`

- **Path from attacker to the line**:
  - Compromised PV64 stub domain (`current->domain->target == d`) calls `HVMOP_set_param` on its target HVM domain `d`:
  - `do_hvm_op()` -> `hvmop_set_param()` (`xen/arch/x86/hvm/hvm.c:4444`) -> `hvm_set_param()` (`hvm.c:4254`) -> `hvm_allow_set_param(d, index, value)` (`xen/arch/x86/hvm/hvm.c:4167-4246`), returning `0` into `hvm_set_param()` (`hvm.c:4261-4422`).

- **What the attacker controls and what goes wrong**:
  - The stub domain controls `index` (`0..HVM_NR_PARAMS-1`) and 64-bit `new_value` (and can first read current parameter values via `hvm_allow_get_param()` at `hvm.c:4450-4495`, which also uses `XSM_TARGET`).
  - `hvm_allow_set_param()` uses `XSM_TARGET` (`hvm.c:4174`), which allows `src->target == d` (`xen/include/xsm/dummy.h:84-95`), and its `default:` restriction (`hvm.c:4213-4219`) only blocks `d == current->domain`, never distinguishing a stub domain (`XSM_DM_PRIV`) from dom0 (`XSM_PRIV`):
    ```c
    /* xen/arch/x86/hvm/hvm.c:4174-4245 */
    rc = xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param);
    if ( rc )
        return rc;
    ...
    case HVM_PARAM_IDENT_PT:
    case HVM_PARAM_ACPI_S_STATE:
    /* The remaining parameters should not be set by the guest. */
    default:
        if ( d == current->domain )
            rc = -EPERM;
        break;
    }
    ...
    value = d->arch.hvm.params[index];
    switch ( index )
    {
    /* The following parameters should only be changed once. */
    case HVM_PARAM_VIRIDIAN:
    case HVM_PARAM_IOREQ_PFN:
    case HVM_PARAM_BUFIOREQ_PFN:
    case HVM_PARAM_IOREQ_SERVER_PFN:
    case HVM_PARAM_NR_IOREQ_SERVER_PAGES:
    case HVM_PARAM_MCA_CAP:
        if ( value != 0 && new_value != value )
            rc = -EEXIST;
        break;
    ```
  - Two coupled defects result:
    1. **Write-once bypass via `new_value == value`**: Line `4238` returns `0` when `new_value == value` instead of rejecting or short-circuiting before `hvm_set_param()`'s side effects. For `HVM_PARAM_NR_IOREQ_SERVER_PAGES` (`hvm.c:4340-4354`) and `HVM_PARAM_IOREQ_PFN` / `HVM_PARAM_BUFIOREQ_PFN` (`hvm.c:4356-4364`), writing the existing value re-executes `set_bit(i, &d->arch.hvm.ioreq_gfn.mask)` / `set_bit(index, &d->arch.hvm.ioreq_gfn.legacy_mask)`, marking GFNs currently allocated to active ioreq servers as free again.
    2. **Over-broad stubdom (`XSM_DM_PRIV`) privilege on toolstack-only params**: A compromised stub domain can also invoke `HVM_PARAM_IDENT_PT` (which on Intel VMX acquires the global `domctl_lock_acquire()` at `hvm.c:4293` and holds it across `domain_pause(d)` + `paging_update_cr3` + `domain_unpause(d)`), as well as `HVM_PARAM_VIRIDIAN`, `HVM_PARAM_MCA_CAP`, `HVM_PARAM_STORE_PFN`, `HVM_PARAM_CONSOLE_PFN`, `HVM_PARAM_TIMER_MODE`, `HVM_PARAM_HPET_ENABLED`, and `HVM_PARAM_TRIPLE_FAULT_REASON`.
  - Consequences:
    - `shown`: A 1-vCPU compromised stub domain can read `HVM_PARAM_NR_IOREQ_SERVER_PAGES` (e.g., `8` set by `xg_dom_x86.c:709`) and write back the same value `8`, re-setting all bits in `d->arch.hvm.ioreq_gfn.mask` while an ioreq server already holds GFN `base + 0`. Creating a second ioreq server (`XEN_DMOP_create_ioreq_server` + `XEN_DMOP_get_ioreq_server_info`) then allocates the same GFN `base + 0` twice (`xen/arch/x86/hvm/ioreq.c:71-80`), breaking single-ownership of ioreq server GFNs and causing `p2m_remove_page()` failure (`domain_crash(d)` at `hvm/ioreq.c:179-180`). Because `prepare_ring_for_helper()` and `destroy_ring_for_helper()` (`xen/common/memory.c:1898-1997`) track page/type refs and global vmaps per server, no Xen page refcount underflow or cross-domain memory corruption was shown from duplicate ioreq GFN allocation alone.
    - `shown`: A 1-vCPU compromised stub domain on Intel VT-x can repeatedly call `HVMOP_set_param(d, HVM_PARAM_IDENT_PT, val)`, repeatedly acquiring the global `domctl_lock` and holding it across `domain_pause(d)`, contending with dom0 toolstack `domctl` operations (though `domctl_lock_acquire()` uses `spin_trylock` + `-ERESTART`, so this causes contention rather than permanent deadlock).
    - `inferred`: Modifying `HVM_PARAM_STORE_PFN` / `HVM_PARAM_CONSOLE_PFN` / `HVM_PARAM_VIRIDIAN` on a live target domain could confuse later dom0 save/restore tooling (`xg_sr_save_x86_hvm.c:64-76`) if the qube is saved/migrated, though Qubes OS does not use live migration by default.

- **Preconditions under Qubes defaults**:
  - Compromised PV64 Linux stub domain of any HVM qube (`sys-net`, `sys-usb`, HVM AppVM), even with Qubes's default 1 vCPU (`libxl_dm.c:2329`).
  - XSM is off (`CONFIG_XSM` unset in `r43/xen/.config`), so `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` permits `src->target == d`.
  - `xg_dom_x86.c:707-710` sets `HVM_PARAM_IOREQ_SERVER_PFN` (non-zero) and `HVM_PARAM_NR_IOREQ_SERVER_PAGES` (`8`) for every HVM domain with a device model.

- **Decisive observation for a lab test**:
  - From an HVM domain's stub domain, call `HVMOP_get_param(d, HVM_PARAM_NR_IOREQ_SERVER_PAGES)` (returns `N`, e.g. `8`), then call `HVMOP_set_param(d, HVM_PARAM_NR_IOREQ_SERVER_PAGES, N)`. Observe return code `0` instead of `-EPERM`/`-EEXIST`, followed by `XEN_DMOP_create_ioreq_server` + `XEN_DMOP_get_ioreq_server_info` returning a GFN already assigned to an existing ioreq server. Likewise calling `HVMOP_set_param(d, HVM_PARAM_IDENT_PT, 0)` from the stub domain returns `0` instead of `-EPERM`.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present unchanged at `xen/arch/x86/hvm/hvm.c:4133-4212` and `4304-4317`.
  - `xsa-history.tsv`: not covered by any listed XSA.
  - Tracker (`/srv/qubes-lab/tracker`): the `HVM_PARAM_NR_IOREQ_SERVER_PAGES` same-value re-set portion is already tracked from the `r44` review wave as `X44-0037-05` in `work/XV-004/VERIFY.md:178`.

- **Other tree (`r44`)**:
  - Same code present in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/hvm.c:4130-4209` and `4301-4313` (note `r44` adds `!IS_ENABLED(CONFIG_VIRIDIAN)` check at `4235`, which does not affect `HVM_PARAM_NR_IOREQ_SERVER_PAGES` or `HVM_PARAM_IDENT_PT`).

- **Variants**:
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_allow_set_param` and `xenidx.py query --tree r43 "XSM_TARGET check allowing stub domain to set privileged domain parameter or re-set write-once parameter"` checked:
    - `hvm_allow_get_param()` (`hvm.c:4450-4495`): also uses `XSM_TARGET` + `if ( d == current->domain ) rc = -EPERM;`, allowing a stub domain to read all non-deprecated HVM params of its target domain (which enables reading `HVM_PARAM_NR_IOREQ_SERVER_PAGES` to match `value` in `hvm_allow_set_param`).
    - `xsm_set_pod_target()` (`xen/include/xsm/dummy.h:375`) and `xsm_set_target()` (`dummy.h:144`): properly require `XSM_PRIV`, not `XSM_TARGET`.

- **Optional features / modes / parameters**:
  - HVM stub domain (`type="stubdom-linux"`): Qubes default enabled for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-197`); guest cannot change it.
  - `CONFIG_XSM`: Qubes default unset (`r43/xen/.config`); stubdom cannot change it.
  - `HVM_PARAM_IOREQ_SERVER_PFN` / `HVM_PARAM_NR_IOREQ_SERVER_PAGES`: populated by `xg_dom_x86.c:707-710` for all HVM domains with a device model; stubdom cannot change them to a *different* value once non-zero, but can re-write the *same* value.

- **Ratings**:
  - `defect: medium` — allowing `new_value == value` to re-run `set_bit` on `ioreq_gfn.mask`/`legacy_mask` corrupts the ioreq GFN free bitmap, and `XSM_TARGET` exposes toolstack-only params (including `HVM_PARAM_IDENT_PT` taking global `domctl_lock`) to stub domains.
  - `trigger under Qubes defaults: high` — directly triggerable by any 1-vCPU Qubes HVM stub domain under stock Qubes OS 4.3 defaults, though observed impact is limited to target-domain ioreq GFN allocator corruption / `domain_crash(d)` and global `domctl_lock` contention (no Xen memory corruption or cross-domain disclosure shown).
