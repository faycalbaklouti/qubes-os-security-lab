# Findings — X44-0059 (`xen/arch/x86/hvm/vmx/vmx.c:1476-2951`)

## LEAD X44-0059-01 | xen/arch/x86/hvm/vmx/vmx.c:1641 | 64-bit vs 32-bit guest CR3 truncation mismatch between hap_update_paging_modes() and vmx_load_pdptrs() triggers PoD mm-lock-order BUG() host panic

### Attacker path and call chain

- Entry point: An HVM or PVH guest running on an Intel VT-x host with HAP/EPT executes `MOV` to `CR0` (or `MOV` to `CR4`), causing a VM-exit (`EXIT_REASON_CR_ACCESS`).
- Call chain (`r44` line numbers):
  1. `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4204-4206`) reads 64-bit `GUEST_CR3` from the VMCS into `v->arch.hvm.hw_cr[3]` and copies it to `v->arch.hvm.guest_cr[3]`.
  2. `vmx_vmexit_handler()` -> `vmx_cr_access()` (`xen/arch/x86/hvm/vmx/vmx.c:3278`) -> `hvm_mov_to_cr()` -> `hvm_set_cr0()` (`xen/arch/x86/hvm/hvm.c:2265`, line 2400) [or `hvm_set_cr4()` (`xen/arch/x86/hvm/hvm.c:2532`)].
  3. `paging_update_paging_modes()` (`xen/arch/x86/include/asm/paging.h:287`) -> `hap_update_paging_modes()` (`xen/arch/x86/mm/hap/hap.c:780-812`).
  4. `hap_update_paging_modes()` (`hap.c:783, 790`) computes 64-bit `unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;` and calls `(void)get_gfn(d, cr3_gfn, &t);`, acquiring `p2m_lock(hostp2m)` (`MM_LOCK_ORDER_p2m = 16`) and resolving only that high 64-bit GFN.
  5. `hap_update_paging_modes()` (`hap.c:791`) acquires `paging_lock(d)`, setting `this_cpu(mm_lock_level) = MM_LOCK_ORDER_paging` (`64`, `xen/arch/x86/mm/mm-locks.h:389`).
  6. `hap_update_paging_modes()` (`hap.c:807`) -> `hap_update_cr3(v, false)` (`hap.c:721-724`) -> `hvm_update_guest_cr3(v, false)` (`xen/arch/x86/include/asm/hvm/hvm.h:482`) -> `vmx_update_guest_cr(v, 3, 0)` (`xen/arch/x86/hvm/vmx/vmx.c:1868`).
  7. `vmx_load_pdptrs(v)` (`xen/arch/x86/hvm/vmx/vmx.c:1641, 1647-1650`) truncates `v->arch.hvm.guest_cr[3]` to `uint32_t cr3`, sees `hvm_pae_enabled(v) && !hvm_long_mode_active(v)`, and calls `get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC)` on the **truncated 32-bit GFN**.
  8. `get_page_from_gfn()` (`xen/arch/x86/include/asm/p2m.h:567`) -> `p2m_get_page_from_gfn()` (`xen/arch/x86/mm/p2m.c:394, 414`): because `p2m_locked_by_me(p2m)` is true (from step 4), it skips the read-lock fast path and calls `get_gfn_type_access(p2m, gfn_x(gfn), t, a, P2M_ALLOC, NULL)`.
  9. `p2m_get_gfn_type_access()` (`xen/arch/x86/mm/p2m.c:308`) -> `ept_get_entry()` (`xen/arch/x86/mm/p2m-ept.c:1064` for a 2M/1G PoD superpage or `1085` for a 4K PoD entry): sees `p2m_populate_on_demand` with `q & P2M_ALLOC` and calls `p2m_pod_demand_populate()`.
  10. `p2m_pod_demand_populate()` (`xen/arch/x86/mm/p2m-pod.c:1174`) calls `pod_lock(p2m)` -> `_mm_lock(d, &p2m->pod.lock, __func__, MM_LOCK_ORDER_pod, 0)` -> `_check_lock_level(d, 48)` (`xen/arch/x86/mm/mm-locks.h:61-69`).

### Attacker-controlled values, defect, and consequences

The guest kernel controls `CR3` (including physical address bits 32..`maxphysaddr`-1 while in 64-bit mode, which hardware preserves across leaving long mode), `CR0`, `CR4`, and `IA32_EFER`.

`hap_update_paging_modes()` explicitly pre-fetches `cr3_gfn` via `get_gfn()` (which passes `P2M_ALLOC`) before acquiring `paging_lock(d)` specifically so that `vmx_load_pdptrs()` will not have to acquire lower-ordered mm locks while `paging_lock(d)` is held:

```c
/* xen/arch/x86/mm/hap/hap.c:780-807 */
static void cf_check hap_update_paging_modes(struct vcpu *v)
{
    struct domain *d = v->domain;
    unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;
    p2m_type_t t;

    /* We hold onto the cr3 as it may be modified later, and
     * we need to respect lock ordering. No need for 
     * checks here as they are performed by vmx_load_pdptrs
     * (the potential user of the cr3) */
    (void)get_gfn(d, cr3_gfn, &t);
    paging_lock(d);
    ...
    /* CR3 is effectively updated by a mode change. Flush ASIDs, etc. */
    hap_update_cr3(v, false);
```

However, `vmx_load_pdptrs()` truncates `v->arch.hvm.guest_cr[3]` to 32 bits (`uint32_t`) before calling `get_page_from_gfn(..., P2M_ALLOC)`:

```c
/* xen/arch/x86/hvm/vmx/vmx.c:1639-1651 */
static void vmx_load_pdptrs(struct vcpu *v)
{
    uint32_t cr3 = v->arch.hvm.guest_cr[3];
    const uint64_t *guest_pdptes;
    struct page_info *page;
    p2m_type_t p2mt;

    /* EPT needs to load PDPTRS into VMCS for PAE. */
    if ( !hvm_pae_enabled(v) || hvm_long_mode_active(v) )
        return;

    page = get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC);
```

And `_check_lock_level()` enforces `MM_LOCK_ORDER_pod` (`48`) against `MM_LOCK_ORDER_paging` (`64`) with an unconditional `BUG()` compiled into release builds:

```c
/* xen/arch/x86/mm/mm-locks.h:61-70 */
static inline void _check_lock_level(const struct domain *d, int l)
{
    int lvl = _lock_level(d, l);

    if ( unlikely(_get_lock_level() > lvl) )
    {
        printk("mm locking order violation: %i > %i\n", _get_lock_level(), lvl);
        BUG();
    }
}
```

Consequences:
- **`shown` — Host Xen panic (`BUG()`) in release builds:** When a guest leaves 64-bit long mode with `guest_cr[3]` having any bit in `[32, maxphysaddr)` set (e.g. `0x100000000 | (pod_gfn << 12)`) and enters 32-bit PAE mode (`CR0.PG = 1`, `CR4.PAE = 1`, `EFER.LME = 0`) while the truncated 32-bit GFN `pod_gfn` is still a `p2m_populate_on_demand` entry, `hap_update_paging_modes()` resolves the high 64-bit GFN before `paging_lock(d)` (`64`), and `vmx_load_pdptrs()` then resolves `pod_gfn` with `P2M_ALLOC` under `paging_lock(d)`. `ept_get_entry()` invokes `p2m_pod_demand_populate()` -> `pod_lock(p2m)` (`48`), triggering `_check_lock_level()` (`64 > 48`) -> `BUG()` and immediately crashing the entire Xen host (even when `CONFIG_DEBUG` is disabled, as in Qubes OS).

### Preconditions under Qubes defaults

- **Host hardware:** Intel CPU with VT-x and EPT (HAP). AMD SVM does not call `vmx_load_pdptrs()`.
- **Domain type and memory mode:** An HVM or PVH domain with Populate-on-Demand (PoD) enabled (`target_memkb < max_memkb` without PCI passthrough or memory hotplug) and at least one remaining `p2m_populate_on_demand` GFN below 4 GiB (`< 0x100000`).
- **Guest privilege:** Ring 0 (kernel) inside that qube, able to load a 64-bit `CR3 >= 4 GiB` (e.g., using high memory above 4 GiB when `maxmem > 3 GiB`/`3.75 GiB`, or mapping a RAM page above 4 GiB via `XENMEM_add_to_physmap`), transition through 32-bit compatibility mode to clear `CR0.PG` and `EFER.LME`, and re-enable `CR0.PG` with `CR4.PAE = 1`.
- **XSM:** No special XSM privileges required (`CONFIG_XSM` is off; all steps are standard unprivileged HVM/PVH CPU register transitions).
- **What could not be established by source review alone:** Whether a standard unmodified Linux guest running `xen-balloon` in a Qubes HVM qube clears every PoD entry below 4 GiB during early boot (or retains PoD entries until memory demand/ballooning changes, or whether `p2m_pod_zero_check` can re-create PoD entries after boot on Qubes's default HVM memory settings). However, any HVM qube without `xen-balloon` (e.g. Windows/standalone HVM qubes), any compromised HVM kernel running before ballooning or after reboot, or any PVH qube with an in-VM kernel not advertising `supported-feature.memory-hotplug` starts with PoD entries below 4 GiB present.

### Decisive observation for lab verification

On an Intel Qubes OS 4.3/4.4 host running an HVM qube without PCI passthrough configured with `memory < maxmem` (e.g., default `memory = 400`, `maxmem = 4000`, so `pod_enabled = true`) and at least one untouched `p2m_populate_on_demand` GFN `pod_gfn < 0x100000`:
- Perform a 64-bit `CR3` load setting `CR3 = (1ULL << 32) | (pod_gfn << 12)` (pointing to a valid 4-level page table placed above 4 GiB), switch to 32-bit compatibility mode, clear `CR0.PG`, clear `EFER.LME`, and re-enable `CR0.PG` while `CR4.PAE = 1`.
- Expected pre-fix observation on the Xen serial/host console: `mm locking order violation: 64 > 48` followed immediately by `Xen BUG at arch/x86/mm/mm-locks.h:68` (or equivalent line in `r43`) with a stack trace containing `p2m_pod_demand_populate` -> `ept_get_entry` -> `p2m_get_gfn_type_access` -> `p2m_get_page_from_gfn` -> `vmx_load_pdptrs` -> `vmx_update_guest_cr` -> `hap_update_cr3` -> `hap_update_paging_modes` -> `hvm_set_cr0` -> `vmx_cr_access`, rebooting/crashing the host.
- Expected post-fix observation (after truncating `cr3_gfn` in `hap_update_paging_modes()` when `!hvm_long_mode_active(v)` or calling `vmx_load_pdptrs()` / pre-populating the 32-bit PAE GFN outside `paging_lock(d)`): no lock-order violation and no host crash; the PAE PDPTR page is demand-populated cleanly before `paging_lock(d)`.

### Duplicate search

- **Newest upstream (`QubesOS/xen` `dev-qubes`, HEAD `119f9b8f47`):**
  - `git log -L :vmx_load_pdptrs:xen/arch/x86/hvm/vmx/vmx.c` shows the last commit touching `vmx_load_pdptrs()` is `1969576661f3` ("VT-x: simplify/clarify vmx_load_pdptrs()", 2020-07-14), which intentionally changed `unsigned long cr3` to `uint32_t cr3` (explicitly noting *"The high 32 ones may in particular have remained unchanged after leaving long mode"*) without updating `hap_update_paging_modes()`. Still unfixed in upstream HEAD.
  - `git log -L 778,815:xen/arch/x86/mm/hap/hap.c` confirms `hap_update_paging_modes()` still uses `unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;` at upstream HEAD.
- **`xsa-history.tsv`:** None of the 18 XSAs touching `vmx.c` cover `vmx_load_pdptrs()` or this `hap_update_paging_modes()` PoD lock-order mismatch.
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `vmx_load_pdptrs` and `hap_update_paging_modes` found no existing advisory, finding, or proof for this bug (only unrelated mentions of `hap_update_paging_modes` in `XF44-0002` for `soft_reset`/`domain_lock` and `XF44-0030` for `arch_set_info_hvm_guest` shadow-mode teardown).

### Comparison with `r43` (Xen 4.19.6 + Qubes 4.3 queue)

**Same code present in `r43`:**
- `trees/r43/xen/arch/x86/hvm/vmx/vmx.c:1596-1640` (`vmx_load_pdptrs`) is identical to `r44` (`uint32_t cr3 = v->arch.hvm.guest_cr[3];`, `get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC)`).
- `trees/r43/xen/arch/x86/mm/hap/hap.c:769-801` (`hap_update_paging_modes`) is identical to `r44` (`unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;`, `(void)get_gfn(d, cr3_gfn, &t); paging_lock(d); ... hap_update_cr3(v, false);`).

### Variants checked (`xenidx.py`)

Ran:
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:vmx_load_pdptrs -k 15`
- `xenidx.py query --tree r44 "load guest CR3 or PDPTR page from GFN while holding paging_lock causing lock order violation with PoD" -k 15`

Hits checked:
1. `xen/arch/x86/hvm/vmx/vmx.c:993` (`vmx_restore_cr0_cr3`): calls `get_page_from_gfn` only under `paging_mode_shadow(v->domain)` (disabled in Qubes) and without `paging_lock(d)` held. No lock-order bug.
2. `xen/arch/x86/mm/hap/hap.c:721` (`hap_update_cr3`) and all other `paging_lock(d)` sites in `xen/arch/x86/mm/hap/hap.c` (lines 72, 138, 187, 206, 475, 564, 624, 653, 791): only `hap_update_paging_modes` (`hap.c:791`) calls `hap_update_cr3` / `get_page_from_gfn` under `paging_lock(d)`.
3. `xen/arch/x86/mm/hap/guest_walk.c:35` (`hap_p2m_ga_to_gfn`): calls `p2m_get_page_from_gfn(..., P2M_ALLOC | P2M_UNSHARE)` without `paging_lock(d)` held, so no lock-order violation (note: for `GUEST_PAGING_LEVELS == 3` it uses `cr3 >> PAGE_SHIFT` untruncated, an unrelated PAE emulation discrepancy outside this chunk).
4. `xen/arch/x86/hvm/svm/svm.c:135` (`svm_update_guest_cr`): AMD NPT does not load VMCS PDPTEs in software, so SVM has no `load_pdptrs` call under `paging_lock(d)`.
5. `xen/arch/x86/hvm/vmx/vvmx.c:1760` (`nvmx_handle_vmptrld`): nested VMX only (off by default in Qubes) and does not hold `paging_lock(d)`.

### Optional features, modes, and parameters required (Qubes defaults)

1. **Intel VT-x + HAP/EPT:**
   - Qubes default: enabled on all Intel x86_64 hosts (Qubes requires HAP/EPT; `CONFIG_SHADOW_PAGING` is unset in `trees/r44/xen/.config`).
   - Guest-changeable: no.
2. **Populate-on-Demand (PoD, `pod_enabled`):**
   - Source: `libxl_create.c:1257-1258` enables PoD whenever `type != LIBXL_DOMAIN_TYPE_PV && target_memkb < max_memkb` (and no PCI passthrough/IOMMU).
   - Qubes default:
     - **HVM qubes without PCI passthrough** (e.g., standalone HVM, Windows HVM, or Linux HVM AppVMs with memory balancing enabled): `qubes-core-admin/qubes/vm/qubesvm.py:2488-2489` forces `use_memory_hotplug = False` for `virt_mode == "hvm"`, and `qubes-core-admin/templates/libvirt/xen.xml:16-19` sets `<memory>vm.maxmem</memory>` (default 4000 MiB) > `<currentMemory>vm.memory</currentMemory>` (default 400 MiB), so **PoD is enabled by default**.
     - **PVH qubes with in-VM kernel (`kernel=""`):** `qubesvm.py:2496-2501` checks `supported-feature.memory-hotplug` (advertised by the guest via `qvm-features-request` in `qubes-core-agent-linux/qubes-rpc/post-install.d/10-qubes-core-agent-memory-hotplug.sh:23`); if absent or false, `use_memory_hotplug` is `False` and **PoD is enabled** (guest-influenceable via `qvm-features-request` if dom0 allows updating that feature on next boot; whether dom0 allows unsetting an already-set feature was not checked — `unknown`).
     - **Default PVH AppVMs with dom0-provided `qubes-linux-kernel`:** `qubes-linux-kernel/kernel.spec.in:481` ships `memory-hotplug-supported`, so `use_memory_hotplug = True`, `xen.xml:13-15` sets `<memory>vm.memory</memory>` + `<maxMemory>vm.maxmem</maxMemory>`, `target_memkb == max_memkb`, and **PoD is disabled by default**.
     - **Driver domains with PCI passthrough (`sys-net`, `sys-usb`):** `xen.xml:10-12` sets `<memory>vm.memory</memory>` and `libxl_create.c:1265-1273` forbids PoD with IOMMU/passthrough, so **PoD is disabled**.
   - Guest-changeable: a guest cannot directly enable PoD on a running domain (except potentially influencing `supported-feature.memory-hotplug` for an in-VM-kernel PVH qube on subsequent boot: `unknown`).
3. **`CONFIG_DEBUG`:**
   - Qubes default: `# CONFIG_DEBUG is not set` (`trees/r44/xen/.config`). Not required — `_check_lock_level()` executes `BUG()` unconditionally even in release builds (`xen/arch/x86/mm/mm-locks.h:61-69`).

### Ratings

- **`defect: high`** — Unambiguous lock-order bug directly caused by commit `1969576661` truncating `guest_cr[3]` to `uint32_t` in `vmx_load_pdptrs()` while `hap_update_paging_modes()` still pre-resolves the untruncated 64-bit `guest_cr[3] >> PAGE_SHIFT` before taking `paging_lock(d)`. Calling `get_page_from_gfn(..., P2M_ALLOC)` on an unpopulated PoD GFN under `paging_lock(d)` unconditionally hits `BUG()` (`mm locking order violation: 64 > 48`) in release builds.
- **`trigger under Qubes defaults: medium`** — Directly triggerable under Qubes OS defaults on Intel VT-x hosts from any HVM qube without PCI passthrough with `memory < maxmem` (e.g. standalone/Windows/Linux HVM qubes, where Qubes disables `memory-hotplug` and therefore enables PoD by default) as well as PVH qubes using an in-VM kernel without `supported-feature.memory-hotplug`, causing an unprivileged guest-to-host DoS (full Xen host crash). Rated `medium` rather than `high` because default dom0-kernel PVH AppVMs enable `memory-hotplug` (disabling PoD), PCI driver domains disable PoD, AMD hosts use SVM rather than VMX, and Linux HVM guests running `xen-balloon` may reduce remaining PoD entries after boot (unverified in live lab).
