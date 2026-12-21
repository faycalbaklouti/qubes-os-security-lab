# Findings: Chunk X44-0181 (`xen/arch/x86/include/asm/system.h:1-259`, `time.h:1-98`, `tsc.h:1-49`)

All 13 C inline functions in `chunks/X44-0181.tsv` were reviewed and recorded in `LEDGER.tsv` as `clean`. Two defects were found in macro definitions inside `xen/arch/x86/include/asm/system.h` (lines 217-218 and 238-247), which lie within the reviewed chunk range (`system.h:1-259`).

## LEAD X44-0181-01 | xen/arch/x86/include/asm/system.h:238 | local_irq_restore() omits the "memory" clobber, allowing compiler reordering across IRQ re-enable

### Entry point and call chain
Guest-reachable hypervisor paths invoke `local_irq_save()` / `local_irq_restore()` directly (without an intervening spinlock release barrier after the last memory store) on all threat-model domain types:
1. PCI passthrough driver domains (`sys-net`, `sys-usb`) receiving hardware interrupts or executing DPCI softirq retries:
   - Hardware IRQ -> `xen/arch/x86/irq.c:1979` (`do_IRQ`) -> `xen/drivers/passthrough/x86/hvm.c` (`hvm_do_IRQ_dpci`) -> `xen/drivers/passthrough/x86/hvm.c:73` (`raise_softirq_for`) -> lines 82-84 (`local_irq_save(flags); list_add_tail(...); local_irq_restore(flags);`).
   - Softirq -> `xen/drivers/passthrough/x86/hvm.c:1060` (`dpci_softirq`) -> lines 1096-1098 (`local_irq_save(flags); list_add_tail(...); local_irq_restore(flags);`).
2. HVM / PVH qubes triggering vCPU VMCS load (vCPU scheduling / `vmx_vmcs_enter`):
   - `xen/arch/x86/hvm/vmx/vmcs.c:655` (`vmx_load_vmcs`) -> lines 659-672 (`local_irq_save(flags); ...; this_cpu(current_vmcs) = v->arch.hvm.vmx.vmcs_pa; local_irq_restore(flags);`).
3. PV64 stub domains triggering hypercalls or page faults that map/unmap domain pages or walk page tables:
   - `xen/arch/x86/domain_page.c:62` (`map_domain_page`) -> line 164 (`local_irq_restore(flags)`).
   - `xen/arch/x86/domain_page.c:168` (`unmap_domain_page`) -> lines 191-223 (`local_irq_save(flags); ... hashent->refcnt-- / hashent->idx = idx; local_irq_restore(flags);`).
   - `xen/arch/x86/traps.c:1666` (`spurious_page_fault`) -> lines 1676-1678 (`local_irq_save(flags); pf_type = __page_fault_type(addr, regs); local_irq_restore(flags);`).
4. Any guest path queuing RCU callbacks or unlocking IRQ-saved rwlocks / recursive spinlocks:
   - `xen/common/rcupdate.c:276` (`call_rcu`) -> lines 284-292 (`local_irq_save(flags); *rdp->nxttail = head; rdp->nxttail = &head->next; ...; local_irq_restore(flags);`).
   - `xen/include/xen/rwlock.h:153-157` (`_read_unlock_irqrestore`) and `rwlock.h:258-262` (`_write_unlock_irqrestore`), where `preempt_enable()` (`xen/include/xen/preempt.h:24-27`) executes `preempt_count()--` after `barrier()` and immediately before `local_irq_restore(flags)` (reached e.g. from `evtchn_close`, `send_guest_vcpu_virq`, `send_guest_domain_virq`).
   - `xen/common/spinlock.c:536-549` (`_rspin_unlock_irqrestore`), where nested unlock (`--lock->recurse_cnt != 0`) performs a plain store followed directly by `local_irq_restore(flags)`.

### What the attacker controls and what goes wrong
An attacker in an HVM/PVH qube, PV64 stub domain, or PCI passthrough driver domain controls the frequency and timing of traps, hypercalls, page faults, and device interrupts that execute `local_irq_save()`/`local_irq_restore()` critical sections on the same pCPU where hardware interrupts and cross-CPU IPIs (such as `__vmx_clear_vmcs` or TLB shootdowns) arrive.

In `xen/arch/x86/include/asm/system.h:220-247`:
```c
#define local_irq_disable()     asm volatile ( "cli" : : : "memory" )
#define local_irq_enable()      asm volatile ( "sti" : : : "memory" )
...
#define local_irq_restore(x)                                     \
({                                                               \
    BUILD_BUG_ON(sizeof(x) != sizeof(long));                     \
    asm volatile ( "pushfq\n\t"                                  \
                   "andq %0, (%%rsp)\n\t"                        \
                   "orq  %1, (%%rsp)\n\t"                        \
                   "popfq"                                       \
                   : : "i?r" ( ~X86_EFLAGS_IF ),                 \
                       "ri" ( (x) & X86_EFLAGS_IF ) );           \
})
```
Unlike `local_irq_disable()` (`system.h:220`), `local_irq_enable()` (`system.h:221`), and every other Xen architecture's `local_irq_restore()` (`arm32/system.h:28`, `arm64/system.h:44`, `ppc/system.h:185`), x86 `local_irq_restore(x)` has no `"memory"` clobber. Commit `e5fc6434d710` ("x86/irq: local_irq_restore() should not blindly popf", 2013-10-22) removed `: "memory", "cc"` when changing `push %0 ; popf` to the `pushfq/andq/orq/popfq` sequence.

Consequences:
- **Compiler barrier omitted on IRQ re-enable (`shown`):** Because the `asm volatile` has no `"memory"` clobber, GCC at `-O2` is allowed to sink memory stores from inside a `local_irq_save()`..`local_irq_restore()` critical section to after `popfq`, eliminate stores overwritten after `local_irq_restore()`, or reuse values loaded before `popfq` after interrupts are re-enabled. Direct compilation with `gcc -O2 -S` on a minimal caller confirms GCC sinks a branch-common store past `popfq`, eliminates an in-section store overwritten after `popfq`, and reuses a pre-`popfq` load after `popfq`.
- **Same-CPU IRQ/IPI corruption of per-CPU structures (`inferred`):** If a compiler pass sinks a critical-section store (such as `this_cpu(current_vmcs) = ...` in `vmx_load_vmcs`, `list_add_tail` writes in `dpci_softirq`/`raise_softirq_for`, `rdp->nxttail` in `call_rcu`, `hashent` updates in `unmap_domain_page`, or `preempt_count()--` in `_read_unlock_irqrestore`/`_write_unlock_irqrestore`) past `popfq`, an interrupt or IPI arriving immediately after `popfq` can observe torn state or have its own update (e.g. `__vmx_clear_vmcs` clearing `current_vmcs`) overwritten by the sunk store, leading to list corruption, stale VMCS pointer (`VMfailInvalid` / host crash), or unbalanced `preempt_count`.
- **Not observed as actively miscompiled in the inspected sites of the shipped GCC 14.3.1 `r44` build (`shown`):** Disassembly inspection of `build-r44/xen/xen-syms` (73 inlined `local_irq_restore` sites, including `vmx_load_vmcs`, `call_rcu`, `map_domain_page`, `unmap_domain_page`, `dpci_softirq`, `hvm_do_IRQ_dpci`, `switch_cr3_cr4`, `flush_area_local`, `handle_PF`, `evtchn_close`, `send_guest_vcpu_virq`, `send_guest_domain_virq`, `set_timer`, `stop_timer`, `_rspin_unlock_irqrestore`) showed GCC 14.3.1 kept critical-section stores before `popfq` in those specific functions; the bug remains latent and compiler/inlining-dependent.

### Preconditions under Qubes defaults
- Applies to all Qubes OS x86-64 builds (`CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_XSM` unset). No special domain configuration or guest privilege is required to execute callers of `local_irq_restore()`.
- What could not be established: whether another compiler version (e.g. newer GCC, Clang, or LTO) or one of the less-frequently-executed non-inspected callers in `r44`/`r43` currently sinks or hoists a load/store across `popfq` in a guest-triggerable path.

### Decisive observation for verification
Compile a translation unit (or inspect Xen build output under GCC/Clang with `-O2`, `-O3`, or LTO) containing a `local_irq_save()`/`local_irq_restore()` critical section whose store is common to multiple branches or followed by a read of the same variable, and compare the generated assembly before and after adding `: "memory"` to `local_irq_restore(x)` in `xen/arch/x86/include/asm/system.h:246`: before the fix, the memory store moves after `popfq` (or the post-`popfq` load is eliminated); after adding `: "memory"`, all critical-section stores stay before `popfq` and post-`popfq` loads reload from memory.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`, `dev-qubes`): `xen/arch/x86/include/asm/system.h:238-247` is unchanged; `git log -L 238,247:xen/arch/x86/include/asm/system.h` shows the last commit touching these lines is `e5fc6434d710` (2013-10-22). Not fixed upstream.
- `xsa-history.tsv`: lists only `XSA-240` (`b7582acc76d6`, PV linear page table `arch_fetch_and_add`) for `system.h`; unrelated.
- `/srv/qubes-lab/tracker`: grep for `local_irq_restore` returned only unrelated log/patch context lines (no existing finding or issue).

### Comparison with r43
Identical code exists in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/system.h:245-254` (same `pushfq`/`andq`/`orq`/`popfq` asm without `"memory"` clobber). Disassembly of `vmx_load_vmcs` and `call_rcu` in `build-r43/xen/xen-syms` likewise showed stores before `popfq` under GCC 14.3.1.

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/include/asm/system.h:local_irq_is_enabled -k 10`: checked `local_save_flags()` (`system.h:228-232`, read-only RFLAGS read; in `local_irq_save()` it is immediately followed by `local_irq_disable()` which has `"memory"`, and its only other caller `io_apic.c:1459` `timer_irq_works` is `__init` boot code that immediately calls `local_irq_enable()`), `_spin_lock_irqsave`, `in_atomic`, `local_event_delivery_enable` (`asm/event.h:38-41`, single byte store to vcpu_info).
- `xenidx.py query --tree r44 "inline assembly restoring interrupts or atomic memory barrier without memory clobber" -k 15`: checked `_spin_unlock_irqrestore` (`spinlock.c:386`), `_nrspin_unlock_irqrestore` (`spinlock.c:595`), `_rspin_unlock_irqrestore` (`spinlock.c:545`), `_write_unlock_irqrestore` (`rwlock.h:258`), `_read_unlock_irqrestore` (`rwlock.h:153`) — all call this same `local_irq_restore()` macro, and `_read_unlock_irqrestore` / `_write_unlock_irqrestore` / `_rspin_unlock_irqrestore` perform stores (`preempt_count()--` or `--lock->recurse_cnt`) after the last `barrier()` and directly before `local_irq_restore()`.
- Checked other architectures in `r44`: `arm32/system.h:28`, `arm64/system.h:44`, and `ppc/system.h:185` all include `"memory"`; `riscv/include/asm/system.h:65-68` uses `csr_set` (out of Qubes x86 scope).
- Checked `rdtsc_ordered()` (`xen/arch/x86/include/asm/tsc.h:16-36`): its `alternative_io_2()` also omits `"memory"` (dropped in commit `3a38cc2bd753`, affecting only `#ifdef CONFIG_HYPERV_GUEST` `read_hyperv_timer()` at `time.c:889`, which is disabled in Qubes `xen/.config`).

### Optional features, modes, or parameters
- None for reaching `local_irq_restore()` itself (unconditional core primitive in every x86 Qubes Xen build).
- Compiler optimization behavior depends on compiler version and build flags (Qubes `qubes-vmm-xen` builds release Xen with Fedora 41 GCC 14.3.1 `-O2`, no LTO; guests cannot change compiler flags).

### Ratings
- `defect: medium` — Missing `"memory"` clobber on `local_irq_restore()` is a clear regression introduced in commit `e5fc6434d710` that violates the compiler-barrier contract of IRQ critical sections on x86 and is demonstrably exploitable by GCC `-O2` optimization passes.
- `trigger under Qubes defaults: low` — Although untrusted guests frequently execute callers of `local_irq_restore()`, inspection of the compiled Fedora 41 GCC 14.3.1 `r44` `xen-syms` binary did not find an active store sinking past `popfq` at the checked guest-reachable sites, making exploitation under the current shipped Qubes binary unlikely without a compiler/inlining change.

---

## LEAD X44-0181-02 | xen/arch/x86/include/asm/system.h:217 | smp_mb__before_atomic() and smp_mb__after_atomic() are empty no-ops instead of barrier(), leaving x86 non-clobbering atomics unordered

### Entry point and call chain
The two callers of `smp_mb__before_atomic()` and `smp_mb__after_atomic()` in `r44` are both reachable from untrusted guests / hypercalls / domain lifecycle:
1. `xen/common/sched/core.c:1421` (`vcpu_block`, reached via `HYPERVISOR_sched_op` `SCHEDOP_block` from any HVM, PVH, PV64 stub, or driver domain: `hvm_hypercall` / PV hypercall -> `do_sched_op` at `xen/common/sched/core.c:1921` -> `vcpu_block_enable_events` at `core.c:1443` -> `vcpu_block` at `core.c:1421`) -> line 1425 `set_bit(_VPF_blocked, &v->pause_flags)` -> line 1427 `smp_mb__after_atomic()`.
2. `xen/common/rcupdate.c:186` (`rcu_barrier_action`, invoked from `RCU_SOFTIRQ` -> `rcu_process_callbacks` at `xen/common/rcupdate.c:470-482` during `rcu_barrier()` e.g. on domain destruction / livepatch / CPU hotplug) -> line 203 `smp_mb__before_atomic()` -> line 204 `atomic_dec(&pending_count)`.

### What the attacker controls and what goes wrong
In `xen/arch/x86/include/asm/system.h:217-218`:
```c
#define smp_mb__before_atomic()    do { } while (0)
#define smp_mb__after_atomic()     do { } while (0)
```
Commit `c301211a5111` ("atomics: introduce smp_mb__[after|before]_atomic() barriers", 2020-03-26) stated `"Use the same definitions as in the Linux kernel."` However, Linux defines x86 `__smp_mb__before_atomic()` and `__smp_mb__after_atomic()` as `do { barrier(); } while (0)` specifically because non-value-returning x86 atomic RMW instructions lack a compiler `"memory"` clobber.

In Xen's `xen/arch/x86/include/asm/atomic.h`, all five non-value-returning atomic RMW helpers omit `"memory"` clobbers:
- `atomic_add` (`atomic.h:115-121`: `lock addl`, no `"memory"` clobber)
- `atomic_sub` (`atomic.h:128-134`: `lock subl`, no `"memory"` clobber)
- `atomic_inc` (`atomic.h:154-160`: `lock incl`, no `"memory"` clobber)
- `atomic_dec` (`atomic.h:180-186`: `lock decl`, no `"memory"` clobber)
- `atomic_and` (`atomic.h:229-235`: `lock andl`, no `"memory"` clobber)

Consequences:
- **Zero compiler barrier when paired with `atomic_{add,sub,inc,dec,and}` (`shown`):** Direct compilation with `gcc -O2 -S` proves that across `atomic_dec(&atomic_cnt); smp_mb__after_atomic();`, GCC reuses a cached load of a non-aliasing variable from before `lock decl` without reloading from memory, and is free to move non-aliasing stores across `smp_mb__before_atomic(); atomic_dec(&atomic_cnt);`. Notably, the comment in `xen/common/rcupdate.c:175-182` explicitly assumes `smp_mb__before_atomic()` is sufficient before `atomic_dec(&cpu_count)` on x86.
- **Current two `r44` call sites are incidentally masked (`shown`):**
  - `xen/common/sched/core.c:1425-1427` (`vcpu_block`) pairs `smp_mb__after_atomic()` with `set_bit()` (`xen/arch/x86/include/asm/bitops.h:35-36`), which already includes `: "memory"`.
  - `xen/common/rcupdate.c:203-204` (`rcu_barrier_action`) pairs `smp_mb__before_atomic()` with `atomic_dec(&pending_count)` (which lacks `"memory"`), and disassembly of `rcu_process_callbacks` in `build-r44/xen/xen-syms` (`ffff82d04023ac10`-`ffff82d04023ac55`) shows the preceding loop calls `call_rcu()`, `atomic_read()`, `process_pending_softirqs()`, and `cpu_relax()` (external calls / `asm volatile`) with no ordinary store moved past `lock decl pending_count`.
- **Latent synchronization race for any caller pairing `smp_mb__*_atomic()` with `atomic_{inc,dec,add,sub,and}` (`inferred`):** Any existing or newly added x86 synchronization protocol using `smp_mb__before_atomic()` / `smp_mb__after_atomic()` around those five atomic helpers gets hardware ordering (`lock` prefix) but no compiler ordering, risking lost wakeups, premature object reclamation, or torn visibility across CPUs.

### Preconditions under Qubes defaults
- Affects every x86-64 Qubes Xen build unconditionally (no Kconfig or XSM dependency).
- What could not be established: any current `r44` code path where GCC 14.3.1 actually reorders a memory access across either of the two existing call sites.

### Decisive observation for verification
Compile a translation unit with `gcc -O2 -S` that loads a `long` variable before `atomic_dec(&cnt); smp_mb__after_atomic();` and reads it again afterward (or writes a non-aliasing variable before `smp_mb__before_atomic(); atomic_dec(&cnt);` across a branch): with `do { } while (0)`, GCC reuses the pre-`lock decl` value without a second load; after changing both macros in `xen/arch/x86/include/asm/system.h:217-218` to `barrier()`, GCC emits the reload after `lock decl`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`, `dev-qubes`): `xen/arch/x86/include/asm/system.h:217-218` is still `do { } while (0)`; `git log -L 217,218:xen/arch/x86/include/asm/system.h` shows only the original commit `c301211a51` (2020-03-26). Not fixed upstream.
- `xsa-history.tsv`: no XSA relates to `smp_mb__before_atomic` / `smp_mb__after_atomic`.
- `/srv/qubes-lab/tracker`: grep for `smp_mb__before_atomic` / `smp_mb__after_atomic` returned only `XF44-0021/FINDINGS.md` (which quotes `vcpu_block()` for an unrelated `vmx_pi_blocking` double-insertion bug) and `EXP-U69/finding-01/PATCH-SPEC.md` (Linux `xen-netback` note); no duplicate finding on `asm/system.h`.

### Comparison with r43
Identical code exists in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/system.h:224-225`.

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/include/asm/system.h:__xadd -k 8` and `xenidx.py query --tree r44 "x86 atomic increment decrement lock instruction without compiler barrier" -k 15`: inspected all top hits in `xen/arch/x86/include/asm/atomic.h` — confirmed `atomic_add` (:115), `atomic_sub` (:128), `atomic_inc` (:154), `atomic_dec` (:180), and `atomic_and` (:229) all lack `"memory"` clobbers, whereas `atomic_sub_and_test`, `atomic_inc_and_test`, `atomic_dec_and_test`, `atomic_add_negative`, `atomic_add_return`, `atomic_sub_return`, `atomic_cmpxchg`, and `atomic_xchg` include `"memory"`. Also checked `arch/arm/include/asm/system.h:33-34`, `arch/ppc/include/asm/system.h:175-176`, and `arch/riscv/include/asm/system.h:24-25`, all of which define both macros as `smp_mb()` (including a compiler barrier).

### Optional features, modes, or parameters
- None: `smp_mb__before_atomic()` and `smp_mb__after_atomic()` are unconditionally defined in `xen/arch/x86/include/asm/system.h:217-218` in all x86 Qubes Xen builds, and guests cannot alter them.

### Ratings
- `defect: medium` — Defining `smp_mb__before_atomic()` and `smp_mb__after_atomic()` as `do { } while (0)` instead of `barrier()` contradicts both Linux semantics (cited in commit `c301211a51`) and Xen's own `asm/atomic.h` non-clobbering atomics.
- `trigger under Qubes defaults: low` — Only two call sites exist in `r44`, and both are currently masked (`vcpu_block` follows `set_bit()` which carries `"memory"`, and `rcu_barrier_action` has external calls/`asm volatile` immediately preceding `atomic_dec(&pending_count)`), so no active guest-triggerable race is demonstrated in the current binary.
