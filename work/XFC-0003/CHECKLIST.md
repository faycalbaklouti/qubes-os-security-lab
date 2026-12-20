# C-0003 Bug-Class Checklist (`calib/3/xen/arch/x86/hvm/viridian/viridian.c`)

## Reachability vs `scope.tsv`
`scope.tsv` labels `viridian.c` class `G` ("reached by every HVM or PVH qube"). Against the code:
- `CONFIG_VIRIDIAN` defaults to `y` under `CONFIG_HVM=y` (`xen/arch/x86/hvm/Kconfig:77-79`), so all 32 functions are compiled.
- Lifecycle hooks (`viridian_{domain,vcpu}_{init,deinit}`) run for every HVM and PVH domain.
- Runtime handlers (`cpuid_viridian_leaves`, `guest_{rd,wr}msr_viridian`, `viridian_hypercall`) require `is_viridian_domain(d)` (`HVMPV_base_freq` set in `HVM_PARAM_VIRIDIAN`). `libxl` defaults `viridian` to `false` (`libxl_create.c:358`) and `hvm_allow_set_param()` (`hvm.c:4179-4181`) blocks a domain from setting `HVM_PARAM_VIRIDIAN` on itself (`d == current->domain`). Thus default Linux PVH AppVMs do **not** reach runtime Viridian handlers directly (`scope.tsv` overstates PVH reachability).
- Runtime handlers remain attacker-reachable in Qubes defaults via two paths: (1) any HVM qube where dom0 enables Viridian (e.g., Windows HVM qubes); (2) any HVM qube with a stub domain (Qubes default for HVM qubes such as `sys-net`/`sys-usb`), because `# CONFIG_XSM is not set` allows the stub domain (`XSM_TARGET` -> `XSM_DM_PRIV`, `src->target == d`, `d != current->domain`) to set `HVM_PARAM_VIRIDIAN` once on its target HVM domain via `HVMOP_set_param`.
- Save/restore callbacks (`viridian_{save,load}_{domain,vcpu}_ctxt`) are dom0-only (`XSM_PRIV` domctl; `CONFIG_MEM_SHARING` disabled). `__hvm_register_*` and `parse_viridian_version` are boot-only (`__init`).

## Bug-Class Review (a-k)

- **a. Sizes, counts, indices:**
  - **Lead (`LEAD C-0003-01`):** `hv_vpset_to_vpmask()` (`viridian.c:621-651`) validates `HV_GENERIC_SET_SPARSE_4K` bank size only against `sizeof(union hypercall_vpset)` (64 banks = 4096 VPs), then passes guest-derived `vp` (up to `4032`) into `vpmask_set()` (`viridian.c:553-572`), which writes to the 128-bit (`HVM_MAX_VCPUS`) `per_cpu(hypercall_vpmask)` without a runtime upper bound.
  - Other indices/sizes checked clean: `hvcall_flush`/`hvcall_ipi` pass `vp=0` (`0..63 < 128`); `input_params_gpa + bank_offset` cannot wrap on valid x86_64 guest RAM; 48-bit `pfn` fits `unsigned long`; `CRASH_P0..P4` bounded by `BUILD_BUG_ON` and switch.
- **b. Speculative array indexing (`array_index_nospec` / `evaluate_nospec`):**
  - **Lead (`LEAD C-0003-02`, low):** `guest_rdmsr_viridian()` (`viridian.c:442`) and `guest_wrmsr_viridian()` (`viridian.c:359`) index `vv->crash_param[idx]` from guest MSR `idx` without `array_index_nospec()` / `array_access_nospec()`, whereas sibling handlers in `viridian/synic.c:154,264`, `viridian/time.c:366,391,471,495`, and `hvm.c:3595-3612` harden identical MSR-indexed arrays.
  - `send_ipi()` (`viridian.c:796`) indexes `currd->vcpu[vp]` after `bitmap_for_each` bounded by `currd->max_vcpus`.
- **c. Double fetch and guest memory access:**
  - Checked `hvcall_flush`, `hvcall_flush_ex`, `hvcall_ipi`, `hvcall_ipi_ex`, `hv_vpset_to_vpmask`: all use `hvm_copy_from_guest_phys()` into private stack/per-CPU structs once over disjoint ranges; no PV guest handle misuse or double fetch.
  - `enable_hypercall_page()` and `viridian_map_guest_page()` write only, never read guest memory.
- **d. Locking, RCU, teardown races, UAF:**
  - Checked `vd->lock` (used in `time.c` around `reference_tsc` map/unmap/update; no AB-BA inversion with `p2m_lock` or `vmap`), `d->shutdown_lock` (`viridian.c:370-372`), atomic `vd->hypercall_flags`, and non-preemptible per-CPU `hypercall_vpmask`/`hypercall_vpset`.
  - Unlocked writes to `vd->guest_os_id` / `vd->hypercall_gpa` are benign guest self-races (`enable_hypercall_page` validates whichever PFN it reads).
  - `viridian_{vcpu,domain}_deinit` are idempotent (`NULL` checks + `XFREE`) and run after vCPUs stop.
- **e. Reference counts:**
  - Checked `enable_hypercall_page()` (`viridian.c:272-304`), `viridian_map_guest_page()` (`viridian.c:1046-1077`), and `viridian_unmap_guest_page()` (`viridian.c:1079-1092`). `get_page_from_gfn()` + `get_page_type(PGT_writable_page)` are balanced with `put_page()` / `put_page_and_type()` on every error and unmap path; MFN lookup precedes `unmap_domain_page_global()` and `vp->ptr = NULL`.
  - `p2m_grant_map_{ro,rw}` and MMIO are rejected by `get_page_from_mfn_and_type()`; `CONFIG_MEM_SHARING` is disabled.
- **f. Error paths leaving half-updated state:**
  - `viridian_{vcpu,domain}_init` unwind via `deinit` safely on zeroed structs.
  - `viridian_map_guest_page` failure leaves `vp->ptr == NULL` with `msr.enabled == 1`; all `synic.c`/`time.c` consumers guard on `if (!ptr)`.
  - Minor dom0-only note: repeated `sethvmcontext` updates `msr.raw` while `viridian_map_guest_page` skips remapping if `vp->ptr != NULL`.
- **g. Hypercall continuations and preemption:**
  - `-ERESTART` from `paging_flush_tlb()` returns `HVM_HCALL_preempted` so VMX/SVM retries without advancing RIP (under HAP `flush_tlb` always returns `true`).
  - No guest-controlled unbounded loops (`hv_vpset_to_vpmask` <= 64 banks, `send_ipi` <= `HVM_MAX_VCPUS`, `rep_count` not iterated).
- **h. `ASSERT()`-only checks, `BUG()`, `domain_crash()`, `panic()`:**
  - **Hit (`LEAD C-0003-01`):** `vpmask_set()` line 565 relies exclusively on `ASSERT(vp < HVM_MAX_VCPUS)` before `__set_bit(vp, vpmask->mask)`. Absent in Qubes release builds (`# CONFIG_DEBUG is not set`); host crash in debug builds.
  - All other `ASSERT()` / `ASSERT_UNREACHABLE()` sites (`118-119`, `312`, `398`, `467`, `492`, `630`, `914`, `1014`) hold by caller invariants or bounded arithmetic. No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in this chunk.
- **i. Uninitialized data copied to guest:**
  - `cpuid_viridian_leaves` receives pre-zeroed `*res` (`cpuid.c:178`) and zero-initializes `HV_PARTITION_PRIVILEGE_MASK` (all 64 bits covered).
  - `guest_rdmsr_viridian` writes full 64-bit `*val` (zeroed `HV_CRASH_CTL_REG_CONTENTS`).
  - `viridian_hypercall` zero-initializes `output = {}`.
  - `enable_hypercall_page` fills all 4096 bytes; `viridian_map_guest_page` calls `clear_page()`.
  - `viridian_save_{domain,vcpu}_ctxt` zero-initialize `ctxt = {}`.
- **j. 32-bit compat, PV/HVM/PVH differences, other vCPUs:**
  - `viridian_hypercall` cleanly handles `X86_MODE_64BIT` and `X86_MODE_32BIT` register pairs (`EDX:EAX`, `EBX:ECX`, `EDI:ESI`), and safely no-ops `16BIT`/`REAL`.
  - PV domains cannot reach Viridian (`is_hvm_domain` required). Cross-vCPU operations (`send_ipi`, `paging_flush_tlb`) stay within `currd->max_vcpus`.
- **k. XSM:**
  - Save/restore handlers sit behind `xsm_domctl(XSM_PRIV)` (dom0-only).
  - Context finding: in `hvm.c:4137,4179-4181`, `hvm_allow_set_param()` uses `XSM_TARGET` (allowing a stubdom via `XSM_DM_PRIV`) and only denies `d == current->domain`, letting a compromised Qubes stubdom enable `HVM_PARAM_VIRIDIAN` on its target HVM qube.
