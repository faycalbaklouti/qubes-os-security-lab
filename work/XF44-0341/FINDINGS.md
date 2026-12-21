# Findings — X44-0341 (`xen/arch/x86/smpboot.c:1-1493`)

All 30 functions in `xen/arch/x86/smpboot.c` were checked for guest reachability and audited for memory-safety defects.

- **Security leads (guest/stubdom/driver-domain reachable):** 0. Under Qubes OS defaults (`CONFIG_XSM` disabled -> dummy policy; `CONFIG_PV_SHIM` disabled), no untrusted HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain can reach any function in this chunk.
- **Code-note leads (dom0-only memory-safety defects):** 3. All three are unfixed in `r44` (Xen 4.22.0-1) and in newest upstream `dev-qubes` / `4.23-unstable` (`119f9b8f47`).

---

## LEAD X44-0341-01 | xen/arch/x86/smpboot.c:690 | code-note: init_stubs() sizes stubs[] by num_present_cpus() instead of nr_cpu_ids, causing heap OOB and arbitrary RX mapping on CPU hot-add

- **Kind:** `code-note` (not security under the Qubes threat model; runtime trigger is dom0-only via `XSM_PRIV`).
- **Secondary affected sites:** `xen/arch/x86/smpboot.c:651`, `:662`, `:675`, `:679` (`assign_stub_page`), and `xen/arch/x86/smpboot.c:1018` (`cpu_smpboot_free`).

### Call path
1. Boot sizing:
   - `xen/arch/x86/setup.c:2014` `__start_xen()` -> `set_nr_cpu_ids(max_cpus)` (`xen/arch/x86/mpparse.c:70-85`): sets `nr_cpu_ids = min(num_processors + disabled_cpus, NR_CPUS)` (or `max_cpus` when `!park_offline_cpus`), which exceeds boot `num_present_cpus()` (`num_processors`) whenever ACPI MADT contains disabled/hotplug CPU entries (`disabled_cpus > 0`) or `maxcpus=` exceeds boot-present CPUs.
   - `xen/arch/x86/setup.c:2092` `__start_xen()` -> `init_stubs()` (`xen/arch/x86/smpboot.c:688-703`): allocates the `__ro_after_init` array `stubs` with `num_present_cpus()` elements instead of `nr_cpu_ids`.
2. Runtime hot-add (dom0 only):
   - `xen/arch/x86/platform_hypercall.c:242` `do_platform_op()` -> `xsm_platform_op(XSM_PRIV, op->cmd)` (`:254`) -> `case XENPF_cpu_hotadd` (`:783`) -> `cpu_add()` (`xen/arch/x86/smpboot.c:1335`) -> `mp_register_lapic()` (`xen/arch/x86/mpparse.c:806`) -> `MP_processor_info_x()` (`:134`) -> `alloc_cpu_id()` (`xen/arch/x86/smpboot.c:549`): assigns logical ID `cpu >= boot_num_present_cpus` (`cpu < nr_cpu_ids`) and sets `cpu` in `cpu_present_map`.
3. Runtime online (dom0 only):
   - `do_platform_op(XENPF_cpu_online)` (`xen/arch/x86/platform_hypercall.c:734-753`) or `do_sysctl(XEN_SYSCTL_cpu_hotplug, ONLINE)` (`xen/arch/x86/sysctl.c:125`) -> `cpu_up_helper()` (`xen/arch/x86/smp.c:421`) -> `cpu_up(cpu)` (`xen/common/cpu.c:151`, checks `cpu < nr_cpu_ids && cpu_present(cpu)`) -> `cpu_notifier_call_chain(cpu, CPU_UP_PREPARE, ...)` (`:166`) -> `cpu_smpboot_callback()` (`xen/arch/x86/smpboot.c:1148`) -> `cpu_smpboot_alloc(cpu)` (`:1111`) -> `assign_stub_page(cpu)` (`:648`).
4. Runtime offline or failed bringup cleanup (dom0 only):
   - `cpu_smpboot_free(cpu, ...)` (`xen/arch/x86/smpboot.c:1013-1022`).

### What goes wrong
`init_stubs()` allocates `stubs` with `num_present_cpus()` slots at boot and stores the pointer in `__ro_after_init` (never resized):

```c
/* xen/arch/x86/smpboot.c:646-703 */
static paddr_t *__ro_after_init stubs;

static bool assign_stub_page(unsigned int cpu)
{
    unsigned long stub_va;
    paddr_t addr = stubs[cpu];

    if ( addr == INVALID_PADDR )
    {
        nodeid_t nid = cpu_to_node(cpu);

        if ( cpu && nid == cpu_to_node(cpu - 1) &&
             stubs[cpu - 1] != INVALID_PADDR &&
             PAGE_OFFSET(stubs[cpu - 1] + STUB_BUF_SIZE) )
            addr = stubs[cpu - 1] + STUB_BUF_SIZE;
        else
        {
            ...
        }
        stubs[cpu] = addr;
    }

    stub_va = XEN_VIRT_END - FIXADDR_X_SIZE - (cpu + 1) * PAGE_SIZE;
    if ( map_pages_to_xen(stub_va, maddr_to_mfn(addr), 1,
                          PAGE_HYPERVISOR_RX | MAP_SMALL_PAGES) )
        return false;

    per_cpu(stubs.mfn, cpu) = PFN_DOWN(addr);
    per_cpu(stubs.addr, cpu) = stub_va + PAGE_OFFSET(addr);
    return true;
}

void __init init_stubs(void)
{
    const unsigned int num_cpus = num_present_cpus();
    unsigned int i;

    ASSERT(!stubs);
    stubs = xvmalloc_array(typeof(*stubs), num_cpus);
    if ( !stubs )
        panic("Unable to allocate stub array\n");

    for ( i = 0; i < num_cpus; i++ )
        stubs[i] = INVALID_PADDR;
```

When a hot-added CPU with `cpu >= boot_num_present_cpus` is brought online:
1. `assign_stub_page(cpu)` reads `stubs[cpu]` (`:651`) out of bounds past the end of the `xvmalloc_array()` heap allocation.
2. If the out-of-bounds heap word happens to equal `INVALID_PADDR` (`~0ULL`), line 662 reads `stubs[cpu - 1]` (also OOB for `cpu > boot_num_present_cpus`) and line 675 writes `stubs[cpu] = addr` out of bounds on the Xen heap.
3. In the far more likely case where adjacent heap contents are not `~0ULL`, `addr != INVALID_PADDR`, so `assign_stub_page()` skips page allocation altogether and passes the out-of-bounds heap value as a physical address to `map_pages_to_xen(stub_va, maddr_to_mfn(addr), 1, PAGE_HYPERVISOR_RX | MAP_SMALL_PAGES)` (`:679-680`), storing `PFN_DOWN(addr)` in `per_cpu(stubs.mfn, cpu)` and `stub_va + PAGE_OFFSET(addr)` in `per_cpu(stubs.addr, cpu)`.
4. During AP startup (`start_secondary()` -> `percpu_traps_init()` -> `legacy_syscall_init()` at `xen/arch/x86/traps-setup.c:202-212`), Xen maps that arbitrary MFN via `map_domain_page()` and writes trampoline machine code into it. During teardown (`cpu_smpboot_free()` at `xen/arch/x86/smpboot.c:1018`), Xen executes `memset(stub_page + PAGE_OFFSET(stubs[cpu]), 0xcc, STUB_BUF_SIZE)`, reading `stubs[cpu]` out of bounds again and overflowing past the end of the 4 KiB mapcache mapping whenever `PAGE_OFFSET(stubs[cpu]) > PAGE_SIZE - STUB_BUF_SIZE`.

`init_stubs()` should allocate `nr_cpu_ids` entries instead of `num_present_cpus()` (matching `core_parking_cpunum` in `xen/common/core_parking.c:269` and `init_cpu_to_node()` in `xen/arch/x86/numa.c:71`).

### Preconditions (and Qubes defaults)
- Caller must be dom0 (`XSM_PRIV`; `CONFIG_XSM` is not set in Qubes `xen/.config`, so dummy policy restricts `XENPF_cpu_hotadd`, `XENPF_cpu_online`, and `XEN_SYSCTL_cpu_hotplug` to `is_control_domain(current->domain)`).
- `nr_cpu_ids > boot num_present_cpus()`: requires ACPI MADT disabled/hotplug CPU entries (`disabled_cpus > 0`) or Xen boot parameter `maxcpus=` greater than boot-present CPUs (`CONFIG_NR_CPUS=256` in Qubes `xen/.config`; `park_offline_cpus` is true on Intel CPUs by default in `r44` and unconditionally true in `4.23-unstable`).
- Dom0 must invoke `XENPF_cpu_hotadd` followed by `XENPF_cpu_online` (or `XEN_SYSCTL_cpu_hotplug` `ONLINE`). Standard Qubes laptops/desktops do not perform physical CPU hot-add at runtime.

### Duplicate search & other trees
- **Newest upstream (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Introduced by commit `4f2c223c59` (`xen/x86: Change stub page allocation/free`, 2026-06-11). Identical buggy code is still present at `xen/arch/x86/smpboot.c:690` in HEAD `119f9b8f47` (unfixed).
- **`r43` (Xen 4.19.6-9):** Not affected. `r43` predates `4f2c223c59` and uses `alloc_stub_page()` without a global `stubs[]` array.
- **`xsa-history.tsv`:** Not covered by any historical XSA on `smpboot.c` (`XSA-244, XSA-260, XSA-305, XSA-320, XSA-446, XSA-494, XSA-534`).
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `init_stubs` or `assign_stub_page`.
- **Variants checked:** Grepped all 12 occurrences of `num_present_cpus` in `r44/xen/` and ran `xenidx.py similar r44:xen/arch/x86/smpboot.c:init_stubs` and `xenidx.py query` for `num_present_cpus` array allocations. `xen/arch/x86/smpboot.c:690` is the only CPU-indexed array in `r44/xen/` sized by `num_present_cpus()` instead of `nr_cpu_ids` (`core_parking.c:269` uses `nr_cpu_ids`; `console.c:1170`, `iommu_init.c:1022`, `qinval.c:515`, `io_apic.c:2510,2521` use `num_present_cpus()` only as heuristic ring/vector pool sizing, not direct CPU indexing).

### Ratings & confidence
- `defect: high` — deterministic heap out-of-bounds read/write, arbitrary physical page RX mapping and corruption, and potential 4 KiB mapcache page overflow in ring 0.
- `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`) and requires physical/virtual CPU hot-add (`disabled_cpus > 0` or `maxcpus=` > boot-present CPUs plus `XENPF_cpu_hotadd` + online), which standard Qubes desktop/laptop hardware does not exercise.
- **Confidence:** `high` — directly proven from `set_nr_cpu_ids()`, `init_stubs()`, `cpu_add()`, `alloc_cpu_id()`, `assign_stub_page()`, and `cpu_smpboot_free()`.

---

## LEAD X44-0341-02 | xen/arch/x86/smpboot.c:988 | code-note: cpu_smpboot_free() dereferences NULL socket_cpumask[socket] on failed bringup of a parked or S3-suspended socket

- **Kind:** `code-note` (not security under the Qubes threat model; runtime trigger is dom0-only via `XSM_PRIV`).

### Call path
1. Phase 1 — emptying and freeing a non-BSP socket's cpumask while preserving `cpu_data[cpu].apicid != BAD_APICID`:
   - Dom0 calls `XENPF_cpu_offline` (`xen/arch/x86/platform_hypercall.c:756`), `XEN_SYSCTL_cpu_hotplug` `OFFLINE`/`SMT_DISABLE` (`xen/arch/x86/sysctl.c:131`), `XENPF_core_parking` (`xen/arch/x86/platform_hypercall.c:795`), or `XENPF_enter_acpi_sleep` S3 suspend (`:501` -> `acpi_enter_sleep()` -> `disable_nonboot_cpus()` at `xen/arch/x86/acpi/power.c:196`).
   - All paths call `cpu_down(cpu)` (`xen/common/cpu.c:110`) on the last online CPU of socket `S >= 1`:
     - `_take_cpu_down()` -> `__cpu_disable()` (`xen/arch/x86/smpboot.c:1295`) -> `remove_siblinginfo(cpu)` (`:1275-1280`): clears `cpu` from `socket_cpumask[S]`, making it empty.
     - `cpu_notifier_call_chain(cpu, CPU_DEAD, ...)` (`xen/common/cpu.c:138`) -> `cpu_smpboot_callback()` (`xen/arch/x86/smpboot.c:1152`) -> `cpu_smpboot_free(cpu, !park_offline_cpus)` (`:978`).
     - Line 988-992 frees `socket_cpumask[S]` and sets `socket_cpumask[S] = NULL`.
     - If `park_offline_cpus == true` (`remove == false`, default on Intel in `r44`/`r43` and all x86 CPUs in `4.23-unstable`) OR `system_state == SYS_STATE_suspend` (`:998`), `reset_cpuinfo(&c[cpu], false)` is skipped, leaving `c[cpu].apicid != BAD_APICID` and `cpu_to_socket(cpu) == S` while `socket_cpumask[S] == NULL`.
2. Phase 2 — failed bringup of any CPU from socket `S` before `smp_store_cpu_info()` repopulates `socket_cpumask[S]`:
   - Dom0 calls `XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug` `ONLINE`/`SMT_ENABLE`, `XENPF_core_parking`, or S3 resume (`enable_nonboot_cpus()` at `xen/arch/x86/acpi/power.c:308`) -> `cpu_up(cpu)` (`xen/common/cpu.c:151`).
   - Either:
     - (a) `cpu_smpboot_alloc(cpu)` fails (`xen/arch/x86/smpboot.c:1134`) and calls `cpu_smpboot_free(cpu, true)`; or
     - (b) `__cpu_up(cpu)` fails before `smp_store_cpu_info()` reaches line 115 — for example `do_boot_cpu()` SIPI failure/timeout before `start_secondary()` runs `initialize_cpu_data()`, OR during S3 resume (`system_state == SYS_STATE_resume`) `start_secondary()` skips `initialize_cpu_data()` (`:365`) and `smp_store_cpu_info()` returns `false` when `recheck_cpu_features(cpu)` fails (`:111`), jumping to `halt:` -> `play_dead()` -> `cpu_up()` `fail:` -> `CPU_UP_CANCELED` -> `cpu_smpboot_free(cpu, !park_offline_cpus)` (`:1152`).

### What goes wrong
`cpu_smpboot_free()` checks `c[cpu].apicid != BAD_APICID` to guard against an uninitialized `cpu_data[cpu]`, but assumes `socket_cpumask[socket]` must then be non-NULL:

```c
/* xen/arch/x86/smpboot.c:978-999 */
static void cpu_smpboot_free(unsigned int cpu, bool remove)
{
    unsigned int socket = cpu_to_socket(cpu);
    struct cpuinfo_x86 *c = cpu_data;

    /*
     * We may come here without the CPU having run through CPU identification.
     * In that case the socket number cannot be relied upon, but the respective
     * socket_cpumask[] slot also wouldn't have been set.
     */
    if ( c[cpu].apicid != BAD_APICID && cpumask_empty(socket_cpumask[socket]) )
    {
        xfree(socket_cpumask[socket]);
        socket_cpumask[socket] = NULL;
    }

    cpumask_clear_cpu(cpu, &cpu_sibling_setup_map);

    if ( remove )
    {
        if ( system_state != SYS_STATE_suspend )
            reset_cpuinfo(&c[cpu], false);
```

When `c[cpu].apicid != BAD_APICID` was retained across CPU parking (`remove == false`) or S3 suspend (`system_state == SYS_STATE_suspend`) while `socket_cpumask[socket]` was already freed and set to `NULL`, line 988 calls `cpumask_empty(NULL)` -> `bitmap_empty(((const cpumask_t *)NULL)->bits, nr_cpu_ids)` (`xen/include/xen/cpumask.h:189-192`), causing an immediate NULL pointer dereference and hypervisor crash.

By contrast, `psr_cpu_fini()` in `xen/arch/x86/psr.c:1657` explicitly guards the same call with `if ( socket_cpumask[socket] && cpumask_empty(socket_cpumask[socket]) )`.

### Preconditions (and Qubes defaults)
- Caller must be dom0 (`XSM_PRIV`; `CONFIG_XSM` is not set in Qubes `xen/.config`).
- Requires a multi-socket host (`nr_sockets >= 2`), because CPU 0 (BSP) on socket 0 cannot be offlined, so `socket_cpumask[0]` is never emptied.
- `park_offline_cpus` is true by default on Intel CPUs in `r44`/`r43` (`xen/arch/x86/cpu/common.c:435-436`, `opt_mce = true` default) and unconditionally true on all x86 CPUs in `4.23-unstable` (`b0597289eb`). On S3 suspend, `reset_cpuinfo()` is skipped regardless of `park_offline_cpus`.
- Requires all CPUs of a non-BSP socket to go offline, followed by a failed re-online attempt on that socket (e.g., `recheck_cpu_features()` mismatch after S3 resume, SIPI failure, or allocation failure in `cpu_smpboot_alloc()`).

### Duplicate search & other trees
- **Newest upstream (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Commits `8c15d3d187` and `cd0413bfac` added and fixed the `apicid` guard, but neither added a `socket_cpumask[socket]` NULL check. Still present and unfixed at `xen/arch/x86/smpboot.c:988` in HEAD `119f9b8f47` (where `b0597289eb` makes `remove = false` unconditional on `CPU_DEAD`/`CPU_UP_CANCELED`, extending the non-S3 trigger to AMD/Hygon as well).
- **`r43` (Xen 4.19.6-9):** Affected as well (`xen/arch/x86/smpboot.c:971` has `if ( c[cpu].apicid != boot_cpu_data.apicid && cpumask_empty(socket_cpumask[socket]) )` without a NULL check on `socket_cpumask[socket]`).
- **`xsa-history.tsv`:** Not covered by any historical XSA.
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `cpu_smpboot_free` or `socket_cpumask`.
- **Variants checked:** Checked all callers/readers of `socket_cpumask[]` across `r44/xen/` (`smpboot.c`, `psr.c`, `time.c`) and ran `xenidx.py similar r44:xen/arch/x86/smpboot.c:cpu_smpboot_free`. `psr_cpu_fini()` (`xen/arch/x86/psr.c:1657`) already checks `socket_cpumask[socket] &&`; `set_cpu_sibling_map()`, `remove_siblinginfo()`, and `time.c:2383` only execute after `smp_store_cpu_info()` has populated `socket_cpumask[socket]`.

### Ratings & confidence
- `defect: high` — deterministic ring-0 NULL pointer dereference in Xen (`#PF` -> host panic).
- `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`), requires a multi-socket machine and a failed CPU bringup after all CPUs on a non-BSP socket were parked or suspended.
- **Confidence:** `high` — every branch from `remove_siblinginfo()` -> `cpu_smpboot_free()` -> `cpumask_empty(NULL)` is directly verified in code.

---

## LEAD X44-0341-03 | xen/arch/x86/smpboot.c:1134 | code-note: cpu_smpboot_alloc() error path frees live stack, GDT, and IDT of a still-parked CPU

- **Kind:** `code-note` (not security under the Qubes threat model; runtime trigger is dom0-only via `XSM_PRIV`).

### Call path
1. CPU `cpu` (`cpu >= 1`) was brought online and then offlined while `park_offline_cpus == true` (Intel default in `r44`/`r43` — including HT siblings parked automatically at boot under Qubes's default `smt=off` — and all x86 CPUs in `4.23-unstable`):
   - `cpu_down(cpu)` -> `play_dead()` (`xen/arch/x86/domain.c:114-138`): CPU `cpu` enters `for ( ; ; ) dead_idle();`, executing on its allocated `stack_base[cpu]`, `per_cpu(gdt, cpu)`, and `per_cpu(idt, cpu)`.
   - `cpu_smpboot_callback(CPU_DEAD)` (`xen/arch/x86/smpboot.c:1152`) calls `cpu_smpboot_free(cpu, !park_offline_cpus)` -> `remove == false`, deliberately preserving `stack_base[cpu]`, `per_cpu(gdt, cpu)`, `per_cpu(idt, cpu)`, and per-CPU cpumasks because the parked CPU continues running on them (as documented at `smpboot.c:972-976`).
2. Dom0 later attempts to bring parked CPU `cpu` back online:
   - `do_platform_op(XENPF_cpu_online)` (`xen/arch/x86/platform_hypercall.c:734`), `do_sysctl(XEN_SYSCTL_cpu_hotplug, ONLINE|SMT_ENABLE)` (`xen/arch/x86/sysctl.c:125`), `XENPF_core_parking` (`xen/arch/x86/platform_hypercall.c:795`), or S3 resume (`enable_nonboot_cpus()`) -> `cpu_up(cpu)` (`xen/common/cpu.c:151`) -> `cpu_notifier_call_chain(cpu, CPU_UP_PREPARE, &nb, false)` (`:166`) -> `cpu_smpboot_callback()` (`xen/arch/x86/smpboot.c:1148`) -> `cpu_smpboot_alloc(cpu)` (`:1058`).
3. Inside `cpu_smpboot_alloc(cpu)`, `stack_base[cpu]`, `per_cpu(gdt, cpu)`, and `per_cpu(idt, cpu)` are already non-NULL and reused (`:1069`, `:1085`, `:1104`). A later step fails (e.g., `assign_stub_page(cpu)` at `:1111`, `setup_cpu_root_pgt(cpu)` at `:1114`, `secondary_socket_cpumask` allocation at `:1120`, or a cpumask allocation at `:1123-1127`), jumping to `out:` (`:1132`).

### What goes wrong
At `out:`, `cpu_smpboot_alloc()` unconditionally passes `remove = true` to `cpu_smpboot_free()`, ignoring `park_offline_cpus`:

```c
/* xen/arch/x86/smpboot.c:1132-1156 */
 out:
    if ( rc )
        cpu_smpboot_free(cpu, true);

    return rc;
}

static int cf_check cpu_smpboot_callback(
    struct notifier_block *nfb, unsigned long action, void *hcpu)
{
    unsigned int cpu = (unsigned long)hcpu;
    int rc = 0;

    switch ( action )
    {
    case CPU_UP_PREPARE:
        rc = cpu_smpboot_alloc(cpu);
        break;
    case CPU_UP_CANCELED:
    case CPU_DEAD:
        cpu_smpboot_free(cpu, !park_offline_cpus);
        break;
```

Because `cpu_smpboot_alloc()` runs during `CPU_UP_PREPARE`, INIT-SIPI-SIPI has not been sent to CPU `cpu`, and because `cpu_smpboot_alloc()` returns an error, `__cpu_up(cpu)` is never called. Yet `cpu_smpboot_free(cpu, true)` frees the parked CPU's live `per_cpu(gdt, cpu)` (`:1030`), `per_cpu(idt, cpu)` (`:1031`), `stack_base[cpu]` after `memguard_unguard_stack()` (`:1033-1037`), and per-CPU cpumasks (`:1001-1008`) back to the Xen heap while CPU `cpu` is still spinning in `play_dead()` -> `for ( ; ; ) dead_idle();` (`xen/arch/x86/domain.c:136-137`).

Any subsequent wakeup of that parked CPU — such as an NMI from `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1321-1329`), a broadcast `#MC`, a watchdog NMI, or a spurious `mwait`/`hlt` exit — causes the parked CPU to dereference its freed IDT/GDT and read/write its freed stack (including `get_cpu_info()` in `default_dead_idle()` and `processor_powers[smp_processor_id()]` in `acpi_dead_idle()` at `xen/arch/x86/acpi/cpu_idle.c:901`), resulting in a hypervisor use-after-free, potential OOB indexing via overwritten `info->processor_id`, or xenheap corruption/crash.

(As an additional related hazard in `cpu_smpboot_alloc()`, lines 1074 and 1108-1109 overwrite `info` on `stack_base[cpu]` and overwrite `per_cpu(idt, cpu)` with `bsp_idt` + `disable_each_ist()` before INIT is sent, which also clobbers the parked CPU's `trap_nop` NMI handler during `CPU_UP_PREPARE`.)

### Preconditions (and Qubes defaults)
- Caller must be dom0 (`XSM_PRIV`; `CONFIG_XSM` is not set in Qubes `xen/.config`).
- `park_offline_cpus == true`: **enabled by default** on Intel Qubes systems (`xen/arch/x86/cpu/common.c:435-436`, `opt_mce = true` default; unconditionally true on all x86 CPUs in `4.23-unstable` after `b0597289eb`), and Qubes boots with `smt=off` so HT siblings are parked from boot (`xen/arch/x86/setup.c:2150-2160`).
- Requires dom0 to attempt re-onlining a parked CPU (`XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug`, `XENPF_core_parking`, or S3 resume) AND hit an allocation failure in `cpu_smpboot_alloc()` (at `assign_stub_page`, `setup_cpu_root_pgt`, `secondary_socket_cpumask`, or cpumask allocation) under memory pressure.

### Duplicate search & other trees
- **Newest upstream (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Still present and unfixed at `xen/arch/x86/smpboot.c:1134`. Commit `b0597289eb` (`x86: always park offline CPUs`) updated line 1152 to `cpu_smpboot_free(cpu, false);` unconditionally, but missed line 1134 which still hardcodes `cpu_smpboot_free(cpu, true);`.
- **`r43` (Xen 4.19.6-9):** Affected as well (`xen/arch/x86/smpboot.c:1133` has `if ( rc ) cpu_smpboot_free(cpu, true);`).
- **`xsa-history.tsv`:** Not covered by any historical XSA.
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `cpu_smpboot_alloc`.
- **Variants checked:** Checked all `CPU_UP_PREPARE` / `CPU_UP_CANCELED` / `CPU_DEAD` / `CPU_REMOVE` handlers touching `park_offline_cpus` (`mce.c:721-727`, `x2apic.c:186-187`, `common/percpu.c:87-92`, `common/timer.c:671-676`). Only `smpboot.c:1134` calls its cleanup helper with `remove = true` on `CPU_UP_PREPARE` failure while ignoring `park_offline_cpus`.

### Ratings & confidence
- `defect: high` — clear hypervisor use-after-free of active CPU stack, GDT, and IDT pages while a physical CPU remains executing on them in `play_dead()`.
- `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`) and requires an allocation failure inside `cpu_smpboot_alloc()` during dom0 re-online of a parked CPU (unlikely during normal operation without severe xenheap exhaustion).
- **Confidence:** `high` — directly proven from `play_dead()`, `acpi_dead_idle()`, `set_cx_pminfo()`, `cpu_smpboot_free()`, and `cpu_smpboot_alloc()`.
