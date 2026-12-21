# Class Check — X44-0280

Class changes: **0** (no functions moved from `D0` to `G`).

Chunk `X44-0280` (`r44`, 191 lines, 7 functions) covers:
- `xen/arch/x86/include/asm/monitor.h:1-138` (6 functions)
- `xen/arch/x86/include/asm/vm_event.h:1-53` (1 function)

Every function was traced to all direct and transitive callers under Qubes OS defaults (`CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_VM_EVENT=y` via `xen/common/Kconfig:179-182`, `# CONFIG_XSM is not set` dummy policy in `xen/include/xsm/dummy.h`, `# CONFIG_MEM_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`, PVH AppVMs, PV64 Linux stub domains, PCI-passthrough driver domains).

## Function-by-function reachability

### `xen/arch/x86/include/asm/monitor.h`

1. `arch_monitor_allow_userspace` (lines 36-39, `built=yes`) — stays **D0**
   - Sole caller: `monitor_domctl()` (`xen/common/monitor.c:73`) <- `do_domctl()` `XEN_DOMCTL_monitor_op` (`xen/common/domctl.c:916`).
   - `do_domctl()` invokes `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:553` before acquiring `domctl_lock` and dispatching `XEN_DOMCTL_monitor_op`. Under dummy XSM (`xen/include/xsm/dummy.h:78-105, 151-175`), `XSM_PRIV` permits only `is_control_domain(current->domain)` (dom0). Neither HVM/PVH guests, PV64 stub domains (`XSM_DM_PRIV` only), nor driver domains can reach it. No toolstack/dom0 daemon in Qubes calls `xc_monitor_*` or forwards guest/xenstore data into `XEN_DOMCTL_monitor_op`.

2. `arch_monitor_domctl_op` (lines 42-72, `built=yes`) — stays **D0**
   - Sole caller: `monitor_domctl()` (`xen/common/monitor.c:58`) <- `do_domctl()` `XEN_DOMCTL_monitor_op` (`xen/common/domctl.c:916`), gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:553` (dom0 only). No untrusted domain or dom0-forwarded guest data reaches it.

3. `arch_monitor_get_capabilities` (lines 75-105, `built=yes`) — stays **D0**
   - Sole caller: `monitor_domctl()` (`xen/common/monitor.c:48, 53`) <- `do_domctl()` `XEN_DOMCTL_monitor_op` (`xen/common/domctl.c:916`), gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:553` (dom0 only). No untrusted domain or dom0-forwarded guest data reaches it.

4. `arch_monitor_init_domain` (lines 119-122, `built=no`) — stays **D0** (`not-built`)
   - Compiled out in the `#else` branch of `#ifdef CONFIG_HVM` (`monitor.h:111-126`) because Qubes `xen/.config:25` sets `CONFIG_HVM=y`. The built out-of-line implementation (`xen/arch/x86/monitor.c:25`) is called only from `vm_event_domctl()` (`xen/common/vm_event.c:702`, `XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE`) behind `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:553`). Note: the unauthenticated early bypass at `xen/common/domctl.c:514-522` applies strictly to `XEN_VM_EVENT_GET_VERSION`, which returns `VM_EVENT_INTERFACE_VERSION` at `xen/common/vm_event.c:599-603` without reaching monitor init.

5. `arch_monitor_cleanup_domain` (lines 124-124, `built=no`) — stays **D0** (`not-built`)
   - Compiled out in the `#else` branch of `#ifdef CONFIG_HVM` (`monitor.h:111-126`) because `CONFIG_HVM=y`. The built implementation (`xen/arch/x86/monitor.c:37`) is called only from `vm_event_domctl()` (`xen/common/vm_event.c:715`, `XEN_VM_EVENT_DISABLE`) behind `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:553`).

6. `monitored_msr` (lines 131-134, `built=no`) — stays **D0** (`not-built`)
   - Compiled out in the `#else` branch of `#ifdef CONFIG_VM_EVENT` (`monitor.h:128-135`) because `CONFIG_VM_EVENT` defaults to `X86` when `CONFIG_HVM=y` (`xen/common/Kconfig:179-182`), confirmed by `meta/r44/build/objects.tsv` building `common/monitor.o`, `common/vm_event.o`, `arch/x86/monitor.o`, and `arch/x86/vm_event.o`, and by `chunks/X44-0280.tsv` marking this stub `built=no`.

### `xen/arch/x86/include/asm/vm_event.h`

7. `vm_event_is_enabled` (lines 48-51, `built=yes`) — stays **D0** (verified against items a-l)
   - Execution path: inlined into 6 G-class HVM compile units (`meta/r44/build/dwarf-functions.tsv`: `xen/arch/x86/hvm/emulate.c`, `hvm.c`, `svm/intr.c`, `svm/svm.c`, `vmx/intr.c`, `vmx/vmx.c`) across 27 built call sites (plus unbuilt `xen/arch/x86/mm/mem_sharing.c:651`). HVM and PVH guests trigger execution of `vm_event_is_enabled(v)` directly on VM exits (CR0/CR3/CR4/XCR0 writes, WRMSR, CPUID, descriptor-table access, nested page faults, I/O exits, `#DB`/`#BP`, MTF single-step, interrupt assist, HVM resume).
   - Why it stays **D0**: the body is `return IS_ENABLED(CONFIG_VM_EVENT) && v->arch.vm_event != NULL;`. No guest-controlled data enters this function: `v` is the hypervisor's non-NULL `struct vcpu *` (`current` in every built caller), `IS_ENABLED(CONFIG_VM_EVENT)` is a compile-time constant (`true`), and `v->arch.vm_event` is initialized to `NULL` and can only be allocated by `vm_event_init_domain()` (`xen/arch/x86/vm_event.c:35`) <- `vm_event_enable()` (`xen/common/vm_event.c:76`) <- `vm_event_domctl()` <- `do_domctl()` behind `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:553`, dom0 only). Because Qubes never sets up a `vm_event` ring, `vm_event_is_enabled(v)` unconditionally returns `false` without reading any guest-controlled state. This matches the setup classification rule documented in `README.md`, `CHANGES.md`, and `scope.tsv`.
   - Full checklist check (items a-l of `XEN-FINDER.template.md` METHOD step 4):
     - (a) Sizes/counts/indices: none (single pointer NULL test).
     - (b) Speculative array indexing: none (no array access).
     - (c) Guest memory reads / double fetch: none (hypervisor `struct vcpu` read only).
     - (d) Locking/races/UAF: under Qubes defaults `v->arch.vm_event` is permanently `NULL`; even when dom0 uses `vm_event`, `vm_event_init_domain()` zeroes the allocation via `xzalloc` before storing `v->arch.vm_event` (store-ordered on x86 TSO), and `vm_event_cleanup_domain()` / `arch_vcpu_destroy()` free it only while the domain is paused (`vm_event_disable` under `domain_pause(d)` or domain teardown).
     - (e) Reference counts: none.
     - (f) Error paths: none (read-only predicate).
     - (g) Continuations/preemption: none.
     - (h) `ASSERT`/`BUG`/`domain_crash`/`panic`: none.
     - (i) Uninitialized copy to guest: none.
     - (j) 32-bit compat / PV vs HVM vs PVH / other vCPUs: called only on HVM/PVH paths (`CONFIG_HVM=y`), reads only the passed `const struct vcpu *v`.
     - (k) XSM: predicate only; mutating `v->arch.vm_event` requires `XSM_PRIV` (`xen/common/domctl.c:553`).
     - (l) XSA history: `xsa-history.tsv` lists no XSAs on `asm/vm_event.h`; `XSA-492` (`b4a7c17146f4`) on `common/vm_event.c` and `common/monitor.c` (folding `vm_event_control` into `xsm_domctl(XSM_PRIV)`) is present in `r44`.
