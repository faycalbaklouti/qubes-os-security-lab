# Findings — Chunk X44-0173 (`xen/include/xsm/dummy.h:1-786`)

## LEAD X44-0173-01 | xen/include/xsm/dummy.h:652 | `xsm_mmu_update()` skips `XSM_TARGET` unconditionally when `f == dom_io`, allowing any PV64 stub domain to overwrite global host M2P entries via `MMU_MACHPHYS_UPDATE`

### Path from the attacker to the line
1. Compromised PV64 stub domain (running QEMU for any HVM qube, such as `sys-net-dm` or `sys-usb-dm`) issues `__HYPERVISOR_mmu_update(ureqs, count, pdone, foreigndom)` (`xen/include/hypercall-defs.c:232`, PV64 entry `do:1`).
2. `do_mmu_update()` (`xen/arch/x86/mm.c:3986`) sets `pt_owner = d` when `foreigndom >> 16 == 0` (`mm.c:3998, 4037`), then resolves `pg_owner = get_pg_owner((uint16_t)foreigndom)` (`mm.c:4052`).
3. Passing `foreigndom = DOMID_IO` (`0x7ff1U`) hits `case DOMID_IO:` in `get_pg_owner()` (`xen/common/page_alloc.c:2928-2929`), which returns `rcu_lock_domain(dom_io)` to any caller.
4. For a request with `cmd = req.ptr & 7 == MMU_MACHPHYS_UPDATE` (`mm.c:4072, 4217`), `do_mmu_update()` checks `d != pt_owner` (`mm.c:4218`, false since `pt_owner == d`) and `paging_mode_translate(pg_owner)` (`mm.c:4224`, false since `dom_io` is a non-translated system domain with paging mode 0).
5. `do_mmu_update()` sets `xsm_needed |= XSM_MMU_MACHPHYS_UPDATE` and invokes `xsm_mmu_update(XSM_TARGET, d, NULL, pg_owner, xsm_needed)` (`mm.c:4233-4236`), which under `# CONFIG_XSM is not set` inlines `xsm_mmu_update()` at `xen/include/xsm/dummy.h:646-657`.
6. Because `xsm_mmu_update()` returns `0`, `do_mmu_update()` calls `get_page_from_mfn(mfn, dom_io)` (`mm.c:4242`) and `set_gpfn_from_mfn(mfn_x(mfn), gpfn)` (`mm.c:4251`), writing directly to `machine_to_phys_mapping[mfn]` (`xen/arch/x86/x86_64/mm.c:1363`).

### What the attacker controls and what goes wrong
The attacker controls `foreigndom` (`DOMID_IO`), `req.ptr` (yielding arbitrary `mfn = maddr_to_mfn(req.ptr)` with low 3 bits `MMU_MACHPHYS_UPDATE`), and `req.val` (arbitrary 64-bit `gpfn`).

Quoted code (`xen/include/xsm/dummy.h:646-657`):
```c
static XSM_INLINE int cf_check xsm_mmu_update(
    XSM_DEFAULT_ARG struct domain *d, struct domain *t, struct domain *f,
    uint32_t flags)
{
    int rc = 0;
    XSM_ASSERT_ACTION(XSM_TARGET);
    if ( f != dom_io )
        rc = xsm_default_action(action, d, f);
    if ( evaluate_nospec(t) && !rc )
        rc = xsm_default_action(action, d, t);
    return rc;
}
```

Quoted caller (`xen/arch/x86/mm.c:4217-4255`):
```c
        case MMU_MACHPHYS_UPDATE:
            if ( unlikely(d != pt_owner) )
            {
                rc = -EPERM;
                break;
            }

            if ( unlikely(paging_mode_translate(pg_owner)) )
            {
                rc = -EINVAL;
                break;
            }

            mfn = maddr_to_mfn(req.ptr);
            gpfn = req.val;

            xsm_needed |= XSM_MMU_MACHPHYS_UPDATE;
            if ( xsm_needed != xsm_checked )
            {
                rc = xsm_mmu_update(XSM_TARGET, d, NULL, pg_owner, xsm_needed);
                if ( rc )
                    break;
                xsm_checked = xsm_needed;
            }

            page = get_page_from_mfn(mfn, pg_owner);
            if ( unlikely(!page) )
            {
                gdprintk(XENLOG_WARNING,
                         "Could not get page for mach->phys update\n");
                rc = -EINVAL;
                break;
            }

            set_gpfn_from_mfn(mfn_x(mfn), gpfn);
            paging_mark_pfn_dirty(pg_owner, _pfn(gpfn));

            put_page(page);
            break;
```

What goes wrong:
- `xsm_mmu_update()` skips `xsm_default_action(XSM_TARGET, d, f)` whenever `f == dom_io`, ignoring `flags` (introduced in commit `07344c0f33be` under the assumption that `iomem_access_permitted()` is always checked separately, which is true for `MMU_NORMAL_PT_UPDATE` -> `get_page_from_l1e()` at `mm.c:882-909`, but false for `MMU_MACHPHYS_UPDATE`).
- Because `t` is `NULL` on the `MMU_MACHPHYS_UPDATE` call site, `evaluate_nospec(t)` is false and `xsm_mmu_update()` returns `0` for any unprivileged PV64 domain with zero `iomem` permissions.
- Every low-1 MiB frame (`mfn` `0..255`, `mm.c:294-295`) and every E820 non-RAM, non-UNUSABLE frame below `max_page` (`mm.c:301-335`) is assigned to `dom_io` with `PGC_allocated | 1` by `assign_io_page()` (`mm.c:265-275`). Thus `get_page_from_mfn(mfn, dom_io)` (`arch/x86/include/asm/mm.h:412-424`, `mm.c:2539-2580`) succeeds and `set_gpfn_from_mfn(mfn_x(mfn), gpfn)` overwrites the global host M2P table entry `machine_to_phys_mapping[mfn]` (initialized to `INVALID_M2P_ENTRY` at boot) with the attacker's arbitrary 64-bit `gpfn`.

Consequences:
- **Unauthorized global host M2P table corruption (`shown`):** Any unprivileged PV64 domain with no IOMEM privileges can overwrite `machine_to_phys_mapping[mfn]` for all `dom_io`-owned MFNs (low 1 MiB and E820 non-RAM holes below `max_page`) with arbitrary 64-bit values.
- **Unauthorized cross-qube shared read/write memory channel between isolated PV64 stub domains (`shown` for Xen RO M2P mapping + unprivileged write; `inferred` for guest-kernel read):** Xen maps `machine_to_phys_mapping` read-only at `RO_MPT_VIRT_START` into every PV64 domain that does not set `VMASST_TYPE_m2p_strict` (`xen/arch/x86/mm.c:3366`, `xen/arch/x86/domain.c:1530`). Two isolated HVM qubes' PV64 stub domains can read and write arbitrary 64-bit values through `dom_io` M2P entries without any grant, event channel, or qrexec policy.
- **Corruption of dom0's M2P view of low-1 MiB / ACPI / MMIO pages (`inferred`):** A PV64 dom0 kernel reading `RO_MPT_VIRT_START` expects `INVALID_M2P_ENTRY` for `dom_io` pages; replacing those entries with arbitrary values can confuse dom0 `mfn_to_pfn()` lookups on low-1 MiB or MMIO MFNs. (Not established whether dom0 in Qubes 4.3/4.4 PVH vs PV64 is affected for a specific driver path.)

### Preconditions under Qubes defaults
- Domain type: Any PV64 domain. Under Qubes OS defaults, every HVM qube (including `sys-net`, `sys-usb`, and any HVM AppVM) runs a PV64 Linux stub domain (`tools/libs/light/libxl_dm.c:2070, 2082`, `qubes-core-admin/templates/libvirt/xen.xml:195-202`). No `iomem` permission or PCI passthrough to the stub domain is needed.
- Config / XSM: `# CONFIG_XSM is not set` (`qubes-vmm-xen/config:83`, `trees/r44/xen/.config`) and `CONFIG_PV=y` (both Qubes defaults).
- Could not establish from source alone: exact impact on Qubes dom0 kernel paths (dom0 runs PV64 on Qubes 4.3/4.4, and whether a specific dom0 driver reads M2P for a `dom_io` MFN during normal operation was not audited here).

### Decisive observation for a lab test
From a default unprivileged PV64 stub domain (no `iomem` permissions), issue `__HYPERVISOR_mmu_update` with `foreigndom = DOMID_IO` (`0x7ff1`), `req.ptr = (mfn << 12) | MMU_MACHPHYS_UPDATE` for a `dom_io` frame such as `mfn = 0x10`, and `req.val = <non-INVALID_M2P_ENTRY sentinel>`. Observe that the hypercall returns `0` (instead of `-EPERM`/`-EINVAL`) and that reading `machine_to_phys_mapping[0x10]` via `RO_MPT_VIRT_START` from another isolated PV64 stub domain (or dom0) returns that sentinel value rather than `INVALID_M2P_ENTRY` (`~0UL`).

### Duplicate search
- Newest upstream Xen tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Not fixed.** `xen/include/xsm/dummy.h:675-686` and `xen/arch/x86/mm.c:4240-4278` are identical. `git log -L 675,686:xen/include/xsm/dummy.h` shows the unconditional `if ( f != dom_io )` was introduced in commit `07344c0f33` (`fix DOMID_IO mapping permission checks (try 2)`, 2013-09-26) and unchanged functionally since.
- `xsa-history.tsv`: `xen/include/xsm/dummy.h` lists `XSA-237, XSA-492, XSA-499` — none address `xsm_mmu_update` or `dom_io`.
- Tracker grep (`/srv/qubes-lab/tracker`): **Already identified by sibling chunk `XF44-0113` (`xen/arch/x86/mm.c`)** as `LEAD X44-0113-04 | xen/arch/x86/mm.c:4236` (`work/XF44-0113/FINDINGS.md:237-360`). Not yet submitted upstream (`docs/submissions.md` / upstream git). Recorded here because the root-cause bypass lives in this chunk (`xen/include/xsm/dummy.h:652`) and both sites are paired.

### Comparison with r43
`trees/r43/xen/include/xsm/dummy.h:651-662` has the exact same `xsm_mmu_update()` code (`if ( f != dom_io )` with no check on `flags`).

### Variants
- `xenidx.py similar r44:xen/include/xsm/dummy.h:xsm_mmu_update -k 15`: checked `xsm_mmuext_op` (`dummy.h:659-664`), `xsm_update_va_mapping` (`dummy.h:666-671`), `xsm_priv_mapping` (`dummy.h:673-678`), `xsm_mem_access`, `xsm_dm_op`, `xsm_memory_exchange`, `xsm_domain_memory_map`, `xsm_memory_adjust_reservation`, `xsm_add_to_physmap`, `xsm_claim_pages`, `xsm_domctl`. None of these exempt `dom_io`; `xsm_mmu_update` is the sole hook in `dummy.h` that skips `xsm_default_action()` for `dom_io`.
- `xenidx.py query --tree r44 "skip XSM default action check for dom_io foreign domain" -k 15`: checked `xsm_domctl`, `do_domctl` (`common/domctl.c:335-345` assigns `d = dom_io` for `assign_device`/`deassign_device`, which then hits `xsm_domctl(XSM_PRIV, dom_io, op)` at `domctl.c:550` and rejects non-control domains), `arch_do_domctl`, `iommu_do_domctl`, `do_paging_domctl_cont`, `xsm_unmap_domain_irq`, `xsm_unmap_domain_pirq`. No other `dom_io` XSM bypass found.

### Optional features, modes, and parameters
- `CONFIG_XSM`: Qubes default **disabled** (`# CONFIG_XSM is not set` in `qubes-vmm-xen/config:83`, `xen.spec.in:25-26`, and `trees/r44/xen/.config`). Guest cannot change it.
- `CONFIG_PV`: Qubes default **enabled** (`CONFIG_PV=y` in `trees/r44/xen/.config`). Guest cannot change it.
- PV64 Linux stub domain for HVM qubes: Qubes default **enabled** (`qubes-core-admin/templates/libvirt/xen.xml:195-202` defaults `linux-stubdom` to `True`, and `tools/libs/light/libxl_dm.c:2070, 2082` creates stub domains as `LIBXL_DOMAIN_TYPE_PV` 64-bit). Guest cannot change its stub domain type.
- `VMASST_TYPE_m2p_strict` (relevant only for reading `RO_MPT_VIRT_START` in the cross-stubdom channel): default **clear** at PV domain creation; a PV64 guest controls its own `vm_assist` flags via `HYPERVISOR_vm_assist`.

### Ratings
- `defect: high` — Clear, unfixed access-control omission in `xen/include/xsm/dummy.h:652` (affecting `r43`, `r44`, and upstream Xen `119f9b8f47`) that unconditionally bypasses `XSM_TARGET` for `f == dom_io` even on `MMU_MACHPHYS_UPDATE` where no `iomem_access_permitted()` check exists.
- `trigger under Qubes defaults: high` — Every HVM qube in Qubes OS runs a default PV64 stub domain with `CONFIG_XSM` disabled, so any compromised stub domain can trigger it directly with a single `HYPERVISOR_mmu_update` call and no special options.

---

## LEAD X44-0173-02 | xen/include/xsm/dummy.h:763 | `xsm_xen_version()` (and sibling `XSM_OTHER` hooks) omit `block_speculation()` on conditional `XSM_HOOK` returns, leaving an un-fenced Spectre-v1 branch past `deny` in `do_xen_version()`

### Path from the attacker to the line
1. Any unprivileged HVM, PVH, PV64 stub domain, or driver domain invokes `__HYPERVISOR_xen_version(cmd, arg)` (`xen/include/hypercall-defs.c:249`, enabled for all guest types).
2. `do_xen_version()` (`xen/common/kernel.c:566`) calls `bool deny = xsm_xen_version(XSM_OTHER, cmd)` (`kernel.c:568`), which under `# CONFIG_XSM is not set` inlines `xsm_xen_version()` at `xen/include/xsm/dummy.h:752-777`.
3. `xsm_xen_version()` switches on the guest-controlled `op = (uint32_t)cmd` (`dummy.h:755`).
4. For `XENVER_extraversion`, `XENVER_extraversion2`, `XENVER_compile_info`, `XENVER_capabilities`, `XENVER_capabilities2`, `XENVER_changeset`, `XENVER_changeset2`, `XENVER_pagesize`, and `XENVER_guest_handle` (`dummy.h:763-773`), it returns `xsm_default_action(XSM_HOOK, current->domain, NULL)`, which evaluates to `return 0;` (`dummy.h:82-83`) with no `block_speculation()` or `evaluate_nospec()`.
5. Back in `do_xen_version()` (`kernel.c:570-756`), `switch (cmd)` uses `deny` to gate access to `saved_cmdline` (`XENVER_commandline` at `kernel.c:736-746`, `XENVER_commandline2` via `xenver_varbuf_op()` at `kernel.c:531-563, 752-755`) and `xen_build_id` (`XENVER_build_id` at `kernel.c:516-521, 748-755`).

### What the attacker controls and what goes wrong
The attacker controls `cmd` (`op`) and `arg`.

Quoted code (`xen/include/xsm/dummy.h:78-84, 752-777`):
```c
static always_inline int xsm_default_action(
    xsm_default_t action, struct domain *src, struct domain *target)
{
    switch ( action ) {
    case XSM_HOOK:
        return 0;
```
```c
static XSM_INLINE int cf_check xsm_xen_version(XSM_DEFAULT_ARG uint32_t op)
{
    XSM_ASSERT_ACTION(XSM_OTHER);
    switch ( op )
    {
    case XENVER_version:
    case XENVER_platform_parameters:
    case XENVER_get_features:
        /* These sub-ops ignore the permission checks and return data. */
        block_speculation();
        return 0;
    case XENVER_extraversion:
    case XENVER_extraversion2:
    case XENVER_compile_info:
    case XENVER_capabilities:
    case XENVER_capabilities2:
    case XENVER_changeset:
    case XENVER_changeset2:
    case XENVER_pagesize:
    case XENVER_guest_handle:
        /* These MUST always be accessible to any guest by default. */
        return xsm_default_action(XSM_HOOK, current->domain, NULL);
    default:
        return xsm_default_action(XSM_PRIV, current->domain, NULL);
    }
}
```

What goes wrong:
- Commit `994f6478a48a` ("xsm/dummy: harden against speculative abuse") added `evaluate_nospec()` to the `XSM_TARGET`/`XSM_XS_PRIV`/`XSM_DM_PRIV`/`XSM_PRIV` paths of `xsm_default_action()`, and explicitly added `block_speculation()` to `xsm_xen_version()` lines 757-762 (`XENVER_version`/`platform_parameters`/`get_features`) because those cases return `0` without calling `xsm_default_action()`.
- However, `case XSM_HOOK:` in `xsm_default_action()` (`dummy.h:82-83`) also returns `0` with no speculation barrier. As a result, the nine `XSM_HOOK` cases in `xsm_xen_version()` (`dummy.h:763-773`) return `0` (`deny = false`) with zero `lfence` instructions.
- Because `r44` added `XENVER_extraversion2` (11), `XENVER_capabilities2` (12), and `XENVER_changeset2` (13) to that arm, the privileged subops `XENVER_commandline` (9) and `XENVER_build_id` (10) sit inside the `[0..13]` range tested by the `XSM_HOOK` bitmask. Under GCC `-O2` inlining of `xsm_xen_version()` into `do_xen_version()`, the `XSM_HOOK` branch emits a conditional jump with no `lfence` straight into `switch (cmd)` with `deny == false`.

Consequences:
- **Missing speculation barrier on guest-trainable permission check (`shown`):** Mispredicting the `XSM_HOOK` branch in `xsm_xen_version()` (trained via e.g. `cmd = XENVER_extraversion`) when invoking `XENVER_commandline` (9) or `XENVER_build_id` (10) (or `XENVER_commandline2` (14) if the range check also mispredicts) speculatively sets `deny = false` with no `lfence` and dispatches directly into the privileged `saved_cmdline` or `xen_build_id` handling paths in `do_xen_version()` / `xenver_varbuf_op()`.
- **Potential microarchitectural leak of `saved_cmdline` or `xen_build_id` (`inferred`):** Speculative execution reaches `copy_to_guest(arg, saved_cmdline, ARRAY_SIZE(saved_cmdline))` (`kernel.c:743`) or `xenver_varbuf_op()` (`strlen(saved_cmdline)` at `kernel.c:544`, `xen_build_id_len` compare at `kernel.c:556`). Whether any practical cache/timing side channel can recover non-trivial secrets from `saved_cmdline` or `xen_build_id` on current x86 CPUs was not established from source alone; `do_xen_version()` contains no secret-value-indexed array lookup inside Xen.

### Preconditions under Qubes defaults
- Domain type: Any HVM, PVH, PV64 stub domain, or driver domain (`__HYPERVISOR_xen_version` is exposed to all domain types).
- Config / XSM: `# CONFIG_XSM is not set` (`qubes-vmm-xen/config:83`), `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` (`qubes-vmm-xen/config:71`), and `opt_branch_harden = true` (`xen/arch/x86/spec_ctrl.c:65-66`; Qubes `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` does not disable branch hardening).
- Could not establish from source alone: exact disassembly of Fedora 41 GCC 14 `do_xen_version` in the shipped Qubes `xen-syms` binary (confirmed with Ubuntu GCC 13 `-O2` on an equivalent minimal model, not the full Xen binary), and whether speculative execution through `copy_to_guest`/`strlen` produces a measurable microarchitectural signal for `saved_cmdline` or `xen_build_id`.

### Decisive observation for a lab test
Disassemble `do_xen_version` in the built Qubes `xen-syms` (`objdump -d --disassemble=do_xen_version xen-syms`) and verify whether the `XSM_HOOK` branch for `op` in `{1..4, 7, 8, 11..13}` jumps into `switch (cmd)` (`XENVER_commandline` / `XENVER_build_id`) without an intervening `lfence` (whereas `{0, 5, 6}` have `lfence` from `block_speculation()` and `default` has `lfence` from `is_control_domain()`).

### Duplicate search
- Newest upstream Xen tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Not fixed.** `xen/include/xsm/dummy.h:792-817` (as well as `xsm_console_io` at `257-268` and `xsm_pmu_op` at `727-741`) has the exact same un-fenced `xsm_default_action(XSM_HOOK, ...)` returns. `git log -L 792,817:xen/include/xsm/dummy.h` shows `block_speculation()` was added only to lines 797-802 in `994f6478a4` and never added to the `XSM_HOOK` arm when `e3bb1b6525` added `XENVER_*2`.
- `xsa-history.tsv`: no XSA addresses this omission in `dummy.h`.
- Tracker grep (`/srv/qubes-lab/tracker`): **Not reported.** `work/XF44-0019/CHECKLIST.md:26, 150` reviewed `xen/common/kernel.c` and noted `block_speculation()` on lines 757-762 and `evaluate_nospec()` on `XSM_PRIV`, overlooking the un-fenced `XSM_HOOK` arm at `dummy.h:763-773`.

### Comparison with r43
`trees/r43/xen/include/xsm/dummy.h:750-772` has the same un-fenced `xsm_default_action(XSM_HOOK, ...)` arm for 6 subops (`XENVER_extraversion`, `XENVER_compile_info`, `XENVER_capabilities`, `XENVER_changeset`, `XENVER_pagesize`, `XENVER_guest_handle`), and identical sibling omissions in `xsm_console_io` (`r43 dummy.h:255-266`) and `xsm_pmu_op` (`r43 dummy.h:699-713`).

### Variants
- `xenidx.py similar r44:xen/include/xsm/dummy.h:xsm_xen_version -k 15` and `xenidx.py query --tree r44 "XSM hook switch branch returning XSM_HOOK without block_speculation or evaluate_nospec" -k 15`, plus exhaustive check of all 5 `XSM_OTHER` hooks in `dummy.h`:
  1. `xsm_console_io` (`dummy.h:257-268`): `if ( d->is_console ) return xsm_default_action(XSM_HOOK, d, NULL);` (and `#ifdef CONFIG_VERBOSE_DEBUG` `if ( cmd == CONSOLEIO_write )`) lacks `evaluate_nospec(d->is_console)` / `block_speculation()` before falling through to `XSM_PRIV`. Under Qubes x86 defaults, `d->is_console` is never true (`dom0less-build.c:906` is ARM-only) and `CONFIG_VERBOSE_DEBUG` is off, so the branch cannot be architecturally trained.
  2. `xsm_pmu_op` (`dummy.h:694-708`): `case XENPMU_init / finish / lvtpc_set / flush: return xsm_default_action(XSM_HOOK, d, current->domain);` lacks `block_speculation()` before `default: XSM_PRIV`. Unreachable under Qubes defaults because `opt_vpmu_enabled` defaults to `0` (`arch/x86/cpu/vpmu.c:35, 649`).
  3. `xsm_hvm_altp2mhvm_op` (`dummy.h:562-580`): safe — every allow arm calls `xsm_default_action(XSM_TARGET or XSM_DM_PRIV, ...)`, which always executes `evaluate_nospec()`.
  4. `xsm_domctl` (`dummy.h:151-175`): safe — only `default:` allows access, via `XSM_PRIV` (`evaluate_nospec`).

### Optional features, modes, and parameters
- `CONFIG_XSM`: Qubes default **disabled** (`qubes-vmm-xen/config:83`). Note that with `CONFIG_XSM=y` (dummy module out-of-line), the compiler cannot even fold `xsm_xen_version()` into `do_xen_version()`, so the missing `block_speculation()` affects both `!CONFIG_XSM` and `CONFIG_XSM=y` dummy builds. Guest cannot change it.
- `CONFIG_SPECULATIVE_HARDEN_BRANCH` / `spec-ctrl=branch-harden`: Qubes default **enabled** (`qubes-vmm-xen/config:71`, `xen/arch/x86/spec_ctrl.c:65-66`, not disabled in `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`). Guest cannot change it.
- `vpmu` boot parameter (for variant `xsm_pmu_op`): Qubes default **disabled** (`opt_vpmu_enabled == 0` in `vpmu.c:35`, not enabled in Qubes `CONFIG_CMDLINE`). Guest cannot change it.

### Ratings
- `defect: medium` — Clear incomplete Spectre-v1 hardening from commit `994f6478a48a` directly contradicting `block_speculation()` four lines above in `xsm_xen_version()` (and repeated in `xsm_console_io` and `xsm_pmu_op`), unfixed in `r43`, `r44`, and upstream Xen `119f9b8f47`.
- `trigger under Qubes defaults: low` — Every guest can reach and train the un-fenced `XSM_HOOK` branch in `xsm_xen_version()`, but turning speculative execution of `copy_to_guest`/`strlen` on `saved_cmdline` or `xen_build_id` into a practical information leak is unverified and limited in impact (host Xen cmdline/build-id only, no arbitrary Xen memory read gadget).
