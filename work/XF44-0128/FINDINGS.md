# Findings: X44-0128 (`xen/arch/x86/x86_64/compat/mm.c:1-337`)

No leads.

## Why the Bug-Class Pass Found Nothing Under the Qubes OS Threat Model

`xen/arch/x86/x86_64/compat/mm.c` (`337` lines, `2` compiled functions: `compat_arch_memory_op` at lines `12-175` and `compat_mmuext_op` at lines `180-326`) is byte-identical across `r44` (Xen `4.22.0-1`), `r43` (Xen `4.19.6-9`), and upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47a2`).

Under Qubes OS build and runtime defaults (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`, and `CONFIG_PV32`, `CONFIG_XSM`, `CONFIG_MEM_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_SHADOW_PAGING` all unset in `xen/.config`):

1. **Reachability by threat-model domains**:
   - PV64 domains (including Qubes' PV64 Linux device-model stub domains and any non-default `virt_mode=pv` 64-bit qubes) never enter `compat/mm.c`: `call_handlers_pv32` is compiled out (`#ifdef CONFIG_PV32` in `xen/arch/x86/pv/hypercall.c:52-77, 95-105`), so PV64 hypercalls and multicalls always invoke native `do_memory_op` and `do_mmuext_op`.
   - HVM and PVH qubes (including HVM PCI driver domains such as `sys-net` and `sys-usb`) reach both functions when executing `VMCALL`/`VMMCALL` or `compat_multicall` at CPL 0 in non-64-bit mode (`X86_MODE_32BIT`, `X86_MODE_16BIT`, or `X86_MODE_REAL`), where `hvm_hypercall` (`xen/arch/x86/hvm/hypercall.c:174-177`) brackets `call_handlers_hvm32` with `curr->hcall_compat = true` / `false`.

2. **`compat_arch_memory_op` (`xen/arch/x86/x86_64/compat/mm.c:12-175`)**:
   - `switch ( cmd )` rejects unknown sub-ops and any non-zero `start_extent` upper bits with `-ENOSYS` (`lines 21, 169-171`).
   - `XENMEM_machphys_mapping` (`lines 98-114`) is already blocked for all HVM/PVH callers by `hvm_memory_op` (`xen/arch/x86/hvm/hypercall.c:26-30`, `-ENOSYS`) and additionally checks `if ( !opt_pv32 ) return -EOPNOTSUPP;` (`line 107`, where `opt_pv32` is compile-time `false` at `xen/arch/x86/include/asm/pv/domain.h:18`).
   - `XENMEM_machphys_mfn_list` and `XENMEM_machphys_compat_mfn_list` (`lines 116-151`) return `-EOPNOTSUPP` immediately at `if ( !opt_pv32 )` (`line 122`), avoiding the missing HVM guard present in 64-bit native `subarch_memory_op` (covered in chunk `X44-0007`).
   - `XENMEM_paging_op` (`lines 159-162`) and `XENMEM_sharing_op` (`lines 164-167`) are compiled out (`CONFIG_MEM_PAGING=n`, `CONFIG_MEM_SHARING=n`), and `XENMEM_get_sharing_{freed,shared}_pages` (`lines 153-157`) call inline stubs returning `0` (`xen/arch/x86/include/asm/mem_sharing.h:110-118`).
   - `XENMEM_machine_memory_map` (`lines 42-66` -> `xen/arch/x86/mm.c:4846`) and `XENMEM_{set,get}_pod_target` (`lines 68-96` -> `xen/arch/x86/mm.c:4938, 4947`) copy their fixed-size compat descriptor once into a stack variable, translate it into the caller vCPU's private `COMPAT_ARG_XLAT_VIRT_BASE` buffer, and are rejected with `-EPERM` by `XSM_PRIV` (`is_control_domain`, `dom0` only) before modifying state or creating continuations.
   - `XENMEM_set_memory_map` and `XENMEM_memory_map` (`lines 23-66` -> `xen/arch/x86/mm.c:4763-4837`) copy the compat struct once via checked `copy_from_guest`, translate into per-vCPU `COMPAT_ARG_XLAT_VIRT_BASE` (allocated for every HVM/PVH vCPU by `setup_compat_arg_xlat` at `xen/arch/x86/hvm/hvm.c:1643` and mapped at `PERDOMAIN_ALT_VIRT_START` in `xen/arch/x86/mm.c:1688-1690`), enforce `xsm_domain_memory_map(XSM_TARGET, d)` and `nr_entries <= E820MAX` (`1024`) under `d->arch.e820_lock`, and copy back only fully initialized `compat_memory_map` (`8` bytes, no padding) and packed `e820entry` (`20` bytes, no padding) records.

3. **`compat_mmuext_op` (`xen/arch/x86/x86_64/compat/mm.c:180-326`)**:
   - The `count == MMU_UPDATE_PREEMPTED && guest_handle_is_null(cmp_uops)` fast path (`lines 190-195`) calls `do_mmuext_op(NULL, MMU_UPDATE_PREEMPTED, pdone, foreigndom)`. Because HVM/PVH vCPUs never acquire PV page-table types, `curr->arch.old_guest_table` is always `NULL` (`put_old_guest_table(curr)` returns `0`), and `do_mmuext_op` (`xen/arch/x86/mm.c:3473-3481`) simply returns `(int)foreigndom` to the caller's own return register without side effects.
   - For all other inputs, `preempt_mask` (`MMU_UPDATE_PREEMPTED`) is stripped from `count` (`lines 197-198`), `guest_handle_okay(cmp_uops, count)` is checked (`line 200`), and the inner translation loop (`lines 211-279`) copies at most `limit = COMPAT_ARG_XLAT_SIZE / sizeof(mmuext_op_t) = 341` entries (`4,092` guest bytes into `8,184` bytes of the `8,192`-byte per-vCPU xlat area) via `__copy_from_guest` into a private stack `cmp_op`, rejecting `MMUEXT_NEW_USER_BASEPTR` with `-EINVAL` (`lines 238-240`) and translating union fields into `COMPAT_ARG_XLAT_VIRT_BASE`.
   - Line `281` then invokes `do_mmuext_op(nat_ops, i | preempt_mask, pdone, foreigndom)`. Inside `do_mmuext_op` (`xen/arch/x86/mm.c:3495-3509`), every untrusted HVM/PVH caller is unconditionally rejected before executing any `mmuext_op` entry or creating any continuation:
     - `foreigndom` matching `curr->domain_id` or an unknown domid fails `get_pg_owner(foreigndom)` with `-ESRCH` (`xen/common/page_alloc.c:2916-2944`);
     - `foreigndom == DOMID_SELF` resolves to `currd`, failing `!is_pv_domain(pg_owner)` (`mm.c:3498`) with `-EINVAL`;
     - `foreigndom` naming any PV domain (such as `dom0`, a PV64 stub domain, `DOMID_IO`, or `DOMID_XEN`) fails `!is_pv_domain(pg_owner)` (`-EINVAL`) or `xsm_mmuext_op(XSM_TARGET, currd, pg_owner)` (`mm.c:3504`, `dummy.h:659-664`) with `-EPERM`.
   - Because `do_mmuext_op` returns a negative error on the very first batch, `compat_mmuext_op` sets `rc = err` (`line 315`) and breaks out of the outer `for ( ; count; count -= i )` loop (`line 318`) after at most one 341-entry translation pass, with no unbounded work and no path for an untrusted caller to reach the continuation fixup block (`lines 286-312`).

---

## Check of `scope.tsv` Reachability Note

`scope.tsv` assigns class `G` to `xen/arch/x86/x86_64/compat/mm.c` with the generic `G06` note: `"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"`.

- **Accurate**: Class `G` is right because 32-bit-mode HVM and PVH qubes (and HVM driver domains) reach both `compat_arch_memory_op` and `compat_mmuext_op` via `call_handlers_hvm32`.
- **Inaccurate for this file**:
  - PV64 domains (including all Qubes PV64 stub domains) cannot reach this file because `CONFIG_PV32` is disabled.
  - `XENMEM_access_op` is handled in `compat_memory_op` (`xen/common/compat/memory.c:383-399`), not in `compat/mm.c`, and `compat/mm.c` contains no `p2m`, `HAP`, `altp2m`, `nested p2m`, or page-reference management code.

---

## Non-Security Code Notes (Dom0 / `CONFIG_PV32=y` Only — Unreachable by Threat-Model Domains)

Per the threat-model instruction (*"dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"*), source review of `compat_mmuext_op`'s continuation translation block (`xen/arch/x86/x86_64/compat/mm.c:286-312`) identified two clear, long-standing continuation bugs. Under Qubes OS builds (`CONFIG_PV32=n`, `CONFIG_XSM=n`), `err == __HYPERVISOR_mmuext_op` can only be reached by `dom0` (specifically a PVH/HVM `dom0` invoking `__HYPERVISOR_mmuext_op` in 32-bit mode against a PV target domain; standard 64-bit `dom0` toolstacks use native 64-bit `do_mmuext_op`). Both bugs are present in `r43`, `r44`, and `dev-qubes` (`119f9b8f47a2`), and neither is covered by any existing XSA or tracker entry:

1. **Wrong `struct mc_state` union member updated on multicall continuation (`xen/arch/x86/x86_64/compat/mm.c:307`)**:
   - **Code**:
     ```c
     unsigned int arg1 = !(mcs->flags & MCSF_in_multicall)
                         ? regs->ecx
                         : mcs->call.args[1];
     ...
     if ( arg1 != MMU_UPDATE_PREEMPTED )
     {
         BUG_ON(!hypercall_xlat_continuation(&left, 4, 0x01, nat_ops,
                                             cmp_uops));
         if ( !(mcs->flags & MCSF_in_multicall) )
             regs->ecx += count - i;
         else
             mcs->compat_call.args[1] += count - i;
     }
     ```
   - **Defect and origin**: `mcs->call` (`struct multicall_entry`, 64-bit fields: `args[1]` at byte offset `24..31`) and `mcs->compat_call` (`struct compat_multicall_entry`, 32-bit fields: `args[1]` at byte offset `12..15`) share an anonymous union in `struct mc_state` (`xen/include/xen/multicall.h:16-21`). In commit `722035001006` (Jan 2007), `hypercall_xlat_continuation` translated `mcs->call.args[]` into `mcs->compat_call.args[]` in place before line 307 ran. Commit `ca938d8cc6d3` (*"Fix preemption of multicalls in compat mode"*, May 2007) changed `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:133-169`) to keep continuation arguments in `mcs->call.args[]` and added `xlat_multicall_entry(mcs)` in `compat_multicall` (`xen/common/compat/multicall.c:15-24`, called from `xen/common/multicall.c:100`) to copy `mcs->call.args[0..4]` over `mcs->compat_call.args[0..4]` after the subcall returns, but forgot to update `compat/mm.c:307` from `mcs->compat_call.args[1]` to `mcs->call.args[1]`.
   - **Consequence**: When `compat_mmuext_op` is invoked inside `compat_multicall` with `count > 341` (`limit = COMPAT_ARG_XLAT_SIZE / sizeof(mmuext_op_t)`) and `do_mmuext_op` preempts mid-batch, line 307 increments byte offset `12..15` (`compat_call.args[1]`) while leaving `mcs->call.args[1]` (`left | MMU_UPDATE_PREEMPTED`) unchanged, and `xlat_multicall_entry(mcs)` immediately overwrites `mcs->compat_call.args[1]` with `mcs->call.args[1]`. All `count - 341` operations after the first batch are silently dropped from the resumed multicall entry.
   - **Variant search**: `grep -rn 'compat_call' /srv/lanes/xenwave/trees/r44/xen/` and `xenidx.py query --tree r44 "compat hypercall continuation modifying multicall entry args" -k 15` confirmed `compat/mm.c:307` is the sole remaining site in Xen that mutates `mcs->compat_call` inside a hypercall handler (`compat_memory_op` and `compat_grant_table_op` use `hypercall_create_continuation` / `hypercall_xlat_continuation` on `mcs->call`).

2. **Incomplete XSA-45 batch-continuation handling when `arg1 == MMU_UPDATE_PREEMPTED` (`xen/arch/x86/x86_64/compat/mm.c:300-310`)**:
   - **Defect and origin**: Commit `a3e049f8e86f` (*"x86: make page table unpinning preemptible"*, XSA-45 / CVE-2013-1918) added a deferred `curr->arch.old_guest_table` cleanup continuation in `do_mmuext_op` (`xen/arch/x86/mm.c:3956-3970`): when `do_mmuext_op` finishes its loop (`rc != -ERESTART`, e.g. `rc == 0` with `done_i == batch_count`) and `curr->arch.old_guest_table != NULL`, it calls `hypercall_create_continuation(__HYPERVISOR_mmuext_op, "hihi", NULL, MMU_UPDATE_PREEMPTED, NULL, rc)` assuming its `count` argument was the entire hypercall, and `compat_mmuext_op:309-310` takes `else BUG_ON(hypercall_xlat_continuation(&left, 4, 0));`.
   - **Consequences**:
     1. If a caller passes `count > 341` (even in a direct hypercall outside a multicall) and the 341st entry of a `COMPAT_ARG_XLAT` batch finishes with `rc == 0` while leaving `curr->arch.old_guest_table != NULL` (for example `MMUEXT_UNPIN_TABLE` at `xen/arch/x86/mm.c:3658-3670`), `do_mmuext_op` overwrites `uops` and `pdone` with `NULL`, `count` with `MMU_UPDATE_PREEMPTED`, and `foreigndom` with `0`. `compat_mmuext_op:309-310` does not restore `cmp_uops`, `(count - i) | MMU_UPDATE_PREEMPTED`, `pdone`, or `foreigndom`; on resumption, `compat_mmuext_op:190-195` drains `put_old_guest_table(curr)` and immediately returns `0`, silently skipping all remaining `count - 341` entries.
     2. Conversely, if `curr->arch.old_guest_table` is already non-NULL on entry to `compat_mmuext_op`, the caller sets `MMU_UPDATE_PREEMPTED` in `count`, entry `0` fails translation (`__copy_from_guest` fault or `MMUEXT_NEW_USER_BASEPTR` so `i == 0`), and `put_old_guest_table(curr)` at `xen/arch/x86/mm.c:3462-3470` returns `-ERESTART`, `do_mmuext_op` creates a continuation with `arg0 = nat_ops` (`COMPAT_ARG_XLAT_VIRT_BASE`, non-zero upper 32 bits at `0x00000200...`) and `arg1 = 0 | MMU_UPDATE_PREEMPTED == MMU_UPDATE_PREEMPTED`. Taking the `else` branch `hypercall_xlat_continuation(&left, 4, 0)` leaves `arg0` untranslated and hits `*reg != (unsigned int)*reg` (`xen/arch/x86/hypercall.c:165, 208`), calling `domain_crash(current->domain, ...)`.
   - **Variant search**: Checked `xenidx.py similar r44:xen/arch/x86/x86_64/compat/mm.c:compat_mmuext_op -k 10` (`do_mmuext_op`, `compat_arch_memory_op`, `compat_memory_op`, `do_memory_op`) and `do_mmu_update` (`xen/arch/x86/mm.c:3986`): `mmu_update` uses identical 16-byte struct layout in 32-bit and 64-bit ABIs (`mmu_update` has `do:1` in `xen/include/hypercall-defs.c:232` with no `compat_mmu_update` batching wrapper), so no other `old_guest_table` user splits batches across `COMPAT_ARG_XLAT_VIRT_BASE`.
