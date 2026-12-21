# Bug-Class Checklist — X43-0005

Scope: `xen/arch/x86/oprofile/backtrace.c:1-145`, `xen/arch/x86/oprofile/nmi_int.c:1-483`, `xen/arch/x86/oprofile/op_model_athlon.c:1-547` (tree `r43`, 1,175 lines, 50 functions).

- **a. Sizes, counts, and indices from a guest:**
  Checked `backtrace.c:31-81,132-145`, `nmi_int.c:43-79,155-179,476-483`, and `op_model_athlon.c:167-237,311-433`.
  `backtrace.c` uses fixed copy sizes `sizeof(bufhead32)` (16) and `sizeof(bufhead)` (32) with dom0-supplied `depth` (`xen/common/xenoprof.c:934`) and unsigned pointer progress check `head >= bufhead[0].ebp` (`backtrace.c:77`).
  `nmi_int.c:43-79` forwards guest-supplied 32-bit `msr` from `vmx_msr_{read,write}_intercept` (`vmx.c:3410,3725`) to `model->is_arch_pmu_msr` (`op_model_ppro.c:209-227`), which checks `[0xc1, 0xc1 + num_counters)` and `[0x186, 0x186 + num_counters)` (`num_counters <= OP_MAX_COUNTER=8`) and returns `index` in `[0, num_counters-1]`.
  `allocate_msrs` (`nmi_int.c:158-159`) multiplies `sizeof(struct op_msr)` by static small model counts (`<= 18`). `xenoprof_arch_init` (`nmi_int.c:481`) uses `strlcpy(_cpu_type, cpu_type, XENOPROF_CPU_TYPE_SIZE)`.
  `op_model_athlon.c` loops use `nr_ctrs`/`nr_ctrls` of 4 or 6 against `MAX_COUNTERS=6` and `OP_MAX_COUNTER=8`; `start_ibs` (`356-380`) masks/clamps dom0-supplied `ibs_config` values (note: macro `CTRL_SET_EVENT` at `op_model_athlon.c:49` omits `<< 32` for high event bits 11:8, dom0-only).
  Leads: none.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  Checked all array indexing and index forwarding across `backtrace.c`, `nmi_int.c`, and `op_model_athlon.c` against Xen's MSR handling in `xen/arch/x86/msr.c:288,602`, `xen/arch/x86/hvm/hvm.c:3620,3627,3637`, and `xen/arch/x86/hvm/viridian/synic.c:264`.
  `backtrace.c` and `op_model_athlon.c` contain no guest-indexed arrays (`cpu_msrs[cpu]` and `saved_lvtpc[cpu]` in `nmi_int.c` use host pCPU id).
  In `nmi_int.c:43-79`, `passive_domain_msr_op_checks` computes `index` from guest `msr` via `model->is_arch_pmu_msr` without `evaluate_nospec()` or `array_index_nospec()`, and `passive_domain_do_rdmsr` (`nmi_int.c:66`) forwards that `index` directly to `model->load_msr` (`op_model_ppro.c:265,268`, indexing `msrs[index]`). `passive_domain_do_wrmsr` (`nmi_int.c:77`) is the write twin (`vmx.c:3714-3715` catches `0..7` architecturally, leaving only the mispredicted speculative path after `RDMSR` allocates `vpmu->context`).
  Leads: `X43-0005-02` (and reachability enabled by `X43-0005-01`).

- **c. Double fetch and guest memory copies:**
  Checked `backtrace.c:54-81` and searched all three files for `copy_*_guest`, `guest_handle*`, `get_guest`, `put_guest`.
  Only `dump_guest_backtrace` (`backtrace.c:64,69`) reads guest memory, via `raw_copy_from_guest` into a stack copy (`bufhead32[2]` or `bufhead[2]`) read once per frame (no double fetch). `copy_from_guest_pv` enforces `access_ok`; `copy_from_user_hvm` calls `hvm_copy_from_guest_linear` -> `get_page_from_gfn`, which takes P2M locks inside NMI context (dom0-only path when `backtrace_depth > 0`). Neither `nmi_int.c` nor `op_model_athlon.c` directly accesses guest memory.
  Leads: none.

- **d. Locking, RCU, teardown races, and use-after-free:**
  Checked `nmi_int.c:41-113,143-309`, `backtrace.c:31-145`, and `op_model_athlon.c:118-527`, plus callers in `xen/common/xenoprof.c`, `xen/arch/x86/hvm/vmx/vmx.c`, `xen/arch/x86/hvm/svm/svm.c`, `xen/arch/x86/cpu/vpmu.c`, and `xen/arch/x86/cpu/vpmu_intel.c`.
  `passive_domain_msr_op_checks` (`nmi_int.c:43-57`) omits `is_passive(current->domain)` and checks only `!vpmu_is_set(vpmu, VPMU_PASSIVE_DOMAIN_ALLOCATED)` without checking `VPMU_CONTEXT_ALLOCATED`, `vpmu->context`, or `vpmu->vpmu_lock`. On Intel VMX with `num_counters > 4`, any HVM/PVH guest reaching `passive_domain_do_rdmsr` triggers `ppro_allocate_msr`, which overwrites `vpmu->context` and calls `vpmu_clear(vpmu)`. Under `vpmu=1`, clearing `VPMU_CONTEXT_ALLOCATED` causes `vpmu_arch_destroy` (`vpmu.c:505`) to skip cleanup of `per_cpu(last_vcpu, pcpu)` (`vpmu.c:515-518`), leaving a dangling vCPU pointer dereferenced on CPU offline (`vpmu.c:788-795`).
  Other observations (dom0-only): `allocate_msrs` (`nmi_int.c:162`) walks `for_each_online_cpu` without holding `cpu_maps` lock; `dump_guest_backtrace` (`backtrace.c:64,69`) calls lock-acquiring HVM linear copy from NMI context; `lfsr_value` (`op_model_athlon.c:120`) is updated without synchronization across CPUs.
  `nmi_oprofile_send_virq` (`nmi_int.c:90`) uses atomic `xchg` on `this_cpu(nmi_cont_vcpu)`. `passive_domain_destroy` (`nmi_int.c:81-86`) runs on offline vCPU teardown with immutable `__read_mostly` `model`.
  Leads: `X43-0005-01`.

- **e. Reference counts:**
  Checked all three files for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, and grant references. None manipulate domain, page, or grant refcounts directly.
  Indirectly, under `vpmu=1`, `passive_domain_msr_op_checks` (`nmi_int.c:53-55`) -> `ppro_allocate_msr` clearing `VPMU_CONTEXT_ALLOCATED` causes `vpmu_arch_destroy` to skip `core2_vpmu_destroy`, leaking `pmu_hvm_refcount` (`PMU_OWNER_HVM`, `vpmu_intel.c:813`) along with `vpmu->context` and `vpmu->priv_context`.
  Leads: `X43-0005-01`.

- **f. Error paths leaving state half-updated:**
  Checked `allocate_msrs` (`nmi_int.c:155-179`: rolls back with `free_msrs()`), `nmi_reserve_counters` (`nmi_int.c:196-215`: calls `free_msrs()` if `reserve_lapic_nmi() < 0`), `passive_domain_msr_op_checks` (`nmi_int.c:53-55`: returns 0 on allocation OOM without setting flag), `p4_init`/`ppro_init`/`arch_perfmon_init`/`nmi_init` (`nmi_int.c:312-472`: boot-only; leaves `model`/`cpu_type` NULL on failure), and `ibs_init`/`init_ibs_nmi` (`op_model_athlon.c:449-527`: boot-only; zeroes `ibs_caps` on failure).
  Leads: none beyond `X43-0005-01`.

- **g. Hypercall continuations and preemption:**
  Checked all hypercall-reachable and IPI/NMI loops.
  `xenoprof_arch_init` (`nmi_int.c:476-483`) is O(1).
  Dom0-only / boot-only observations: `nmi_cpu_stop` (`nmi_int.c:297`) executes `mdelay(5000)` inside an IPI callback on unexpected `APIC_LVTPC`; `xenoprof_backtrace` (`backtrace.c:132-145`) iterates dom0-supplied `backtrace_depth` (bounded in practice by monotonic frame pointers and ring-buffer capacity); `init_ibs_nmi` (`op_model_athlon.c:460-490`) scans 65,536 PCI SBDFs at boot only.
  Leads: none.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  Searched all three files. Only one `ASSERT` exists: `ASSERT(is_hvm_vcpu(v))` at `op_model_athlon.c:329` (compiled out under `CONFIG_DEBUG=n`, and dom0-only). No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in the chunk.
  Leads: none.

- **i. Uninitialised data copied to a guest:**
  Checked `xenoprof_arch_init` (`nmi_int.c:476-483`), `passive_domain_do_rdmsr` (`nmi_int.c:59-68`), and `backtrace.c`.
  `xenoprof_op_init` (`xen/common/xenoprof.c:652-671`) initializes the full `struct xenoprof_init` (no padding: two `int32_t` + `char[64]`) via `copy_from_guest` before calling `xenoprof_arch_init`, which populates `*num_events` and `strlcpy`s `cpu_type`; no hypervisor stack bytes leak.
  `passive_domain_do_rdmsr` reads from `xzalloc_array`-zeroed `arch_msr_pair` storage (`op_model_ppro.c:234`).
  Leads: none.

- **j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs:**
  Checked `xen/include/hypercall-defs.c:269`, `xen/common/compat/xenoprof.c`, `backtrace.c:45-81`, `nmi_int.c:43-86,476-483`, and `vmx.c`/`svm.c`.
  `CONFIG_PV32` is unset in `r43`, and `HYPERVISOR_xenoprof_op` has `-` for `hvm32`/`hvm64`, so `compat_xenoprof_op` is unreachable. PV64 stubdomains reach `xenoprof_arch_init` via `XENOPROF_init`.
  Intel VMX HVM/PVH guests (unlike PV and AMD SVM guests) reach `passive_domain_do_rdmsr` (`vmx.c:3410`) and `passive_domain_do_wrmsr` (`vmx.c:3725`) on the `default:` MSR intercept branch; `vmx_msr_read_intercept` (`vmx.c:3400`) covers only `MSR_P6_EVNTSEL(0..3)` whereas `vmx_msr_write_intercept` (`vmx.c:3715`) covers `0..7`, creating the HVM/PVH read-only escape into `passive_domain_do_rdmsr`.
  `is_32bit_vcpu` and `dump_guest_backtrace` (`backtrace.c:45-81`) distinguish HVM (`!hvm_long_mode_active`) and PV (`is_pv_32bit_vcpu`) and zero-extend 32-bit frame fields.
  Leads: `X43-0005-01`, `X43-0005-02`.

- **k. XSM and privilege checks:**
  Checked `do_xenoprof_op` (`xen/common/xenoprof.c:734-742`) and `passive_domain_msr_op_checks` (`nmi_int.c:43-57`).
  In `do_xenoprof_op`, dummy `xsm_profile(XSM_HOOK, ...)` returns 0, while `!NONPRIV_OP(op)` and `XENOPROF_enable_virq`'s arch call (`xen/common/xenoprof.c:836`) enforce `current->domain == xenoprof_primary_profiler` (restricted to `is_hardware_domain(d)` at `xen/common/xenoprof.c:666-669`), blocking stub domains and driver domains from all privileged ops.
  In contrast, `passive_domain_msr_op_checks` (`nmi_int.c:43-57`) lacks any `is_passive(current->domain)` or privilege/XSM check, allowing unprivileged HVM/PVH domains on Intel VMX to invoke passive-domain xenoprof allocation and MSR load hooks.
  Leads: `X43-0005-01`.

- **l. Chunk's XSA history:**
  `xsa-history.tsv` records no XSAs directly on `backtrace.c`, `nmi_int.c`, or `op_model_athlon.c`. Checked the four `xen/common/xenoprof.c` XSAs against this chunk:
  - XSA-146 / XSA-152 (`95e7415843b9`, rate-limited logging): all `printk` calls in X43-0005 are boot-only (`__init`) or dom0-only (`nmi_cpu_stop`); none are guest-triggerable.
  - XSA-151 (`6e97c4b37386`, teardown memory leak): under `vpmu=1`, `passive_domain_msr_op_checks` -> `ppro_allocate_msr` overwrites `vpmu->context` and clears `VPMU_CONTEXT_ALLOCATED`, leaking both `vpmu->context` and `vpmu->priv_context` on teardown (`X43-0005-01`).
  - XSA-313 (`0763a7ebfcda`, `50ef9a3cb2`, `7f6a6e8c0a`, uninitialized shared memory and shared-buffer index bounds): `xenoprof_arch_init` writes into a guest-copied stack struct with no padding; `passive_domain_do_rdmsr` reads `xzalloc_array`-zeroed memory; `backtrace.c` delegates buffer bounds to `xenoprof_add_sample`.
  Leads: `X43-0005-01`.
