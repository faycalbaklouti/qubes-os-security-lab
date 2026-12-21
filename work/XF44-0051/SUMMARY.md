# Summary: Chunk X44-0051 (`XF44-0051`)

Chunk: `X44-0051` | tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class: `G`
Files: `xen/arch/x86/hvm/viridian/synic.c:1-451`, `xen/arch/x86/hvm/viridian/time.c:1-621` (1,072 lines)

## Function Counts

| Category | Count | Notes |
|---|---:|---|
| Total functions | 41 | 17 in `synic.c`, 24 in `time.c` |
| `clean` | 31 | 12 in `synic.c`, 19 in `time.c` |
| `lead` | 1 | `start_stimer` (`time.c:145-224`), yielding 2 distinct leads (`X44-0051-01`, `X44-0051-02`) |
| `unreachable` | 8 | 4 `synic.c` + 4 `time.c` save/load functions gated behind `XEN_DOMCTL_{get,set}hvmcontext` (`XSM_PRIV`, dom0 only) |
| `not-built` | 1 | `build_assertions` (`synic.c:21-24`, `built=no`, static `__init __maybe_unused` `BUILD_BUG_ON` helper) |

`ledger_check.py X44-0051 LEDGER.tsv`: `OK X44-0051 rows=41` (exit 0).

## Scope / Reachability Check (`scope.tsv`)

`scope.tsv` notes both files as reached by "every HVM or PVH qube". Checking the source shows two refinements:
- **PVH qubes**: only execute `viridian_*_{domain,vcpu}_{init,deinit}` during domain/vCPU creation and teardown. `libxl__arch_domain_create()` (`tools/libs/light/libxl_x86.c:471-474`) skips `hvm_set_viridian_features()` for `LIBXL_DOMAIN_TYPE_PVH`, PVH qubes have no stub domain, and `hvm_allow_set_param()` (`xen/arch/x86/hvm/hvm.c:4176-4178`) returns `-EPERM` on self-writes to `HVM_PARAM_VIRIDIAN`. PVH qubes cannot reach Viridian MSR, SynIC, APIC-assist, or stimer runtime paths under Qubes defaults.
- **HVM qubes + stub domains**: `qubes-core-admin/templates/libvirt/xen.xml:83` emits `<viridian/>` without `<hyperv>`. Neither upstream `libvirt` `v10.5.0` (`origin/release4.3`) nor `v12.8.0` (`origin/main`) handles `VIR_DOMAIN_FEATURE_VIRIDIAN` in `src/libxl/libxl_conf.c:libxlMakeDomBuildInfo()` (and no Qubes patch adds it), and `libxl_create.c:358` defaults `b_info->u.hvm.viridian` to `false`. Unless another runtime path sets `HVM_PARAM_VIRIDIAN` (not checked on live dom0 in this source-only lane), `HVM_PARAM_VIRIDIAN` starts at `0`, allowing a compromised stub domain targeting an HVM qube to enable all Viridian features (`HVMPV_feature_mask`, including `HVMPV_synic`, `HVMPV_stimer`, and `HVMPV_reference_tsc`) via `HVMOP_set_param` (`xsm_hvm_param` uses `XSM_TARGET`, `xen/include/xsm/dummy.h:551`).

## Leads by Confidence

1. **`X44-0051-02`** (`xen/arch/x86/hvm/viridian/time.c:218`, `start_stimer`) — **defect: high | trigger under Qubes defaults: medium**
   - Unchecked `timeout = (expiration - now) * 100ULL` and `timeout + NOW()` overflow and unbounded far-future positive deadlines (`< STIME_MAX`) reaching `reprogram_timer()` -> `stime2tsc()` -> `scale_delta()` (`delta <<= scale->shift` / `shrd $32`), causing a past `MSR_IA32_TSC_DEADLINE` write and pCPU LAPIC timer interrupt livelock on release Xen (`CONFIG_DEBUG=n`) on non-zero >1 GHz pCPUs.
   - **Duplicate / overlap**: overlaps earlier audit findings `EXP-U4-02` (`proofs/xenproject__xen__viridian-stimer-overflow/README.md`, `xen-devel` `msg00923`) and `EXP-U19-02` / `XEN-KITS-stime2tsc` (`proofs/xenproject__xen__stime2tsc-overflow`, queued to `security@xenproject.org`). Still unfixed in newest upstream Xen (`4.23-unstable`) and present identically in `r43`.
2. **`X44-0051-01`** (`xen/arch/x86/hvm/viridian/time.c:175`, `start_stimer`) — **defect: high | trigger under Qubes defaults: low**
   - Guest-controlled `vs->count` causes signed 64-bit wraparound (`vs->count >= 2^63`), zero-result integer division (`vs->count / missed == 0` for `count` 1 or 2), 64-bit-to-32-bit `unsigned int missed` truncation to `0`, and signed subtraction overflow in one-shot mode, failing `ASSERT(expiration - now > 0)` (`time.c:215`, host panic in debug builds) and producing negative/zero timeouts in release builds.
   - **Duplicate**: duplicate of earlier audit finding `EXP-U4-02` (`proofs/xenproject__xen__viridian-stimer-overflow/README.md`, `xen-devel` `msg00923`, 12 Dec 2026). Still unfixed in newest upstream Xen (`4.23-unstable`) and present identically in `r43`.

No public submission, PR, issue, comment, or mail was prepared or queued (source review only; both leads are duplicates of earlier tracker/mailing-list items).

## Model Record (from session transcript)

All assistant turns in this session ran on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with zero refusal fallbacks:
- Setup, metadata & reachability analysis: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Function-by-function source audit (`synic.c`, `time.c`) and `LEDGER.tsv` / `LEDGER.times`: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- 12-class bug checklist (`CHECKLIST.md`) & XSA-472/XSA-504 completeness review: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Lead verification, duplicate search, `r43` diff, `xenidx` variant scan (`FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
