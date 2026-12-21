# Findings for Chunk X43-0098

## LEAD X43-0098-01 | xen/lib/x86/cpuid.c:305 | [code-note] Out-of-bounds read past deep_features bitmap on synthetic CPU capability lookup

Classification: `code-note` (not security; boot/dom0 only, no untrusted guest, stub domain, or driver domain reachability).

### Summary

`x86_cpu_policy_lookup_deep_deps(uint32_t feature)` tests `feature` against `static const uint32_t deep_features[] = INIT_DEEP_FEATURES` using `test_bit(feature, deep_features)` without checking that `feature < FEATURESET_NR_ENTRIES * 32` (608 bits / 76 bytes in `r43` and `r44`). During boot, `setup_clear_cpu_cap(unsigned int cap)` accepts any capability index in `0 .. NCAPINTS * 32 - 1` (including synthetic `X86_SYNTH(...)` capabilities `608..638` and bug bits `X86_BUG(...)` `640..671`) and passes `cap` directly to `x86_cpu_policy_lookup_deep_deps(cap)`. On `x86-64`, `variable_test_bit()` executes `btl %[nr], %[addr]` against `deep_features`, reading 4 bytes past the end of the 76-byte `.rodata` array (`deep_features[19]`) whenever a synthetic capability is cleared at boot.

### Vulnerable Code

`xen/lib/x86/cpuid.c:294-306` (`r43`):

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

`xen/arch/x86/cpu/common.c:62-77` (`r43`):

```c
void __init setup_clear_cpu_cap(unsigned int cap)
{
	const uint32_t *dfs;
	unsigned int i;

	if (__test_and_set_bit(cap, cleared_caps))
		return;

	if (test_bit(cap, forced_caps))
		printk("%pS clearing previously forced feature %#x\n",
		       __builtin_return_address(0), cap);

	__clear_bit(cap, boot_cpu_data.x86_capability);
	dfs = x86_cpu_policy_lookup_deep_deps(cap);
```

`xen/arch/x86/include/asm/cpufeatures.h:8-21` (`r43`):

```c
#define FSCAPINTS FEATURESET_NR_ENTRIES
#define X86_NR_SYNTH 1
#define X86_SYNTH(x) (FSCAPINTS * 32 + (x))

XEN_CPUFEATURE(CONSTANT_TSC,      X86_SYNTH( 0)) /* 608 */
XEN_CPUFEATURE(NONSTOP_TSC,       X86_SYNTH( 1)) /* 609 */
XEN_CPUFEATURE(TSC_RELIABLE,      X86_SYNTH( 4)) /* 612 */
XEN_CPUFEATURE(CPUID_FAULTING,    X86_SYNTH( 6)) /* 614 */
```

`xen/tools/gen-cpuid.py` generates `FEATURESET_NR_ENTRIES = 19` and populates `INIT_DEEP_FEATURES` with exactly `19` `uint32_t` words (608 bits, 76 bytes). `cleared_caps` and `boot_cpu_data.x86_capability` are sized to `NCAPINTS = FSCAPINTS + X86_NR_SYNTH + X86_NR_BUG = 21` words (672 bits), whereas `deep_features` has only `19` words. In `xen/arch/x86/include/asm/bitops.h:298-315`, `test_bit(feature, deep_features)` dispatches to `variable_test_bit()` (`btl %[nr], %[addr]`), whose only compile-time check (`bitop_bad_size`) checks element size `>= 4` bytes and does not check the bit offset. For `feature` in `608..638`, `btl` reads the 32-bit word at `deep_features + 4 * (feature >> 5)` = `deep_features[19]` (byte offset `+76..+79`), past the end of `deep_features`. The non-Xen userspace fallback `test_bit()` in `xen/lib/x86/private.h:30-35` (`addr[bit / 8] & (1u << (bit % 8))`) also lacks an upper bound.

If the out-of-bounds `.rodata` bit happens to be `0`, the function returns `NULL`. If it happens to be `1`, execution enters the binary search over `deep_deps[]` (`xen/lib/x86/cpuid.c:309-320`), whose entries only contain architectural features `< 608`, so the loop finishes without a match and still returns `NULL`.

### Call Paths

No untrusted domain reaches this function. All triggering call sites are boot-time (`__init` or boot-only notifier) calls to `setup_clear_cpu_cap()`:

1. `intel_init_levelling()` (`xen/arch/x86/cpu/intel.c:272`) or `amd_init_levelling()` (`xen/arch/x86/cpu/amd.c:296`, when `cpu_has_hypervisor` is set) -> `probe_cpuid_faulting()` (`xen/arch/x86/cpu/common.c:138`) -> `setup_clear_cpu_cap(X86_FEATURE_CPUID_FAULTING)` (`cap = 614`) -> `x86_cpu_policy_lookup_deep_deps(614)` (`xen/lib/x86/cpuid.c:305`).
2. `verify_tsc_reliability()` (`xen/arch/x86/time.c:2399`, when `tsc_max_warp != 0`) -> `setup_clear_cpu_cap(X86_FEATURE_TSC_RELIABLE)` (`cap = 612`) -> `x86_cpu_policy_lookup_deep_deps(612)` (`xen/lib/x86/cpuid.c:305`).
3. `tsc_check_writability()` (`xen/arch/x86/time.c:2355`, when TSC is not or only partially writable) -> `setup_clear_cpu_cap(X86_FEATURE_CONSTANT_TSC)` (`cap = 608`) -> `x86_cpu_policy_lookup_deep_deps(608)` (`xen/lib/x86/cpuid.c:305`).
4. `mwait_idle_cpu_init()` (`xen/arch/x86/cpu/mwait-idle.c:1841`, when C-state > 2, `!NONSTOP_TSC`, and `!pm_idle_save`) -> `setup_clear_cpu_cap(X86_FEATURE_TSC_RELIABLE)` (`cap = 612`) -> `x86_cpu_policy_lookup_deep_deps(612)` (`xen/lib/x86/cpuid.c:305`).
5. `tsc_parse()` (`xen/arch/x86/time.c:2700-2705`, non-default command line `tsc=unstable` or `tsc=skewed`) -> `setup_clear_cpu_cap(CONSTANT_TSC / NONSTOP_TSC / TSC_RELIABLE)` (`cap = 608, 609, 612`) -> `x86_cpu_policy_lookup_deep_deps(cap)` (`xen/lib/x86/cpuid.c:305`).

Other callers of `x86_cpu_policy_lookup_deep_deps()` are bounded to `< FEATURESET_NR_ENTRIES * 32`:
- `sanitise_featureset()` (`xen/arch/x86/cpu-policy.c:181`) iterates bits populated only from `deep_features[0..FSCAPINTS-1]`.
- `xc_cpuid_apply_policy()` (`tools/libs/guest/xg_cpuid_x86.c:696`) loops `b < sizeof(disabled_features) * CHAR_BIT` (`608`).

### Preconditions Under Qubes OS Defaults

- Qubes OS 4.3.2 default Xen configuration (`xen/.config`): `CONFIG_XSM` is not set (dummy policy), `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32` is not set, `CONFIG_DEBUG` is not set.
- Qubes OS 4.3.2 default Xen command line (`GRUB_CMDLINE_XEN_DEFAULT` + `CONFIG_CMDLINE`): `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 ept=exec-sp spec-ctrl=unpriv-mmio`. Neither `tsc=unstable` nor `tsc=skewed` is enabled by default.
- Paths 1-4 depend only on host CPU/platform properties at boot with no non-default Xen options:
  - Path 1 triggers automatically on Intel CPUs without CPUID faulting support (missing `MSR_INTEL_PLATFORM_INFO` bit 31 or `MSR_INTEL_MISC_FEATURES_ENABLES`), or on virtualized/nested AMD Xen (`cpu_has_hypervisor` true) where `MSR_INTEL_PLATFORM_INFO` is absent or does not advertise CPUID faulting.
  - Path 2 triggers on hosts where `tsc_check_reliability()` observes non-zero `tsc_max_warp`.
  - Path 3 triggers when `TSC_RELIABLE` is not set and `MSR_IA32_TSC` is not fully writable.
  - Path 4 triggers on Intel CPUs using `mwait-idle` with C-states deeper than C2 when `NONSTOP_TSC` is absent.
- No guest, stub domain, or driver domain can trigger any of these paths.

### Duplicate Search and Cross-Tree Status

- Newest upstream tree (`/srv/qubes-lab/repos/xen`, branch `dev-qubes`, HEAD `119f9b8f47`): still present. Commit `7326c17254` ("x86/cpu-policy: move CPU policy library code") moved `xen/lib/x86/cpuid.c` to `xen/arch/x86/lib/cpu-policy/cpuid.c`; `x86_cpu_policy_lookup_deep_deps()` at `xen/arch/x86/lib/cpu-policy/cpuid.c:294-323` is unchanged since `fea2fab963` / `1b67fccf3b` and still lacks a bounds check before `test_bit(feature, deep_features)`. `setup_clear_cpu_cap()` at `xen/arch/x86/cpu/common.c:54-83` still calls `x86_cpu_policy_lookup_deep_deps(cap)` directly on `X86_SYNTH(...)` values.
- `r44` tree (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/lib/cpu-policy/cpuid.c:305`): identical unguarded `test_bit(feature, deep_features)` with `FEATURESET_NR_ENTRIES = 19` and `X86_SYNTH` starting at `608`.
- `xsa-history.tsv`: no XSAs touch `xen/lib/x86/cpuid.c` or `xen/arch/x86/lib/cpu-policy/cpuid.c`.
- Public tracker (`/srv/qubes-lab/tracker`): grep for `x86_cpu_policy_lookup_deep_deps` returned no hits.
- Unit tests (`tools/tests/cpu-policy/test-cpu-policy.c`): no tests exercise `x86_cpu_policy_lookup_deep_deps()`.

### Variant Check

Checked `xenidx.py similar r43:xen/lib/x86/cpuid.c:x86_cpu_policy_lookup_deep_deps` and `xenidx.py query --tree r43 "test_bit on fixed-size CPU feature bitmap without bounds check"`:
- `sanitise_featureset()` (`xen/arch/x86/cpu-policy.c:159`): `disabled_features` only sets bits from `deep_features[0..FSCAPINTS-1]`, so indices remain `< 608`.
- `parse_cpuid()` / `_parse_xen_cpuid()` / `_parse_dom0_cpuid()` (`xen/arch/x86/cpu-policy.c:56-142`): `feature_names[]` contains only `cpufeatureset.h` features (`< 608`).
- `boot_cpu_has()` / `cpu_has()` (`xen/arch/x86/include/asm/cpufeature.h:46-54`): test against `x86_capability[NCAPINTS]`, which covers `FSCAPINTS + X86_NR_SYNTH + X86_NR_BUG`.
- No other functions in chunk `X43-0098` contain a similar bitmap OOB read.

### Suggested Fix (Description Only)

Add an upper-bound check in `x86_cpu_policy_lookup_deep_deps()` before `test_bit(feature, deep_features)` (returning `NULL` when `feature >= ARRAY_SIZE(deep_features) * 32` or `feature >= FEATURESET_NR_ENTRIES * 32`), and optionally avoid calling `x86_cpu_policy_lookup_deep_deps(cap)` in `setup_clear_cpu_cap()` when `cap >= FSCAPINTS * 32`.

### Ratings

- `defect: low`: Real out-of-bounds 32-bit read past a 76-byte static const `.rodata` array (`deep_features[19]`), but read-only inside Xen's mapped `.rodata` section; even if the out-of-bounds bit is set, the subsequent binary search over `deep_deps[]` fails to match any key `< 608` and still returns `NULL`, and no untrusted domain can trigger it.
- `trigger under Qubes defaults: medium`: Triggers automatically during boot with Qubes 4.3.2 defaults on Intel CPUs without CPUID faulting, nested/virtualized AMD Xen (`cpu_has_hypervisor`), or hosts hitting TSC warp, non-writable TSC, or deep C-state without `NONSTOP_TSC`, but not on bare-metal modern Intel CPUs with CPUID faulting and reliable TSC or bare-metal AMD CPUs with reliable TSC.
