# Findings for X44-0284 (r44, class D0)

## LEAD X44-0284-01 | xen/arch/x86/lib/cpu-policy/cpuid.c:306 | code-note: out-of-bounds read past deep_features[] in x86_cpu_policy_lookup_deep_deps()

- **Classification:** `code-note` (memory-safety defect reachable only during Xen boot or from dom0; not reachable by an untrusted HVM/PVH qube, stub domain, or driver domain, so not a security issue under the Qubes OS threat model).
- **Affected code (`xen/arch/x86/lib/cpu-policy/cpuid.c:294-308`):**
  ```c
  const uint32_t *x86_cpu_policy_lookup_deep_deps(uint32_t feature)
  {
      static const uint32_t deep_features[] = INIT_DEEP_FEATURES;
      static const struct {
          uint32_t feature;
          uint32_t fs[FEATURESET_NR_ENTRIES];
      } deep_deps[] = INIT_DEEP_DEPS;
      unsigned int start = 0, end = ARRAY_SIZE(deep_deps);

      BUILD_BUG_ON(ARRAY_SIZE(deep_deps) != NR_DEEP_DEPS);

      /* Fast early exit. */
      if ( !test_bit(feature, deep_features) )
          return NULL;
  ```
- **What goes wrong:** `deep_features[]` is sized to `FEATURESET_NR_ENTRIES` (`19`) `uint32_t` words (`76` bytes, bits `0..607`). `x86_cpu_policy_lookup_deep_deps(uint32_t feature)` performs no upper-bound check (`feature >= FEATURESET_NR_ENTRIES * 32` or `sizeof(deep_features) * 8`) before calling `test_bit(feature, deep_features)`. In Xen (`__XEN__`), `test_bit()` calls `variable_test_bit()` (`xen/arch/x86/include/asm/bitops.h:281-296`), which executes `btl %[nr], %[addr]` with a signed 32-bit bit offset; for `feature` in `608..639`, it reads `((const uint32_t *)deep_features)[19]`, 4 bytes past the end of `deep_features[]` in `.rodata`. In the non-Xen build (`xen/arch/x86/lib/cpu-policy/private.h:25-30`), `test_bit()` evaluates `addr[bit / 8] & (1u << (bit % 8))`, likewise reading out of bounds past the 76-byte array for any `feature >= 608`. If the out-of-bounds bit happens to be set, execution falls into the binary search over `deep_deps[]` (`0..29`), finds no entry with `feature >= 608`, and still returns `NULL`; however, the OOB read itself is undefined behavior and a global-buffer-overflow under sanitizers.
- **Reach path in Xen (boot-only `__init`, not attacker-reachable):**
  1. `__start_xen()` (`xen/arch/x86/setup.c:2050`) -> `identify_cpu(&boot_cpu_data)` (`xen/arch/x86/cpu/common.c:457`) -> `intel_init_levelling()` (`xen/arch/x86/cpu/intel.c:265`) or `amd_init_levelling()` (`xen/arch/x86/cpu/amd.c:241`) -> `probe_cpuid_faulting()` (`xen/arch/x86/cpu/common.c:115-130`) -> `setup_clear_cpu_cap(X86_FEATURE_CPUID_FAULTING)` (`common.c:129`, `cap = X86_SYNTH(6) = 614`).
  2. Additional boot paths passing `X86_SYNTH(...)` capabilities (`>= FSCAPINTS * 32 = 608`) to `setup_clear_cpu_cap()`:
     - `init_xen_time()` (`xen/arch/x86/setup.c:2121`, `xen/arch/x86/time.c:2588`) -> `tsc_check_writability()` (`time.c:2483`) -> `setup_clear_cpu_cap(X86_FEATURE_CONSTANT_TSC)` (`608`);
     - `verify_tsc_reliability()` (`time.c:2527`) -> `setup_clear_cpu_cap(X86_FEATURE_TSC_RELIABLE)` (`612`);
     - `tsc_parse()` (`time.c:2848-2853`) -> `setup_clear_cpu_cap(X86_FEATURE_CONSTANT_TSC / NONSTOP_TSC / TSC_RELIABLE)` (`608`, `609`, `612`);
     - `mwait_idle_cpu_init()` (`xen/arch/x86/cpu/mwait-idle.c:1989`) -> `setup_clear_cpu_cap(X86_FEATURE_TSC_RELIABLE)` (`612`).
  3. `setup_clear_cpu_cap(unsigned int cap)` (`xen/arch/x86/cpu/common.c:54-67`) indexes `cleared_caps[NCAPINTS]` (22 words, covering `X86_SYNTH` and `X86_BUG`) and calls `x86_cpu_policy_lookup_deep_deps(cap)` directly at line 67 without checking `cap < FSCAPINTS * 32` (unlike `setup_force_cpu_cap()` at `common.c:101`, which checks `if (cap < FSCAPINTS * 32)`).
  4. `x86_cpu_policy_lookup_deep_deps(cap)` (`xen/arch/x86/lib/cpu-policy/cpuid.c:306`) calls `test_bit(cap, deep_features)` with `cap >= 608`, reading 4 bytes past `deep_features[19]`.
- **Preconditions under Qubes defaults:**
  - Untrusted guest / stubdom / driver-domain reachability: none. `setup_clear_cpu_cap()` is `__init` (freed after boot). Runtime callers of `x86_cpu_policy_lookup_deep_deps()` are `sanitise_featureset()` (`xen/arch/x86/cpu-policy.c:181`, dom0 `XSM_PRIV` domctl only, bounded to `i < FSCAPINTS * 32`) and `xc_cpuid_apply_policy()` (`tools/libs/guest/xg_cpuid_x86.c:682`, dom0 toolstack only, bounded to `b < FEATURESET_NR_ENTRIES * 32`).
  - Boot-time trigger conditions under Qubes defaults (`CONFIG_XSM=n`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32=n`): hit during host boot whenever Xen clears a synthetic capability bit, e.g., on Intel CPUs without CPUID faulting, virtualized Intel/AMD CPUs without emulated CPUID faulting, systems where TSC is writable or exhibits warp, `mwait-idle` without `NONSTOP_TSC`, or Xen boot option `tsc=unstable` / `tsc=skewed`.
- **Decisive observation (if verified later):** Adding `if ( feature >= FEATURESET_NR_ENTRIES * 32 )` (or `ARRAY_SIZE(deep_features) * 32`) / compiling `x86_cpu_policy_lookup_deep_deps()` with ASan/UBSan and invoking it with `X86_FEATURE_CPUID_FAULTING` (614) or `X86_FEATURE_CONSTANT_TSC` (608) immediately reports a global-buffer-overflow read at `cpuid.c:306` before the guard and passes cleanly after adding the bounds check.
- **Duplicate search:**
  - Newest upstream tree (`QubesOS/xen` `HEAD` `119f9b8f47a2`, `4.23-dev-636-g119f9b8f47`): unchanged; both `xen/arch/x86/lib/cpu-policy/cpuid.c:294-323` and `xen/arch/x86/cpu/common.c:54-85` still lack any upper-bound check before `test_bit(feature, deep_features)`. `git log -L 294,323:xen/arch/x86/lib/cpu-policy/cpuid.c` shows the function has had this exact `test_bit` since its introduction in `fea2fab96356` (2018-06-21) and rename in `1b67fccf3b02` (2023-04-03).
  - `xsa-history.tsv`: no XSAs recorded against `xen/arch/x86/lib/cpu-policy/cpuid.c` or `xen/lib/x86/cpuid.c`.
  - Tracker (`/srv/qubes-lab/tracker`): not previously reported (earlier lane `XF44-0323` marked `setup_clear_cpu_cap` unreachable without flagging the OOB read in `x86_cpu_policy_lookup_deep_deps`).
- **Other tree (`r43`, Xen 4.19.6):** Same defect present in `xen/lib/x86/cpuid.c:294-323` (`FEATURESET_NR_ENTRIES == 19`, `setup_clear_cpu_cap` in `xen/arch/x86/cpu/common.c:62-75` passes `cap` unchecked).
- **Variant check (`xenidx.py similar` and `query`):**
  - Checked `sanitise_featureset()` (`xen/arch/x86/cpu-policy.c:159-192`): `disabled_features` only sets bits in words `0..FSCAPINTS-1`, so `i < 608` — clean.
  - Checked `xc_cpuid_apply_policy()` (`tools/libs/guest/xg_cpuid_x86.c:678-682`): `b < sizeof(disabled_features) * CHAR_BIT` (`608`) — clean.
  - Checked `boot_cpu_has()` / `cpu_has()` (`xen/arch/x86/include/asm/cpufeature.h:107-115`): operates on `x86_capability[NCAPINTS]` (covers synthetic and bug bits) — clean.
  - Checked `_parse_xen_cpuid()` / `_parse_dom0_cpuid()` (`xen/arch/x86/cpu-policy.c:119-142`): `feature_names[]` contains only architectural features `< FSCAPINTS * 32` — clean.
  - Checked `setup_force_cpu_cap()` (`xen/arch/x86/cpu/common.c:87-103`): checks `if (cap < FSCAPINTS * 32)` before calling `calculate_host_cpu_policy()` — clean.
- **Ratings:**
  - `defect: medium` — Clear, unconditional out-of-bounds `.rodata` read (4 bytes past `deep_features[19]`) on real Xen boot paths calling `setup_clear_cpu_cap()` with `X86_SYNTH` bits, and on any direct caller passing `feature >= 608`; read-only and masked functionally by the subsequent binary search returning `NULL`, so low crash likelihood in non-sanitized release builds, but genuine memory-safety UB.
  - `trigger under Qubes defaults: low` — Not triggerable by any untrusted domain (boot-only `__init` path; no security impact). Even at host boot, modern bare-metal Intel Qubes hosts have CPUID faulting and reliable TSC, and bare-metal AMD hosts skip `probe_cpuid_faulting()`; it triggers only on hosts lacking CPUID faulting, virtualized/nested hosts without emulated CPUID faulting, systems with writable/warping TSC, `mwait-idle` without `NONSTOP_TSC`, or `tsc=unstable`/`tsc=skewed`.

---

## Non-memory-safety notes (not leads)

During the full pass over all 16 functions in `X44-0284`, three minor dom0-only non-memory-safety quirks were observed and excluded as leads because none is attacker-reachable and none causes memory corruption:
1. `x86_cpu_policy_clear_out_of_range_leaves()` (`cpuid.c:245,262`): `p->basic.max_leaf + 1` and `p->feat.max_subleaf + 1` wrap to `0` in `uint32_t` if set to `UINT32_MAX`, causing `zero_leaves()` to zero all in-bounds entries `0..last` (clearing `feat.max_subleaf` to `0` before `x86_cpu_policies_are_compatible()` checks it). All `memset` writes remain strictly within `p->basic.raw` and `p->feat.raw`.
2. `x86_cpuid_copy_from_buffer()` (`copy-from-buffer.c:124,131`): `p->hv_limit = l.a` and `p->hv2_limit = l.a` silently truncate `uint32_t` to `uint8_t`.
3. `x86_cpu_policy_fill_native()` (`cpuid.c:117-239`): does not zero `*p` before populating leaves; safe for static BSS `raw_cpu_policy` at boot (though stale fields would survive if a late microcode update ever shrank `max_leaf`, and userspace callers like `tools/tests/cpu-policy/test-cpu-policy.c:105` must zero `*p` beforehand).
