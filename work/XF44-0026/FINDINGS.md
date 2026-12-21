# Findings — X44-0026 (`xen/arch/x86/cpu/mcheck/vmce.c:1-559`, tree `r44`)

## LEAD X44-0026-01 | xen/arch/x86/cpu/mcheck/vmce.c:111 | Missing array_index_nospec() on guest-controlled MSR bank index in bank_mce_rdmsr() and bank_mce_wrmsr()

### Path from the attacker to the line
- **HVM / PVH guest (`RDMSR`):**
  1. Guest executes `RDMSR` with attacker-controlled `ECX` (`msr`) -> VM-exit to `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3539`).
  2. `guest_rdmsr(v, msr, msr_content)` (`xen/arch/x86/msr.c:220-222`): `case MSR_IA32_MCx_CTL(0) ... MSR_IA32_MCx_MISC(31):` (`0x400..0x47f`) calls `vmce_rdmsr(msr, val)`.
  3. `vmce_rdmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:221`): `default:` evaluates `mce_bank_msr(cur, msr) ? bank_mce_rdmsr(cur, msr, val) : 0` (`mce_bank_msr()` at `xen/arch/x86/cpu/mcheck/mce.h:165-172` checks `msr >= MSR_IA32_MC0_CTL && msr < MSR_IA32_MCx_CTL(v->arch.vmce.mcg_cap & MCG_CAP_COUNT)` without `evaluate_nospec()`).
  4. `bank_mce_rdmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:95, 108-136`): computes `bank = (msr - MSR_IA32_MC0_CTL) / 4`, dispatches `switch ( msr & (-MSR_IA32_MC0_CTL | 3) )`, checks `if ( bank < GUEST_MC_BANK_NUM )` without `array_index_nospec()`, and reads `v->arch.vmce.bank[bank].mci_{status,addr,misc}` at lines `111`, `121`, `131`.
- **PV64 guest (including Qubes PV64 stub domains, `RDMSR`):**
  1. Guest executes `RDMSR` -> `#GP` trap -> `priv_op_read_msr()` (`xen/arch/x86/pv/emul-priv-op.c:903`) -> `guest_rdmsr()` (`msr.c:222`) -> `vmce_rdmsr()` -> `bank_mce_rdmsr()` (`vmce.c:111, 121, 131`).
- **HVM / PVH / PV64 guest (`WRMSR`):**
  1. Guest executes `WRMSR` with attacker-controlled `ECX` (`msr`) and `EDX:EAX` (`val = 0`) -> `hvm_msr_write_intercept()` (`hvm.c:3673`) or `priv_op_write_msr()` (`pv/emul-priv-op.c:1072`) -> `guest_wrmsr()` (`msr.c:540-542`) -> `vmce_wrmsr()` (`vmce.c:344`) -> `bank_mce_wrmsr()` (`vmce.c:237, 253-272`).

### What the attacker controls and what goes wrong
The guest directly controls the 32-bit `msr` value in `ECX` (and `val` in `EDX:EAX` on `WRMSR`). `guest_rdmsr()` (`msr.c:220`) and `guest_wrmsr()` (`msr.c:540`) route the entire 32-bank range `0x400..0x47f` (`bank = 0..31`) to `vmce_rdmsr()` / `vmce_wrmsr()`. Under Qubes defaults, `v->arch.vmce.mcg_cap & MCG_CAP_COUNT` is `GUEST_MC_BANK_NUM` (`2`), so banks `2..31` fail `mce_bank_msr()` (`mce.h:168`, `msr < 0x408`) and `bank < GUEST_MC_BANK_NUM` (`vmce.c:109, 119, 129, 253, 262, 271`). Neither check uses `evaluate_nospec()` or `array_index_nospec()`, unlike Xen's other guest-MSR-indexed array handlers (`msr.c:360, 674`, `hvm.c:3595, 3602, 3612`, `viridian/synic.c:264`).

Quoted code (`xen/arch/x86/cpu/mcheck/vmce.c:92-136`):
```c
static int bank_mce_rdmsr(const struct vcpu *v, uint32_t msr, uint64_t *val)
{
    int ret = 1;
    unsigned int bank = (msr - MSR_IA32_MC0_CTL) / 4;

    *val = 0;

    switch ( msr & (-MSR_IA32_MC0_CTL | 3) )
    {
...
    case MSR_IA32_MC0_STATUS:
        if ( bank < GUEST_MC_BANK_NUM )
        {
            *val = v->arch.vmce.bank[bank].mci_status;
            if ( *val )
                mce_printk(MCE_VERBOSE, "MCE: %pv: rd MC%u_STATUS %#"PRIx64"\n",
                           v, bank, *val);
        }
        break;

    case MSR_IA32_MC0_ADDR:
        if ( bank < GUEST_MC_BANK_NUM )
        {
            *val = v->arch.vmce.bank[bank].mci_addr;
            if ( *val )
                mce_printk(MCE_VERBOSE, "MCE: %pv: rd MC%u_ADDR %#"PRIx64"\n",
                           v, bank, *val);
        }
        break;

    case MSR_IA32_MC0_MISC:
        if ( bank < GUEST_MC_BANK_NUM )
        {
            *val = v->arch.vmce.bank[bank].mci_misc;
            if ( *val )
                mce_printk(MCE_VERBOSE, "MCE: %pv: rd MC%u_MISC %#"PRIx64"\n",
                           v, bank, *val);
        }
        break;
```

And symmetrically in `bank_mce_wrmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:234-273`):
```c
static int bank_mce_wrmsr(struct vcpu *v, uint32_t msr, uint64_t val)
{
    int ret = 1;
    unsigned int bank = (msr - MSR_IA32_MC0_CTL) / 4;

    switch ( msr & (-MSR_IA32_MC0_CTL | 3) )
    {
...
    case MSR_IA32_MC0_STATUS:
        mce_printk(MCE_VERBOSE, "MCE: %pv: wr MC%u_STATUS %#"PRIx64"\n",
                   v, bank, val);
        if ( val )
            ret = -1;
        else if ( bank < GUEST_MC_BANK_NUM )
            v->arch.vmce.bank[bank].mci_status = val;
        break;
```
(Same pattern for `MSR_IA32_MC0_ADDR` at lines `262-263` and `MSR_IA32_MC0_MISC` at lines `271-272`.)

Consequences:
- **shown:** Under speculative bypass of `mce_bank_msr()` (`mce.h:168`) and `if ( bank < GUEST_MC_BANK_NUM )` (`vmce.c:109, 119, 129`), `bank_mce_rdmsr()` performs an out-of-bounds speculative read of `v->arch.vmce.bank[bank].mci_{status,addr,misc}` with `bank` up to `31` (`31 * sizeof(struct vmce_bank) = 992` bytes past `&v->arch.vmce.bank[0]` inside `struct vcpu`, spanning `v->arch.{paging, gdbsx_vcpu_event, time_info_guest, time_guest_area, vm_event, msrs, monitor}`, `v->io`, and potentially beyond the end of the 4 KiB `struct vcpu` xenheap page if `offsetof(struct vcpu, arch.vmce.bank) + 992 >= PAGE_SIZE`, or up to `255 * 32 = 8160` bytes if `guest_rdmsr()`'s switch range check is also speculatively bypassed), and immediately branches on `if ( *val )` (`vmce.c:112, 122, 132`), conditionally loading `mce_verbosity`.
- **shown:** Under speculative bypass on `WRMSR` with `val == 0`, `bank_mce_wrmsr()` performs a speculative out-of-bounds zero store at `v->arch.vmce.bank[bank].mci_{status,addr,misc}` (`vmce.c:254, 263, 272`).
- **inferred:** Whether the speculative load and `if ( *val )` check in the compiled release binary (`xen-syms`) yield a measurable microarchitectural leak (e.g., testing zero vs non-zero of adjacent `struct vcpu` / xenheap words via `mce_verbosity` cache line timing or downstream speculative use of `*val`) depends on GCC code generation (inlining of `bank_mce_rdmsr` / `mce_bank_msr` into `vmce_rdmsr`) and host CPU microarchitecture; this was not established by source review alone.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube, PVH qube, PV64 stub domain, or driver domain.
- Config: `CONFIG_HVM=y` and `CONFIG_PV=y` (both enabled in Qubes `xen/.config`). No optional feature or non-default Xen boot flag is needed.
- XSM: Off (dummy policy); `RDMSR`/`WRMSR` to `0x400..0x47f` requires no privilege and does not invoke XSM.
- Not established: Exact `offsetof(struct vcpu, arch.vmce.bank)` in the Qubes `xen-syms` binary (determines whether `bank <= 31` crosses the 4 KiB `struct vcpu` page boundary into an adjacent xenheap page), GCC inlining / branch structure in `vmce.o`, and whether an observable speculative channel exists on target Intel/AMD CPUs.

### Decisive observation for a lab test
Inspect the disassembled `vmce_rdmsr()` / `bank_mce_rdmsr()` / `vmce_wrmsr()` / `bank_mce_wrmsr()` in the Qubes release `xen-syms` binary to confirm whether any `lfence` or `sbb`/`and` index-masking (`array_index_nospec`) guards the memory access `v->arch.vmce.bank[bank]`, and measure the `offsetof(struct vcpu, arch.vmce.bank)` and `sizeof(struct vcpu)` in `xen-syms` DWARF. On a lab host, verify whether training the branch predictor on `RDMSR(0x401)` / `RDMSR(0x405)` followed by `RDMSR(0x401 + 4 * bank)` (`bank >= 2`) causes a measurable speculative cache-line access to `v->arch.vmce.bank[bank]` or `mce_verbosity`.

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable):** `git log -L 92,164:xen/arch/x86/cpu/mcheck/vmce.c` shows latest commit `71b5eccbdd` (`x86/MCE: guard access to Intel/AMD-specific MCA MSRs`); `diff` between `r44` and newest upstream `vmce.c` shows only a 1-line rename in `inject_vmce()` (`v->arch.mce_pending` -> `v->arch.mce_state.pending`, commit `edfad6334a`). Not fixed upstream.
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/cpu/mcheck/vmce.c` (value `-`).
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `bank_mce_rdmsr`, `bank_mce_wrmsr`, and `vmce.c` returned no advisories, issues, or PRs (only `EXP-U56`/`EXP-U71` 4.19->4.22 1-line diff notes on `unmmap_broken_page` and `XEN-WAVE-SETUP-20261219` metadata).

### Other tree (`r43`) comparison
`diff -u trees/r43/xen/arch/x86/cpu/mcheck/vmce.c trees/r44/xen/arch/x86/cpu/mcheck/vmce.c` confirms `bank_mce_rdmsr()`, `vmce_rdmsr()`, `bank_mce_wrmsr()`, and `vmce_wrmsr()` are byte-identical in `r43` (Xen 4.19.6-9).

### Variants
- `xenidx.py similar r44:xen/arch/x86/cpu/mcheck/vmce.c:bank_mce_rdmsr -k 15`:
  - Rank 2: `xen/arch/x86/cpu/mcheck/mce_intel.c:1019-1049` (`vmce_intel_rdmsr`): **same defect confirmed** — `unsigned int bank = msr - MSR_IA32_MC0_CTL2;` (line `1022`), `if ( bank < GUEST_MC_BANK_NUM ) *val = v->arch.vmce.bank[bank].mci_ctl2;` (lines `1042-1044`) without `array_index_nospec()`, reachable via `guest_rdmsr()` (`msr.c:219`, `0x280..0x29f`, `bank = 0..31`) on Intel hosts.
  - Rank 5: `xen/arch/x86/cpu/mcheck/vmce.c:234-299` (`bank_mce_wrmsr`): **same defect confirmed** (covered by this lead).
  - Rank 9: `xen/arch/x86/cpu/mcheck/mce_intel.c:1006-1017` (`vmce_intel_wrmsr`): **same defect confirmed** — `unsigned int bank = msr - MSR_IA32_MC0_CTL2;` (line `1008`), `if ( bank < GUEST_MC_BANK_NUM ) v->arch.vmce.bank[bank].mci_ctl2 = val;` (lines `1010-1012`) without `array_index_nospec()`, reachable via `guest_wrmsr()` (`msr.c:539`, `0x280..0x29f`, `bank = 0..31`) on Intel hosts.
  - Rank 4 (`mce.h:165`, `mce_bank_msr`) and Rank 7 (`mce.h:138`, `mce_vendor_bank_msr`): omit `evaluate_nospec()` on the MSR range checks guarding `bank_mce_{rd,wr}msr()`.
  - Rank 6 (`mce_amd.c:268`, `vmce_amd_rdmsr`) and Rank 13 (`mce_amd.c:261`, `vmce_amd_wrmsr`): do not index any array (fixed `*val = 0` / no-op).
  - Rank 12 (`msr.c:117`, `guest_rdmsr`): uses `array_index_nospec()` for `msrs->dr_mask[]` (line `360`).
- `xenidx.py query --tree r44 "guest MSR index subtracted and used as array index without array_index_nospec" -k 15`:
  - Checked Rank 2 (`msr.c:45`, `guest_rdmsr_xen`): switches on `idx - base == 0`, no array indexing.
  - Checked Rank 11 (`hvm.c:3529`, `hvm_msr_read_intercept`): uses `array_index_nospec()` for all MTRR array reads (`hvm.c:3595, 3602, 3612`).
  - Checked Rank 14 (`msr.c:417`, `guest_wrmsr`): uses `array_index_nospec()` for `msrs->dr_mask[]` write (`msr.c:674`).
  - Checked Rank 15 (`viridian/synic.c:191`, `viridian_synic_rdmsr`): uses `array_access_nospec(vv->sint, sintx)` (`synic.c:264`).

### Optional features / modes / parameters
- `CONFIG_HVM` / `CONFIG_PV`: Both `=y` in Qubes `xen/.config` (`trees/r44/xen/.config`). Guest cannot change.
- `opt_mce` (`mce=` Xen command line): Defaults to `true` (`xen/arch/x86/cpu/mcheck/mce.c:33`), and `vmce_{rd,wr}msr()` does not even check `opt_mce` — vMCE MSR emulation is always active for all guests. Guest cannot change.
- `mce_verbosity` (`mce_verbosity=` Xen command line): Defaults to `0` (`MCE_QUIET`, `mce.c:69`), not changed by Qubes. Guest cannot change. (Still, `if ( *val )` at `vmce.c:112, 122, 132` executes unconditionally before checking `mce_verbosity` inside `mce_printk`.)

### Ratings
- `defect: medium` — Missing `array_index_nospec()` on a guest-controlled MSR-derived array index (`v->arch.vmce.bank[bank]`) in both read and write paths, contrary to Xen's established Spectre v1 hardening pattern in `msr.c`, `hvm.c`, and `viridian/synic.c`; rated medium rather than high because architectural bounds are enforced and `bank_mce_rdmsr()` has no direct value-indexed second memory load (only a branch on `*val != 0` reading `mce_verbosity`).
- `trigger under Qubes defaults: high` — Directly reachable by every HVM, PVH, and PV64 guest (including AppVMs, stub domains, and driver domains) via standard `RDMSR`/`WRMSR` to `0x400..0x47f` with no optional features or privileges required.

---

## LEAD X44-0026-02 | xen/arch/x86/cpu/mcheck/vmce.c:536 | unmmap_broken_page() passes p2m_mmio_direct to p2m_change_type_one(), hitting BUG_ON(p2m_is_special(ot))

### Path from the attacker to the line
1. Host receives a recoverable Intel uncorrectable memory error (`#MC` SRAO or SRAR) on a physical page owned by a non-dom0 HVM/PVH domain `d` (or dom0 injects an MCE via `do_mca()`, gated by `xsm_do_mca(XSM_PRIV)` at `xen/arch/x86/cpu/mcheck/mce.c:1362`).
2. `mcheck_cmn_handler()` raises `MACHINE_CHECK_SOFTIRQ` -> `mce_softirq()` (`xen/arch/x86/cpu/mcheck/mce.c:1826, 1871-1874`) -> `mctelem_process_deferred()` -> `mce_delayed_action()` (`mce.c:1790-1795`) -> `mce_action(NULL, mctc)` (`mce.c:1727, 1774`).
3. `intel_srao_dhandler()` or `intel_srar_dhandler()` (`xen/arch/x86/cpu/mcheck/mce_intel.c:274, 359-360`) calls `mc_memerr_dhandler()` (`xen/arch/x86/cpu/mcheck/mcaction.c:31`).
4. `mc_memerr_dhandler()` calls `offline_page(mfn, 1, &status)` (`mcaction.c:53`), finds `status & (PG_OFFLINE_PENDING | PG_OFFLINE_OWNED)` with `bank->mc_domid != DOMID_XEN` (`mcaction.c:68-82`), looks up `d = rcu_lock_domain_by_id(bank->mc_domid)` (`mcaction.c:84`) and `gfn = get_gpfn_from_mfn((bank->mc_addr) >> PAGE_SHIFT)` (`mcaction.c:86`), and calls `unmmap_broken_page(d, mfn, gfn)` (`mcaction.c:88`).
5. `unmmap_broken_page()` (`xen/arch/x86/cpu/mcheck/vmce.c:515-541`) calls `get_gfn_query(d, gfn, &pt)` (`vmce.c:532`), checks `if ( p2m_to_mask(pt) & P2M_UNMAP_TYPES )` (`vmce.c:533`), where `P2M_UNMAP_TYPES` includes `p2m_to_mask(p2m_mmio_direct)` (`vmce.c:506`), and calls `p2m_change_type_one(d, gfn, pt, p2m_ram_broken)` (`vmce.c:536`).
6. `p2m_change_type_one()` (`xen/arch/x86/mm/p2m.c:829`) executes `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))`, where `p2m_is_special(p2m_mmio_direct)` is true (`xen/arch/x86/include/asm/p2m.h:151-153, 183`).

### What the attacker controls and what goes wrong
`unmmap_broken_page()` explicitly includes `p2m_mmio_direct` in `P2M_UNMAP_TYPES` with the intention of converting a broken page mapped as `p2m_mmio_direct` to `p2m_ram_broken` via `p2m_change_type_one()`. However, commit `0bf755e2c8` (XSA-378) added `p2m_mmio_direct` to `P2M_SPECIAL_TYPES` and added `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` to `p2m_change_type_one()`, making the `p2m_mmio_direct` branch in `unmmap_broken_page()` an unconditional host crash (`BUG()`) in release builds. In addition, the MFN match check `ASSERT(mfn_eq(r_mfn, mfn))` at line `535` is debug-only and compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`).

Quoted code (`xen/arch/x86/cpu/mcheck/vmce.c:502-541`):
```c
/* It's said some ram is setup as mmio_direct for UC cache attribute */
#define P2M_UNMAP_TYPES (p2m_to_mask(p2m_ram_rw) \
                                | p2m_to_mask(p2m_ram_logdirty) \
                                | p2m_to_mask(p2m_ram_ro)       \
                                | p2m_to_mask(p2m_mmio_direct))
...
int unmmap_broken_page(struct domain *d, mfn_t mfn, unsigned long gfn)
{
    mfn_t r_mfn;
    p2m_type_t pt;
    int rc;

    /* Always trust dom0's MCE handler will prevent future access */
    if ( is_hardware_domain(d) )
        return 0;

    if ( !mfn_valid(mfn) )
        return -EINVAL;

    if ( !is_hvm_domain(d) || paging_mode_shadow(d) )
        return -EOPNOTSUPP;

    rc = -1;
    r_mfn = get_gfn_query(d, gfn, &pt);
    if ( p2m_to_mask(pt) & P2M_UNMAP_TYPES)
    {
        ASSERT(mfn_eq(r_mfn, mfn));
        rc = p2m_change_type_one(d, gfn, pt, p2m_ram_broken);
    }
    put_gfn(d, gfn);

    return rc;
}
```

Callee check (`xen/arch/x86/mm/p2m.c:819-830` and `xen/arch/x86/include/asm/p2m.h:151-153, 183`):
```c
#define P2M_SPECIAL_TYPES (P2M_GRANT_TYPES | \
                           p2m_to_mask(p2m_map_foreign) | \
                           p2m_to_mask(p2m_mmio_direct))
#define p2m_is_special(_t)  (p2m_to_mask(_t) & P2M_SPECIAL_TYPES)
...
int p2m_change_type_one(struct domain *d, unsigned long gfn_l,
                        p2m_type_t ot, p2m_type_t nt)
{
...
    BUG_ON(p2m_is_special(ot) || p2m_is_special(nt));
```

Consequences:
- **shown:** Whenever `unmmap_broken_page()` runs on a non-dom0 HVM/PVH domain `d` and `get_gfn_query(d, gfn, &pt)` returns `pt == p2m_mmio_direct`, `p2m_change_type_one(d, gfn, p2m_mmio_direct, p2m_ram_broken)` hits `BUG_ON(p2m_is_special(ot))` at `p2m.c:829`, panicking the entire Xen host (release builds included).
- **shown:** Because `ASSERT(mfn_eq(r_mfn, mfn))` at `vmce.c:535` is compiled out in release builds (`# CONFIG_DEBUG is not set`), if `get_gpfn_from_mfn(mfn)` resolves to a GFN whose current P2M mapping has `r_mfn != mfn` and a type in `P2M_UNMAP_TYPES`, `unmmap_broken_page()` either hits the `BUG_ON()` above (if `pt == p2m_mmio_direct`) or silently marks the unrelated page `r_mfn` as `p2m_ram_broken` and returns `0` (`MCER_RECOVERED`), leaving the broken `mfn` unaddressed.
- **inferred:** An untrusted guest cannot directly trigger `mc_memerr_dhandler()` via a software hypercall; triggering without dom0 requires a real hardware SRAO/SRAR memory error on an Intel host (and a RAM page owned by `d` whose M2P entry points to a `p2m_mmio_direct` GFN in `d`).

### Preconditions under Qubes defaults
- Host CPU: Intel CPU with `mce_dhandlers = intel_mce_dhandlers` (`mce_intel.c:849`; AMD hosts do not install `mce_dhandlers`, so `mc_memerr_dhandler()` is Intel-only).
- Domain type: Non-dom0 HVM or PVH domain `d` with HAP/EPT (`!is_hardware_domain(d) && is_hvm_domain(d) && !paging_mode_shadow(d)`). Every Intel HVM/PVH qube maps `apic_access_mfn` as `p2m_mmio_direct` (`vmx.c:618`), and driver domains (`sys-net`, `sys-usb`) additionally have PCI BAR / RMRR `p2m_mmio_direct` mappings.
- Trigger event: Either a hardware Intel SRAO/SRAR `#MC` hitting a page `mfn` owned by `d` whose `get_gpfn_from_mfn(mfn)` equals a `p2m_mmio_direct` GFN of `d`, OR dom0 using `xen-mceinj` / `do_mca(XEN_MC_inject_v2)`.
- Config / XSM: `CONFIG_DEBUG` is unset (Qubes `xen/.config`), `CONFIG_SHADOW_PAGING` is unset, `opt_mce` defaults to `true`, XSM is off.
- Not established: Whether any guest-reachable or driver-domain operation in Xen 4.22 can leave a domain-owned RAM page `mfn` with `get_gpfn_from_mfn(mfn)` pointing to a `p2m_mmio_direct` GFN (`set_typed_p2m_entry()` clears M2P to `INVALID_M2P_ENTRY` at `p2m.c:1156`, `free_domheap_pages()` clears M2P at `page_alloc.c:1532`, and `MMU_MACHPHYS_UPDATE` rejects `paging_mode_translate(pg_owner)` at `mm.c:4224`).

### Decisive observation for a lab test
In a throwaway nested Qubes/Xen lab on Intel, inject a simulated SRAO memory error via dom0 `xen-mceinj` targeting a page `mfn` owned by an HVM/PVH domain `d` whose M2P entry maps to a `p2m_mmio_direct` GFN in `d` (or test `unmmap_broken_page()` with `pt == p2m_mmio_direct` in a unit harness), and observe a Xen host crash with `Xen BUG at arch/x86/mm/p2m.c:829`.

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable):** `git log -L 502,541:xen/arch/x86/cpu/mcheck/vmce.c` shows `P2M_UNMAP_TYPES` has been unchanged since commit `39b089b258` (`x86 mca: unmap broken memory in EPT guest in MCA delayed handler`); the latest touch to `unmmap_broken_page()` is `dcca45531f` (`!paging_mode_hap(d)` -> `paging_mode_shadow(d)`). `git blame -L 825,836 xen/arch/x86/mm/p2m.c` shows `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` was added in `0bf755e2c8` (`x86/p2m: introduce p2m_is_special()`, part of XSA-378, 2021-08-25) and remains in newest upstream. Not fixed upstream.
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/cpu/mcheck/vmce.c` (value `-`).
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `unmmap_broken_page` and `P2M_UNMAP_TYPES` returned no advisories, issues, or PRs (only `EXP-U56`/`EXP-U71` 1-line diff notes on line `528` and `XEN-WAVE-SETUP-20261219` metadata).

### Other tree (`r43`) comparison
`diff -u trees/r43/xen/arch/x86/cpu/mcheck/vmce.c trees/r44/xen/arch/x86/cpu/mcheck/vmce.c` shows `r43` (Xen 4.19.6-9) has the exact same `P2M_UNMAP_TYPES` (including `p2m_mmio_direct`), `ASSERT(mfn_eq(r_mfn, mfn))`, and `p2m_change_type_one(d, gfn, pt, p2m_ram_broken)` call (differing only in line `528`: `!paging_mode_hap(d)` in `r43` vs `paging_mode_shadow(d)` in `r44`, equivalent with `CONFIG_SHADOW_PAGING` unset), and `r43` `p2m.c` has the same `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/cpu/mcheck/vmce.c:unmmap_broken_page -k 15`: none of the other top 14 similar functions call `p2m_change_type_one()`.
- `xenidx.py query --tree r44 "p2m_change_type_one called with p2m_mmio_direct or special p2m type" -k 15` plus full grep of all callers of `p2m_change_type_one()` across `r44`:
  - `xen/arch/x86/domctl.c:1136-1139` (`XEN_DOMCTL_set_broken_page_p2m`): checks `unlikely(!p2m_is_ram(pt))` before calling `p2m_change_type_one(d, pfn, pt, p2m_ram_broken)` — excludes `p2m_mmio_direct` (safe).
  - `xen/arch/x86/hvm/dm.c:206-216, 275` (`allow_p2m_type_change` / `set_mem_type`): allows only `p2m_is_ram(old)`, `p2m_ioreq_server`, or `p2m_is_hole(old)` -> `p2m_mmio_dm` — excludes `p2m_is_special()` (safe).
  - `xen/arch/x86/mm/p2m-ept.c:1427`, `xen/arch/x86/mm/p2m.c:2212`, `xen/arch/x86/hvm/hvm.c:2044`: pass hardcoded `p2m_ram_logdirty` / `p2m_ram_rw` (safe).
  - `xen/arch/x86/mm/mem_sharing.c:974, 1369`: `CONFIG_MEM_SHARING` is disabled in Qubes `xen/.config` (and checks RAM/sharable types first).
  - `unmmap_broken_page()` is the sole caller in `r44` that passes `p2m_mmio_direct` into `p2m_change_type_one()`.

### Optional features / modes / parameters
- `opt_mce` (`mce=` Xen command line): Defaults to `true` (`xen/arch/x86/cpu/mcheck/mce.c:33`); Qubes does not disable `mce`. Guest cannot change.
- `CONFIG_INTEL` / `CONFIG_HVM`: Enabled (`default y` in `xen/arch/x86/Kconfig.cpu:13-15`, `CONFIG_HVM=y` in `xen/.config`). Guest cannot change.
- `CONFIG_SHADOW_PAGING`: Unset in Qubes `xen/.config` (all HVM/PVH guests use HAP/EPT). Guest cannot change.
- `CONFIG_DEBUG`: Unset in Qubes `xen/.config` (compiles out `ASSERT()` at `vmce.c:535`, keeps `BUG_ON()` at `p2m.c:829`). Guest cannot change.
- PCI passthrough / RMRR (`p2m_mmio_direct` mappings): Enabled by default in Qubes for driver domains (`sys-net`, `sys-usb`), and `apic_access_mfn` is mapped `p2m_mmio_direct` on every Intel HVM/PVH domain (`vmx.c:618`). Guest cannot directly install `p2m_mmio_direct` mappings.

### Ratings
- `defect: high` — Unambiguous code contradiction that triggers an unconditional release-build `BUG_ON()` host panic whenever `unmmap_broken_page()` hits its explicitly listed `p2m_mmio_direct` case (left behind by XSA-378 commit `0bf755e2c8`), compounded by a debug-only `ASSERT()` on `r_mfn == mfn`.
- `trigger under Qubes defaults: low` — Not directly guest-callable; requires an Intel hardware SRAO/SRAR `#MC` (or dom0 `do_mca`) on a domain-owned page whose M2P entry points to a `p2m_mmio_direct` GFN in `d`, and no direct guest mechanism to construct that M2P/P2M mismatch was established.
