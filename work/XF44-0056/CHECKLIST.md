# Bug-Class Checklist — X44-0056 (`xen/arch/x86/hvm/vmx/vmcs.c:1-1459`)

Scope reviewed: all 38 functions and intervening declarations/tables in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/vmx/vmcs.c:1-1459`.

## a. Sizes, counts, and indices from a guest
- Checked `parse_ept_param` (`vmcs.c:67-90`, boot cmdline string parsing via `strchr`/`parse_boolean`) and `update_ept_param` (`vmcs.c:96-101`, `snprintf` bounded by `sizeof(opt_ept_setting)` = 10 for `"exec-sp=0"`/`"exec-sp=1"`).
- Checked `vmx_init_vmcs_config` (`vmcs.c:261-597`, VMCS size mask vs `PAGE_SIZE`, 64-bit pointer width, WB memory type shift/mask).
- Checked `vmx_clear_msr_intercept` (`vmcs.c:933-963`) and `vmx_set_msr_intercept` (`vmcs.c:965-991`): `msr` is `unsigned int`, checked against `<= 0x1fff` or `[0xc0000000U, 0xc0001fffU]` with `msr &= 0x1fff` before bit operations on 8192-bit (`0x2000`) fields of `struct vmx_msr_bitmap`.
- Checked `vmx_msr_is_intercepted` (`vmcs.c:993-1005`): unsigned bounds check `msr <= 0x1fff` and `[0xc0000000U, 0xc0001fffU]` (`msr & 0x1fff`) before `test_bit` (`int nr`, architecturally in `[0, 0x1fff]`).
- Checked `construct_vmcs` (`vmcs.c:1223`): `eoi_exit_bitmap` loop bounded by `ARRAY_SIZE(v->arch.hvm.vmx.eoi_exit_bitmap)`.
- Checked `locate_msr_entry` (`vmcs.c:1401-1417`): overflow-safe midpoint `start + (end - start) / 2` over single-page MSR array (`<= 256` entries), `uint32_t` comparison against `mid->index`, safe for `start == end`.
- Checked `vmx_find_msr` (`vmcs.c:1419-1459`): checked `substart`, `subend`, `total` boundary arithmetic for all three `enum vmx_msr_list_type` cases. For `VMX_MSR_GUEST`, `end` is computed as `start + total` (`msr_load_count`) instead of `start + subend` (`msr_save_count`), letting `locate_msr_entry()` return `start + subend` and pass `ent < end` to read/match `start[subend]` in `VMX_MSR_GUEST_LOADONLY`.
- Leads produced: `X44-0056-03`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array and bitmap access in `vmcs.c:1-1459`: `opt_ept_setting` (`vmcs.c:94`), `boot_cpu_data.x86_capability` (`vmcs.c:757,795`), `msr_bitmap->{read,write}_{low,high}` (`vmcs.c:949-959,977-987,997-1001`), `eoi_exit_bitmap` (`vmcs.c:1223`), `guest_cr[0]/[4]` (`vmcs.c:1337,1340`), and `locate_msr_entry` (`vmcs.c:1406`).
- Verified `vmx_clear_msr_intercept` and `vmx_set_msr_intercept` callers only pass Xen-fixed MSR constants or static `lbr_info` entries.
- Checked `vmx_msr_is_intercepted` (`vmcs.c:996-1001`), called from `nvmx_n2_vmexit_handler` (`vvmx.c:2515`) with L2 guest `regs->ecx`: the `else if` branch masks `msr & 0x1fff` before `test_bit`, whereas the `if ( msr <= 0x1fff )` branch passes unmasked `msr` directly to `test_bit` (`btl %[nr], %[addr]`) without `array_index_nospec(msr, 0x2000)`, unlike `vlapic.c:684` which guards `test_bit(reg, ...)` with `array_index_nospec`.
- Leads produced: `X44-0056-02`.

## c. Guest memory double fetch and guest handle copies
- Audited lines 1–1459 for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and guest page mappings.
- No guest-memory copy helpers or guest handles appear in this chunk. The only page mapping is `__map_domain_page(pg)` / `unmap_domain_page(vmcs)` in `vmx_alloc_vmcs` (`vmcs.c:610-613`) on a newly allocated anonymous hypervisor VMCS page.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `parse_ept_param_runtime` (`vmcs.c:134-156`): iterates `for_each_domain(d)` under `rcu_read_lock(&domlist_read_lock)`, preventing `complete_domain_destroy()` from freeing `d->arch.p2m` during iteration; `p2m_change_entry_type_global()` acquires `p2m_lock(hostp2m)`.
- Checked `__vmx_clear_vmcs` (`vmcs.c:623-645`), `vmx_clear_vmcs` (`vmcs.c:647-653`), `vmx_load_vmcs` (`vmcs.c:655-673`), `vmx_vmcs_reload` (`vmcs.c:675-687`), and `vmx_cpu_down` (`vmcs.c:817-836`): `local_irq_save()` in `vmx_load_vmcs` and `vmx_cpu_down` prevents nesting with `__vmx_clear_vmcs` IPIs; `vcpu_sleep_sync` -> `sync_vcpu_execstate` ensures a paused vCPU is no longer lazily dirty before remote VMCS clearing.
- Checked `vmx_vmcs_try_enter` (`vmcs.c:844-878`), `vmx_vmcs_enter` (`vmcs.c:880-885`), `vmx_vmcs_exit` (`vmcs.c:887-910`): remote VMCS entry calls `vcpu_pause(v)` then `spin_lock(&v->arch.hvm.vmx.vmcs_lock)` (IRQs enabled, avoiding IPI deadlock with `vmx_clear_vmcs`); exit clears locally, restores `current`'s VMCS if HVM, unlocks `vmcs_lock`, unpauses `v`, and clears `fv->v`. Checked `do_tasklet_work` (`tasklet.c:93`) and `complete_domain_destroy` (`domain.c:1492`) both call `sync_local_execstate()` before entering foreign VMCSes from idle context.
- Checked `vmx_vmcs_switch` (`vmcs.c:1011-1032`): serializes L1/L2 VMCS swap under `vmx->vmcs_lock`.
- Checked `vmx_find_msr` (`vmcs.c:1427`): requires `v == current || !vcpu_runnable(v)`.
- Leads produced: none.

## e. Reference counts and resource leaks
- Checked `vmx_alloc_vmcs` (`vmcs.c:599-616`) and `vmx_free_vmcs` (`vmcs.c:618-621`): `alloc_domheap_page(NULL, 0)` / `free_domheap_page`, `__map_domain_page` / `unmap_domain_page` balanced.
- Checked `vmx_cpu_up_prepare` (`vmcs.c:689-708`) and `vmx_cpu_dead` (`vmcs.c:710-716`): cleans up `nvmx_cpu_dead(cpu)` if `vmx_alloc_vmcs()` fails.
- Checked `construct_vmcs` (`vmcs.c:1188-1197,1380-1391`) with caller `vmx_create_vmcs` (`vmcs.c:1814-1818`): on failure `vmx_destroy_vmcs()` frees `vmcs_pa`, `host_msr_area`, `msr_area`, and `msr_bitmap`.
- Checked `rcu_read_lock`/`rcu_read_unlock` (`vmcs.c:134,156`) and `vcpu_pause`/`vcpu_unpause` (`vmcs.c:866,906`): balanced on all paths. No `get_page`/`put_page`, `get_domain`/`put_domain`, or grant refs in this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all error returns and `goto` targets (`vmcs.c:84,126,319,504,522,574,583,593,707,737,750,804,809,1193,1381-1391`):
  - `vmx_init_vmcs_config`: on BSP failure after line 509, `_vmx_cpu_up` fails and disables VMX/HVM cleanly.
  - `vmx_cpu_up_prepare`: frees `nvmx` buffer before returning `-ENOMEM`.
  - `_vmx_cpu_up`: only sets `this_cpu(vmxon) = 1` after `vmxon` succeeds.
  - `construct_vmcs`: `goto out;` executes `vmx_vmcs_exit(v)` before returning error, and `vmx_create_vmcs` runs `vmx_destroy_vmcs(v)`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all loops (`vmcs.c:72,135,827,1223,1404`). No hypercall continuations exist in this chunk.
- `locate_msr_entry` binary search runs in `O(log N)` (`N <= 256`); `construct_vmcs` `eoi_exit_bitmap` loop has 4 iterations; `parse_ept_param` is boot-only; `vmx_cpu_down` runs on CPU offline; `parse_ept_param_runtime` iterates `for_each_domain(d)` under RCU without preemption (dom0-only hypfs write).
- Leads produced: none.

## h. Checks existing only as `ASSERT()`, and `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Inspected every `ASSERT`, `ASSERT_UNREACHABLE`, and `BUG_ON` (`vmcs.c:629,667,682,724,831,859,863,864,884,895,896,962,990,1427,1448`) plus implicit `BUG()` in `__vmread`/`__vmwrite`/`__vmptrld`/`__vmpclear`.
- Verified `vmx_clear_msr_intercept` (`vmcs.c:962`) and `vmx_set_msr_intercept` (`vmcs.c:990`) perform no memory access in their `else` branch when `ASSERT` is compiled out in release builds (`CONFIG_DEBUG` off).
- Verified `vmx_find_msr` (`vmcs.c:1448`) leaves `start == NULL` in `default:` so line 1452 returns `NULL` safely in release builds.
- Verified `vmx_vmcs_try_enter`/`exit` `BUG_ON`s protect single-foreign-VMCS nesting invariants, and checked callers (`vmx.c`, `vmcs.c`, `vvmx.c`, `p2m-ept.c`, `traps.c`) for balanced enter/exit and no mismatched foreign nesting.
- Verified `virtual_vmcs_vmread_safe`/`virtual_vmcs_vmwrite_safe` use non-BUG `vmread_safe`/`vmwrite_safe` for L1-supplied encodings.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Audited all memory allocations and VMCS initialization in `vmcs.c:1-1459`. No data is copied to guest memory in this chunk.
- `vmx_alloc_vmcs` clears the full 4 KB page via `clear_page(vmcs)` (`vmcs.c:611`); `construct_vmcs` initializes `msr_bitmap` via `memset(msr_bitmap, ~0, PAGE_SIZE)` (`vmcs.c:1196`) and zeroes `eoi_exit_bitmap` (`vmcs.c:1222`) and guest VMCS fields.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- No 32-bit compat translation exists in this chunk (`CONFIG_PV32` is off in Qubes).
- Checked PV vs HVM/PVH handling across all `paging_mode_*`, `is_hvm_*`, and `for_each_domain` sites (`vmcs.c:138,902,1144,1206,1330,1350,1380`).
- In `parse_ept_param_runtime` (`vmcs.c:138`), `if ( paging_mode_shadow(d) )` fails to exclude non-hardware PV domains (such as Qubes PV64 stub domains), because PV domains have `d->arch.paging.mode == 0` (`PG_SH_enable` clear). The loop then reads/writes `d->arch.hvm.vmx.exec_sp` (aliasing the `arch.pv`/`arch.hvm` union) and calls `p2m_change_entry_type_global(d, ...)`, which invokes `d->arch.p2m->change_entry_type_global == NULL` (uninitialized for `!is_hvm_domain(d)` in `p2m_initialise` at `p2m-basic.c:37-38`), causing an immediate NULL function pointer dereference and host panic when dom0 sets `ept=exec-sp=1`.
- Checked cross-vCPU access in `vmx_vmcs_try_enter`/`vmx_vmcs_exit` and `vmx_find_msr`.
- Leads produced: `X44-0056-01`.

## k. XSM checks
- Checked all entry points in `vmcs.c:1-1459` for privileged operations reachable by stub domains or driver domains.
- No direct `xsm_*` calls exist in this chunk. The only privileged callback registered here is `custom_runtime_only_param("ept", parse_ept_param_runtime, init_ept_param)` (`vmcs.c:110`), which is gated by `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687` (requiring `is_control_domain(current->domain)` under the Qubes dummy XSM policy; not reachable by stub domains or driver domains).
- Leads produced: none.

## l. Chunk XSA history (`XSA-60, XSA-156, XSA-267, XSA-273, XSA-304, XSA-348, XSA-407, XSA-455`)
- `XSA-60` (`c13b0d65dded`, PAT/EPT CR0.CD DoS): verified `vmx.c:3119` disables EPT without `cpu_has_vmx_pat` (unless `opt_force_ept`) and `construct_vmcs:1206` only clears `MSR_IA32_CR_PAT` intercept when `paging_mode_hap(d) && (!is_iommu_enabled(d) || iommu_snoop)`.
- `XSA-156` (`573279cde1c4`, Notify VM Exit): verified `vm_notify_window` (`vmcs.c:60,346,1332-1333`) enables `SECONDARY_EXEC_NOTIFY_VM_EXITING` and writes `NOTIFY_WINDOW`, while `HVM_TRAP_MASK` (`hvm.h:592`) also retains `#DB`/`#AC` intercepts in `construct_vmcs:1329`.
- `XSA-267` (`488efc29e4e9`, eager FPU / `#NM`): lazy FPU was removed (`511ab162ef`); `HOST_CR0` does not set `X86_CR0_TS` and `#NM` is not intercepted.
- `XSA-273` (`3bd36952dab6`, `opt_l1d_flush` via `MSR_FLUSH_CMD` in `VMX_MSR_GUEST_LOADONLY` at `vmcs.c:1380-1382`): fix itself is present, and its use of `VMX_MSR_GUEST_LOADONLY` directly triggers the `subend < total` condition that exposes the boundary bug in `vmx_find_msr` (`vmcs.c:1455-1458`).
- `XSA-304` (`59e89cdabc71`, `ept=exec-sp` CVE-2018-12207 mitigation): `parse_ept_param` is intact, but `parse_ept_param_runtime` (`vmcs.c:138`) was regressed by commit `dcca45531f` replacing `!paging_mode_hap(d)` with `paging_mode_shadow(d)`, crashing Xen on non-hardware PV domains.
- `XSA-348` (`e6ebd394385d`, `vmx_do_resume` stack reset): site at `vmcs.c:1866` is outside this chunk (`1-1459`).
- `XSA-407` (`53a570b28569`, `SCF_entry_ibpb` via `MSR_PRED_CMD` in `VMX_MSR_HOST` at `vmcs.c:1384-1386`) and `XSA-455` (`c62673c4334b`, `spec_ctrl_flags` -> `scf` rename): both intact; `VMX_MSR_HOST` has `subend == total`.
- Leads produced: `X44-0056-01` (regression in XSA-304 runtime control), `X44-0056-03` (interacts with XSA-273 `VMX_MSR_GUEST_LOADONLY` entry).
