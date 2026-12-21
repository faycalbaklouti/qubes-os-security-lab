# Findings — X44-0270 (`xen/arch/x86/cpu/mcheck/mce_intel.c:1-1050`)

## LEAD X44-0270-01 | xen/arch/x86/cpu/mcheck/mce_intel.c:1010 | Missing array_index_nospec() on guest-controlled bank index in vmce_intel_wrmsr() and vmce_intel_rdmsr()

### Path from attacker to the line

**HVM / PVH guest `WRMSR` (Intel host):**
1. Guest executes `WRMSR` with guest-controlled `ECX` (`msr` in `0x280..0x29f`, i.e., `MSR_IA32_MCx_CTL2(0..31)`) and `EDX:EAX` (`val`, arbitrary 64-bit value). VMX MSR intercept bitmaps never clear intercepts for `0x280..0x29f` (`xen/arch/x86/hvm/vmx/vmcs.c`, `xen/arch/x86/hvm/vmx/vmx.c`), so the instruction traps unconditionally.
2. `hvm_msr_write_intercept()` (`xen/arch/x86/hvm/hvm.c:3673`) calls `guest_wrmsr(v, msr, msr_content)`.
3. `guest_wrmsr()` (`xen/arch/x86/msr.c:539,542`) matches `case MSR_IA32_MCx_CTL2(0) ... MSR_IA32_MCx_CTL2(31):` and calls `vmce_wrmsr(msr, val)`.
4. `vmce_wrmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:311,344`) acquires `spin_lock(&cur->arch.vmce.lock)` (whose `block_lock_speculation()` barrier completes *before* the MSR bounds checks), falls into `default:`, and evaluates `mce_bank_msr(cur, msr) ? bank_mce_wrmsr(cur, msr, val) : 0`.
5. `mce_bank_msr()` (`xen/arch/x86/cpu/mcheck/mce.h:165-172`) calls `mce_vendor_bank_msr()` (`mce.h:142-144`), which checks `msr >= MSR_IA32_MC0_CTL2 && msr < MSR_IA32_MCx_CTL2(v->arch.vmce.mcg_cap & MCG_CAP_COUNT)` without `evaluate_nospec()`.
6. `bank_mce_wrmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:239,275-280`) dispatches `switch ( msr & (-MSR_IA32_MC0_CTL | 3) )` to `default:`, matches `boot_cpu_data.x86_vendor == X86_VENDOR_INTEL`, and calls `vmce_intel_wrmsr(v, msr, val)`.
7. `vmce_intel_wrmsr()` (`xen/arch/x86/cpu/mcheck/mce_intel.c:1008-1012`) computes `bank = msr - MSR_IA32_MC0_CTL2`, checks `if ( bank < GUEST_MC_BANK_NUM )` without `array_index_nospec()`, and stores `val` to `v->arch.vmce.bank[bank].mci_ctl2`.

**HVM / PVH guest `RDMSR` (Intel host):**
1. Guest executes `RDMSR` with guest-controlled `ECX` (`msr` in `0x280..0x29f`).
2. `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3539`) calls `guest_rdmsr(v, msr, msr_content)`.
3. `guest_rdmsr()` (`xen/arch/x86/msr.c:219,222`) matches `case MSR_IA32_MCx_CTL2(0) ... MSR_IA32_MCx_CTL2(31):` and calls `vmce_rdmsr(msr, val)`.
4. `vmce_rdmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:178,221`) acquires `spin_lock(&cur->arch.vmce.lock)` and evaluates `mce_bank_msr(cur, msr) ? bank_mce_rdmsr(cur, msr, val) : 0`.
5. `bank_mce_rdmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:99,138-145`) falls into `default:` and calls `vmce_intel_rdmsr(v, msr, val)`.
6. `vmce_intel_rdmsr()` (`xen/arch/x86/cpu/mcheck/mce_intel.c:1022,1042-1044`) computes `bank = msr - MSR_IA32_MC0_CTL2`, checks `cp->x86_vendor & X86_VENDOR_INTEL` (`1039`), checks `if ( bank < GUEST_MC_BANK_NUM )` (`1042`) without `array_index_nospec()`, and reads `v->arch.vmce.bank[bank].mci_ctl2`.

**PV64 guest (stub domain) `RDMSR` / `WRMSR` (Intel host):**
1. PV64 kernel executes `RDMSR` / `WRMSR` -> `#GP` trap -> `priv_op_read_msr()` (`xen/arch/x86/pv/emul-priv-op.c:903`) or `priv_op_write_msr()` (`xen/arch/x86/pv/emul-priv-op.c:1072`) -> `guest_rdmsr()` / `guest_wrmsr()` -> same chain into `vmce_intel_rdmsr()` / `vmce_intel_wrmsr()`.

### What the attacker controls and what goes wrong

The guest controls the 32-bit `msr` operand (`ECX`) across `0x280..0x29f` (giving `bank` in `0..31`) and, on `WRMSR`, the full 64-bit `val` (`EDX:EAX`). Under Qubes defaults, `v->arch.vmce.mcg_cap & MCG_CAP_COUNT` is `GUEST_MC_BANK_NUM` (`2`, `xen/arch/x86/include/asm/mce.h:14`), so `msr` values `0x282..0x29f` (`bank` in `2..31`) fail both `mce_vendor_bank_msr()` (`mce.h:143`) and `if ( bank < GUEST_MC_BANK_NUM )` (`mce_intel.c:1010,1042`) architecturally. Neither bounds check uses `evaluate_nospec()` or `array_index_nospec()`, even though Qubes builds Xen with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` and Xen's other guest-MSR-indexed array handlers in `msr.c:360,674`, `hvm.c:3595,3602,3612`, and `viridian/synic.c:264` wrap equivalent MSR-derived indices in `array_index_nospec()` / `array_access_nospec()`.

Quoted code (`xen/arch/x86/cpu/mcheck/mce_intel.c:1006-1049`):

```c
int vmce_intel_wrmsr(struct vcpu *v, uint32_t msr, uint64_t val)
{
    unsigned int bank = msr - MSR_IA32_MC0_CTL2;

    if ( bank < GUEST_MC_BANK_NUM )
    {
        v->arch.vmce.bank[bank].mci_ctl2 = val;
        mce_printk(MCE_VERBOSE, "MCE: wr MC%u_CTL2 %#"PRIx64"\n", bank, val);
    }

    return 1;
}

int vmce_intel_rdmsr(const struct vcpu *v, uint32_t msr, uint64_t *val)
{
    const struct cpu_policy *cp = v->domain->arch.cpu_policy;
    unsigned int bank = msr - MSR_IA32_MC0_CTL2;

    switch ( msr )
    {
    case MSR_P5_MC_ADDR:
        /*
         * Bank 0 is used for the 'bank 0 quirk' on older processors.
         * See vcpu_fill_mc_msrs() for reference.
         */
        *val = v->arch.vmce.bank[1].mci_addr;
        return 1;

    case MSR_P5_MC_TYPE:
        *val = v->arch.vmce.bank[1].mci_status;
        return 1;
    }

    if ( !(cp->x86_vendor & X86_VENDOR_INTEL) )
        return 0;

    if ( bank < GUEST_MC_BANK_NUM )
    {
        *val = v->arch.vmce.bank[bank].mci_ctl2;
        mce_printk(MCE_VERBOSE, "MCE: rd MC%u_CTL2 %#"PRIx64"\n", bank, *val);
    }

    return 1;
}
```

Consequences:
- **shown:** Under speculative bypass of `mce_vendor_bank_msr()` (`mce.h:143`) and `if ( bank < GUEST_MC_BANK_NUM )` (`mce_intel.c:1010`), `vmce_intel_wrmsr()` performs a speculative out-of-bounds 64-bit write of attacker-controlled `val` to `&v->arch.vmce.bank[0].mci_ctl2 + bank * 32` (`sizeof(struct vmce_bank) == 32`). Unlike `bank_mce_wrmsr()` (`vmce.c:251-272`), which rejects non-zero values before indexing, `vmce_intel_wrmsr()` writes an arbitrary 64-bit guest value. For `bank` in `2..31`, the write reaches offsets `+88` through `+1016` bytes past `&v->arch.vmce.bank[0]`, overlapping the remainder of `struct arch_vcpu` (`v->arch.paging` with empty `struct shadow_vcpu` because `CONFIG_SHADOW_PAGING` is disabled, `v->arch.gdbsx_vcpu_event`, `v->arch.time_info_guest`, `v->arch.time_guest_area`, `v->arch.vm_event`, `v->arch.msrs`, `v->arch.monitor`), `v->io`, and memory past the end of `struct vcpu` into adjacent Xen heap allocations.
- **shown:** Under speculative bypass of `mce_vendor_bank_msr()` (`mce.h:143`) and `if ( bank < GUEST_MC_BANK_NUM )` (`mce_intel.c:1042`), `vmce_intel_rdmsr()` performs a speculative out-of-bounds 64-bit read from `&v->arch.vmce.bank[0].mci_ctl2 + bank * 32` (`bank` in `2..31`, spanning the same `struct vcpu` tail fields and adjacent Xen heap memory) into `*val`.
- **inferred:** Whether the speculative out-of-bounds load in `vmce_intel_rdmsr()` (which has no `*val`-dependent branch or memory load inside `vmce_intel_rdmsr()` itself) or the speculative out-of-bounds store of attacker-controlled `val` in `vmce_intel_wrmsr()` (e.g., transient store-to-load forwarding onto a pointer field after `v->arch.vmce` before `vmresume`/`iret`) yields a measurable side-channel leak in the compiled release `xen-syms` binary depends on GCC code generation and host Intel CPU microarchitecture; this cannot be established from source review alone.

### Preconditions under Qubes defaults

- Host CPU: Intel x86 CPU (`boot_cpu_data.x86_vendor == X86_VENDOR_INTEL`; Qubes ships on Intel and AMD x86_64 hosts; bare-metal Intel hosts `perf2bm`/`perf3bm` run this path).
- Domain type: Any unprivileged PVH AppVM, HVM qube / driver domain (`sys-net`, `sys-usb`), or PV64 stub domain running guest kernel code (`CPL 0` in HVM/PVH or PV64 kernel).
- Config: `CONFIG_INTEL=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_XSM is not set` (all verified in `trees/r44/xen/.config`).
- XSM: None required; guest `RDMSR`/`WRMSR` to `0x280..0x29f` has no XSM check.
- Not established by source review: Exact `offsetof(struct vcpu, arch.vmce.bank)` and `sizeof(struct vcpu)` in the compiled Qubes `xen-syms` binary, whether GCC emits any barrier or branchless clamp for `bank < 2` in `vmce_intel_{rd,wr}msr`, and whether a downstream transient gadget exists in the speculation window after `vmce_intel_{rd,wr}msr` returns.

### Decisive observation for a lab test

Disassemble `vmce_intel_wrmsr`, `vmce_intel_rdmsr`, `vmce_wrmsr`, and `vmce_rdmsr` in the shipped Qubes release `xen-syms` binary to confirm that neither `lfence` nor `sbb`/`and` index-masking (`array_index_nospec`) sits between the `bank < 2` comparison and the `v->arch.vmce.bank[bank].mci_ctl2` memory operand, and inspect `struct vcpu` DWARF offsets to verify which fields and adjacent heap bytes fall within `+88..+1016` bytes of `&v->arch.vmce.bank[0]`. On an Intel lab host, verify whether training the branch predictor with `MSR_IA32_MC0_CTL2`/`MC1_CTL2` (`0x280`/`0x281`) followed by `0x282..0x29f` triggers a transient out-of-bounds cache-line access or store-forwarding hit on fields following `v->arch.vmce`.

### Duplicate search

- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable):** Unfixed; `xen/arch/x86/cpu/mcheck/mce_intel.c:1006-1049` is byte-identical to `r44`. `git log -L 1006,1049:xen/arch/x86/cpu/mcheck/mce_intel.c` shows the last three commits touching these functions were `994c1553a1` (2023-03-29, `cpuid` -> `cpu_policy`), `ce59e472b5` (2022-05-02, `MSR_P5_MC_{ADDR,TYPE}`), and `be3e4ed45e` (2012-09-26, AMD vMCE rename).
- **XSA history (`/srv/lanes/xenwave/xsa-history.tsv`):** No recorded XSAs for `xen/arch/x86/cpu/mcheck/mce_intel.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No advisory, issue, or PR in `docs/submissions.md` or `advisories/`. `work/EXP-U26/notes/04-vmce-mca.md:15` checked architectural bounds only. Sibling wave lane `work/XF44-0026/FINDINGS.md` (`LEAD X44-0026-01`, auditing `xen/arch/x86/cpu/mcheck/vmce.c`) reported the matching missing `array_index_nospec()` defect in `bank_mce_rdmsr()`/`bank_mce_wrmsr()` (`0x400..0x47f`) and listed `mce_intel.c:1012,1044` as variants; this lead documents the `mce_intel.c` half (`0x280..0x29f`, including the arbitrary-64-bit speculative write in `vmce_intel_wrmsr()`).

### Comparison with r43

`diff -u /srv/lanes/xenwave/trees/r43/xen/arch/x86/cpu/mcheck/mce_intel.c /srv/lanes/xenwave/trees/r44/xen/arch/x86/cpu/mcheck/mce_intel.c` shows zero differences in lines `1005-1050`: `r43` (Xen 4.19.6-9) has the exact same `vmce_intel_wrmsr()` and `vmce_intel_rdmsr()` code.

### Variants

- `xenidx.py similar r44:xen/arch/x86/cpu/mcheck/mce_intel.c:vmce_intel_rdmsr -k 10` and `...vmce_intel_wrmsr -k 10`:
  - `xen/arch/x86/cpu/mcheck/vmce.c:92-164` (`bank_mce_rdmsr`) and `vmce.c:234-299` (`bank_mce_wrmsr`): **same defect confirmed** — `v->arch.vmce.bank[bank]` indexed without `array_index_nospec()` at lines `111, 121, 131` (reads) and `254, 263, 272` (zero writes); already recorded by `XF44-0026` (`LEAD X44-0026-01`).
  - `xen/arch/x86/cpu/mcheck/mce.h:138-163` (`mce_vendor_bank_msr`) and `mce.h:165-172` (`mce_bank_msr`): **related gating checks** omit `evaluate_nospec()` on the upper-bound MSR comparisons before dispatching to `bank_mce_{rd,wr}msr()`.
  - `xen/arch/x86/cpu/mcheck/mce_amd.c:261-273` (`vmce_amd_wrmsr`, `vmce_amd_rdmsr`): no array indexing (no-op write / returns `0`).
- `xenidx.py query --tree r44 "guest-controlled MSR index used as array index without array_index_nospec" -k 15`:
  - `xen/arch/x86/msr.c:117-390` (`guest_rdmsr`, line `360`) and `msr.c:417-703` (`guest_wrmsr`, line `674`): properly hardened with `array_index_nospec()` on `msrs->dr_mask[]`.
  - `xen/arch/x86/hvm/hvm.c:3529-3640` (`hvm_msr_read_intercept`, lines `3595, 3602, 3612`): properly hardened with `array_index_nospec()` on MTRR arrays.
  - `xen/arch/x86/hvm/viridian/synic.c:191-279` (`viridian_synic_rdmsr`, line `264`): properly hardened with `array_access_nospec(vv->sint, sintx)`.
  - `xen/arch/x86/hvm/viridian/viridian.c:306-390` (`guest_wrmsr_viridian`, lines `358-359`): `idx -= HV_X64_MSR_CRASH_P0; vv->crash_param[idx] = val;` also omits `array_index_nospec()` (outside this chunk; Viridian is off by default for Qubes Linux qubes).
  - `xen/arch/x86/include/asm/hvm/vmx/vmcs.h:673-717` (`vmx_read_guest_msr`, `vmx_write_guest_msr`): linear entry lookup via `vmx_find_msr()`, no guest-MSR-indexed array.

### Optional features, modes, and parameters

- `CONFIG_INTEL` / Intel host CPU: enabled in Qubes `xen/.config` (`CONFIG_INTEL=y` via x86 vendor config; `mce_intel.o` is built into `xen-syms`), active on all Intel Qubes hosts; guest cannot change host vendor.
- `CONFIG_SPECULATIVE_HARDEN_ARRAY`, `CONFIG_SPECULATIVE_HARDEN_BRANCH`, `CONFIG_SPECULATIVE_HARDEN_LOCK`: all `=y` in `trees/r44/xen/.config`; guest cannot change.
- `CONFIG_SHADOW_PAGING`: disabled (`# CONFIG_SHADOW_PAGING is not set` in `trees/r44/xen/.config`), making `struct shadow_vcpu` empty and reducing distance from `v->arch.vmce` to the end of `struct vcpu`; guest cannot change.
- Guest CPUID vendor (`cp->x86_vendor`): inherits host vendor (`X86_VENDOR_INTEL`) by default in Xen domain policy initialization; guest cannot change (`vmce_intel_wrmsr` does not check `cp->x86_vendor` at all).
- VMX MSR intercept bitmap for `0x280..0x29f`: always intercepted in `xen/arch/x86/hvm/vmx/{vmcs,vmx}.c`; guest cannot change.
- `v->arch.vmce.mcg_cap` (`MCG_CAP_COUNT`): initialized to `GUEST_MC_BANK_NUM` (`2`) by `vmce_init_vcpu()` (`vmce.c:49`), read-only to guests (`vmce.c:325-332`). Whether Qubes `qubes-core-admin` / `libvirt` ever sets `HVM_PARAM_MCA_CAP` (`XEN_HVM_MCA_CAP_LMCE`) is `unknown` from this tree alone and does not change `MCG_CAP_COUNT` or reachability of `0x280..0x29f`.
- `mce_verbosity`: defaults to `0` (`MCE_QUIET`, `mce.c:69`); guest cannot change.

### Ratings

- `defect: medium` — Missing `array_index_nospec(bank, GUEST_MC_BANK_NUM)` on a guest-controlled MSR-derived array index in both `vmce_intel_wrmsr()` (`mce_intel.c:1010-1012`) and `vmce_intel_rdmsr()` (`mce_intel.c:1042-1044`) in a hypervisor built with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, directly inconsistent with Xen's own MSR handlers in `msr.c:360,674`, `hvm.c:3595-3612`, and `viridian/synic.c:264`; rated medium rather than high because architectural bounds are enforced (`bank < GUEST_MC_BANK_NUM`) and exploiting the transient read/write requires a downstream microarchitectural gadget not proven within `mce_intel.c` itself.
- `trigger under Qubes defaults: low` — Any unprivileged PVH, HVM, driver-domain, or PV64 stub-domain guest on an Intel Qubes host reaches `vmce_rdmsr`/`vmce_wrmsr` with `msr` in `0x280..0x29f` directly under defaults, but reaching the unhardened speculative memory access requires mispredicting two consecutive bounds checks (`mce_vendor_bank_msr` and `bank < GUEST_MC_BANK_NUM`), and extracting cross-domain data further requires a viable transient gadget in the short window before `vmresume`/`iret`, which is unverified in source review alone.

## Scope note verification

`scope.tsv` assigns `xen/arch/x86/cpu/mcheck/mce_intel.c` to class `G` with the reachability note:
> `vmce_intel_rdmsr()/vmce_intel_wrmsr() and vmce_amd_rdmsr()/vmce_amd_wrmsr() handle a qube's machine-check bank MSRs with its MSR index and value (called from vmce.c); the rest handles host machine checks`

Verification against `r44`:
- Class `G` is **accurate**: `vmce_intel_wrmsr()` (`1006-1017`) and `vmce_intel_rdmsr()` (`1019-1049`) are directly reachable by any HVM, PVH, or PV64 guest via `RDMSR`/`WRMSR` -> `guest_{rd,wr}msr()` -> `vmce_{rd,wr}msr()` -> `bank_mce_{rd,wr}msr()`.
- All other 37 functions in `mce_intel.c` (`lines 59-1003`) are **unreachable by untrusted domains**: they handle host boot/AP bringup/S3 resume (`intel_mcheck_init`, `mcheck_intel_therm_init`, `intel_init_{thermal,cmci,mca,mce,ppin}`, `intel_mce_post_reset`, `mce_is_broadcast`, `intel_enable_lmce`, `intel_thermal_supported`), host CPU hotplug (`cpu_callback`, `cpu_mcabank_{alloc,free}`, `cpu_mcheck_{disable,distribute_cmci}`, `__cpu_mcheck_distribute_cmci`, `clear_cmci`, `mce_set_owner`, `cmci_discover`, `do_cmci_discover`), hardware direct-APIC interrupts (`intel_thermal_interrupt`, `cmci_interrupt`), and hardware `#MC`/CMCI/poller or dom0-only `do_mca` (`xsm_do_mca(XSM_PRIV)` at `mce.c:1362`) telemetry and recovery callbacks (`intel_get_extended_msr*`, `intel_check_mce_type`, `intel_checkaddr`, `intel_*_dhandler`, `intel_*_uhandler`, `intel_*_check`, `intel_need_clearbank_scan`, `intel_recoverable_scan`).
- Minor wording inaccuracy in `scope.tsv`: the shared note mentions `vmce_amd_rdmsr()/vmce_amd_wrmsr()`, which live in `mce_amd.c`, not `mce_intel.c`.
