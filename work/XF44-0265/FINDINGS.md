No leads

## Review summary

Chunk `X44-0265` (`xen/arch/x86/cpu-policy.c:1-1131`, 25 functions, tree `r44`) remains class `D0`:

- 0 functions are reachable by an HVM/PVH qube, a PV64 stub domain, or a PCI-passthrough driver domain (directly or via dom0-forwarded untrusted data). All runtime callers are gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`) or `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`), which under Qubes defaults (`CONFIG_XSM` disabled) permit only `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:99-101`).
- 24 functions are `unreachable` (17 boot-only `__init`, 7 dom0-only/boot) and 1 function (`build_assertions`) is `not-built` (`built=no`).
- No clear memory-safety defect (`code-note`) was found in any of the 25 functions.

## Memory-safety and invariant checks performed

- `zero_leaves` (153-157): unlike `xen/arch/x86/lib/cpu-policy/cpuid.c:8`, this file-local helper omits an `if (first <= last)` guard before `memset(&l[first], 0, sizeof(*l) * (last - first + 1))`. All four call sites were checked: `(0x2, 0x3)` and `(0x9, 0xa)` in `basic.raw[14]`, `(0xb, 0x18)` in `extd.raw[34]`, and `(i, 5)` inside `i < ARRAY_SIZE(p->cache.raw)` (`6`). All satisfy `first <= last < ARRAY_SIZE`.
- `sanitise_featureset` (159-192): `disabled_features` is zero-initialized and rounded up to an `unsigned long` multiple (`ROUNDUP(FSCAPINTS, sizeof(unsigned long)/sizeof(uint32_t))`) so `bitmap_for_each` never reads past the stack array. Every bit set in `deep_features[]` is guaranteed by `xen/tools/gen-cpuid.py:387,466-474` to be a key in `deep_deps[]`, so `x86_cpu_policy_lookup_deep_deps(i)` cannot return `NULL` (`ASSERT(dfs)` at line 183).
- `recalculate_xstate` (194-254): clears `p->xstate`, returns immediately when `!p->basic.xsave`, and sets `xstates` only from `X86_XCR0_{YMM,BNDREGS,BNDCSR,OPMASK,ZMM,HI_ZMM,PKRU,TILE_CFG,TILE_DATA}` (bits 2..18). With `BUILD_BUG_ON(ARRAY_SIZE(p->xstate.comp) < 63)` (`CPUID_GUEST_NR_XSTATE = 63`), `p->xstate.raw[i]` and `raw_cpu_policy.xstate.raw[i]` stay strictly within bounds.
- `recalculate_misc` (260-336) and `recalculate_cpuid_policy` (950-1068): all constant leaf indices (`basic.raw[0..0xd]`, `extd.raw[0..0x21]`, `cache.raw[0..5]`), `sizeof` memsets, `max_leaf`/`max_subleaf`/`maxphysaddr` clamps, and `xmemdup` allocation/teardown paths (`init_domain_cpu_policy`, `domain.c:947,966`) are in bounds and leak-free. All 43 `X86_FEATURE_*` bits manipulated on `fs[FSCAPINTS]`, `max_fs[FSCAPINTS]`, `dom0_enable_feat[FSCAPINTS]`, and `dom0_disable_feat[FSCAPINTS]` were verified to reside in `xen/include/public/arch-x86/cpufeatureset.h` (`< FSCAPINTS * 32`); the only 2 non-FSCAP features referenced (`X86_FEATURE_SC_MSR_PV`, `X86_FEATURE_SC_MSR_HVM`) are tested solely via `boot_cpu_has()`.

## Non-qualifying observations (excluded per method step 3)

- `parse_cpuid` (56-117): binary search on `feature_names[]` compares fragments using `cmdline_strcmp(feat, mid->name)`. Because `'='` (0x3d) sorts after `'-'` (0x2d) and `'0'-'9'` (0x30-0x39), `feat=0`/`feat=1` syntax on `cpuid=` or `dom0-cpuid=` steers right past 9 prefix-colliding names (`avx`, `avx-vnni`, `fb-clear`, `ibrs`, `pse`, `rtm`, `sgx`, `sse`, `stibp`) and returns `-EINVAL` (while `no-<feat>` succeeds). This is a boot-cmdline functional parsing quirk with no memory-safety or security impact.
- XSA history cross-check (`xsa-history.tsv`: `XSA-435`, `XSA-452`, `XSA-456`, `XSA-471`, `XSA-525`): all five XSAs touched `guest_common_{max,default}_feature_adjustments` for CPU speculation-mitigation CPUID bits (`CLWB`, `RFDS_CLEAR`, `RTM_ALWAYS_ABORT`, `VERW_CLEAR`, `TSA_SQ_NO`/`TSA_L1_NO`). The first four are present in `r44`. `XSA-525` (`c8cb3beaa7`, Oct 2026) is present in `r43` (Qubes patch `0505`) and upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`), but not yet in the `r44` `4.22.0-1` snapshot; in `cpu-policy.c` itself, `c8cb3beaa7` only adds migration-compatibility max/def policy tolerance, while the underlying Zen5 TSA synthesis defect is in `xen/arch/x86/spec_ctrl.c:1481` (outside `X44-0265`).
