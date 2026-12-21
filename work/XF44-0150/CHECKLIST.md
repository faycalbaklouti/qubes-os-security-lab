# Bug-Class Checklist — X44-0150 (`xen/common/irq.c:1-68`)

Chunk reviewed: `/srv/lanes/xenwave/trees/r44/xen/common/irq.c:1-68` (global `irq_regs` at `:4`, `no_irq_type` at `:6-17`, and functions `init_one_irq_desc` at `:19-43`, `no_action` at `:45-47`, `irq_actor_none` at `:49-51`, `irq_startup_none` at `:53-56`, `disable_irq` at `:58-68`).

- **a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound):**
  Checked all integer parameters and array indexing in `xen/common/irq.c:1-68`. `init_one_irq_desc` (`:19-43`), `irq_actor_none` (`:49-51`), and `irq_startup_none` (`:53-56`) take `struct irq_desc *desc` with no arithmetic or array indexing; `no_action` (`:45-47`) takes unused `(int cpl, void *dev_id)`. `disable_irq(unsigned int irq)` (`:58-68`) indexes `irq_desc[irq]` via `irq_to_desc(irq)` (`:60`) without an internal `irq >= nr_irqs` check, so we traced all callers: its only caller is `ns16550_interrupt` (`xen/drivers/char/ns16550.c:214`), which receives a hardware `irq` already validated `< nr_irqs` in `request_irq` (`xen/arch/x86/irq.c:1060`) and mapped in `vector_irq` by `do_IRQ`. In `init_one_irq_desc`'s caller `create_irq` (`xen/arch/x86/irq.c:270-278`), `irq` is iterated in `[nr_irqs_gsi, nr_irqs)`.
  Leads: None.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  Checked all array accesses and conditional branches in `xen/common/irq.c:1-68`. The only array index in the chunk is `irq_to_desc(irq)` (`&irq_desc[irq]`) in `disable_irq` (`:60`), where `irq` is Xen's hardware UART IRQ from `ns16550_interrupt` (`xen/drivers/char/ns16550.c:214`), not a guest-controlled index. `create_irq` (`xen/arch/x86/irq.c:270`) selects `irq` from a hypervisor loop rather than a guest-supplied index.
  Leads: None.

- **c. Guest memory double-fetch, check-then-use without private copy, `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`:**
  Checked all 68 lines of `xen/common/irq.c` for any guest handle dereference or copy helper. None are present; `xen/common/irq.c` operates exclusively on hypervisor memory (`struct irq_desc`, per-CPU `irq_regs`, static `no_irq_type`, and Xen heap `cpumask_var_t` allocations). Checked caller `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:322`) which copies `physdev_map_pirq_t` once into a stack local before calling `physdev_map_pirq`.
  Leads: None.

- **d. Locking (missing lock, lock order, lock dropped with reused state, RCU, teardown races, use-after-free):**
  Checked lock initialization, acquisition, ordering, and lockless concurrent visibility across `xen/common/irq.c:1-68` and all callers/readers of `irq_desc`:
  - `init_one_irq_desc` (`:19-43`): checked against all concurrent readers of `irq_desc_initialized(desc)` (`desc->handler != NULL`, `xen/include/xen/irq.h:116`), namely `setup_vector_irq` (`xen/arch/x86/irq.c:766-783`, called from `start_secondary` under `vector_lock` without `desc->lock` or `stop_machine`), `fixup_irqs` (`xen/arch/x86/irq.c:2643`, called under `stop_machine_run` when active), `dump_irqs` (`xen/arch/x86/irq.c:2551`, skips `&no_irq_type`), `dump_msi` (`xen/arch/x86/msi.c:1464-1467`, checks `irq_desc_initialized` then acquires `desc->lock`), and `do_IRQ` (`xen/arch/x86/irq.c:2021`). Found that `:30` publishes `desc->handler = &no_irq_type` without barrier before `spin_lock_init(&desc->lock)` (`:31`), `cpumask_setall(desc->affinity)` (`:32`), `INIT_LIST_HEAD(&desc->rl_link)` (`:33`), and `arch_init_one_irq_desc(desc)` (`:35`, which allocates `desc->arch.cpu_mask`, `old_cpu_mask`, and `pending_mask` on the heap under `CONFIG_NR_CPUS=256`), and `:38` frees `desc->affinity` before `:39` clears `desc->handler = NULL`.
  - `disable_irq` (`:58-68`): checked lock acquisition (`spin_lock_irqsave(&desc->lock, flags)` at `:63`, unlock at `:67`) against its sole caller `ns16550_interrupt` (`xen/drivers/char/ns16550.c:214`) invoked from `do_IRQ` (`xen/arch/x86/irq.c:2096-2102`, which drops `desc->lock` before calling `action->handler` and re-acquires it after); `ns16550_interrupt` holds no locks when calling `disable_irq`.
  - `no_action` (`:45-47`), `irq_actor_none` (`:49-51`), `irq_startup_none` (`:53-56`): empty/constant-return functions taking no locks and accessing no shared state.
  Leads: `X44-0150-01`.

- **e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, grant map counts; leaks/underflows):**
  Checked all 5 functions in `xen/common/irq.c:1-68`. None manipulate domain, page, RCU, or grant reference counts. Verified heap allocation cleanup in `init_one_irq_desc`: `alloc_cpumask_var(&desc->affinity)` (`:26`) is paired with `free_cpumask_var(desc->affinity)` (`:38`) when `arch_init_one_irq_desc(desc)` fails, and `arch_init_one_irq_desc` (`xen/arch/x86/irq.c:398-412`) frees its previously allocated masks on partial failure, so no memory leak occurs on error (the error-path ordering and dangling-pointer window are tracked under classes d and f).
  Leads: None.

- **f. Error paths that leave state half-updated:**
  Checked every error branch in `xen/common/irq.c:1-68`. The only error branches are in `init_one_irq_desc`:
  - `:26-27`: `if ( !alloc_cpumask_var(&desc->affinity) ) return -ENOMEM;` — no other fields modified yet; `desc->affinity` is `NULL`.
  - `:35-40`: when `arch_init_one_irq_desc(desc)` fails (`-ENOMEM`), `desc->handler` was already set to `&no_irq_type` at `:30`; `:38` executes `free_cpumask_var(desc->affinity)` (which calls `xfree` without zeroing `desc->affinity`, unlike `FREE_CPUMASK_VAR`) BEFORE `:39` clears `desc->handler = NULL`. Meanwhile `arch_init_one_irq_desc` (`xen/arch/x86/irq.c:403,409-410`) similarly freed `desc->arch.cpu_mask` / `old_cpu_mask` without zeroing those pointers while `desc->handler` was still non-NULL. `desc->status` (`IRQ_DISABLED`) and `desc->rl_link` also remain modified, though overwritten on retry.
  Leads: `X44-0150-01`.

- **g. Hypercall continuations and preemption (guest-controlled counters, progress preservation, unbounded work):**
  Checked all loops and recursion in `xen/common/irq.c:1-68`. None of the 5 functions contain loops, recursion, or hypercall continuation logic; all run in O(1) time.
  Leads: None.

- **h. `ASSERT()`-only checks (absent in release builds) and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`:**
  Checked `xen/common/irq.c:1-68` for `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, and `panic`. None appear in `xen/common/irq.c`. Checked downstream assertions in `create_irq` (`xen/arch/x86/irq.c:293`: `ASSERT(desc->arch.creator_domid == DOMID_INVALID)`, guarded by `init_one_irq_desc` -> `arch_init_one_irq_desc:416` on first init and `destroy_irq:341` on reuse) and `irq_to_vector` (`xen/arch/x86/irq.c:373`: `BUG_ON(irq >= nr_irqs || irq < 0)`). Checked `no_irq_type` optional `.end` (`#ifdef irq_end_none`, `:14-16`) and unset `.set_affinity` (`NULL`) against x86 call sites (`xen/arch/x86/irq.c:795,1454,1689,2108,2754`), all of which NULL-check `desc->handler->end` and `desc->handler->set_affinity` before calling.
  Leads: None.

- **i. Data copied to a guest that wasn't fully initialized (padding, partial structures):**
  Checked `xen/common/irq.c:1-68`. None of the 5 functions copy data to guest memory or populate guest-visible structures.
  Leads: None.

- **j. 32-bit compat translation; PV / HVM / PVH path differences; state of other vCPUs:**
  Checked `xen/common/irq.c:1-68` and caller paths (`xen/arch/x86/x86_64/physdev.c:41`, `xen/arch/x86/physdev.c:95-138`). No 32-bit compat translation occurs inside `xen/common/irq.c` (`CONFIG_PV32` is unset in Qubes `r44/xen/.config`; `CONFIG_COMPAT=y` handles 32-bit HVM guests, which cannot pass `xsm_map_domain_pirq(XSM_DM_PRIV, d)` for themselves and instead take `physdev_hvm_map_pirq` at `xen/arch/x86/physdev.c:100-110`, which does not call `create_irq`). PV64 stub domains reach `init_one_irq_desc` via `PHYSDEVOP_map_pirq` targeting their HVM domain; PVH AppVMs have no stub domain and fail `XSM_DM_PRIV`.
  Leads: None.

- **k. XSM (privileged operation reachable by a stub domain or driver domain without the right `xsm_*` check):**
  Checked entry guards on every reachable caller of `xen/common/irq.c`:
  - `init_one_irq_desc`: reached via `do_physdev_op(PHYSDEVOP_map_pirq)` -> `physdev_map_pirq` (`xen/arch/x86/physdev.c:112`), which checks `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`xen/include/xsm/dummy.h:449-454`, permitting dom0 and a stub domain whose `src->target == d`). Note: `allocate_and_map_msi_pirq` (`xen/arch/x86/irq.c:3036`) calls `create_irq(NUMA_NO_NODE, true)` before `map_domain_pirq` checks `xsm_map_domain_irq` (`:2218`) or `pci_get_pdev(d, msi->sbdf)` (`:2260`), so any HVM stub domain—even for an HVM qube without PCI passthrough—can reach `create_irq` -> `init_one_irq_desc` on uninitialized dynamic IRQ slots. That reachability is the precondition for `X44-0150-01` rather than a missing XSM check in `xen/common/irq.c` itself.
  - `irq_actor_none` and `irq_startup_none`: reached via `hw_irq_controller` callbacks from `pirq_guest_bind` / `pirq_guest_unbind` / `destroy_irq` / `do_IRQ`, all gated by `irq_access_permitted` / `XSM_DM_PRIV`.
  - `no_action` and `disable_irq`: not reachable from any guest hypercall or XSM-gated entry point.
  Leads: None (stubdom reachability into `init_one_irq_desc` via `XSM_DM_PRIV` documented under `X44-0150-01`).

- **l. Chunk's own XSA history:**
  Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/common/irq.c` has no historical XSAs (`-`). For context, checked the XSA list for caller file `xen/arch/x86/irq.c` (XSA-36, 46, 83, 221, 237, 343, 356, 360, 458 — MSI/pirq/vector/locking/unmap bugs in `arch/x86/irq.c`, none touching `xen/common/irq.c`). Checked `git log` of `xen/common/irq.c` in upstream Xen (`119f9b8f47`): `init_one_irq_desc` has not been modified since its initial commit `792920245b` (2011).
  Leads: None.
