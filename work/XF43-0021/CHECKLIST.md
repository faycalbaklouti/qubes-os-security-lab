# Bug-Class Checklist — X43-0021 (`r43`, `xen/arch/x86/hvm/svm/svmdebug.c:1-179`)

Chunk: `X43-0021` (`r43`, class `G`, 179 lines, 3 functions: `svm_dump_sel`, `svm_vmcb_dump`, `svm_vmcb_isvalid`).

Scope reachability check against `scope.tsv`:
- `scope.tsv` marks `xen/arch/x86/hvm/svm/svmdebug.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), ... reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default").
- Code verification confirms this with sharper per-function granularity: `svm_vmcb_dump` and its static helper `svm_dump_sel` are reachable from HVM/PVH qubes on AMD hosts only on `VMEXIT_INVALID` (`xen/arch/x86/hvm/svm/svm.c:2649`, immediately followed by `domain_crash(v->domain)`) and from the dom0-only `'v'` debug keyhandler (`xen/arch/x86/hvm/svm/vmcb.c:248`). `svm_vmcb_isvalid` is called exclusively from `nsvm_vmcb_prepare4vmrun` (`xen/arch/x86/hvm/svm/nestedsvm.c:653, 660`) and is unreachable under Qubes OS defaults because nested virtualization (`XEN_DOMCTL_CDF_nested_virt`) is disabled (`tools/libs/light/libxl_create.c:529`, `qubes-core-admin/templates/libvirt/xen.xml:25-27`, `nestedsvm.c:1451`, `hvm.c:953`, `hvm.c:4203-4208`).

## Per-class review

### a. Sizes, counts, and indices from a guest
- Checked `svm_dump_sel` (`svmdebug.c:13-17`), `svm_vmcb_dump` (`svmdebug.c:19-94`), and `svm_vmcb_isvalid` (`svmdebug.c:96-169`).
- No guest-controlled sizes, counts, loops, or pointer arithmetic appear anywhere in the file.
- Verified every `printk` format specifier in lines 15-16, 30-83, and 109-165 against the exact field definitions in `xen/arch/x86/x86_emulate/x86_emulate.h:91-109` (`struct segment_register`) and `xen/arch/x86/include/asm/hvm/svm/vmcb.h:311-549` (`struct vmcb_struct` and `vmcb_get_*`). All format strings and `%s` arguments are compile-time string literals, and all numeric format specifiers match the argument widths/types.
- Checked all shift operations in `svm_vmcb_isvalid`: `cr0 >> 32` (line 118), `vmcb_get_dr6(vmcb) >> 32` (line 133), and `vmcb_get_dr7(vmcb) >> 32` (line 137) operate on 64-bit unsigned types; `cr3 >> v->domain->arch.cpuid->extd.maxphysaddr` (line 125) uses `extd.maxphysaddr`, which `xen/arch/x86/cpu-policy.c:1039-1043` clamps to `[32|36, min(max->extd.maxphysaddr, domain_max_paddr_bits(d))]` (at most 52), so the shift count is never `< 32` or `>= 64`.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 179 lines of `svmdebug.c`.
- None of the three functions performs any array indexing or table lookup.
- Leads: none.

### c. Guest memory double fetch, unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Checked all 179 lines of `svmdebug.c` and traced how each caller supplies `vmcb`.
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest handle dereferences occur in this file.
- `svm_vmcb_dump` and `svm_dump_sel` read only Xen-allocated xenheap memory (`v->arch.hvm.svm.vmcb`, allocated via `alloc_vmcb()`).
- In `svm_vmcb_isvalid` (unreachable under Qubes defaults), the first call site `nestedsvm.c:653` passes `ns_vmcb = nv->nv_vvmcx`, which is a direct writable mapping of an L1 guest RAM page (`hvm_map_guest_frame_rw()` at `nestedsvm.c:54`). Inside `svm_vmcb_isvalid`, `cr0`, `cr3`, `cr4`, and `efer` are snapshotted into locals (lines 100-104), while `vmcb_get_dr6(vmcb)` (133-135), `vmcb_get_dr7(vmcb)` (137-139), `vmcb_get_general2_intercepts(vmcb)` (159-161), and `vmcb->event_inj` (163-165) are read once in the branch condition and once when logging via `PRINTF`. This intra-function double-read only affects the logged diagnostic value (and `nsvm_vmcb_prepare4vmrun` re-validates the private Xen copy `n2vmcb` at `nestedsvm.c:660`). The cross-function double-fetch of `ns_vmcb` lies in `nestedsvm.c`, outside this chunk and unreachable under Qubes defaults.
- Leads: none.

### d. Locking, RCU, teardown races, and use after free
- Checked `svm_vmcb_dump` (`svmdebug.c:19-94`) and both of its callers:
  - `svm_vmexit_handler` (`svm.c:2649`) executes on `current` (`v == current`), which owns `v->arch.hvm.svm.vmcb` and cannot be torn down while running; `svm_sync_vmcb(curr, vmcb_in_sync)` runs `svm_vmsave_pa()` on `curr`'s own VMCB page.
  - `vmcb_dump` (`vmcb.c:226-255`, dom0-only `'v'` keyhandler) iterates `for_each_domain` under `rcu_read_lock(&domlist_read_lock)` and skips non-HVM domains and `!v->is_initialised` vCPUs. `svm_destroy_vmcb()` is called from `svm_vcpu_destroy()` during `complete_domain_destroy()` after an RCU grace period, so `vmcb` cannot be freed under the reader. Concurrent execution of another pCPU on `v` can only cause torn scalar reads in the dom0 diagnostic printout (no pointers inside `*vmcb` are dereferenced).
- Checked `svm_vmcb_isvalid` (`svmdebug.c:96-169`): called only on `current` inside `nsvm_vmcb_prepare4vmrun` (unreachable under Qubes defaults).
- Leads: none.

### e. Reference counts
- Checked all 179 lines of `svmdebug.c`.
- None of the three functions acquires or drops any page, domain, RCU, or grant reference counts.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked all branches and return paths in lines 13-169.
- `svm_dump_sel` (13-17) is read-only and has no error paths.
- `svm_vmcb_dump` (19-94) has no error paths; its only state transition is `svm_sync_vmcb(curr, vmcb_in_sync)` when `vmcb == curr->arch.hvm.svm.vmcb` (lines 27-28), which performs `svm_vmsave_pa()` and updates `vmcb_sync_state`.
- `svm_vmcb_isvalid` (96-169) is read-only on `vmcb` and `v`, returning `false` (valid) or `true` (invalid) with no state mutations.
- Leads: none.

### g. Hypercall continuations, preemption, and unbounded work
- Checked all three functions for loops, recursion, and console-flooding amplification.
- No loops or hypercall continuations exist in `svmdebug.c`; every function executes in bounded constant time.
- On the guest-reachable path to `svm_vmcb_dump` (`svm.c:2646-2652`), `svm_vmexit_handler` immediately calls `domain_crash(v->domain)` at `svm.c:2650`, preventing a guest from repeatedly dumping VMCBs to flood the Xen console.
- On the unreachable `svm_vmcb_isvalid` path, `PRINTF` emits at most 13 lines using `XENLOG_GUEST`, which in release builds (`NDEBUG`, `xen/drivers/char/console.c:140-153`) defaults to `XENLOG_WARNING` with `lower=0, upper=2` (rate-limited).
- Leads: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all 179 lines of `svmdebug.c`.
- No `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in `svmdebug.c`.
- Caller `svm_vmexit_handler` (`svm.c:2650`) calls `domain_crash(v->domain)` after `svm_vmcb_dump`, affecting only the offending domain, not the host.
- Leads: none.

### i. Uninitialised data copied to a guest
- Checked all outputs of all three functions.
- No data is copied to any guest. All output goes to the hypervisor console via `printk`, which is dom0-only under Qubes defaults; hypervisor addresses (`paddr`, `vaddr` at lines 31-32) are not exposed to untrusted domains.
- Leads: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked union/vCPU-type assumptions and cross-mode checks.
- No 32-bit compat translation exists in `svmdebug.c`; AMD SVM is used only for HVM and PVH domains on AMD hosts (not PV stub domains).
- Non-security observation (dom0-only path): `svm_vmcb_dump` line 27 evaluates `if ( vmcb == curr->arch.hvm.svm.vmcb )` without checking `is_hvm_vcpu(curr)`. On the guest-reachable `svm_vmexit_handler` path (`svm.c:2649`), `curr` is always an HVM/PVH vCPU. On the dom0-only `'v'` keyhandler path (`vmcb_dump`, `vmcb.c:248`), `curr` may be a PV vCPU (dom0 or PV stubdom) or idle vCPU, reading the inactive `hvm` member of `struct arch_vcpu`'s `union { struct pv_vcpu pv; struct hvm_vcpu hvm; }` (`xen/arch/x86/include/asm/domain.h:620-623`). Because keyhandler `'v'` is strictly dom0-only and `vmcb` is a Xen heap address, no untrusted attacker can trigger this.
- Non-security / unreachable observation in `svm_vmcb_isvalid` (lines 96-169, unreachable under Qubes defaults): `hvm_efer_valid(v, efer, -1)` (line 144) passes `-1` for `cr0_pg` (bypassing `EFER.LMA && !CR0.PG` validation), lines 121-126 do not account for `CR4.PCIDE` or 32-bit `CR3[63:32]`, and several AMD APM VMCB consistency checks (e.g., `CR0.PG && !CR0.PE` when `!EFER.LME`, `ASID == 0`, `event_inj` type/vector validity) are absent. Even if nested SVM were enabled, any missed check at worst causes hardware `VMEXIT_INVALID` on L2 entry (affecting only the L1 guest itself).
- Leads: none.

### k. XSM checks for stub domains and driver domains
- Checked all entry points reaching `svmdebug.c`.
- `svmdebug.c` defines no hypercalls or privileged control operations.
- `vmcb_dump` (`vmcb.c:226-260`) is gated by dom0-only debug keys (`XEN_SYSCTL_debug_keys` / serial console).
- `svm_vmcb_isvalid` (`nestedsvm.c:653, 660`) is gated by `XEN_DOMCTL_CDF_nested_virt`, which only dom0 can set at `XEN_DOMCTL_createdomain` (`HVM_PARAM_NESTEDHVM` unconditionally returns `-EINVAL` at `xen/arch/x86/hvm/hvm.c:4203-4208`).
- `svm_vmexit_handler` (`svm.c:2649`) operates only on `current` and immediately crashes only `current->domain`.
- Leads: none.

### l. Chunk XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` records `XSA-196` (`920edccd41db`, CVE-2016-9378: *"x86/svm: fix injection of software interrupts"*).
- Checked `git show 920edccd41db -- xen/arch/x86/hvm/svm/svmdebug.c` in upstream Xen: the vulnerability and fix were in `svm.c` (using `X86_EVENTTYPE_SW_INTERRUPT` instead of `X86_EVENTTYPE_HW_EXCEPTION` when injecting software interrupts). The only change to `svmdebug.c` was adding the 4-line `eventinj` diagnostic `printk` to `svm_vmcb_dump` (lines 46-49 in `r43`).
- Verified the fix site at `svmdebug.c:46-49` (now using `vmcb->event_inj.{raw,v,ev,type,vector}`): all format specifiers and field types match cleanly, and no recurrence of the XSA-196 bug class exists in `svmdebug.c`.
- Checked `r44` comparison: upstream commit `0a55f32a2c5d` (*"x86/svm: Drop svmdebug.c"*, 2025-08-29) moved all three functions into `xen/arch/x86/hvm/svm/vmcb.c:240-397` with no functional change (`r44` carries identical logic for all three functions).
- Leads: none.
