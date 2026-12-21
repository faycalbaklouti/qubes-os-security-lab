# Bug-class checklist for X44-0324

Scope: `intel_ctxt_switch_masking` (`xen/arch/x86/cpu/intel.c:207-247`, re-classed `G`), plus memory-safety review across all 22 functions (`intel.c:1-676`, `intel_cacheinfo.c:1-265`).

- **a. Sizes, counts, indices:** `intel_ctxt_switch_masking` uses fixed bitmasks only. In boot/D0 helpers, `intel_log_freq` guards `val / eax` with `ecx && ebx && eax` and bounds `core_factors[]` (`< ARRAY_SIZE` / `<= 4`), `init_intel_perf` bounds `nr_cnt` to `2..32` with 64-bit `1UL << nr_cnt`, and `init_intel_cacheinfo` scans `dp[1..15]` inside 16-byte `regs[4]` and walks null-terminated `cache_table[50]`. Clean.
- **b. Speculative array indices:** No guest-controlled array indexing in the chunk. Clean.
- **c. Guest memory / double fetch:** No guest memory copies; `intel_ctxt_switch_masking` reads Xen-owned `next->arch.pv.ctrlreg[4]` and `nextd->arch.pv.cpuidmasks`. Clean.
- **d. Locking, RCU, teardown, UAF:** `this_cpu(cpuidmasks)` is per-CPU in non-preemptible hypervisor context; `d->arch.pv.cpuidmasks` is allocated in `pv_domain_initialise` and freed in `pv_domain_destroy` after vCPU teardown. Clean.
- **e. Reference counts:** None acquired or released in chunk. Clean.
- **f. Error paths:** `intel_ctxt_switch_masking` is void with no error path; `cpuid4_cache_lookup` returns `-EIO` without writing `this_leaf`, and both callers (`intel_cacheinfo.c:145`, `sysctl.c:46,201`) check the return before reading `info.size`. Clean.
- **g. Continuations and preemption:** `intel_ctxt_switch_masking` is O(1) (up to 3 cached `wrmsrl`). Clean.
- **h. ASSERT / BUG / panic:** None reachable by guests. Clean.
- **i. Uninitialized copies to guest:** None in chunk; `l3_cache_get` zeroes output on error in `sysctl.c:201` (dom0 only). Clean.
- **j. 32-bit compat / PV vs HVM / PVH:** `CONFIG_PV32=n` in Qubes; HVM/PVH take `&cpuidmask_defaults`; PV64 stubdoms use `nextd->arch.pv.cpuidmasks` and `CR4.OSXSAVE` gated by `pv_fixup_guest_cr4`. Clean.
- **k. XSM:** `cpuid4_cache_lookup` sysctl path is behind `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`, dom0 only). Clean.
- **l. XSA history:** `xsa-history.tsv` lists XSA-435 (`2dd06b4ea108`) on `intel.c` (hiding `CLWB` on `INTEL_SKYLAKE_X` in `init_intel:660-661`). Fix is intact in `r44` and upstream; no related defect found. Clean.
