# Bug-Class Checklist — Chunk X44-0173 (`xen/include/xsm/dummy.h:1-786`)

Tree: `r44` (`xen/include/xsm/dummy.h`, 786 lines, 89 functions).
Qubes OS default build configuration verified in `/srv/lanes/xenwave/trees/r44/xen/.config`: `# CONFIG_XSM is not set` (so `xen/include/xsm/xsm.h:751` includes `xsm/dummy.h` with `XSM_INLINE always_inline`), `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`, `CONFIG_COMPAT=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `# CONFIG_VERBOSE_DEBUG is not set`, `# CONFIG_KEXEC is not set`, `# CONFIG_MEM_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_ARGO is not set`, `# CONFIG_LATE_HWDOM is not set`.

Reachability note check (`scope.tsv`): `class=G` and the note ("XSM hooks; with XSM off the dummy policy in dummy.h decides which domain may make each call") are accurate. Across the 89 functions, 10 are not built under Qubes `xen/.config` (disabled Kconfig options or compiler/coverage guards) and 8 built functions are boot-only, dom0/debug-keyhandler-only, dead-code, or disabled by Xen default runtime parameters (`opt_vpmu_enabled == 0`); the remaining 71 built functions are reached on guest-triggerable hypercall or emulation paths.

## a. Sizes, counts and indices from a guest
- Checked all 89 functions in `xen/include/xsm/dummy.h:1-786`: none perform arithmetic, allocations, buffer indexing, or size/count calculations on guest-supplied integers.
- Scalar guest-derived parameters (`op->cmd` in `xsm_domctl:155`, `cmd` in `xsm_console_io:264`, `mode`/`op` in `xsm_hvm_altp2mhvm_op:567,574`, `flags` in `xsm_mmu_update:648`, `op` in `xsm_pmu_op:698`, `op` in `xsm_xen_version:755`) are used only in `switch`/`==` comparisons with fail-closed `default:` branches (except `flags` in `xsm_mmu_update`, which is ignored — see class k).
- Other numeric parameters (`ssidref`, `flags`, `id2`, `machine_bdf`, `gsi`, `irq`, `pirq`, `s`, `e`, `start`, `end`, `allow`, `access`, `pte`) are unused by the dummy inline hooks.
- Leads produced: none.

## b. Speculative execution (`array_index_nospec` / `evaluate_nospec` / `block_speculation`)
- Checked `xsm_default_action` (`dummy.h:78-105`), `xsm_mmu_update` (`dummy.h:646-657`), `xsm_xen_version` (`dummy.h:752-777`), `xsm_console_io` (`dummy.h:257-268`), `xsm_pmu_op` (`dummy.h:694-708`), `xsm_hvm_altp2mhvm_op` (`dummy.h:562-580`), and `is_control_domain` (`xen/include/xen/sched.h:1164-1170`).
- `xsm_default_action` guards `XSM_TARGET` (`evaluate_nospec(src == target)` at line 85), `XSM_XS_PRIV` (`evaluate_nospec(is_xenstore_domain(src))` at line 90), `XSM_DM_PRIV` (`target && evaluate_nospec(src->target == target)` at line 94), and `XSM_PRIV` (`is_control_domain(src)` -> `evaluate_nospec(d->is_privileged)` at `sched.h:1169`). However, `case XSM_HOOK:` (`dummy.h:82-83`) returns `0` with no `block_speculation()`.
- In `xsm_mmu_update` (`dummy.h:652-655`), `if ( f != dom_io )` is not wrapped in `evaluate_nospec()`, but the immediately following `if ( evaluate_nospec(t) && !rc )` evaluates `evaluate_nospec(t)` (emitting `lfence` on both true and false paths in `arch/x86/include/asm/nospec.h:27-33`) before returning `rc`.
- In `xsm_hvm_altp2mhvm_op` (`dummy.h:567-579`), every non-`-EPERM` arm calls `xsm_default_action(XSM_TARGET or XSM_DM_PRIV, ...)`, which always executes `evaluate_nospec()`.
- In `xsm_xen_version` (`dummy.h:752-777`), lines 757-762 (`XENVER_version`, `XENVER_platform_parameters`, `XENVER_get_features`) call `block_speculation()` (added in commit `994f6478a48a`), whereas lines 763-773 (`XENVER_extraversion`, `XENVER_extraversion2`, `XENVER_compile_info`, `XENVER_capabilities`, `XENVER_capabilities2`, `XENVER_changeset`, `XENVER_changeset2`, `XENVER_pagesize`, `XENVER_guest_handle`) return `xsm_default_action(XSM_HOOK, current->domain, NULL)` without `block_speculation()`. When inlined into `do_xen_version()` (`xen/common/kernel.c:568`), a guest-trainable branch (`XSM_HOOK` bitmask) can speculatively set `deny = false` without an `lfence` before `switch (cmd)` accesses `saved_cmdline` (`XENVER_commandline`) or `xen_build_id` (`XENVER_build_id`). The same conditional-`XSM_HOOK` omission exists in `xsm_console_io` (`dummy.h:261-262`, where `d->is_console` is never true on x86) and `xsm_pmu_op` (`dummy.h:700-704`, gated off by `opt_vpmu_enabled == 0` under Qubes defaults).
- Leads produced: `X44-0173-02`.

## c. Guest memory accesses (double fetch, unchecked handles, `copy_*_guest`)
- Checked all 89 functions in `xen/include/xsm/dummy.h:1-786`: none dereference guest handles or call `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`.
- The only functions accepting guest handles are `xsm_do_xsm_op` (`dummy.h:432-435`) and `xsm_do_compat_op` (`dummy.h:438-441`), both of which ignore the handle and return `-ENOSYS`.
- `xsm_domctl` (`dummy.h:151-175`) reads `op->cmd` from a Xen stack copy (`curop` in `common/domctl.c:319`, `op` in `arch/x86/mm/paging.c:731`).
- Leads produced: none.

## d. Locking, RCU, races with vCPU/domain teardown, use-after-free
- Checked all pointer dereferences in `dummy.h`: `current->domain` (`d->is_privileged`, `d->domain_id`, `d->is_console`, `src->target`, `is_xenstore_domain(src)`) and `op->cmd` (`xsm_domctl:155`).
- In `xsm_default_action` (`dummy.h:94`), `src->target` is set once via `cmpxchgptr(&d->target, NULL, e)` in `XEN_DOMCTL_set_target` (`common/domctl.c:506`), holds a domain reference until `_domain_destroy`, and is compared only as a pointer against RCU-locked `target` (after checking `target != NULL`).
- All domain pointers passed as `target`/`d`/`f`/`t` by callers (`do_domctl`, `do_memory_op`, `do_event_channel_op`, `do_grant_table_op`, `do_hvm_op`, `do_physdev_op`, `do_mmu_update`, `do_mmuext_op`, `do_update_va_mapping_otherdomain`, `dm_op`) are held under `rcu_lock_domain*` / `get_pg_owner` / `current->domain` across the hook call.
- `xsm_set_system_active` (`dummy.h:107-122`) clears `d->is_privileged` on `DOMID_IDLE` once during single-threaded boot (`arch/x86/setup.c:838`) before dom0 is unpaused.
- Leads produced: none.

## e. Reference counts
- Checked all 89 functions in `xen/include/xsm/dummy.h:1-786`: no hook acquires or releases page, domain, RCU, or grant references.
- Verified caller error paths after non-zero hook returns in `do_domctl`, `grant_table.c`, `memory.c`, `event_channel.c`, `hvm.c`, `physdev.c`, `mm.c`, `p2m.c`, `dm.c`, `mem_access.c` while tracing callers; no reference-count handling lives in `dummy.h`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all 89 functions in `xen/include/xsm/dummy.h:1-786`: only `xsm_set_system_active` (`dummy.h:119`) mutates state (`d->is_privileged = false`), and only after its `d->domain_id != DOMID_IDLE` check at line 113 succeeds. All other 88 functions are pure read-only access checks or empty stubs.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all 89 functions in `xen/include/xsm/dummy.h:1-786`: none contain loops, recursion, or hypercall continuation creation; every function runs in O(1) constant time.
- Leads produced: none.

## h. Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every macro/assertion in `dummy.h`:
  - `LINKER_BUG_ON(x)` (`dummy.h:31, 74, 102`): compile/link-time invariant enforcing that caller-passed `xsm_default_t` matches `XSM_ASSERT_ACTION(...)` and is a valid enum value; references to `__xsm_action_mismatch_detected()` are eliminated by constant propagation in the release build.
  - `__xsm_action_mismatch_detected` (`dummy.h:40-43`): `ASSERT_UNREACHABLE()`, not compiled under Qubes GCC non-coverage build.
  - `xsm_set_system_active` (`dummy.h:111`): `ASSERT(d->is_privileged)` paired with a runtime `d->domain_id != DOMID_IDLE` check returning `-EPERM` (line 113); boot-only (`setup.c:838`).
  - `xsm_domctl` (`dummy.h:157-170`): `ASSERT_UNREACHABLE(); return -EILSEQ;` for the 12 `XEN_DOMCTL_*` commands that have dedicated XSM hooks (`bind_pt_irq`, `getdomaininfo`, `get_device_group`, `get_domain_state`, `gsi_permission`, `iomem_permission`, `ioport_mapping`, `ioport_permission`, `irq_permission`, `memory_mapping`, `set_target`, `unbind_pt_irq`). Verified against `common/domctl.c:377-548`, `arch/x86/domctl.c:334` (`getpageframeinfo3`), and `arch/x86/mm/paging.c:739,746` (`shadow_op` only): none of the 12 commands can reach `xsm_domctl()` from any guest, and even in release builds the fallback returns `-EILSEQ`.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked all 89 functions in `xen/include/xsm/dummy.h:1-786`: none copy data to guest memory.
- Verified `xsm_security_domaininfo` (`dummy.h:124-128`), the only hook receiving an output struct (`struct xen_domctl_getdomaininfo *info`): its caller `getdomaininfo()` zeroes `info` via `memset(info, 0, sizeof(*info))` at `common/domctl.c:60` before calling `xsm_security_domaininfo()`.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH path differences; other vCPUs' state
- Checked `CONFIG_COMPAT=y` paths in `dwarf-functions.tsv` and callers:
  - `xsm_do_compat_op` (`dummy.h:438-441`, called by `compat_xsm_op` in `xen/xsm/xsm_core.c:229`) returns `-ENOSYS`.
  - `arch/x86/x86_64/platform_hypercall.c` (`compat_platform_op`) and `arch/x86/x86_64/physdev.c` (`compat_physdev_op`) inline the same `xsm_platform_op`, `xsm_apic`, `xsm_resource_setup_pci`, `xsm_resource_setup_gsi`, `xsm_resource_setup_misc` hooks as the native 64-bit paths.
  - `compat_dm_op` (`arch/x86/hvm/dm.c:657`) calls `dm_op` -> `xsm_dm_op(XSM_DM_PRIV, d)`.
  - `do_xen_version` (`common/kernel.c:566`) serves PV64, HVM32, HVM64, and PVH guests through the same `xsm_xen_version(XSM_OTHER, cmd)` hook.
- Checked PV vs HVM/PVH differences: `do_mmu_update` (`hypercall-defs.c:232`) is exposed to PV64 domains (which in Qubes OS defaults includes every HVM qube's PV64 Linux stub domain), directly exposing the `xsm_mmu_update` `dom_io` bypass in class k (`X44-0173-01`).
- No hook reads or modifies other vCPUs' state.
- Leads produced: none new beyond `X44-0173-01` and `X44-0173-02`.

## k. XSM checks (privileged operations reachable by stub domains or driver domains)
- Audited all 89 hooks in `dummy.h` and every active call site across the `r44` tree, paying particular attention to `XSM_HOOK`, `XSM_TARGET`, `XSM_DM_PRIV`, `XSM_XS_PRIV`, and `XSM_OTHER` hooks:
  - Verified `xsm_default_action` (`dummy.h:78-105`) lattice ordering: `XSM_HOOK` -> always 0; `XSM_TARGET` -> self, DM-for-target, control (explicitly guarding `XSM_XS_PRIV` with `action == XSM_XS_PRIV` at line 89 so xenstore domains do not gain `XSM_TARGET`); `XSM_XS_PRIV` -> xenstore, DM-for-target, control; `XSM_DM_PRIV` -> `target && src->target == target`, control; `XSM_PRIV` -> control only.
  - Verified all `XSM_PRIV` hooks (`xsm_set_target`, `xsm_domctl`, `xsm_sysctl`, `xsm_kexec`, `xsm_claim_pages`, `xsm_get_pod_target`, `xsm_set_pod_target`, `xsm_get_device_group`, `xsm_resource_plug_pci`, `xsm_resource_unplug_pci`, `xsm_resource_setup_pci`, `xsm_resource_setup_gsi`, `xsm_resource_setup_misc`, `xsm_hypfs_op`, `xsm_irq_permission`, `xsm_iomem_permission`, `xsm_hvm_param_altp2mhvm`, `xsm_platform_op`, `xsm_do_mca`, `xsm_apic`, `xsm_machine_memory_map`, `xsm_ioport_permission`): reject all HVM/PVH guests, driver domains (`sys-net`, `sys-usb`), and PV64 stub domains.
  - Verified all `XSM_DM_PRIV` hooks (`xsm_schedop_shutdown`, `xsm_map_domain_pirq`, `xsm_unmap_domain_pirq`, `xsm_bind_pt_irq`, `xsm_unbind_pt_irq`, `xsm_iomem_mapping`, `xsm_mem_access`, `xsm_ioport_mapping`, `xsm_dm_op`, `xsm_domain_resource_map`): restrict stub domains to their own target HVM (`src->target == target`) and reject guests/driver domains; verified that hardware resource hooks (`map_domain_pirq`, `bind_pt_irq`, `unbind_pt_irq`, `iomem_mapping`, `ioport_mapping`) also enforce caller `irq_access_permitted`/`iomem_access_permitted`/`ioports_access_permitted` in their callers.
  - Verified all `XSM_HOOK` hooks (`xsm_domain_create`, `xsm_grant_mapref`, `xsm_grant_unmapref`, `xsm_grant_transfer`, `xsm_grant_copy`, `xsm_memory_pin_page`, `xsm_evtchn_interdomain`, `xsm_evtchn_send`, `xsm_map_domain_irq`, `xsm_unmap_domain_irq`, `xsm_iomem_mapping_vpci`, `xsm_pci_config_permission`): each is backed by either an upstream `XSM_PRIV`/`XSM_DM_PRIV`/`XSM_TARGET` check, `is_hardware_domain()`, `iomem_access_permitted()`/`irq_access_permitted()`, or peer-published grant/unbound-evtchn authorization.
  - **Defect found in `xsm_mmu_update` (`dummy.h:646-657`)**: line 652 skips `xsm_default_action(action, d, f)` whenever `f == dom_io` without inspecting `flags` (specifically `XSM_MMU_MACHPHYS_UPDATE`). While `MMU_NORMAL_PT_UPDATE` relies on `get_page_from_l1e()` (`arch/x86/mm.c:882-909`) to enforce `iomem_access_permitted()`, `MMU_MACHPHYS_UPDATE` (`arch/x86/mm.c:4217-4255`) passes `t = NULL` and performs no `iomem_access_permitted()` or `pg_owner == dom_io` check, then calls `get_page_from_mfn(mfn, dom_io)` and `set_gpfn_from_mfn(mfn_x(mfn), gpfn)`. Any unprivileged PV64 domain (including every default Qubes PV64 stub domain with zero `iomem` permissions) can overwrite global host M2P entries (`machine_to_phys_mapping[mfn]`) for all `dom_io`-owned pages (low 1 MiB MFNs `0..255` and all E820 non-RAM/non-UNUSABLE holes `< max_page`).
- Leads produced: `X44-0173-01`.

## l. Chunk's own XSA history
- Checked all three XSAs in `xsa-history.tsv` touching `xen/include/xsm/dummy.h`:
  - **XSA-237** (`db72faf69c94`): changed `xsm_map_domain_pirq` (`dummy.h:449-454`) and `xsm_unmap_domain_pirq` (`dummy.h:463-468`) from `XSM_TARGET` to `XSM_DM_PRIV` so an HVM guest could not specify its own domid to enter DM/PV-only pIRQ paths. Re-checked the fixed sites (`dummy.h:449-468`, `arch/x86/physdev.c:100-165`) and every remaining `XSM_TARGET` hook in `dummy.h` (`grant_setup`, `grant_query_size`, `memory_exchange`, `memory_adjust_reservation`, `memory_stat_reservation`, `evtchn_unbound`, `evtchn_status`, `evtchn_reset`, `get_vnumainfo`, `add_to_physmap`, `remove_from_physmap`, `map_gmfn_foreign`, `hvm_param`, `domain_memory_map`, `mmu_update`, `mmuext_op`, `update_va_mapping`, `priv_mapping`): the XSA-237 fix is complete, and none of the other `XSM_TARGET` hooks permit self-domid confusion except `xsm_mmu_update`'s `f != dom_io` exemption (`X44-0173-01`), which is a distinct `DOMID_IO` bypass.
  - **XSA-492** (`4a93d1fb4f7f`): tightened `xsm_set_target` (`dummy.h:144-149`) from `XSM_HOOK` to `XSM_PRIV` and added `XEN_DOMCTL_set_target` to the `ASSERT_UNREACHABLE()` guard switch in `xsm_domctl` (`dummy.h:167`). Re-checked all 12 pre-`xsm_domctl` subops in `common/domctl.c:377-548` against `dummy.h:157-168`: all 12 dedicated-hook subops are listed and handled before `domctl.c:550`, and `XEN_DOMCTL_set_target` enforces `XSM_PRIV` with `target=NULL`.
  - **XSA-499** (`299de2aedabe`): removed the `xsm_page_offline` (`XSM_HOOK`) stub so `XEN_SYSCTL_page_offline_op` is checked uniformly at `xsm_sysctl(XSM_PRIV, op)` (`dummy.h:177-182`, `common/sysctl.c:45`). Verified `xsm_sysctl` enforces `XSM_PRIV` unconditionally and no residual `XSM_HOOK` sysctl sub-hooks remain in `dummy.h`.
- Leads produced: none directly from XSA-237/492/499 regressions (`X44-0173-01` and `X44-0173-02` arise from commits `07344c0f33be` and `994f6478a48a` respectively).
