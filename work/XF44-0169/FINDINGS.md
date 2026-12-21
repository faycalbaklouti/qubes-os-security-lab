# Findings — X44-0169 (`xen/drivers/passthrough/x86/hvm.c:1-1160`, r44)

## LEAD X44-0169-01 | xen/drivers/passthrough/x86/hvm.c:122 | pt_pirq_softirq_reset() and dpci_softirq() state-machine races cause struct pirq UAF, per-CPU dpci_list corruption, and hvm_dirq_assist(NULL) crash

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) binds a passthrough PCI IRQ (`XEN_DOMCTL_bind_pt_irq` -> `xen/arch/x86/domctl.c:639` -> `pt_irq_create_bind()` `hvm.c:220`).
  2. Physical device IRQ arrives on pCPU B: `do_IRQ()` -> `do_IRQ_guest()` (`xen/arch/x86/irq.c:1968`) -> `hvm_do_IRQ_dpci()` (`hvm.c:768`) -> `raise_softirq_for()` (`hvm.c:73-87`), setting `STATE_SCHED` and linking `pirq_dpci->softirq_list` onto `per_cpu(dpci_list, B)`.
  3. On pCPU A, stub domain invokes `XEN_DOMCTL_unbind_pt_irq` -> `domctl.c:673` -> `pt_irq_destroy_bind()` (`hvm.c:574-700`) -> `pt_pirq_softirq_reset()` (`hvm.c:116-149`), optionally followed by `PHYSDEVOP_unmap_pirq` (`xen/arch/x86/physdev.c:140-165`, `XSM_DM_PRIV`) -> `unmap_domain_pirq()` (`irq.c:2402-2497`) -> `cleanup_domain_irq_pirq()` (`irq.c:1351`) -> `pirq_cleanup_check()` (`irq.c:1413-1434`) -> `pt_pirq_cleanup_check()` (`hvm.c:727-735`) -> `free_pirq_struct(pirq)`.
  4. Later on pCPU B (or pCPU C), `dpci_softirq()` (`hvm.c:1072-1113`) dequeues `pirq_dpci` from `per_cpu(dpci_list)` and calls `hvm_dirq_assist(d, pirq_dpci)` (`hvm.c:836`).

- **Attacker control and defect:**
  The stub domain controls timing of `unbind_pt_irq`, `unmap_pirq`, and `bind_pt_irq` against passthrough device interrupts. `pt_pirq_softirq_reset()` operates on a 2-bit state (`STATE_SCHED`, `STATE_RUN`) without removing `pirq_dpci->softirq_list` from the remote CPU's `dpci_list` or preserving a queued bit:
  ```c
  /* hvm.c:122-141 */
  switch ( cmpxchg(&pirq_dpci->state, 1 << STATE_SCHED, 0) )
  {
  case (1 << STATE_SCHED):
      put_domain(d);
      /* fallthrough. */
  case (1 << STATE_RUN):
  case (1 << STATE_RUN) | (1 << STATE_SCHED):
      pirq_dpci->dom = NULL;
      break;
  }
  ```
  ```c
  /* hvm.c:727-734 */
  bool pt_pirq_cleanup_check(struct hvm_pirq_dpci *dpci)
  {
      if ( !dpci->flags && !pt_pirq_softirq_active(dpci) )
      {
          dpci->dom = NULL;
          return true;
      }
      return false;
  }
  ```
  ```c
  /* hvm.c:1086-1111 */
  pirq_dpci = list_entry(our_list.next, struct hvm_pirq_dpci, softirq_list);
  list_del(&pirq_dpci->softirq_list);
  d = pirq_dpci->dom;
  smp_mb();
  if ( test_and_set_bit(STATE_RUN, &pirq_dpci->state) ) { ... }
  if ( test_and_clear_bit(STATE_SCHED, &pirq_dpci->state) )
  {
      hvm_dirq_assist(d, pirq_dpci);
      put_domain(d);
  }
  clear_bit(STATE_RUN, &pirq_dpci->state);
  ```
  Consequences:
  - **shown (Xen heap UAF):** After `cmpxchg` transitions `1 << STATE_SCHED` to `0`, `pirq_dpci->softirq_list` remains linked on pCPU B's `per_cpu(dpci_list, B)` (or popped in `dpci_softirq` before line 1089), while `pt_pirq_softirq_active()` (`hvm.c:98`) returns `false`. `PHYSDEVOP_unmap_pirq` then frees `struct pirq` via `pt_pirq_cleanup_check()` -> `free_pirq_struct()` (`irq.c:1434`). When `dpci_softirq()` runs on pCPU B, it dereferences and mutates the freed `struct pirq` (`list_splice_init`, `list_del`, `pirq_dpci->dom`, atomic bit ops on `pirq_dpci->state`, and `hvm_dirq_assist(d)`/`put_domain(d)` if reallocated slab data has bit 0 set).
  - **shown (per-CPU list corruption):** Without unmapping, an immediate `XEN_DOMCTL_bind_pt_irq` skips the `pt_pirq_softirq_active()` wait at `hvm.c:273` (`state == 0`); a subsequent IRQ on another CPU calls `raise_softirq_for()` -> `list_add_tail(&pirq_dpci->softirq_list, &this_cpu(dpci_list))` while `softirq_list` is still linked on pCPU B's `dpci_list`, corrupting per-CPU lists without synchronization.
  - **shown (NULL dereference host crash and domain refcount leak):** When IRQ #1 is in `hvm_dirq_assist` on pCPU B (`STATE_RUN=1`) and IRQ #2 queues on pCPU C (`STATE_RUN | STATE_SCHED`), `pt_pirq_softirq_reset()` fails the `cmpxchg`, leaves `STATE_SCHED=1` without `put_domain(d)`, and sets `pirq_dpci->dom = NULL` (`132-139`). After pCPU B clears `STATE_RUN`, pCPU C's `dpci_softirq()` reads `d = NULL` (`1089`), clears `STATE_SCHED` (`1106`), and calls `hvm_dirq_assist(NULL, pirq_dpci)` (`1108`), faulting on `hvm_domain_irq(NULL)->dpci` (`838`) and leaking the domain reference. The same NULL deref also occurs if reset + rebind + new IRQ interleave while `dpci_softirq()` is between lines `1087` and `1091`.

- **Preconditions under Qubes defaults:**
  Default HVM qube with PCI passthrough (`sys-net` / `sys-usb`) and PV64 Linux stub domain (`XSM_DM_PRIV`, `CONFIG_XSM=n`), multi-pCPU host, and active passthrough interrupts routed via `dpci_softirq` (`iommu_intpost=false` default so both MSI and INTx use `dpci_softirq`). Could not establish from source alone how wide the race window is under normal host load without testing.

- **Decisive observation for a lab test:**
  Under active passthrough interrupts on an HVM qube, looping `unbind_pt_irq` + `unmap_pirq` (or `unbind_pt_irq` + `bind_pt_irq`) from the stub domain while another pCPU handles device IRQs produces a `dpci_softirq` list-corruption / slab UAF fault or a Ring -1 NULL page fault at `hvm_dirq_assist` (`d == NULL`).

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unfixed**. `git log -L 116,149` shows `pt_pirq_softirq_reset()` logic unchanged since `f6dd295381` (2015) / `104072fc1c` (2015) apart from `rw_is_write_locked` (`9875c69c4b`).
  - `xsa-history.tsv`: none of `XSA-360`, `XSA-395`, `XSA-509` address `pt_pirq_softirq_reset()` or `dpci_softirq()` list lifetime.
  - Tracker grep (`/srv/qubes-lab/tracker`): 0 hits for this defect. **New lead.**

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`pt_pirq_softirq_reset`, `pt_pirq_softirq_active`, `pt_pirq_cleanup_check`, and `dpci_softirq` are identical).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_pirq_softirq_reset -k 10` and `similar ...:dpci_softirq -k 10` returned only the `dpci` functions in this file plus `clear_domain_irq_pirq` and `__do_softirq`.
  - `xenidx.py query --tree r44 "cancel or reset scheduled per-cpu softirq list item while still linked on per-cpu list" -k 10` surfaced `tasklet_softirq_action` (`xen/common/tasklet.c:138`, synchronized by `tasklet_lock`) and `sched_rm_cpu` (`xen/common/sched/core.c:2872`, CPU hotplug). No other per-CPU lockless softirq list exhibits this pattern.

- **Optional features / Qubes defaults:**
  - `iommu_intpost`: default `false` (`xen/drivers/passthrough/x86/iommu.c:58`, not enabled in Qubes boot defaults; guest cannot change it), so MSI interrupts also use `dpci_softirq`.
  - PV64 stubdom with PCI IRQ caps: Qubes default for `sys-net`/`sys-usb` (`tools/libs/light/libxl_pci.c:1405` + `qubes-vmm-xen` `0606`/`0617`; guest cannot change it).

- **Ratings:**
  - `defect: high` — proven Xen heap UAF, unsynchronized per-CPU list corruption, and NULL-pointer crash in softirq context.
  - `trigger under Qubes defaults: high` — directly reachable from default `sys-net-dm`/`sys-usb-dm` via `XSM_DM_PRIV` hypercalls under normal device IRQ traffic.

---

## LEAD X44-0169-02 | xen/drivers/passthrough/x86/hvm.c:273 | Unpreemptible busy-wait on pt_pirq_softirq_active() in pt_irq_create_bind() causes same-CPU and pcidevs_lock AB-BA host deadlock

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) invokes `HYPERVISOR_domctl(XEN_DOMCTL_bind_pt_irq)` on an already-bound passthrough `pirq`.
  2. `do_domctl()` (`xen/common/domctl.c:539`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:615-640`) acquires `rcu_lock_live_remote_domain_by_id(d)`, `read_lock(&currd->caps_lock)` (`632`), and global `pcidevs_lock()` (`638`, IRQs enabled), then calls `pt_irq_create_bind(d, bind)` (`hvm.c:220-278`).

- **Attacker control and defect:**
  The stub domain controls repeated `XEN_DOMCTL_bind_pt_irq` calls on an active `pirq` while the passthrough device raises interrupts. `pt_irq_create_bind()` waits for `HVM_DPCI_SOFTIRQ` using an unpreemptible spin loop that neither runs softirqs nor yields via `-ERESTART`:
  ```c
  /* hvm.c:231-278 */
   restart:
      write_lock(&d->event_lock);
      ...
      if ( pt_pirq_softirq_active(pirq_dpci) )
      {
          write_unlock(&d->event_lock);
          cpu_relax();
          goto restart;
      }
  ```
  Consequences:
  - **shown (same-CPU permanent deadlock):** In Xen x86, `irq_exit()` (`xen/arch/x86/include/asm/hardirq.h:31`) only decrements `local_irq_count`, and `ret_from_intr` (`xen/arch/x86/x86_64/entry.S:703-704`) jumps straight to `restore_all_xen` without calling `do_softirq()` when an IRQ interrupts Xen CPL 0. If the physical IRQ for `pirq` fires on the same pCPU while it is executing `do_domctl` / `pt_irq_create_bind` before line `273` (or after `write_unlock` at `275`), `hvm_do_IRQ_dpci()` -> `raise_softirq_for()` queues `pirq_dpci` onto `this_cpu(dpci_list)` and raises `HVM_DPCI_SOFTIRQ` on that same pCPU. Execution resumes in `pt_irq_create_bind()`, sees `pt_pirq_softirq_active(pirq_dpci) == true`, and spins forever in `goto restart` because `HVM_DPCI_SOFTIRQ` on that pCPU can never run.
  - **shown (2-CPU AB-BA deadlock and global host hang):** Even across two pCPUs, if pCPU A holds `pcidevs_lock()` inside `pt_irq_create_bind:273` while pCPU B spins waiting for `pcidevs_lock()` (IRQs enabled) and receives the physical IRQ onto `per_cpu(dpci_list, B)`, neither CPU can make progress. Holding global `pcidevs_lock()`, `currd->caps_lock`, and RCU read lock indefinitely stalls PCI operations, RCU grace periods, and triggers watchdog panic / host freeze.

- **Preconditions under Qubes defaults:**
  Default HVM qube with PCI passthrough (`sys-net` / `sys-usb`) and PV64 stubdom (`XSM_DM_PRIV`), `CONFIG_XSM=n`, `iommu_intpost=false` default (so both MSI and INTx use `dpci_softirq`; even if `iommu_intpost` were enabled, `PT_IRQ_TYPE_PCI`, `PT_IRQ_TYPE_MSI_TRANSLATE`, or multi-dest MSI still use `dpci_softirq`).

- **Decisive observation for a lab test:**
  From the stub domain, calling `XEN_DOMCTL_bind_pt_irq` repeatedly on an active bound `pirq` while the physical device fires interrupts on the same pCPU (or while another caller contends on `pcidevs_lock()`) hangs the pCPU permanently inside `pt_irq_create_bind`, blocks all subsequent `pcidevs_lock()` callers, and triggers Xen's watchdog.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:281-285` still executes `write_unlock; cpu_relax(); goto restart;`, unchanged in logic since `f6dd295381` in 2015).
  - `xsa-history.tsv`: not covered by `XSA-360`, `XSA-395`, or `XSA-509`.
  - Tracker grep (`/srv/qubes-lab/tracker`): 0 hits for this deadlock. **New lead.**

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:273-278` identical).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_create_bind -k 10` and `xenidx.py query --tree r44 "busy-wait spin loop waiting for softirq to complete without process_pending_softirqs or preemption" -k 10`: checked `pt_pirq_softirq_active` callers (`pci_clean_dpci_irq` returns `-ERESTART`; `pt_pirq_cleanup_check` returns `false`), `process_pending_softirqs`, `tasklet_softirq_action`. Only `pt_irq_create_bind` spins on a per-CPU softirq without preemption or `process_pending_softirqs()`.

- **Optional features / Qubes defaults:**
  - `iommu_intpost`: default `false` (`xen/drivers/passthrough/x86/iommu.c:58`, guest cannot change it).
  - Stubdom PCI IRQ access: Qubes default via `libxl_pci.c:1405` and `0606`/`0617` patches.

- **Ratings:**
  - `defect: high` — deterministic unrecoverable host deadlock holding global `pcidevs_lock()` and RCU read lock.
  - `trigger under Qubes defaults: high` — reachable from default `sys-net-dm`/`sys-usb-dm` on any active passthrough IRQ.

---

## LEAD X44-0169-03 | xen/drivers/passthrough/x86/hvm.c:442 | Unvalidated u.pci.device and u.pci.intx in pt_irq_create_bind() cause out-of-bounds bit set/clear past hvm_irq->pci_intx.i

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) calls `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_PCI` or `PT_IRQ_TYPE_MSI_TRANSLATE`) -> `domctl.c:639` -> `pt_irq_create_bind()` (`hvm.c:413-453`).
  2. Bit-set path on device IRQ: `dpci_softirq()` -> `hvm_dirq_assist()` (`hvm.c:867`) -> `hvm_pci_intx_assert(d, digl->device, digl->intx)` -> `__hvm_pci_intx_assert()` (`xen/arch/x86/hvm/irq.c:96-98`).
  3. Bit-clear path on guest EOI (no hardware IRQ required): `vioapic_update_EOI()` / `vpic_ioport_write()` -> `hvm_dpci_eoi()` (`hvm.c:982-1010`) -> `__hvm_dpci_eoi()` (`hvm.c:921`) or `_hvm_dpci_isairq_eoi()` (`hvm.c:951`) -> `hvm_pci_intx_deassert()` -> `__hvm_pci_intx_deassert()` (`xen/arch/x86/hvm/irq.c:131-133`).

- **Attacker control and defect:**
  The stub domain supplies arbitrary `uint8_t` `u.pci.device` (`0..255`) and `u.pci.intx` (`0..255`). Unlike `set_pci_intx_level()` (`xen/arch/x86/hvm/dm.c:72`, which checks `device > 0x1f || intx > 3`), `pt_irq_create_bind()` copies them unchecked:
  ```c
  /* hvm.c:441-447 */
  girq->bus = digl->bus = pt_irq_bind->u.pci.bus;
  girq->device = digl->device = pt_irq_bind->u.pci.device;
  girq->intx = digl->intx = pt_irq_bind->u.pci.intx;
  list_add_tail(&digl->list, &pirq_dpci->digl_list);
  guest_gsi = hvm_pci_intx_gsi(digl->device, digl->intx);
  ```
  `__hvm_pci_intx_{assert,deassert}` guard the 16-byte (128-bit) `hvm_irq->pci_intx.i` bitmap solely with `ASSERT((device <= 31) && (intx <= 3))` (stripped in Qubes release Xen, `CONFIG_DEBUG=n`) before executing `__test_and_set_bit` / `__test_and_clear_bit(device*4 + intx, &hvm_irq->pci_intx.i)`.
  - **shown (Xen heap OOB bit write):** `device*4 + intx` reaches `0..1275` (byte offsets `0..159`), allowing arbitrary bit set/clear across `struct hvm_irq` (`pci_link.route[]` at bytes `24..27`, `hvm_irq->dpci` pointer at bytes `56..63`, `nr_gsis` at bytes `64..67`, `gsi_assert_count[48]` at bytes `68..115`) and up to 44 bytes past the 116-byte `struct hvm_irq` allocation into adjacent Xen heap slab memory (bytes `128..159`). Corrupting `pci_link.route[link]` to `>= 48` also causes `hvm_irq->gsi_assert_count[isa_irq]++` (`irq.c:113`) to write up to byte offset `323`.

- **Preconditions under Qubes defaults:**
  Default HVM qube with PCI passthrough (`sys-net` / `sys-usb`) and PV64 stubdom (`XSM_DM_PRIV`), release Xen (`CONFIG_DEBUG=n`, `CONFIG_XSM=n`).

- **Decisive observation for a lab test:**
  Binding a permitted `machine_irq` with `PT_IRQ_TYPE_PCI` and `u.pci.device > 31` or `u.pci.intx > 3` returns `0`; on subsequent guest EOI (or device IRQ), a debug build hits `Assertion '(device <= 31) && (intx <= 3)' failed` and a release build mutates fields of `struct hvm_irq` (e.g., `dpci` pointer or `nr_gsis`) or adjacent heap bytes.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:450-452` unchanged since `fba0049426`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): **DUPLICATE** of `XF44-0040` (`LEAD X44-0040-01`) and `S1B-01` / `XEN-QI-PLAN-20261221` Item 4 (whose downstream sink is in `irq.c`, while the root validation site is in this chunk).

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:441-444` identical).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_create_bind -k 10` and `xenidx.py query --tree r44 "pci device and intx index passed to bitmap without bounds check" -k 10`: checked `set_pci_intx_level` (`dm.c:72`, properly validates `device > 0x1f || intx > 3`) and `hvm_set_callback_via` (`irq.c:473-474`, masks `dev & 31` and `intx & 3`). Only `pt_irq_create_bind` omits validation.

- **Optional features / Qubes defaults:**
  - `CONFIG_DEBUG`: `n` in Qubes `xen/.config` (guest cannot change it).
  - Stubdom PCI passthrough: Qubes default for `sys-net`/`sys-usb`.

- **Ratings:**
  - `defect: high` — arbitrary OOB bit set/clear in Xen heap memory and internal pointers.
  - `trigger under Qubes defaults: high` — directly reachable from default `sys-net-dm`/`sys-usb-dm`; EOI clear path needs no physical IRQ.

---

## LEAD X44-0169-04 | xen/drivers/passthrough/x86/hvm.c:426 | Missing duplicate, limit, and flags checks in pt_irq_create_bind() plus permanent girq leak, link_cnt overflow, asymmetric unbind, and MSI/PCI type confusion

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) calls `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_PCI` or `PT_IRQ_TYPE_MSI_TRANSLATE`) -> `domctl.c:639` -> `pt_irq_create_bind()` (`hvm.c:413-548`).
  2. Subsequent calls to `XEN_DOMCTL_unbind_pt_irq` -> `pt_irq_destroy_bind()` (`hvm.c:633-700`), guest EOI -> `hvm_dpci_eoi()` (`1009`) / `hvm_pirq_eoi()` (`897`), device IRQ -> `hvm_dirq_assist()` (`864-869`), and domain teardown -> `arch_pci_clean_pirqs()` (`1038-1066`).

- **Attacker control and defect:**
  For `PT_IRQ_TYPE_PCI` and `PT_IRQ_TYPE_MSI_TRANSLATE`, `pt_irq_create_bind()` unconditionally allocates and appends `digl` and `girq` nodes without checking for duplicates, an entry cap, `uint8_t link_cnt` overflow, or whether `pirq_dpci->flags` already denotes an incompatible `PT_IRQ_TYPE_MSI` binding (unlike `PT_IRQ_TYPE_MSI` at line `342`):
  ```c
  /* hvm.c:426-453, 470 */
  if ( hvm_irq_dpci )
  {
      digl = xmalloc(struct dev_intx_gsi_link);
      girq = xmalloc(struct hvm_girq_dpci_mapping);
      ...
      list_add_tail(&digl->list, &pirq_dpci->digl_list);
      ...
      hvm_irq_dpci->link_cnt[link]++;
      girq->machine_gsi = pirq;
      list_add_tail(&girq->list, &hvm_irq_dpci->girq[guest_gsi]);
  }
  if ( !(pirq_dpci->flags & HVM_IRQ_DPCI_MAPPED) ) { ... }
  ```
  ```c
  /* hvm.c:643-684 (pt_irq_destroy_bind) */
  list_for_each_entry ( girq, &hvm_irq_dpci->girq[guest_gsi], list ) {
      if ( ... ) { list_del(&girq->list); xfree(girq); girq = NULL; break; }
  }
  ...
  list_for_each_entry_safe ( digl, tmp, &pirq_dpci->digl_list, list ) {
      if ( ... ) { list_del(&digl->list); xfree(digl); } /* no break */
  }
  ...
  else if ( pirq_dpci && pirq_dpci->gmsi.posted )
      hvm_pi_update_irte(NULL, pirq, 0);
  ```
  ```c
  /* hvm.c:1060-1061 (arch_pci_clean_pirqs) */
  hvm_domain_irq(d)->dpci = NULL;
  free_hvm_irq_dpci(hvm_irq_dpci); /* never frees girq[] nodes */
  ```
  Consequences:
  - **shown (unbounded Xen heap exhaustion & permanent leak):** Repeated binds on a single permitted `pirq` allocate unbounded unaccounted Xen heap memory (`digl` + `girq`) and grow `digl_list`/`girq[guest_gsi]` arbitrarily, causing long lock-hold traversals in `hvm_dirq_assist` (`864`, softirq) and `hvm_dpci_eoi` (`1009`). On domain destruction, `arch_pci_clean_pirqs()`/`free_hvm_irq_dpci()` never free `hvm_irq_dpci->girq[]`, permanently leaking every `hvm_girq_dpci_mapping` from the Xen heap.
  - **shown (`uint8_t link_cnt` overflow and asymmetric deletion):** 256 binds on the same `link` wrap `uint8_t link_cnt[link]` (`449`) to 0, breaking `isairq_map` tracking (`irq.c:348`). One `pt_irq_destroy_bind()` deletes only one `girq` (`break;` at `653`) but all matching `digl` (`668-677`), unbinding and freeing `pirq` while leaving orphan `girq` entries whose lookup in `__hvm_dpci_eoi:918` returns `NULL` and hits `ASSERT_UNREACHABLE()` at `hvm_pirq_eoi:897`.
  - **shown (MSI/PCI type confusion skipping posted IRTE teardown):** Binding `PT_IRQ_TYPE_PCI` onto an already-mapped `PT_IRQ_TYPE_MSI` pirq succeeds without checking `pirq_dpci->flags`, attaching a `girq`/`digl`. Calling `pt_irq_destroy_bind(PT_IRQ_TYPE_PCI)` then takes the `if` branch (`633`), skips `else if (pirq_dpci->gmsi.posted) hvm_pi_update_irte(NULL, pirq, 0)` (`683-684`), removes `digl`, and unbinds the MSI pirq with `flags = 0` while leaving `gmsi.posted = true` and the posted IRTE active when `iommu_intpost` is enabled.

- **Preconditions under Qubes defaults:**
  Default HVM qube with PCI passthrough (`sys-net` / `sys-usb`) and PV64 stubdom (`XSM_DM_PRIV`, `CONFIG_XSM=n`). The posted-IRTE sub-consequence additionally requires `iommu=intpost` (off by default).

- **Decisive observation for a lab test:**
  Calling `XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_PCI)` repeatedly from the stubdom with identical `(machine_irq, bus, dev, intx)` succeeds every time, monotonically growing Xen heap consumption that is not reclaimed after domain destroy; calling it twice then unbinding once leaves a stale `girq` entry that triggers `ASSERT_UNREACHABLE()` at `hvm_pirq_eoi:897` on guest EOI (debug build).

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:435-462`, `642-694`, `1069-1070`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): **partially overlapping** — unbounded `digl`/`girq` allocation was noted as an unpatched sibling comment in `DOCS-ADV-02-2-A2` (`S1B-01`), and the `free_hvm_irq_dpci` `girq` leak was noted in `EXP-U39-10`; the `link_cnt` wrap, asymmetric `girq`/`digl` unbind (`ASSERT_UNREACHABLE`), and MSI/PCI type confusion skipping `hvm_pi_update_irte` are **new**.

- **r43 comparison:**
  **Same vulnerable code in `r43`**.

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_create_bind -k 10`, `similar ...:arch_pci_clean_pirqs -k 10`, and `xenidx.py query --tree r44 "unbounded xmalloc linked list insertion on repeated hypercall without duplicate check or limit" -k 10`: checked `map_domain_pirq` (radix tree keyed by pirq, bounded by `d->nr_pirqs`), `evtchn_bind_pirq` (bounded by `max_evtchns`), `PT_IRQ_TYPE_MSI` branch (`342`, checks `flags & mask == mask`). Only the `PT_IRQ_TYPE_PCI`/`MSI_TRANSLATE` path allows unbounded duplicate list insertion.

- **Optional features / Qubes defaults:**
  - Stubdom PCI passthrough: Qubes default for `sys-net`/`sys-usb`.
  - `iommu_intpost`: default `false` (`xen/drivers/passthrough/x86/iommu.c:58`, guest cannot change it).

- **Ratings:**
  - `defect: high` — unbounded unaccounted Xen heap exhaustion, permanent heap leak surviving domain destroy, and state/type corruption.
  - `trigger under Qubes defaults: high` — directly reachable from default `sys-net-dm`/`sys-usb-dm` with a single permitted IRQ.

---

## LEAD X44-0169-05 | xen/drivers/passthrough/x86/hvm.c:611 | pt_irq_destroy_bind() and pt_irq_create_bind() (PT_IRQ_TYPE_MSI) dereference NULL desc->msi_desc on legacy GSI pirqs

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) calls `XEN_DOMCTL_unbind_pt_irq` (or `XEN_DOMCTL_bind_pt_irq` with `XEN_DOMCTL_VMSI_X86_UNMASKED`) passing `irq_type = PT_IRQ_TYPE_MSI` and `machine_irq` equal to a permitted legacy IO-APIC GSI pirq.
  2. `domctl.c:639` / `673` -> `pt_irq_create_bind()` (`hvm.c:395-408`) or `pt_irq_destroy_bind()` (`hvm.c:599-613`) -> `guest_mask_msi_irq(desc, ...)` (`xen/arch/x86/msi.c:423-426`).

- **Attacker control and defect:**
  The stub domain controls `irq_type` and chooses any permitted `machine_irq` (including legacy GSIs granted by `libxl_pci.c:1405`, whose `irq_desc->msi_desc` is `NULL`). Neither `pt_irq_destroy_bind()` nor `pt_irq_create_bind()` checks `desc->msi_desc` before calling `guest_mask_msi_irq()` (unlike `arch_evtchn_bind_pirq()` at `xen/arch/x86/irq.c:2919`):
  ```c
  /* hvm.c:599-613 */
  case PT_IRQ_TYPE_MSI:
  {
      unsigned long flags;
      struct irq_desc *desc = domain_spin_lock_irq_desc(d, machine_gsi, &flags);
      if ( !desc )
          return -EINVAL;
      guest_mask_msi_irq(desc, true);
      spin_unlock_irqrestore(&desc->lock, flags);
      break;
  }
  ```
  ```c
  /* xen/arch/x86/msi.c:423-426 */
  void guest_mask_msi_irq(struct irq_desc *desc, bool mask)
  {
      msi_set_mask_bit(desc, desc->msi_desc->msi_attrib.host_masked, mask);
  }
  ```
  - **shown (Ring -1 NULL pointer dereference host crash):** Reading `desc->msi_desc->msi_attrib.host_masked` faults at offset `0x2` with `desc->lock` held, immediately crashing the Xen host on release builds. On `pt_irq_create_bind:381`, debug builds also hit `ASSERT(MSI_IRQ(desc - irq_desc))` in `hvm_migrate_pirq()` (`xen/arch/x86/hvm/hvm.c:488`).

- **Preconditions under Qubes defaults:**
  Default HVM qube with a PCI passthrough device (`sys-net` / `sys-usb`) whose legacy GSI was mapped and permitted to the PV64 stubdom (`libxl_pci.c:1397-1405`), `CONFIG_XSM=n`.

- **Decisive observation for a lab test:**
  Issuing `XEN_DOMCTL_unbind_pt_irq` (or `bind_pt_irq` with `XEN_DOMCTL_VMSI_X86_UNMASKED`) with `irq_type = PT_IRQ_TYPE_MSI` and the device's legacy GSI pirq from the stubdom produces an immediate Xen fatal page fault at address `0x2` inside `guest_mask_msi_irq()`.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:414, 620`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker` and `/srv/qubes-lab/runs`): **DUPLICATE** of `EXP-U39-04`.

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:405, 609`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_destroy_bind -k 10` and `xenidx.py query --tree r44 "mask or unmask MSI irq descriptor without verifying msi_desc is non-null" -k 10`: checked `arch_evtchn_bind_pirq` (`irq.c:2919`, properly checks `if (desc->msi_desc)`), `msixtbl_write` (`vmsi.c:481`, checked via `msixtbl_addr_to_desc`), `vpci_mask_pirq` (`vmsi.c:824`, only called on vPCI MSI/MSI-X pirqs). Only `pt_irq_create_bind` and `pt_irq_destroy_bind` lack the `desc->msi_desc` check.

- **Optional features / Qubes defaults:**
  - Legacy GSI permission granted to stubdom: Qubes default via `libxl_pci.c:1394-1413` (`pci_supp_legacy_irq()` true on x86).

- **Ratings:**
  - `defect: high` — unconditional Ring -1 NULL pointer dereference crashing the hypervisor.
  - `trigger under Qubes defaults: high` — single hypercall from default `sys-net-dm`/`sys-usb-dm` with a legacy PCI GSI.

---

## LEAD X44-0169-06 | xen/drivers/passthrough/x86/hvm.c:690 | pt_irq_destroy_bind() unconditionally calls msixtbl_pt_unregister(), unbalancing msixtbl_entry->refcnt when gtable == 0

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) binds vector 1 of an MSI-X device with `gtable != 0` (`pt_irq_create_bind:311-313` -> `msixtbl_pt_register()` increments `entry->refcnt`) and binds vector 2 with `gtable == 0` (or `PT_IRQ_TYPE_MSI_TRANSLATE`, skipping `msixtbl_pt_register()`).
  2. Stub domain unbinds vector 2 via `XEN_DOMCTL_unbind_pt_irq` -> `domctl.c:673` -> `pt_irq_destroy_bind()` (`hvm.c:690`) -> `msixtbl_pt_unregister()` (`xen/arch/x86/hvm/vmsi.c:687-723`).

- **Attacker control and defect:**
  The stub domain controls `u.msi.gtable` on bind and the unbind sequence. `pt_irq_create_bind()` conditionally registers only when `gtable != 0` (`311`), whereas `pt_irq_destroy_bind()` unregisters unconditionally (`690`):
  ```c
  /* hvm.c:311-313 */
  if ( rc == 0 && pt_irq_bind->u.msi.gtable )
      rc = msixtbl_pt_register(d, info, pt_irq_bind->u.msi.gtable);
  ```
  ```c
  /* hvm.c:689-691 */
  pirq_guest_unbind(d, pirq);
  msixtbl_pt_unregister(d, pirq);
  pirq_dpci->flags = 0;
  ```
  - **shown (refcount underflow / premature teardown):** Unbinding a vector bound with `gtable == 0` decrements the device's shared `msixtbl_entry->refcnt` (`vmsi.c:719`) and invokes `del_msixtbl_entry()` via RCU while other MSI-X vectors on `pdev` remain bound, silently disabling Xen's MSI-X table MMIO mask-bit interception for the active device. (Note: binding with `gtable != 0` on an MSI-only device also hits NULL `pdev->msix` inside `vmsi.c:msixtbl_pt_register()`, outside this chunk.)

- **Preconditions under Qubes defaults:**
  Default HVM qube with an MSI-X PCI passthrough device (`sys-net` / `sys-usb`) and PV64 stubdom (`XSM_DM_PRIV`, `CONFIG_XSM=n`).

- **Decisive observation for a lab test:**
  Binding vector 0 with `gtable != 0` and vector 1 with `gtable == 0` on a multi-vector MSI-X device, then unbinding vector 1 removes the `pdev` entry from `d->arch.hvm.msixtbl_list` (`entry->refcnt` drops to 0) while vector 0 is still bound.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:319`, `699`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker` and `/srv/qubes-lab/runs`): **DUPLICATE** of `EXP-U39-05` (C6b).

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:311`, `688`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_destroy_bind -k 10` and `xenidx.py query --tree r44 "conditional register paired with unconditional unregister decrementing refcount" -k 5`: checked `pci_clean_dpci_irq` (does not call `msixtbl_pt_unregister`; `hvm_domain_destroy` calls `msixtbl_pt_cleanup`), `vpci_msi_disable` (vPCI path), and `vpci_remove_registers`. Only `pt_irq_destroy_bind` pairs conditional `gtable != 0` registration with unconditional unregistration.

- **Optional features / Qubes defaults:**
  - MSI-X passthrough device with PV64 stubdom: Qubes default for modern NICs/USB controllers in `sys-net`/`sys-usb`.

- **Ratings:**
  - `defect: medium` — asymmetric register/unregister breaks `msixtbl_entry->refcnt` invariant (del_msixtbl_entry uses `list_del_rcu` so no direct UAF, only premature removal of interception).
  - `trigger under Qubes defaults: medium` — reachable from default stubdom on any multi-vector MSI-X passthrough device.

---

## LEAD X44-0169-07 | xen/drivers/passthrough/x86/hvm.c:1033 | pci_clean_dpci_irq() clears pirq_dpci->flags before returning -ERESTART, causing arch_pci_clean_pirqs() to free hvm_irq_dpci while dpci_softirq is still active

- **Path from attacker to line:**
  1. An HVM qube with PCI passthrough (`sys-net` / `sys-usb`) is destroyed (or shut down by guest/stubdom via `XEN_DMOP_remote_shutdown`) while a passthrough device IRQ softirq (`HVM_DPCI_SOFTIRQ`) is active on another pCPU.
  2. `XEN_DOMCTL_destroydomain` -> `domain_kill()` -> `domain_relinquish_resources()` -> `pci_release_devices()` (`xen/drivers/passthrough/pci.c:968`) -> `arch_pci_clean_pirqs()` (`hvm.c:1038-1066`) -> `pt_pirq_iterate()` (`hvm.c:737-766`) -> `pci_clean_dpci_irq()` (`hvm.c:1016-1036`).

- **Attacker control and defect:**
  During teardown, `pci_clean_dpci_irq()` zeroes `pirq_dpci->flags` before checking `pt_pirq_softirq_active()` and returning `-ERESTART`:
  ```c
  /* hvm.c:756 (pt_pirq_iterate) */
  if ( (pirq_dpci->flags & HVM_IRQ_DPCI_MAPPED) )
      rc = cb(d, pirq_dpci, arg);
  ```
  ```c
  /* hvm.c:1033-1035 (pci_clean_dpci_irq) */
  pirq_dpci->flags = 0;
  return pt_pirq_softirq_active(pirq_dpci) ? -ERESTART : 0;
  ```
  ```c
  /* hvm.c:1052-1061 (arch_pci_clean_pirqs) */
  int ret = pt_pirq_iterate(d, pci_clean_dpci_irq, NULL);
  if ( ret ) { write_unlock(&d->event_lock); return ret; }
  hvm_domain_irq(d)->dpci = NULL;
  free_hvm_irq_dpci(hvm_irq_dpci);
  ```
  - **shown (incomplete XSA-360 fix / premature dpci teardown):** On continuation retry, `pt_pirq_iterate()` skips the pirq because `flags == 0` no longer has `HVM_IRQ_DPCI_MAPPED`, returning `0` while `dpci_softirq` is still queued/running. `arch_pci_clean_pirqs()` then clears `hvm_domain_irq(d)->dpci = NULL` and frees `hvm_irq_dpci`. When `dpci_softirq` -> `hvm_dirq_assist()` runs (`838-842`), a debug build hits `ASSERT_UNREACHABLE()` (`840`); a release build returns early at `841`, while `pci_release_devices()` has already proceeded to deassign the PCI device concurrently with the active softirq. (Additionally, `pci_clean_dpci_irq()` never clears `pirq_dpci->masked` or calls `hvm_pi_update_irte(NULL, pirq, 0)` when `iommu_intpost` is enabled.)

- **Preconditions under Qubes defaults:**
  Default HVM qube with PCI passthrough (`sys-net` / `sys-usb`) torn down while a device IRQ softirq is pending or executing on another pCPU (`iommu_intpost=false` default). Release builds do not crash at `hvm_dirq_assist:840` (`CONFIG_DEBUG=n`).

- **Decisive observation for a lab test:**
  Destroying an HVM qube under sustained passthrough IRQ traffic causes `arch_pci_clean_pirqs()` to return `-ERESTART` on pass 1 and `0` on pass 2 while `pt_pirq_softirq_active()` is still true, hitting `ASSERT_UNREACHABLE()` at `hvm_dirq_assist:840` on a debug build.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:1042-1044`). Introduced by `XSA-360` (`58427889f5a4`).
  - `xsa-history.tsv`: regression in `XSA-360`; `XSA-395` (`9480a1a519cf`) fixed inner-loop `rc` clobbering in `pt_pirq_iterate` but left this retry skip intact.
  - Tracker grep (`/srv/qubes-lab/tracker` and `/srv/qubes-lab/runs`): **DUPLICATE** of `EXP-U39-10`.

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:1030-1032`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:arch_pci_clean_pirqs -k 10` and `xenidx.py query --tree r44 "clear mapped flag before returning ERESTART so continuation skips entry" -k 5`: checked `free_domain_pirqs` (`irq.c:2516`, runs in `complete_domain_destroy` after all domain refs drop to 0) and `hvm_migrate_pirqs`. No other `-ERESTART` iterator zeroes its own predicate flag before returning `-ERESTART`.

- **Optional features / Qubes defaults:**
  - `CONFIG_DEBUG`: `n` in Qubes `xen/.config` (limits release impact vs debug `ASSERT_UNREACHABLE`).
  - `iommu_intpost`: default `false` (`xen/drivers/passthrough/x86/iommu.c:58`).

- **Ratings:**
  - `defect: high` — directly defeats the `-ERESTART` softirq drain barrier intended by XSA-360/XSA-395.
  - `trigger under Qubes defaults: medium` — requires teardown racing an active device IRQ; release build avoids the `ASSERT_UNREACHABLE()` crash.

---

## LEAD X44-0169-08 | xen/drivers/passthrough/x86/hvm.c:234 | Missing d->is_dying check in pt_irq_create_bind() (unpatched XSA-509 / CVE-2026-62437 in r44 & r43) and premature event_lock unlock

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) invokes `XEN_DOMCTL_bind_pt_irq` on its target HVM domain while the target is dying (`libxl__domain_destroy()` destroys target and stubdom concurrently).
  2. `do_domctl()` -> `domctl.c:639` -> `pt_irq_create_bind()` (`hvm.c:231-255`, `368-408`).

- **Attacker control and defect:**
  Both `r44` (`RELEASE-4.22.0` + 64 Qubes patches) and `r43` (`4.19.6-9`) lack the `d->is_dying` check added upstream in `328a146143` (XSA-509) and still drop `d->event_lock` early at line `368` (fixed upstream in `62dbde7a79`):
  ```c
  /* hvm.c:231-255 */
   restart:
      write_lock(&d->event_lock);
      hvm_irq_dpci = domain_get_irq_dpci(d);
      if ( !hvm_irq_dpci && !is_hardware_domain(d) )
      {
          hvm_irq_dpci = xzalloc(struct hvm_irq_dpci);
          ...
          hvm_domain_irq(d)->dpci = hvm_irq_dpci;
      }
  ```
  - **shown (permanent leak / post-teardown bind, XSA-509):** If `XEN_DOMCTL_bind_pt_irq` runs after `arch_pci_clean_pirqs()` (`domain_kill()` -> `pci_release_devices()`), `pt_irq_create_bind()` allocates a fresh `struct hvm_irq_dpci` (and `digl`/`girq` entries) on `hvm_domain_irq(d)->dpci` that is never freed during subsequent domain destruction.
  - **shown (unlocked `pirq_dpci` access, latent under `pcidevs_lock`):** At `hvm.c:368`, `write_unlock(&d->event_lock)` releases the lock protecting `d->pirq_tree` before lines `370-408` read/write `pirq_dpci->gmsi.{posted,gvec}` and `info`.

- **Preconditions under Qubes defaults:**
  Default HVM qube with PCI passthrough and PV64 stubdom (`sys-net-dm` / `sys-usb-dm`) during domain shutdown/destroy (`CONFIG_XSM=n`). Note: `do_domctl` uses `rcu_lock_live_remote_domain_by_id` (check `xen/common/domctl.c` — `domain_kill` sets `d->is_dying = DOMDYING_dying`, while `rcu_lock_live_remote_domain_by_id` rejects `d->is_dying`; XSA-509 commit `328a146143` explains the race window between `rcu_lock_live_remote_domain_by_id` succeeding and `write_lock(&d->event_lock)` after `domain_kill` completes `pci_release_devices`).

- **Decisive observation for a lab test:**
  Racing `XEN_DOMCTL_bind_pt_irq` from a stubdom against `domain_kill` of its target HVM leaves a newly allocated `hvm_domain_irq(d)->dpci` leaked after `domain_destroy` on `r44`/`r43` (missing `328a146143`).

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **FIXED upstream** by `328a146143` (`XSA-509 / CVE-2026-62437`, 2026-08-26) and `62dbde7a79` (2026-09-23), **NOT backported into `r44` or `r43`**.
  - `xsa-history.tsv`: lists `XSA-509:328a1461430f`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U24-ver` already flagged `XSA-509` absent in `4.19.6-7` (`xsa-spotcheck-148.txt`).

- **r43 comparison:**
  **Same vulnerable code in `r43`** (both `328a146143` and `62dbde7a79` are absent in `r43` and `r44`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_create_bind -k 10` and `xenidx.py query --tree r44 "allocate per-domain passthrough irq structure without checking is_dying" -k 5`: checked `pt_irq_destroy_bind` (does not allocate `dpci`), `alloc_pirq_struct`/`allocate_pirq` (reclaimed by `free_domain_pirqs` in `complete_domain_destroy`), and `hvm_set_pci_link_route` (`irq.c:342`, callable on dying domains via `dm_op`, tracked in `XF44-0040`).

- **Optional features / Qubes defaults:**
  - Qubes `qubes-vmm-xen` `main` (`4.22.0-1`) and `release4.3` (`4.19.6-9`) patch queues do not include `XSA-509`.

- **Ratings:**
  - `defect: high` — assigned CVE/XSA (`XSA-509`) still missing from both shipped Qubes Xen trees.
  - `trigger under Qubes defaults: high` — reachable from default stubdom during concurrent teardown.

---

## LEAD X44-0169-09 | xen/drivers/passthrough/x86/hvm.c:907 | Unchecked --pirq_dpci->pending underflow on spurious guest EOI in hvm_pirq_eoi() and _hvm_dpci_isairq_eoi()

- **Path from attacker to line:**
  1. Untrusted HVM guest (`sys-net` / `sys-usb`) triggers vIO-APIC EOI, vIO-APIC level-to-edge trigger switch (`vioapic_write_redirent` `xen/arch/x86/hvm/vioapic.c:286`), or vPIC EOI (`vpic_ioport_write` `xen/arch/x86/hvm/vpic.c:232,280`) for a passthrough GSI / routed ISA IRQ when `pirq_dpci->pending == 0`.
  2. `hvm_dpci_eoi()` (`hvm.c:982-1014`) -> `__hvm_dpci_eoi()` (`915-924`) -> `hvm_pirq_eoi()` (`891-913`), or `hvm_dpci_isairq_eoi()` (`960-980`) -> `_hvm_dpci_isairq_eoi()` (`938-958`).

- **Attacker control and defect:**
  The HVM guest controls arbitrary vIO-APIC redirection writes and vPIC EOI port writes. Both `hvm_pirq_eoi()` and `_hvm_dpci_isairq_eoi()` decrement `uint16_t pirq_dpci->pending` without checking for zero, and `_hvm_dpci_isairq_eoi()` omits the `HVM_IRQ_DPCI_TRANSLATE` check present in `hvm_pirq_eoi:909`:
  ```c
  /* hvm.c:907-912 */
  if ( --pirq_dpci->pending ||
       (pirq_dpci->flags & HVM_IRQ_DPCI_TRANSLATE) )
      return;
  pirq_guest_eoi(pirq);
  ```
  ```c
  /* hvm.c:951-953 */
  hvm_pci_intx_deassert(d, digl->device, digl->intx);
  if ( --pirq_dpci->pending == 0 )
      pirq_guest_eoi(dpci_pirq(pirq_dpci));
  ```
  - **shown (`uint16_t` underflow):** Decrementing `pending` from `0` wraps it to `65535`. Subsequent genuine device interrupts fail to reach `pirq_guest_eoi(pirq)` on EOI until `pending` counts down through `65535`, relying on Xen's 1 ms `eoi_timer` fallback (`irq.c:1975`) to unmask the physical IRQ. (Under `HVM_IRQ_DPCI_TRANSLATE` routed via PIC, `_hvm_dpci_isairq_eoi` also issues a spurious `pirq_guest_eoi()` despite early MSI EOI at `882`.)

- **Preconditions under Qubes defaults:**
  Untrusted HVM qube with a legacy PCI INTx passthrough device (`sys-net` / `sys-usb`). Impact is limited to self-DoS on the guest's own IRQ or 1 ms EOI-timer throttling if the physical legacy IRQ is shared.

- **Decisive observation for a lab test:**
  Inside an HVM qube with a legacy INTx passthrough device, issuing a vPIC EOI or toggling a level-triggered vIO-APIC pin to edge mode while no passthrough interrupt is pending wraps `pirq_dpci->pending` to `0xffff`, suppressing immediate `pirq_guest_eoi()` on subsequent interrupts.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:916`, `961`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): 0 hits. **New lead.**

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:904`, `949`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:hvm_pirq_eoi -k 10` and `xenidx.py query --tree r44 "decrement unsigned pending interrupt counter on EOI without zero check" -k 5`: checked `hvm_gsi_eoi` (hwdom only, calls `hvm_pirq_eoi`), `_hvm_dpci_msi_eoi` / `desc_guest_eoi` (`irq.c:1514`, uses `test_and_clear_bool(pirq->masked)` so safe against underflow), and `clear_pirq_eoi`. Only `hvm_pirq_eoi` and `_hvm_dpci_isairq_eoi` decrement `pirq_dpci->pending` unchecked.

- **Optional features / Qubes defaults:**
  - Legacy PCI INTx passthrough: possible on `sys-net`/`sys-usb` when a device uses INTx instead of MSI/MSI-X (guest driver can choose INTx).

- **Ratings:**
  - `defect: medium` — clear unsigned integer underflow on guest-controlled EOI path.
  - `trigger under Qubes defaults: low` — trivially triggerable by the guest, but impact is bounded to the guest's IRQ or 1 ms shared-IRQ timeout (`eoi_timer`), not host crash or memory corruption.

---

## LEAD X44-0169-10 | xen/drivers/passthrough/x86/hvm.c:451 | Silent truncation of pirq into uint8_t girq->machine_gsi breaks EOI lookup and makes pt_irq_destroy_bind() permanently fail for pirq >= 256

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) calls `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_PCI` or `PT_IRQ_TYPE_MSI_TRANSLATE`) with a permitted `machine_irq >= 256` (when `d->nr_pirqs > 256`).
  2. `pt_irq_create_bind()` (`hvm.c:228, 451`) stores `girq->machine_gsi = pirq` (`uint8_t`, `xen/arch/x86/include/asm/hvm/irq.h:133`); later used by `pt_irq_destroy_bind()` (`hvm.c:648`), `__hvm_dpci_eoi()` (`hvm.c:918`), and `physdev_hvm_map_pirq()` (`xen/arch/x86/physdev.c:65`).

- **Attacker control and defect:**
  `pt_irq_create_bind:228` allows `0 <= pirq < d->nr_pirqs`, then truncates `pirq` into `uint8_t girq->machine_gsi`:
  ```c
  /* hvm.c:451 */
  girq->machine_gsi = pirq;
  ```
  ```c
  /* hvm.c:648 (pt_irq_destroy_bind) */
  if ( girq->bus == bus && girq->device == device &&
       girq->intx == intx && girq->machine_gsi == machine_gsi )
  ```
  - **shown (wrong-pirq EOI, un-unbindable binding, debug `ASSERT_UNREACHABLE`):** When `pirq >= 256`, `girq->machine_gsi` holds `pirq & 0xff`. `pt_irq_destroy_bind:648` compares `uint8_t <= 255` against `unsigned int machine_gsi >= 256`, always failing with `-EINVAL` so the binding cannot be unbound until domain destroy. On guest EOI, `__hvm_dpci_eoi:918` looks up `pirq_info(d, pirq & 0xff)`, EOIing an unrelated pirq or passing `NULL` to `hvm_pirq_eoi()` (`ASSERT_UNREACHABLE()` at `897` on debug builds).

- **Preconditions under Qubes defaults:**
  Requires `d->nr_pirqs > 256` (`d->nr_pirqs = min(nr_static_irqs + extra_domU_irqs, nr_irqs)` in `xen/common/domain.c:1025-1029`, where `DEFAULT_EXTRA_DOMU_IRQS == 32`) — i.e., a host with `nr_static_irqs > 224` (large multi-IOAPIC server) or non-default `extra_guest_irqs=` Xen boot parameter, plus a permitted `pirq >= 256`.

- **Decisive observation for a lab test:**
  On a host where `d->nr_pirqs > 256` (e.g., booted with `extra_guest_irqs=256`), binding a permitted `pirq >= 256` with `PT_IRQ_TYPE_MSI_TRANSLATE` succeeds, subsequent `pt_irq_destroy_bind()` with the same parameters returns `-EINVAL`, and guest EOI invokes `hvm_pirq_eoi()` on `pirq & 0xff` (`ASSERT_UNREACHABLE()` on debug builds if unmapped).

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`119f9b8f47`): **unfixed** (`hvm.c:460`, `657`; `asm/hvm/irq.h:133` still `uint8_t machine_gsi`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): 0 hits. **New lead.**

- **r43 comparison:**
  **Same vulnerable code in `r43`** (`hvm.c:451, 646`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/x86/hvm.c:pt_irq_create_bind -k 10` and `xenidx.py query --tree r44 "pirq or machine_gsi stored in uint8_t truncating values above 255" -k 5`: checked all reads of `girq->machine_gsi` (`hvm.c:648`, `hvm.c:918`, `xen/arch/x86/physdev.c:65`) and `hvm_gsi_eoi` (`unsigned int gsi`, not truncated). All three consumers of `girq->machine_gsi` inherit the `uint8_t` truncation.

- **Optional features / Qubes defaults:**
  - `extra_domU_irqs`: default `32` (`xen/common/domain.c:597`; guest cannot change it). Typical client Qubes hardware has `nr_static_irqs <= 120`, keeping `d->nr_pirqs <= 152 < 256`; large multi-IOAPIC platforms or custom `extra_guest_irqs=` exceed 256.

- **Ratings:**
  - `defect: medium` — clear width mismatch (`uint8_t` vs `d->nr_pirqs`) breaking unbind and EOI lookup.
  - `trigger under Qubes defaults: low` — requires `d->nr_pirqs > 256`, which does not hold on standard desktop/laptop Qubes systems with default `extra_domU_irqs = 32`.
