# Findings — X43-0048 (`xen/arch/x86/include/asm/irq.h:1-235`)

Note on function vs. macro coverage: the sole C function in `chunks/X43-0048.tsv` is `arch_move_irqs` (`xen/arch/x86/include/asm/irq.h:228`), which is an intentional empty `static inline` stub on x86 and is recorded as `clean` in `LEDGER.tsv`. Full-range review of `xen/arch/x86/include/asm/irq.h:1-235` (including its lookup macros, constants, and struct definitions) identified one defect in `domain_irq_to_pirq()` (`xen/arch/x86/include/asm/irq.h:211-214`) and its callers.

## LEAD X43-0048-01 | xen/arch/x86/include/asm/irq.h:211 | domain_irq_to_pirq() returns 0 on lookup miss while PIRQ map/unmap callers accept pirq == 0 and negate -0 == 0, causing dual PIRQ aliasing and a Xen NULL pointer dereference

- **Path from attacker to defect:**
  - **Entry point 1 (PIRQ mapping from PV64 stub domain):** `do_physdev_op(PHYSDEVOP_map_pirq, ...)` (`xen/arch/x86/physdev.c:302-352`) -> `physdev_map_pirq()` (`xen/arch/x86/physdev.c:91-134`, `xsm_map_domain_pirq(XSM_DM_PRIV, d)` at `:108`) -> `allocate_and_map_gsi_pirq()` (`xen/arch/x86/irq.c:2955-2996`) or `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:2998-3061`) -> `allocate_pirq()` (`xen/arch/x86/irq.c:2902-2953`, calls `domain_irq_to_pirq(d, irq)` at `:2908`) and `map_domain_pirq()` (`xen/arch/x86/irq.c:2163-2379`, checks `pirq < 0` at `:2179` and calls `domain_irq_to_pirq(d, irq)` at `:2187` -> `xen/arch/x86/include/asm/irq.h:211-214`).
  - **Entry point 2 (passthrough IRQ bind from PV64 stub domain, MSI path):** `do_domctl(XEN_DOMCTL_bind_pt_irq)` (`xen/common/domctl.c:558-560`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:533-569`, `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` at `:542`, `domain_pirq_to_irq(d, bind->machine_irq)` at `:546`) -> `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:220-410`, checks `pirq < 0` at `:228` and binds `pirq == 0` via `pirq_guest_bind()` at `:310`).
  - **Entry point 3 (PIRQ unmapping / domain teardown / guest IRQ delivery):** `do_physdev_op(PHYSDEVOP_unmap_pirq, ...)` (`xen/arch/x86/physdev.c:354-368`) -> `physdev_unmap_pirq()` (`xen/arch/x86/physdev.c:136-162`, `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` at `:141`) -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2382-2494`, checks `pirq < 0` at `:2391`, writes `radix_tree_int_to_ptr(-pirq)` at `:2465` on `forced_unbind`, or calls `clear_domain_irq_pirq()` at `:2459` and `cleanup_domain_irq_pirq()` at `:2477`) -> `clear_domain_irq_pirq()` (`xen/arch/x86/irq.c:1326-1332`) -> `radix_tree_replace_slot()` (`xen/include/xen/radix-tree.h:158-162`); also reached during target domain teardown (`free_domain_pirqs()` at `xen/arch/x86/irq.c:2496-2509`) and during hardware interrupt delivery (`do_IRQ_guest()` at `xen/arch/x86/irq.c:1945`).

- **Attacker-controlled inputs, quoted code, and what goes wrong:**
  - A PV64 stub domain controls `map.domid` (its target HVM domain `d`), `map.type`, `map.index`, and `map.pirq` in `struct physdev_map_pirq` (`PHYSDEVOP_map_pirq`), `bind.machine_irq` in `struct xen_domctl_bind_pt_irq` (`XEN_DOMCTL_bind_pt_irq`), and `unmap.domid` / `unmap.pirq` in `struct physdev_unmap_pirq` (`PHYSDEVOP_unmap_pirq`).
  - Quoted code (`xen/arch/x86/include/asm/irq.h:210-214`):
    ```c
    #define domain_pirq_to_irq(d, pirq) pirq_field(d, pirq, arch.irq, 0)
    #define domain_irq_to_pirq(d, irq) ({                           \
        void *__ret = radix_tree_lookup(&(d)->arch.irq_pirq, irq);  \
        __ret ? radix_tree_ptr_to_int(__ret) : 0;                   \
    })
    ```
  - Quoted code (`xen/arch/x86/irq.c:1297-1339`, `2179-2196`, `2458-2478`, `2907-2918`):
    ```c
    static int prepare_domain_irq_pirq(struct domain *d, int irq, int pirq,
                                    struct pirq **pinfo)
    {
        int err = radix_tree_insert(&d->arch.irq_pirq, irq,
                                    radix_tree_int_to_ptr(0));
        ...
        if ( err && err != -EEXIST )
            return err;
        info = pirq_get_info(d, pirq);
        ...
        return !!err;
    }

    static void clear_domain_irq_pirq(struct domain *d, int irq, struct pirq *pirq)
    {
        pirq->arch.irq = 0;
        radix_tree_replace_slot(
            radix_tree_lookup_slot(&d->arch.irq_pirq, irq),
            radix_tree_int_to_ptr(0));
    }
    ```
    ```c
    /* map_domain_pirq (xen/arch/x86/irq.c:2179-2196) */
    if ( pirq < 0 || pirq >= d->nr_pirqs || irq <= 0 || irq >= nr_irqs )
        return -EINVAL;

    old_irq = domain_pirq_to_irq(d, pirq);
    old_pirq = domain_irq_to_pirq(d, irq);

    if ( (old_irq > 0 && (old_irq != irq) ) ||
         (old_pirq && (old_pirq != pirq)) )
        return 0;
    ```
    ```c
    /* unmap_domain_pirq (xen/arch/x86/irq.c:2458-2477) */
    if ( !forced_unbind )
        clear_domain_irq_pirq(d, irq, info);
    else
    {
        info->arch.irq = -irq;
        radix_tree_replace_slot(
            radix_tree_lookup_slot(&d->arch.irq_pirq, irq),
            radix_tree_int_to_ptr(-pirq));
    }
    ...
    if ( !forced_unbind )
        cleanup_domain_irq_pirq(d, irq, info);
    ```
    ```c
    /* allocate_pirq (xen/arch/x86/irq.c:2908-2918) */
    current_pirq = domain_irq_to_pirq(d, irq);
    if ( pirq < 0 )
    {
        if ( current_pirq )
        {
            if ( current_pirq < 0 )
                return -EBUSY;
            pirq = current_pirq;
        }
    ```
  - Consequences:
    - `shown` (**sentinel collision on `pirq == 0` allows dual PIRQ aliasing and hypervisor NULL pointer dereference on GSI unmap**): `domain_irq_to_pirq(d, irq)` returns `0` both when `irq` is absent from `d->arch.irq_pirq` (or cleared to `radix_tree_int_to_ptr(0)` by `prepare_domain_irq_pirq` / `clear_domain_irq_pirq`) and when `irq` is actively mapped to `pirq == 0` (`set_domain_irq_pirq` stores `radix_tree_int_to_ptr(0)`). Unlike `domain_emuirq_to_pirq()` (`asm/irq.h:218-221`), which returns `IRQ_UNBOUND (-1)`, `domain_irq_to_pirq()` uses `0` while `allocate_pirq()` (`irq.c:2909,2945`), `map_domain_pirq()` (`irq.c:2179`), and `unmap_domain_pirq()` (`irq.c:2391`) only reject `pirq < 0` (`init_domain_irq_mapping()` starts at `i = 1` at `irq.c:1350` and `get_free_pirq()` only allocates `>= 16` at `irq.c:2125,2132`). When `pirq = 0` is mapped to a permitted GSI `irq`, `domain_irq_to_pirq(d, irq)` returns `0`; a second `PHYSDEVOP_map_pirq` mapping `pirq = P > 0` to the same GSI `irq` sees `current_pirq == 0` in `allocate_pirq()` and `old_pirq == 0` in `map_domain_pirq()`, accepts `-EEXIST` in `prepare_domain_irq_pirq()`, and leaves both `info0->arch.irq == irq` and `infoP->arch.irq == irq` referencing the single `d->arch.irq_pirq[irq]` slot. Unmapping `pirq = 0` calls `cleanup_domain_irq_pirq(d, irq, info0)` -> `radix_tree_delete(&d->arch.irq_pirq, irq)` (`irq.c:1338`); unmapping `pirq = P` (or `free_domain_pirqs(d)` on teardown) then calls `clear_domain_irq_pirq(d, irq, infoP)`, where `radix_tree_lookup_slot(&d->arch.irq_pirq, irq)` returns `NULL` and `radix_tree_replace_slot(NULL, ...)` (`xen/include/xen/radix-tree.h:161`) dereferences `*pslot` (`NULL`), crashing the Xen hypervisor.
    - `shown` (**`-pirq` negation collapse (`-0 == 0`) on MSI/MSI-X forced unbind causes premature IRQ slot deletion and Xen NULL pointer dereference**): when `pirq = 0` is mapped to a newly created MSI/MSI-X `irq`, bound via `XEN_DOMCTL_bind_pt_irq`, and unmapped while still bound (`forced_unbind == true`), `unmap_domain_pirq()` (`irq.c:2461-2466,2490`) sets `info0->arch.irq = -irq`, writes `radix_tree_int_to_ptr(-0)` (`0`, instead of a negative sentinel) into `d->arch.irq_pirq[irq]`, and calls `msi_free_irq()` -> `destroy_irq(irq)` (`msi.c:553`), marking `irq` `IRQ_UNUSED` (`irq.c:243`). When `create_irq()` reallocates that `irq` for another PIRQ `P > 0` on `d`, `allocate_pirq()` (`irq.c:2908-2916`) sees `current_pirq == 0` (missing the `current_pirq < 0` `-EBUSY` guard) and `map_domain_pirq()` (`irq.c:2187-2190`) sees `old_pirq == 0`, aliasing `infoP->arch.irq = irq` onto the same `d->arch.irq_pirq[irq]` slot while `info0->arch.irq == -irq` remains pending. Subsequent unbind of `pirq = 0` (`XEN_DOMCTL_unbind_pt_irq` or `pci_release_devices()` -> `arch_pci_clean_pirqs()` -> `pirq_guest_unbind(d, info0)` at `irq.c:1838-1860`) deletes `d->arch.irq_pirq[irq]`, after which unmapping `pirq = P` (or `complete_domain_destroy()` -> `free_domain_pirqs(d)`) dereferences `NULL` in `clear_domain_irq_pirq()`, or an arriving hardware interrupt on `irq` executes `do_IRQ_guest()` (`irq.c:1945-1948`) where `domain_irq_to_pirq(d, desc->irq)` returns `0`, `pirq_info(d, 0)` returns `NULL` (freed by `pirq_cleanup_check`), and `test_and_set_bool(pirq->masked)` dereferences `NULL` in hard-IRQ context.

- **Preconditions under Qubes defaults and what could not be established:**
  - **Preconditions:** An HVM domain `d` with at least one passed-through PCI device and a PV64 device-model stub domain (`current->domain->target == d`), such as `sys-net` or `sys-usb` under Qubes OS 4.3 defaults, with `CONFIG_XSM` unset (dummy XSM policy). For the 4-call GSI variant, the assigned PCI device has a legacy INTx IRQ (`irq > 0 && irq < 0xff`) mapped and permitted to the stub domain by `libxl` (`tools/libs/light/libxl_pci.c:1492-1510`); for the MSI/MSI-X forced-unbind variant, the assigned PCI device supports MSI or MSI-X (`create_irq(NUMA_NO_NODE, true)` grants IRQ access directly to the calling stub domain at `xen/arch/x86/irq.c:297-308`).
  - **What could not be established from source review alone:** Whether any runtime state in `xen-pciback` or stubdomain initialization prevents a compromised PV64 stubdomain kernel from issuing raw `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` / `XEN_DOMCTL_bind_pt_irq` hypercalls for an assigned device in a live Qubes 4.3 `sys-net`/`sys-usb` pair (no check in the Xen hypervisor prevents the PV64 stubdomain kernel from invoking these hypercalls directly).

- **Decisive observation for a lab test (descriptive only, no PoC):**
  - On a disposable Qubes 4.3 test system or nested Xen lab VM with an HVM domain `d` and PV64 stub domain holding a passed-through PCI device, observe the return value when the stub domain invokes `PHYSDEVOP_map_pirq` for `d` with `pirq = 0`: an affected hypervisor returns `0` (`map.pirq == 0`) rather than `-EINVAL`, and unmapping dual-mapped PIRQs (`0` and `P > 0`) or destroying `d` after the forced-unbind reuse sequence produces a Xen ring-0 fatal page fault at virtual address `0x0` in `clear_domain_irq_pirq` (`radix_tree_replace_slot` with `pslot == NULL`) on the hypervisor serial log.

- **Duplicate search:**
  - **Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes` at `119f9b8f47`):** `git log -L 200,225:xen/arch/x86/include/asm/irq.h` shows only formatting/MISRA commits (`acb13d1b81`, `d47e138d10`); `domain_irq_to_pirq()` (`asm/irq.h:211-214`) and `map_domain_pirq()` / `unmap_domain_pirq()` / `allocate_pirq()` (`xen/arch/x86/irq.c:2198,2206,2410,2484,2930-2938`) remain unfixed in `119f9b8f47`.
  - **`xsa-history.tsv`:** `xen/arch/x86/include/asm/irq.h` lists only `XSA-453` (`197ecd838a2a`, locking speculation comment on `lock_vector_lock`); `xen/arch/x86/irq.c` lists `XSA-36, XSA-46, XSA-83, XSA-221, XSA-237, XSA-343, XSA-356, XSA-360, XSA-458` (`XSA-46` `545607eb3cfe` rejected machine `irq <= 0`, not `pirq == 0`).
  - **Tracker (`/srv/qubes-lab/tracker`):** No match in `docs/submissions.md` or `advisories/`. Found sibling `r44` wave lead `X44-0146-01` in `work/XF44-0146/FINDINGS.md` (recorded against callers `allocate_and_map_gsi_pirq` / `allocate_and_map_msi_pirq` in `r44` `xen/arch/x86/irq.c`, because `xen/arch/x86/include/asm/irq.h` is not in `r44` scope) and verifier confirmation in `work/XV-016/VERIFY.md:49-53` (`work/XV-016/SUMMARY.md:34`), plus calibration note `C-0001-03` in `work/XFC-SCORE-20261220/DETAILS.md:15`.

- **Comparison with `r44` (`trees/r44`):**
  - `trees/r44/xen/arch/x86/include/asm/irq.h:211-214` has the identical `domain_irq_to_pirq(d, irq)` macro, and `trees/r44/xen/arch/x86/irq.c:2199,2207,2411,2485,2930-2938` has the identical `pirq < 0` checks and `radix_tree_int_to_ptr(-pirq)` forced-unbind logic. (`xen/arch/x86/include/asm/irq.h` was excluded from `r44` chunking because line 228 changed from `static inline void arch_move_irqs(struct vcpu *v) { }` in `r43` to `#define arch_move_irqs(v) evtchn_move_pirqs(v)` in `r44`.)

- **Variants checked:**
  - Ran `xenidx.py similar r43:xen/arch/x86/include/asm/irq.h:arch_move_irqs -k 10`, `xenidx.py similar r43:xen/arch/x86/irq.c:map_domain_pirq -k 10`, and `xenidx.py query --tree r43 'radix tree lookup returning zero for missing entry colliding with valid index zero or negative sentinel' -k 15`, and grepped every caller of `radix_tree_ptr_to_int` in `trees/r43/xen/`:
    - `domain_emuirq_to_pirq(d, emuirq)` (`xen/arch/x86/include/asm/irq.h:218-221`, callers `map_domain_emuirq_pirq` at `irq.c:2808` and `assert_gsi`/`deassert_irq` at `hvm/irq.c:29,84`): returns `IRQ_UNBOUND (-1)` on lookup miss instead of `0`, so `pirq == 0` does not collide with the unmapped sentinel.
    - `domain_pirq_to_irq(d, pirq)` (`xen/arch/x86/include/asm/irq.h:210`): returns `0` on miss, which does not collide with valid mappings because `map_domain_pirq()` enforces `irq > 0` (`irq <= 0` rejected at `irq.c:2179`).
    - `radix_tree_ptr_to_int()` in `xen/arch/arm/mem_access.c:74` and `xen/arch/arm/mmu/p2m.c:355`: both check `!i` / `!ptr` before calling `radix_tree_ptr_to_int()`, and both are ARM-only (`NB` in Qubes x86 builds).
    - `vcpu_move_irqs`, `sched_move_irqs`, `hvm_migrate_pirqs`, `hvm_migrate_pirq`, `move_native_irq`, `move_masked_irq`, `irq_move_cleanup_interrupt`, `irq_complete_move`, `fixup_irqs` (from `similar arch_move_irqs`): none use `domain_irq_to_pirq()` or `0` PIRQ sentinels.
    - `arch_evtchn_bind_pirq` (`irq.c:2883`) and `vpci_mask_pirq` (`hvm/vmsi.c:859`, from `similar map_domain_pirq`): both resolve `domain_pirq_to_irq()` and guard on `irq <= 0` (and `vpci` is hardware-domain-only on x86).

- **Optional features, modes, and parameters under Qubes defaults:**
  - `virt_mode` (`hvm` for qubes with PCI devices): defaults to `"hvm"` whenever PCI devices are attached (`qubes-core-admin/qubes/vm/qubesvm.py:261-262`, `qubes-core-admin/qubes/ext/pci.py:457-460`); guest cannot change it.
  - `linux-stubdom` (PV64 device-model stub domain): defaults to `True` for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, built as `LIBXL_DOMAIN_TYPE_PV` and linked via `xc_domain_set_target` in `tools/libs/light/libxl_dm.c:2314,2441`); neither guest nor stub domain can change its domain type or `target`.
  - `CONFIG_XSM` (FLASK vs dummy XSM policy): unset by default in Qubes (`# CONFIG_XSM is not set` in `trees/r43/xen/.config`), selecting `xen/include/xsm/dummy.h` where `XSM_DM_PRIV` permits `src->target == target` (`dummy.h:93-95`); guest cannot change it.
  - `b_info.u.hvm.pirq` (`XEN_X86_EMU_USE_PIRQ` / `has_pirq(d)`): disabled by default (`tools/libs/light/libxl_x86.c:12-13`); guest cannot change `d->arch.emulation_flags`. Not needed by the stub domain (`d != current->domain` takes the `XSM_DM_PRIV` path in `physdev_map_pirq` at `physdev.c:96` and `physdev_unmap_pirq` at `physdev.c:140`).
  - PCI passthrough assignment and stubdom interrupt control: default for `sys-net` and `sys-usb` in Qubes OS; `tools/libs/light/libxl_pci.c:1492-1530` (including Qubes patch `0619`) maps/permits legacy device GSIs and enables `allow_interrupt_control`/`allow_msi_enable` for the stub domain; guest cannot assign new host PCI devices.

- **Ratings:**
  - `defect: high` — `domain_irq_to_pirq()` reserves `0` for "not mapped" (`asm/irq.h:213`), yet `allocate_pirq()`, `map_domain_pirq()`, `unmap_domain_pirq()`, and `pt_irq_create_bind()` allow `pirq == 0` and compute `-pirq` (`-0 == 0`), breaking the `d->arch.irq_pirq` invariant and causing a deterministic hypervisor ring-0 NULL pointer dereference in `clear_domain_irq_pirq()` / `do_IRQ_guest()`.
  - `trigger under Qubes defaults: high` — under default Qubes OS 4.3 settings (`CONFIG_XSM` unset, `sys-net` / `sys-usb` running as HVM domains with PCI passthrough and a PV64 Linux stub domain), a compromised stub domain passes `XSM_DM_PRIV` on its target HVM domain and holds the required IRQ permissions to execute the `pirq = 0` map/bind/unmap sequence.
