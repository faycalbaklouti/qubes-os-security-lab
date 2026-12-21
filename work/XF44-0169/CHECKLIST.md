# Bug-Class Checklist — X44-0169 (`xen/drivers/passthrough/x86/hvm.c:1-1160`, r44)

All 28 functions in `xen/drivers/passthrough/x86/hvm.c` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue) were reviewed per bug class.

- **a. Sizes, counts, and indices from a guest:**
  - Checked `pt_irq_create_bind:226-229` (`pirq = pt_irq_bind->machine_irq`, `int`, checked `pirq < 0 || pirq >= d->nr_pirqs`), `441-452` (`u.pci.device` and `u.pci.intx` stored unchecked as `uint8_t` and passed to `hvm_pci_intx_{assert,deassert}` at `867`, `921`, `951`), `446-447` (`hvm_pci_intx_gsi` masks into `16..47 < NR_HVM_DOMU_IRQS`; `hvm_pci_intx_link` masks into `0..3`), `449` (`uint8_t link_cnt[link]++` wraps at 256), `451` and `648` (`uint8_t girq->machine_gsi = pirq` truncates `pirq >= 256`), `868`/`907`/`952` (`uint16_t pirq_dpci->pending` increments unboundedly on duplicate `digl` entries and decrements past 0 on spurious guest EOI), `186-213` (`vector_hashing_dest` bitmap sized to `d->max_vcpus`, `dest_vcpus != 0` checked before `%`), `556`/`710` (`snprintf` into `buf[24]`), `964`/`997`/`1009` (`hvm_dpci_eoi` callers bound domU `guest_gsi < 48`).
  - Leads: `X44-0169-03`, `X44-0169-04`, `X44-0169-09`, `X44-0169-10`.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked `hvm_dpci_eoi:1009` (`hvm_irq_dpci->girq[guest_gsi]` — caller `vioapic_write_redirent` already masks `idx` with `array_index_nospec` at `vioapic.c:229`, `vioapic_update_EOI` loops `0..nr_pins-1`; `hvm_dpci_eoi` itself has no explicit upper bound or `array_index_nospec`), `hvm_dpci_isairq_eoi:973` (`test_bit(isairq, dpci->isairq_map)` after `guest_gsi < NR_ISA_IRQS` at `997`), `pt_irq_create_bind:228` (`pirq` feeds radix tree, not direct array), `371` (`d->vcpu[dest_vcpu_id]` from `hvm_girq_dest_2_vcpu_id`), `vector_hashing_dest:212` (`d->vcpu[idx - 1]` from `find_next_bit`), `449`/`663`/`949` (`link` masked `& 3`).
  - Leads: none (no new speculative OOB array-index defect beyond the non-speculative bounds defect `X44-0169-03`).

- **c. Guest memory double fetch and `copy_{from,to}_guest`:**
  - Checked the entire file: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in `xen/drivers/passthrough/x86/hvm.c`. `xen_domctl_bind_pt_irq` is copied once into a kernel buffer in `do_domctl` before `pt_irq_{create,destroy}_bind`.
  - Leads: none.

- **d. Locking, lock order, dropped locks, RCU, teardown races, and UAF:**
  - Checked `pt_pirq_softirq_reset:116-149`, `dpci_softirq:1072-1113`, `raise_softirq_for:73-87`, `pt_pirq_softirq_active:96-107`, and `pt_pirq_cleanup_check:727-735`: clearing `STATE_SCHED` while `softirq_list` stays linked on a remote CPU's `per_cpu(dpci_list)` enables `struct pirq` UAF on unmap and unsynchronized double `list_add_tail` on rebind; clearing `dom = NULL` under `STATE_RUN | STATE_SCHED` causes `hvm_dirq_assist(NULL, ...)`.
  - Checked `pt_irq_create_bind:231-278`: holds `pcidevs_lock()`, `read_lock(&currd->caps_lock)`, and RCU read lock while busy-spinning on `pt_pirq_softirq_active()` without processing softirqs (same-CPU deadlock and 2-CPU `pcidevs_lock` AB-BA deadlock).
  - Checked `pt_irq_create_bind:234` (missing `d->is_dying` check, XSA-509 absent in `r44`/`r43`) and `368-408` (`d->event_lock` dropped before accessing `pirq_dpci`/`info`, fixed upstream in `62dbde7a79`) and `555-558` (`digl` read after `write_unlock(&d->event_lock)` under `iommu_verbose`, serialized by `pcidevs_lock()`).
  - Checked `pci_clean_dpci_irq:1016-1036` and `arch_pci_clean_pirqs:1038-1066`: clears `pirq_dpci->flags = 0` before returning `-ERESTART`, so retry skips softirq check and frees `hvm_irq_dpci` early; also interacts with unlocked `hvm_set_pci_link_route()` (`xen/arch/x86/hvm/irq.c:342`, tracked in chunk `X44-0040`).
  - Checked lock ordering across all functions (`pcidevs_lock` -> `d->event_lock` -> `desc->lock` / `d->arch.hvm.irq_lock`).
  - Leads: `X44-0169-01`, `X44-0169-02`, `X44-0169-07`, `X44-0169-08`.

- **e. Reference counts:**
  - Checked `get_knownalive_domain(pirq_dpci->dom)` (`80`) vs `put_domain(d)` (`129`, `1109`): unbalanced in the `STATE_RUN | STATE_SCHED` branch of `pt_pirq_softirq_reset:132-139` (sets `dom = NULL` without putting the queued second reference).
  - Checked `msixtbl_pt_register` (`311-313`, called only when `gtable != 0`) vs `msixtbl_pt_unregister` (`690`, called unconditionally on unbind), which prematurely decrements `msixtbl_entry->refcnt`.
  - Checked `hvm_irq_dpci->link_cnt[link]` (`449`, `537`, `663`): `uint8_t` wraps at 256 binds and gets desynchronized by duplicate/asymmetric unbinds.
  - Leads: `X44-0169-01`, `X44-0169-04`, `X44-0169-06`.

- **f. Error paths leaving state half-updated:**
  - Checked `pt_irq_create_bind:314-336` (`msixtbl_pt_register` failure invokes `pt_pirq_softirq_reset` and cleans `gmsi`/`dom`/`flags`), `388-392` and `400-404` (`hvm_pi_update_irte` or `!desc` failure calls `pt_irq_destroy_bind`, which returns `-EINVAL` at `605-606` without unbinding if `desc` is NULL), `496-502` (hwdom-only error path leaves `dom` and `flags` set), `522-546` (`pirq_guest_bind` failure cleanly reverts `girq`/`digl`/`link_cnt`/`flags`/`dom`), `pt_irq_destroy_bind:633-684` (PCI/MSI type confusion skips `hvm_pi_update_irte(NULL, pirq, 0)`; duplicate bind unlinks 1 `girq` while deleting all `digl`), `arch_pci_clean_pirqs:1050-1062` (never frees `hvm_irq_dpci->girq[]` nodes before `free_hvm_irq_dpci`).
  - Leads: `X44-0169-01`, `X44-0169-04`, `X44-0169-07`.

- **g. Hypercall continuations and preemption:**
  - Checked `pt_irq_create_bind:273-278`: unpreemptible busy-wait (`cpu_relax(); goto restart;`) with no continuation or `process_pending_softirqs()`.
  - Checked `pt_irq_create_bind:426-453`, `pt_irq_destroy_bind:643-678`, `hvm_dirq_assist:864-869`, `hvm_dpci_eoi:1009-1010`, `_hvm_dpci_isairq_eoi:945-955`, `pci_clean_dpci_irq:1027-1031`: unbounded `digl_list` and `girq[]` traversals under `write_lock(&d->event_lock)` without preemption.
  - Checked `pci_clean_dpci_irq:1033-1035`: `-ERESTART` continuation fails to revisit the pirq on retry because `flags` was zeroed.
  - Leads: `X44-0169-02`, `X44-0169-04`, `X44-0169-07`.

- **h. `ASSERT()`-only checks, `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`:**
  - Checked downstream `ASSERT((device <= 31) && (intx <= 3))` in `__hvm_pci_intx_{assert,deassert}` (`irq.c:96,131`) reachable from `442-443` -> `867`, `921`, `951`.
  - Checked downstream `ASSERT(MSI_IRQ(desc - irq_desc))` (`arch/x86/hvm/hvm.c:488`) and NULL `desc->msi_desc` dereference in `guest_mask_msi_irq` (`msi.c:425`) reachable from `pt_irq_create_bind:381,406` and `pt_irq_destroy_bind:611`.
  - Checked `ASSERT_UNREACHABLE()` at `hvm_dirq_assist:840` (reachable via `pci_clean_dpci_irq:1033-1035`) and `hvm_pirq_eoi:897` (reachable on debug builds via stale `girq` or truncated `pirq >= 256`).
  - Checked `BUG_ON(idx > d->max_vcpus)` (`209`, unreachable by bitmap count invariant), `BUG_ON(!local_irq_is_enabled())` (`794`, all callers enter with host IRQs enabled), `ASSERT(rw_is_write_locked(&d->event_lock))` (`120`, callers hold write lock with non-NULL `pirq_dpci->dom`), `ASSERT(is_hardware_domain(d))` (`456`), `ASSERT_UNREACHABLE()` (`500`, hwdom-only), `ASSERT(isairq < NR_ISA_IRQS)` (`964`, checked at `997`).
  - Leads: `X44-0169-03`, `X44-0169-04`, `X44-0169-05`, `X44-0169-07`, `X44-0169-10`.

- **i. Uninitialized data copied to guest:**
  - Checked all 28 functions: none copy structures or buffers to guest memory.
  - Leads: none.

- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs:**
  - Checked `xen/.config`: `CONFIG_PV32` is off; `domctl` callers are PV64 stubdoms or dom0.
  - Checked PVH vs HVM paths: `is_hardware_domain(d)` (PVH dom0) uses identity-GSI paths (`454-467`, `491-517`, `926-936`, `990-995`), unreachable by untrusted domains; PVH domUs under Qubes defaults have no PCI passthrough or stubdom (`is_iommu_enabled(d)` false); HVM driver domains (`sys-net`, `sys-usb`) use PV64 stubdoms with `is_iommu_enabled(d)` true.
  - Checked `d->vcpu[0]` dereference (`310`, `521`): assumes vCPU 0 exists (holds for Qubes stubdom targets once domain vCPUs are created). Checked `vector_hashing_dest` and `hvm_girq_dest_2_vcpu_id` iterating `for_each_vcpu(d, v)` concurrently with guest vLAPIC register updates.
  - Leads: none specific to compat/PVH beyond the HVM stubdom leads listed above.

- **k. XSM:**
  - Checked `domctl.c:624,662` (`xsm_bind_pt_irq` / `xsm_unbind_pt_irq` use `XSM_DM_PRIV`) and `physdev.c:145` (`xsm_unmap_domain_pirq` uses `XSM_DM_PRIV`), all permitted for a PV stub domain targeting its HVM domain under `CONFIG_XSM=n` (dummy policy), with `irq_access_permitted(currd, irq)` satisfied for passed-through PCI IRQs granted by `libxl_pci.c:1405` and Qubes patch `0617`.
  - Checked `scope.tsv` reachability note: `scope.tsv` lists `"IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"`. The file actually contains **no** IOMMU DMA mapping code, **no** IOMMU fault handler, and **no** MSI-X table write handler (`vmsi.c` handles MSI-X table MMIO); it implements only HVM passthrough IRQ binding/unbinding, `HVM_DPCI_SOFTIRQ` delivery, guest EOI forwarding, and PCI pirq teardown. Class `G` is accurate.
  - Leads: `X44-0169-01` through `X44-0169-10` all depend on `XSM_DM_PRIV` stubdom reachability (or guest EOI on HVM driver domains).

- **l. Chunk XSA history (`XSA-360`, `XSA-395`, `XSA-509`):**
  - `XSA-360` (`58427889f5a4`): replaced `pending_pirq_dpci` in `pci_clean_dpci_irq()` with `pirq_dpci->flags = 0` before returning `-ERESTART`. Fix is incomplete: zeroing `flags` causes `pt_pirq_iterate:756` to skip the pirq on retry (`X44-0169-07`).
  - `XSA-395` (`9480a1a519cf`): added `if (rc) break;` in `pt_pirq_iterate:759-760` so `-ERESTART` is not overwritten inside the 8-entry gang loop. That inner-loop fix is complete, though the outer retry still fails due to `XSA-360` (`X44-0169-07`).
  - `XSA-509` (`328a1461430f`): added `if (d->is_dying)` in `pt_irq_create_bind()` upstream after 4.22.0. Absent from both `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6-9) (`X44-0169-08`).
  - Leads: `X44-0169-07`, `X44-0169-08`.
