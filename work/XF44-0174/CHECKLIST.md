# Bug-Class Checklist — X44-0174 (`xen/include/xsm/xsm.h:1-775`)

Chunk scope: `xen/include/xsm/xsm.h` lines 1-775 in tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; Qubes `xen/.config` has `# CONFIG_XSM is not set` and `CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset on x86, with `CONFIG_MULTIBOOT` defined to `1` in `xen/arch/x86/include/asm/config.h:28`).

## a. Sizes, counts and indices from a guest
- Checked all parameter types across `struct xsm_ops` (`xen/include/xsm/xsm.h:53-190`), the `#ifdef CONFIG_XSM` inline wrappers (`xen/include/xsm/xsm.h:198-698`), the init stubs (`xen/include/xsm/xsm.h:728-770`), and the `XSM_MAGIC` (`:24-28`) and `XSM_MMU_UPDATE_*` (`:163-166`) macros.
- No function in `xen/include/xsm/xsm.h` performs arithmetic, buffer sizing, length checks, or array indexing.
- Checked caller-to-wrapper integer width conversions across all 87 hook wrappers: `do_console_io` (`xen/drivers/char/console.c:821,827`) passes `unsigned int cmd` to `int cmd` (`xsm.h:406`), and `do_xen_version` (`xen/common/kernel.c:566,568`) passes `int cmd` to `uint32_t op` (`xsm.h:668`); both wrappers are inside `#ifdef CONFIG_XSM` and not compiled under Qubes defaults (`xsm.h:751` routes to `dummy.h`), and the active `dummy.h` paths compare against small fixed constants.
- Checked `xsm_iomem_permission` (`xsm.h:467`), `xsm_iomem_mapping` (`xsm.h:473`), `xsm_ioport_permission` (`xsm.h:643`), and `xsm_ioport_mapping` (`xsm.h:649`): parameter widths (`uint64_t` for MFNs, `uint32_t` for I/O ports) match `struct xsm_ops` and callers wrap-check before invoking the hook.
- Leads: none.

## b. Guest-controlled array indices without speculation barriers
- Checked the entire file (`xen/include/xsm/xsm.h:1-775`) for array accesses and table lookups.
- The file contains no array indexing or branch-predicated table lookups; lines 198-698 only forward arguments through `alternative_call()` / `alternative_vcall()` to fixed function pointer slots in `xsm_ops`, and lines 728-770 return constant literals (`NULL`, `0`, `false`).
- Leads: none.

## c. Guest memory reads/writes, double fetches, and guest handle checks
- Checked every function in `xen/include/xsm/xsm.h` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `raw_copy_*`, or `guest_handle_okay`.
- Only two wrappers accept a guest handle parameter: `xsm_do_xsm_op` (`xsm.h:531-534`) and `xsm_do_compat_op` (`xsm.h:537-540`), both taking `XEN_GUEST_HANDLE_PARAM(void) op`. Neither wrapper dereferences or copies from `op`; both are compiled out when `CONFIG_XSM` is unset (`xen/include/xsm/xsm.h:192`), and the active `dummy.h` stubs return `-ENOSYS` without touching guest memory.
- Checked `xsm_multiboot_init` (`xsm.h:755-758`): ignores its `struct boot_info *bi` parameter and returns `0`.
- Leads: none.

## d. Locking, RCU, races, and teardown
- Checked `xen/include/xsm/xsm.h:1-775` for spinlocks, rwlocks, RCU calls, domain/vCPU pointer dereferences, and object lifetime management.
- No function in `xen/include/xsm/xsm.h` acquires or releases locks, enters or exits RCU critical sections, or dereferences `struct domain *` or `struct evtchn *` pointers.
- `xsm_multiboot_init` (`xsm.h:755-758`) executes single-threaded during early x86 boot (`xen/arch/x86/setup.c:1966`) before any domain or secondary CPU workload exists.
- Leads: none.

## e. Reference counts
- Checked `xen/include/xsm/xsm.h:1-775` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`/`rcu_unlock_domain`, and grant reference accounting.
- No function in `xen/include/xsm/xsm.h` acquires or drops any reference count.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all 92 functions in `xen/include/xsm/xsm.h:198-770`.
- Every wrapper in lines 198-698 is a single-statement `alternative_call()` / `alternative_vcall()` tail call with no local state mutation; lines 728-770 are single-statement constant returns (`NULL`, `0`, `false`). There are no multi-step mutations or error-handling branches in the file.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `xen/include/xsm/xsm.h:1-775` for loops, `hypercall_create_continuation()`, and `hypercall_preempt_check()`.
- The file contains zero loops and zero continuation logic.
- Leads: none.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic() paths
- Checked `xen/include/xsm/xsm.h:1-775` for `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, `domain_crash`, and `panic`.
- None of these macros appear anywhere in `xen/include/xsm/xsm.h`.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked `xen/include/xsm/xsm.h:1-775` for stack allocations or copies to guest memory.
- No function in `xen/include/xsm/xsm.h` allocates structs on the stack or copies data to a guest. `xsm_security_domaininfo` (`xsm.h:203-207`) only forwards `(d, info)` when `CONFIG_XSM` is enabled; with `CONFIG_XSM` unset it is excluded and `dummy.h` is a no-op while `getdomaininfo()` (`xen/common/domctl.c:54-94`) zeroes `*info`.
- Leads: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Checked `#ifdef CONFIG_COMPAT` (`xsm.h:134-136`, `536-541`), `#ifdef CONFIG_X86` (`xsm.h:157-178`, `591-661`), and `#ifdef CONFIG_ARGO` (`xsm.h:182-188`, `678-700`).
- `xsm_do_compat_op` (`xsm.h:537-540`) is inside `#ifdef CONFIG_XSM` and `#ifdef CONFIG_COMPAT`; with `CONFIG_XSM` unset it is excluded, and `compat_xsm_op()` (`xen/xsm/xsm_core.c:227-230`) calls the `dummy.h` stub returning `-ENOSYS`.
- Checked all `#if`/`#ifdef`/`#ifndef`/`#else`/`#endif` pairs in `xsm.h:15-775`: all directives are balanced, and every conditional member of `struct xsm_ops` matches its corresponding wrapper guard (`CONFIG_SYSCTL`, `CONFIG_HAS_PASSTHROUGH && CONFIG_HAS_PCI`, `CONFIG_COMPAT`, `CONFIG_VM_EVENT`, `CONFIG_MEM_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_X86`, `CONFIG_ARGO`).
- Noted minor non-security signature differences inside the disabled `#ifdef CONFIG_XSM` section: `xsm_map_domain_irq` (`xsm.h:433`) and `xsm_unmap_domain_irq` (`xsm.h:444`) take `void *data` while `struct xsm_ops` (`xsm.h:106,108`) takes `const void *data` (valid implicit const conversion in C), and `xsm_mem_sharing_op` (`xsm.h:597-601`) is guarded only by `CONFIG_X86` rather than `CONFIG_MEM_SHARING` (dead code when `CONFIG_XSM=n` and `CONFIG_MEM_SHARING=n`).
- Leads: none.

## k. XSM privilege checks for stub domains and driver domains
- Checked `enum xsm_default` (`xsm.h:34-42`), the `#else /* CONFIG_XSM */` inclusion of `<xsm/dummy.h>` (`xsm.h:749-751`), parity between `struct xsm_ops` (`xsm.h:53-190`), the 87 wrappers (`xsm.h:198-698`), and `xen/include/xsm/dummy.h`, and every x86/common callsite of all 87 `xsm_*` hooks across `r44`:
  - All 87 `struct xsm_ops` fields map 1-to-1 to wrappers in `xsm.h` and implementations in `dummy.h`.
  - Audited all `XSM_DM_PRIV` callsites reachable by a PV stub domain for its target HVM qube (`xen/arch/x86/hvm/dm.c:363`, `xen/arch/x86/domctl.c:624,662,712`, `xen/arch/x86/physdev.c:112,145`, `xen/common/domctl.c:441`, `xen/common/memory.c:1437`, `xen/common/mem_access.c:50`, `xen/common/sched/core.c:1988`): each passes `XSM_DM_PRIV` with the target domain `d` and pairs with resource capability checks (`iomem_access_permitted`, `irq_access_permitted`, `ioports_access_permitted`, `vm_event_check_ring`) where applicable.
  - Audited all `XSM_TARGET`, `XSM_XS_PRIV`, `XSM_OTHER`, `XSM_HOOK`, and `XSM_PRIV` callsites in `r44`: every callsite passes the expected `xsm_default_t` enforced at link time by `dummy.h`'s `XSM_ASSERT_ACTION` (`LINKER_BUG_ON`).
  - Checked `struct xsm_ops` against the warning comment (`xsm.h:45-51`): contains only function pointers (plus `#ifdef` guards and `XSM_MMU_UPDATE_*` preprocessor defines).
- Leads: none.

## l. Chunk XSA history (`XSA-295`, `XSA-492`, `XSA-499`)
- Checked all three XSAs listed in `xsa-history.tsv` for `xen/include/xsm/xsm.h`:
  - **XSA-295** (`cb8e0d28e8df`, Arm SILO mode default): `xsm_dt_init()` doc comment and prototype (`xsm.h:711-717`) and `silo_init()` (`xsm.h:740-747`) are present in `r44`. On x86 Qubes both `CONFIG_XSM` and `CONFIG_HAS_DEVICE_TREE_DISCOVERY` are unset.
  - **XSA-492** (`6bb83b1aa0`, `83f0e11ed1`, `b4a7c17146`, `3ba374d388`, `d9d2758622`, `eab54f074f`, domctl XSM hook consolidation and `.iomem_mapping` split): verified in `r44` that `struct xsm_ops.domctl` and `xsm_domctl()` take full `struct xen_domctl *op` (`xsm.h:60,231-235`); `{,de}assign_{,dt}device`, `shadow_control_op`, `scheduler_op`, and `vm_event_control` hooks are removed; and `.iomem_mapping` (`xsm.h:114,473`, `XSM_DM_PRIV` in `xen/common/domctl.c:441`) is separated from `.iomem_mapping_vpci` (`xsm.h:116,479`, `XSM_HOOK` in `xen/drivers/vpci/header.c:71`). Checked `xen/common/domctl.c:377-552` to confirm all pre-`xsm_domctl` sub-ops invoke their dedicated `xsm_*` hooks (only `XEN_VM_EVENT_GET_VERSION` intentionally omits XSM to return the API version).
  - **XSA-499** (`CVE-2026-62426`, `9f4aa6d00a`, `751e371c91`, `4b249cba4b`, `0501e1dc04`, `299de2aeda`, sysctl XSM hook consolidation): verified in `r44` that `struct xsm_ops.sysctl` and `xsm_sysctl()` take full `const struct xen_sysctl *op` (`xsm.h:61-63,237-242`) and that `.page_offline`, `.resource_{,un}plug_core`, `.readconsole`, and `.scheduler_op` hooks are completely removed from `xsm.h`, with `do_sysctl()` (`xen/common/sysctl.c:45`) calling `xsm_sysctl(XSM_PRIV, op)` before dispatching any sub-op.
- Leads: none.
