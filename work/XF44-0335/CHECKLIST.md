# Bug-class checklist for X44-0335

Applies items a-l from `XEN-FINDER.template.md` METHOD step 4 to the two functions re-classed to `G` (`hv_scale_tsc` in `xen/arch/x86/include/asm/guest/hyperv.h:26-42` and `hypervisor_flush_tlb` in `xen/arch/x86/include/asm/guest/hypervisor.h:56-60`), plus a chunk-wide code-note check across all 358 lines and 22 functions (including the non-built `#ifdef CONFIG_XEN_GUEST` hypercall wrappers and macros in `xen-hcall.h`).

- **a. Sizes, counts, and indices (overflow, truncation, signedness, bounds):**
  - `hv_scale_tsc(uint64_t tsc, uint64_t scale, int64_t offset)` (`hyperv.h:26-42`): computes `((uint128_t)tsc * scale) >> 64` via x86-64 `mulq %[scale]` (`+a` for `tsc`, `=d` for high 64-bit `result`, `rm` for `scale`). `mulq` never faults on any 64-bit operands. Even if GCC allocates `[scale]` in `%rdx`, `mulq %rdx` reads `%rdx` before writing `%rdx:%rax`, so no earlyclobber is required; `cc` is implicitly clobbered on x86. The return expression `result + offset` converts `int64_t offset` to `uint64_t` per C usual arithmetic conversions and performs well-defined modulo-2^64 unsigned addition with no UB. Caller `trc_val()` (`viridian/time.c:86`) divides by `d->arch.tsc_khz` (non-zero, initialized in `tsc_set_info`, outside this chunk).
  - `hypervisor_flush_tlb()` (`hypervisor.h:56-60`): ignores all parameters and returns `-EOPNOTSUPP`.
  - `HV_HCALL_MFN` (`hyperv.h:14`, unused under `!CONFIG_HYPERV_GUEST`): `(((1ULL << paddr_bits) - 1) >> HV_HYP_PAGE_SHIFT)`; `paddr_bits <= 52 < 64` on x86-64.
  - `_hypercall64_{1..4}` and `xen_hypercall_*` (`xen-hcall.h:29-178`, not built): `hcall` constants are small non-negative integers (zero-extended into `%rax`), arguments cast to `(long)` matching 64-bit register constraints. `xen_hypercall_vcpu_op` returns `int` (standard Xen errno range). No overflow or truncation defect.
- **b. Guest-controlled array indices without `array_index_nospec()`:**
  - None of the 22 functions or macros in `hyperv.h`, `hypervisor.h`, or `xen-hcall.h` performs any array indexing.
- **c. Guest memory reads/writes (double fetch, `copy_*_guest`, handles):**
  - Neither `hv_scale_tsc()` nor `hypervisor_flush_tlb()` accesses guest memory. All `xen_hypercall_*` functions in `xen-hcall.h` are not built (`CONFIG_XEN_GUEST` unset) and pass Xen's own kernel pointers to an outer L0 hypervisor with `"memory"` clobber on `asm volatile`.
- **d. Locking, RCU, teardown races, UAF:**
  - `hv_scale_tsc()` and `hypervisor_flush_tlb()` are pure stateless inline functions taking scalar values (or ignoring pointer arguments) with no lock or pointer dereference. No other function in the chunk holds locks or caches pointers.
- **e. Reference counts:**
  - None of the 22 functions acquires or releases page, domain, grant, or RCU references.
- **f. Error paths leaving state half-updated:**
  - `hv_scale_tsc()` and `hypervisor_flush_tlb()` have no error branches or side effects. In `xen_hypercall_hvm_get_param()` (`xen-hcall.h:155-167`, not built), `*value` is written only when `ret == 0`.
- **g. Hypercall continuations, preemption, unbounded work:**
  - `hv_scale_tsc()` executes a single `mulq` + `add` (O(1)). `hypervisor_flush_tlb()` returns constant `-EOPNOTSUPP` (O(1)). No loops or continuations exist in any of the three headers.
- **h. `ASSERT()`, `BUG()`, `domain_crash()`, `panic()` paths:**
  - `hv_scale_tsc()` and `hypervisor_flush_tlb()` contain no assertions or crash calls.
  - `hypervisor_setup()` (`hypervisor.h:52`), `hypervisor_resume()` (`hypervisor.h:54`), `xen_hypercall_console_write()` (`xen-hcall.h:189`), and `xen_hypercall_shutdown()` (`xen-hcall.h:194`) contain `ASSERT_UNREACHABLE()`. None is guest-reachable: `hypervisor_resume` and `xen_hypercall_console_write` are not built; `hypervisor_setup` is boot-only behind `if ( hypervisor_name )` where `hypervisor_probe()` returned `NULL`; `xen_hypercall_shutdown` is dom0-only behind `reboot_type == BOOT_XEN` which cannot be set when `xen_guest == 0`. Moreover, Qubes builds with `# CONFIG_DEBUG is not set`, which defines `NDEBUG` (`xen/include/xen/config.h:89`) and compiles `ASSERT_UNREACHABLE()` to `do { } while (0)` (`xen/include/xen/bug.h:146`).
- **i. Uninitialized data copied to guest:**
  - `hv_scale_tsc()` returns a fully computed `uint64_t`. `hypervisor_flush_tlb()` returns a constant `int`. All stack structs in the non-built `xen-hcall.h` wrappers (`sched_shutdown`, `evtchn_send`, `evtchn_unmask`, `xen_hvm_param`, `xen_hvm_evtchn_upcall_vector`) use designated initializers (zeroing remaining fields; `-fzero-init-padding-bits=all` is also enabled in `xen/Makefile:399`).
- **j. 32-bit compat, PV vs HVM vs PVH differences, other vCPUs:**
  - `hv_scale_tsc()` runs inside 64-bit Xen regardless of guest bitness (32-bit or 64-bit HVM guests). `hypervisor_flush_tlb()` ignores all arguments across PV, HVM, and PVH callers.
- **k. XSM checks:**
  - Neither G-class function performs a privileged operation. `HVM_PARAM_VIRIDIAN` cannot be set by a guest (`hvm_allow_set_param()` in `xen/arch/x86/hvm/hvm.c:4130-4205`), and `hv_scale_tsc()` only computes guest-visible reference time for domains where dom0 enabled Viridian.
- **l. Chunk XSA history (`xsa-history.tsv`):**
  - `hyperv.h` and `hypervisor.h`: no XSAs in `xsa-history.tsv`.
  - `xen-hcall.h`: touched by XSA-466 and XSA-469 (`ef30ffe0a0f7`, "x86/guest: Remove use of the Xen hypercall_page"). Verified against newest upstream `xen` (`119f9b8f47`, identical sha256 to `r44`): all four `_hypercall64_{1..4}` macros replaced `"call hypercall_page + %c[offset]"` with `ALTERNATIVE_2("call early_hypercall", "vmmcall", ALT_NOT(X86_FEATURE_USE_VMCALL), "vmcall", X86_FEATURE_USE_VMCALL)`, and `early_hypercall` (`xen/arch/x86/guest/xen/hypercall.S`) saves and restores all caller-saved registers across `early_hypercall_setup`. The fix is complete in all four macros, and the entire `#ifdef CONFIG_XEN_GUEST` block is not built in Qubes (`# CONFIG_XEN_GUEST is not set`).
