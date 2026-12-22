VERDICT: accept

Independent second-family re-review of `R/XEN-WAVE-TRIAGE-B1-FIX-ASTRA/` (`TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0053-01.md`, `CHANGES.md`, `SUMMARY.md`, `STATUS`) against the two blocking items from `R/XEN-WAVE-TRIAGE-B1-REV-20261221/REVIEW.md` and the 21 December upstream-Xen routing policy. Both blocking fixes are verified against primary source on `r44` and `r43`, `X44-0216-03` adds a sound HVM-only qualification backed by `libxl_domain_soft_reset()`, and all eight remaining accepted leads show zero regressions.

## 1. Second-family provenance

Verified directly from local lane transcripts on `aws2` (`qubes-lab-aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`):

| Lane | Configured model | Assistant `message_end` counts | Refusal fallbacks |
|---|---|---|---|
| `XEN-WAVE-TRIAGE-B1-FIX-ASTRA` | `openai/gpt-6.3-astra` (`high`) | 48/48 `openai/gpt-6.3-astra` (47 `toolUse`, 1 `stop`) | 0 |
| `XEN-WAVE-TRIAGE-B1-REV2-20261222` (this review) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | 100% `ai-gateway/gemini/gemini-4-neon` | 0 |

The two non-JSON lines in `/srv/lanes/XEN-WAVE-TRIAGE-B1-FIX-ASTRA/out.jsonl` are harness framing lines (line 1 prompt echo and line 21910 `## driver end: STATUS ...`). No other provider or model answered any turn in `XEN-WAVE-TRIAGE-B1-FIX-ASTRA`, so this Gemini 4 Neon re-review is strictly second-family against OpenAI GPT-6.3 Astra (and against the original Claude Opus 5.5 B1 triage, which ran 82 turns in `attempt-1` and 39 turns in pass 2).

Independent transcript counts also confirm every provenance number reported in `FIX-ASTRA/SUMMARY.md`, including `XV-001B` (22 `anthropic/claude-opus-5-5` including 1 error, 44 `ai-gateway/gemini/gemini-4-neon`), `XV-017` (88/88 `anthropic/claude-opus-5-5`), `XF44-0130` (39 `gemini-4-neon` `toolUse`, 11 `gemini-4-neon` `error`, 9 empty `gemini-4-carbon` `error`), `XF44-0133` (13 `gemini-4-neon` + 16 `gemini-4-carbon` non-error), `XV-006` (both `anthropic` and `ai-gateway-anthropic` Claude Opus 5.5), and `XEN-WAVE-TRIAGE-B1-REV-20261221` (40/40 `gemini-4-neon`). `FIX-ASTRA` also corrected B1 pass 2's doubled counts for `XV-001B` and `XV-017`.

## 2. Verification of blocking item 1: `X44-0053-01` (and S3 pair `X44-0130-02`)

Every cited line in `FACTS-X44-0053-01.md`, `TRIAGE.md`, `TRIAGE.tsv`, `CHANGES.md`, and `SUMMARY.md` matches `/srv/lanes/xenwave/trees/{r44,r43}` verbatim:

| Check | `r44` verified | `r43` verified | Result |
|---|---|---|---|
| `xen/arch/x86/hvm/vmx/vmcs.c`: `opt_apicv_enabled` / `boolean_param("apicv", ...)` | 43-44 | 41-42 | Match |
| `vmcs.c`: `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES` placed unconditionally in `opt` | 326 | 329 | Match |
| `vmcs.c`: `CPU_BASED_TPR_SHADOW && opt_apicv_enabled` gates only `APIC_REGISTER_VIRT`, `VIRTUAL_INTR_DELIVERY`, `VIRTUALIZE_X2APIC_MODE` | 353-357 | 356-360 | Match |
| `vmcs.c`: `adjust_vmx_controls()` and call site | 207-230, 359-361 | 212-231, 362-364 | Match |
| `vmcs.c`: L1 feature string `"APIC MMIO access virtualisation"` | 182 | 188 | Match |
| `xen/arch/x86/hvm/vmx/vmx.c`: `vmx_alloc_vlapic_mapping()` and `domain_creation_finished()` | 3551, 605-620 | 3446, 592-607 | Match |
| `xen/arch/x86/mm/p2m.c`: `set_mmio_p2m_entry()` maps `p2m_mmio_direct` | 1192 | 1167 | Match |
| `xen/arch/x86/hvm/emulate.c`: `hvmemul_rep_movs()` and `hvmemul_rep_stos()` reject `p2m_mmio_direct` | 2019-2021, 2231-2232 | 2013-2015, 2225-2226 | Match |
| `xen/arch/x86/hvm/vlapic.c`: `WARN()` and fixed xAPIC base `#GP` check | 511, 1157-1164 | 511, 1165-1172 | Match |
| `xen/arch/x86/hvm/svm/`: AVIC absent | `grep -rni avic` = 0 hits | `grep -rni avic` = 0 hits | Match |

All false `apicv=0` reach claims are gone across all six deliverables. Every mention of `apicv=0` now states accurately that it does not remove `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES` and does not qualify as an emulated-xAPIC test.

The lab gate is fixed cleanly. On `aws` (`xenlab`, boot ID `843bd23c-1911-4b25-977e-80b053fa9928`), `qemu-system-x86_64 -cpu help` confirms `vmx-apicv-xapic` is a valid CPU property. Requiring AMD hardware (`amd1bm` or nested AMD SVM) or nested Intel Xen with `-cpu host,-vmx-apicv-xapic` and verifying that the complete L1 VMX feature list omits `APIC MMIO access virtualisation` prevents a false negative.

The 21 December routing update matches `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` (S3, rows 60 and 61). Both `X44-0053-01` and `X44-0130-02` stay off `QubesOS/qubes-issues`, keep `bug:low` and `xen_security_policy: no` on current evidence, stay `tracker-note` while source-only (with `X44-0130-02` remaining a duplicate under Advisory 45 / `p1-xen-419/0002`, whose 2,000-to-0 nested run used 32-bit PVH dom0, verified at `advisory-45.md:62`), and move to `xen-security` under S3 only after guest-side lab evidence (with reassessment under Xen `AGENTS.md` 5.2 if another domain stalls). The old Qubes filing instructions, proposed title, and `PROOF_URL` placeholder are cleanly removed, and both TSV rows point `facts_path` to `R/XEN-WAVE-TRIAGE-B1-FIX-ASTRA/FACTS-X44-0053-01.md`.

## 3. Verification of blocking item 2: `X44-0216-03`

The stub-domain error is removed and the guest-triggered exit-6 chain plus `AGENTS.md` 5.1 rationale are verified directly in `r44`, `r43`, `libvirt` 10.5.0 and 12.8.0, and `xen-staging-AGENTS.md`:

| Check | `r44` / 12.8.0 verified | `r43` / 10.5.0 verified | Result |
|---|---|---|---|
| `tools/libs/light/libxl_create.c`: `rwperm` on `device/suspend/event-channel` | 864-865, 893-900 | 886-887, 915-922 | Match |
| `libxl_create.c`: `do_domain_soft_reset()` copy, exit 6, `out:` leak, normal disposal | 2270-2367 (2296-2298, 2357-2359, 2365-2366), 2128 | 2292-2389 (2318-2320, 2379-2381, 2387-2388), 2150 | Match |
| `tools/libs/light/libxl_dom_suspend.c`: `libxl__domain_suspend_init_inner()` / `init()` | 22-69, 75-116 | 22-69, 75-116 | Match |
| `tools/libs/store/xs.c`: `xs_suspend_evtchn_port()` | 1447-1473 | 1387-1413 | Match |
| `tools/libs/guest/xg_suspend.c`: `xc_suspend_evtchn_init_sane()` / `exclusive()` | 159-202 | 159-202 | Match |
| `tools/libs/light/libxl_types.idl`: `HVM = 1`, `PVH = 3` | 85, 87 | 84, 86 | Match |
| `tools/libs/light/libxl_internal.c`: `libxl__get_domain_configuration()` | 516-540 | 518-542 | Match |
| `tools/libs/light/libxl_domain.c`: `switch (d_config->b_info.type)` HVM vs PVH | 2528-2540 | 2537-2553 | Match |
| `libxl_create.c`: `libxl_domain_soft_reset()` HVM-only guard and sole call to `do_domain_soft_reset()` | 2480-2483 | 2502-2505 | Match |
| `libvirt` `src/libxl/libxl_domain.c`: `LIBXL_SHUTDOWN_REASON_SOFT_RESET` handler, destroy on failure, caller `d_config` dispose | 566-590, 582-588, 603 | 495-519, 511-517, 532 | Match |

`FIX-ASTRA`'s HVM-only qualification corrects an overstatement in `B1-REV`. Both PVH and HVM domains own `/local/domain/<domid>/device/suspend/event-channel` (`rwperm`), and `libvirt` handles `LIBXL_SHUTDOWN_REASON_SOFT_RESET` for both, but `do_domain_soft_reset()` is `static` with `libxl_domain_soft_reset()` as its sole caller in both trees, and `libxl_domain_soft_reset()` returns `ERROR_INVAL` whenever `d_config->b_info.type != LIBXL_DOMAIN_TYPE_HVM` before `do_domain_soft_reset()` allocates `guest_config_saved`. So an unprivileged HVM guest triggers exit 6 without stub-domain compromise, while PVH guests are rejected before the copy.

The Xen `AGENTS.md` 5.1 rationale is accurate: Step 1 is YES (unprivileged HVM guest, no stub-domain exclusion) and Step 3 is NO because `libvirt` destroys the guest on failure (`libxlDomainShutdownHandleDestroy()` at `582-588` in 12.8.0 and `511-517` in 10.5.0) and disposes only its own `d_config`, capping the leak at one small `libxl_domain_config` copy per admin-initiated VM start. `bug:low`, `xen_security_policy: no`, `lab: not needed`, and `tracker-note` remain sound, and the cross-references to `X44-0226-04` (`XV-024/VERIFY.md`) and `V-023-02` (`XV-023/VARIANTS.md:25-28`) are verified.

## 4. Regression check on the other eight accepted leads

Comparing `R/XEN-WAVE-TRIAGE-B1-FIX-ASTRA/TRIAGE.tsv` row by row against both `B1 pass-1` (the `B1-REV` input) and `B1 pass-2` shows zero regressions:

| Lead | TSV diff vs B1 pass-1 / pass-2 | Source & cross-file audit |
|---|---|---|
| `X44-0021-02` | Byte-for-byte identical | Spot-checked `sched/core.c:1041,1054,1070` (`1019,1048` r43) and `credit2.c:2885,2909` (`2878,2902` r43); merged summary in `TRIAGE.md` and `SUMMARY.md` intact. |
| `X44-0202-01` | Byte-for-byte identical | Spot-checked `hvm/hvm.c:593` (`580` r43) and `drivers/char/console.c:879,910` (`791,822` r43); summary intact. |
| `X44-0159-01` | Added `B1-REV` provenance note only (`XV-017/VERIFY.md:153,231`, 88/88 Claude Opus 5.5 alongside `V-001B-01`) | Verified `iommu.c:634` (`633` r43), `XV-001B/VARIANTS.md:7`, `XV-017/VERIFY.md:153,231`, `XV-002B/VERIFY.md:113`, and `XV-028/VERIFY.md:74`. |
| `X44-0159-02` | Byte-for-byte identical | Spot-checked `iommu.c:678,690` (`677,689` r43); merged with `X44-0133-01` and wave duplicates `X44-0162-02`, `X44-0130-04`, `X43-0046-03`, `XV-032:49` intact. |
| `X44-0212-05` | Byte-for-byte identical | Spot-checked `tools/console/daemon/io.c:73,287,351,474` on both trees; summary intact. |
| `X44-0133-01` | Byte-for-byte identical | Spot-checked `common/memory.c:1995,2020` (`1838,1863` r43), `common/compat/memory.c:382,407` on both trees, and `XV-032/VERIFY.md:49`. |
| `X44-0130-02` | Updated cleanly in lockstep with `X44-0053-01` (21 Dec no-`qubes-issue` rule, S3 gate, `facts_path`) | Verified `common/compat/memory.c:193` on both trees and Advisory 45 / `p1-xen-419/0002` duplicate status (`2,000 -> 0` dom0 run). |
| `V-003-01` | Byte-for-byte identical | Spot-checked `sched/credit2.c:2616,2664` (`2609,2674` r43); merged with `X44-0021-02` intact. |

All 11 TSV columns and 10 row entries parse cleanly, the summary counts (`6` new tracker notes covering 8 leads + `2` existing records = 10 leads; `0` Qubes issues; `0` ungated Xen reports) are consistent across `SUMMARY.md`, `TRIAGE.md`, and `TRIAGE.tsv`, and all 10 relative markdown links from `R/XEN-WAVE-TRIAGE-B1-FIX-ASTRA/` resolve to existing files on `aws`.

## 5. Non-blocking notes

1. `FACTS-X44-0053-01.md` is intentionally lean and points to `../XEN-WAVE-TRIAGE-B1-20261221/FACTS-X44-0053-01.md` for background details while marking its Qubes filing route superseded. When the S3 guest lab lane runs, it should read the exact trigger parameters (`XENMEM_exchange` orders `(0, 10)` with 0 extents in 32-bit mode for A; 2-element 16-bit string store of INIT to xAPIC ICR in xAPIC/`nox2apic` mode for B) from that linked B1 sheet while applying `FIX-ASTRA`'s superseding lab gate and S3 route.
2. `FIX-ASTRA/SUMMARY.md`'s model table lists GPT-6.3 Astra (`openai/gpt-6.3-astra`) with no fallback without printing its final turn count (expected since the file was written before the lane exited); this review records the verified final count (`48/48` assistant `message_end` turns).
