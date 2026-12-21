# Summary — XF44-0116 (Chunk `X44-0116`, tree `r44`)

## Scope and Counts

Chunk `X44-0116` (`r44`, class `G`, priority `G06 memory ops`, 1,393 lines, 26 functions):
- `xen/arch/x86/mm/altp2m.c:1-799` (23 functions)
- `xen/arch/x86/mm/guest_walk.c:1-588` (3 functions)
- `xen/arch/x86/mm/guest_walk_2.c:1-2`, `guest_walk_3.c:1-2`, `guest_walk_4.c:1-2` (paging-level wrapper files, 0 functions)

Function verdict counts (`LEDGER.tsv`, validated with `ledger_check.py X44-0116 LEDGER.tsv` -> `OK X44-0116 rows=26`):
- **Total functions**: 26
- **clean**: 2 (`set_ad_bits`, `map_domain_gfn`)
- **lead**: 7 functions producing **8** distinct leads (`p2m_change_altp2m_gfn` has two distinct defects: `X44-0116-02` and `X44-0116-06`)
- **unreachable**: 17 (all remaining `altp2m.c` functions: unreachable under Qubes defaults with no new chunk-owned defects beyond those already tracked in `XF44-0038`)
- **not-built**: 0

Note on `scope.tsv` reachability: confirmed `altp2m` is disabled under Qubes OS defaults (`opt_altp2m_enabled = false`, `LIBXL_ALTP2M_MODE_DISABLED`, `d->nr_altp2m = 0`, zero references in `qubes-core-admin`, `qubes-vmm-xen`, or `qubes-core-libvirt`, and non-settable by guests or stubdoms). Conversely, `guest_walk.c` is reachable by every PVH and HVM qube under stock Qubes OS defaults.

## Leads by Confidence (Defect and Qubes-Default Trigger Ratings)

### High Defect / High Trigger Under Qubes Defaults (1 lead)
- **LEAD X44-0116-08** (`xen/arch/x86/mm/guest_walk.c:225`, `guest_walk_tables`, 3-level PAE `guest_walk_3.c`): indexes `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` using 9-bit `l3_table_offset()` (`0..511`, `guest_pt.h:174`) instead of 2-bit PAE mask (`0..3`), causing an 8-byte out-of-bounds Xen read past `top_mfn` into `mfn_to_virt(top_mfn + 1)` whenever `va >= 4 GiB` (host crash on unmapped frame or host/cross-domain memory read as PDPTE). Reachable under stock Qubes defaults from any PVH or HVM qube via 32-bit `compat_poll` (co-cause of `XF44-0020-01`). Present identically in `r43` and newest upstream `QubesOS/xen`.

### High Defect / Low Trigger Under Qubes Defaults — Requires `altp2m` Enabled (4 leads)
- **LEAD X44-0116-01** (`xen/arch/x86/mm/altp2m.c:337`, `p2m_reset_altp2m`): on `CONFIG_NR_CPUS=256` builds, calls `ept_p2m_uninit()` (`xfree(ept->invalidate)` without zeroing) and `ept_p2m_init()` while live vCPUs locklessly test/clear `ept->invalidate` in `vmx_vmenter_helper()` (Xen heap UAF), ignores `ept_p2m_init()` `-ENOMEM` (Xen NULL dereference), and frees intermediate EPT pages without synchronous TLB shootdown. Present in `r43` and upstream.
- **LEAD X44-0116-02** (`xen/arch/x86/mm/altp2m.c:543`, `p2m_change_altp2m_gfn`): when `new_gfn == INVALID_GFN`, calls host-p2m `p2m_remove_entry()` on `ap2m`, unconditionally wiping global M2P (`INVALID_M2P_ENTRY`) while `hostp2m` retains the mapping; on grant v2 status frames, `gnttab_unpopulate_status_frames()` then skips `guest_physmap_remove_page()` and calls `free_xenheap_page()` while `hostp2m` retains a live RW EPT mapping (Xen heap UAF). Present in `r43` and upstream.
- **LEAD X44-0116-03** (`xen/arch/x86/mm/altp2m.c:714`, `p2m_set_suppress_ve_multi`): when reached from `HVMOP_altp2m_set_suppress_ve(gfn=~0ULL)` (`p2m_set_suppress_ve` does not clamp `gfn`), `++start` wraps `UINT64_MAX` to `0`, keeping `while (sve->last_gfn >= start)` true, mutating `suppress_ve` across low GFNs, and returning `-ERESTART` with stack-local `sve` discarded, causing an infinite hypercall continuation loop. Present in `r43` and upstream.
- **LEAD X44-0116-04** (`xen/arch/x86/mm/altp2m.c:626`, `p2m_altp2m_propagate_change`): on superpage (`page_order > 0`) host P2M updates/unmaps, probes only the first 4 KiB GFN in each altp2m and skips propagation if it is `INVALID_MFN` even when sub-pages `gfn+1..gfn+511` are mapped (leaving stale EPT mappings); also only resets remapped views when `mfn == INVALID_MFN`, missing non-`INVALID_MFN` overwrites. Present in `r43` and upstream. (Note: no-crash `-ENOMEM` propagation into `create_grant_p2m_mapping` is already tracked in `XF44-0092`.)

### Medium Defect / Low Trigger Under Qubes Defaults — Requires `altp2m` Enabled (2 leads)
- **LEAD X44-0116-05** (`xen/arch/x86/mm/altp2m.c:225`, `p2m_switch_vcpu_altp2m_by_id`): checks `d->arch.altp2m_eptp[idx]` instead of `d->arch.altp2m_visible_eptp[idx]` (and omits `array_index_nospec`), allowing a guest executing emulated `VMFUNC` (`!cpu_has_vmx_vmfunc`) to switch to hidden altp2m views. Present in `r43` and upstream.
- **LEAD X44-0116-07** (`xen/arch/x86/mm/altp2m.c:177`, `altp2m_get_effective_entry`): nests `mfn_valid()` and `*t != p2m_ram_rw` inside `if (!mfn_valid(*mfn) && !p2m_is_hostp2m(ap2m))`, so `p2m_set_suppress_ve(view=0)` on unmapped holes allocates EPT tables and inflates `host_p2m->max_mapped_pfn` up to `(1ULL << 36) - 1`, and `p2m_change_altp2m_gfn` can alias pre-populated non-`p2m_ram_rw` altp2m entries. Present in `r43` and upstream.

### Low Defect / Low Trigger Under Qubes Defaults — Requires `altp2m` Enabled (1 lead)
- **LEAD X44-0116-06** (`xen/arch/x86/mm/altp2m.c:558`, `p2m_change_altp2m_gfn`): ignores non-zero error return from `ap2m->set_entry()` and leaves `rc == 0` from the prior `altp2m_get_effective_entry()` call, silently returning success on failed GFN remapping. Present in `r43` and upstream.

## Cross-Referenced Findings Owned Outside Chunk X44-0116
- `XF44-0020` (`LEAD X44-0020-01`): caller-side missing 4 GiB check in `compat_poll()` (`xen/common/sched/compat.c:29`) reaching `LEAD X44-0116-08` (`guest_walk.c:225`).
- `XF44-0038` (`LEAD X44-0038-02`, `-03`, `-06`): `do_altp2m_op` missing `d->is_dying` check against `hap_teardown`, unserialized `HVMOP_altp2m_set_domain_state` races, and `HVMOP_altp2m_set_suppress_ve_multi` byte-vs-GFN clamp (`xen/arch/x86/hvm/hvm.c`).
- `XF44-0092`: `create_grant_p2m_mapping()` post-write host P2M retention on `p2m_altp2m_propagate_change()` `-ENOMEM`.

## Model Record (from Session Transcripts)
- **Attempt 1** (`attempt-1/out.jsonl`; initial source-order reading, `LEDGER.tsv`, `LEDGER.times`, initial `CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (xhigh, 375 assistant turns) + refusal fallback `ai-gateway/gemini/gemini-4-carbon` (high, 27 assistant turns); exited on 20 consecutive provider errors prior to writing `FINDINGS.md`, `SUMMARY.md`, `STATUS`, or syncing to `aws`.
- **Attempt 2** (`PI_SESSION_FILE` `01a29677-25d9-72fb-b7cc-61f41d482c90`; independent full re-read of all 1,393 lines of chunk `X44-0116` in `r44`, discovery of `LEAD X44-0116-07` and `LEAD X44-0116-08`, corrections to `LEDGER.tsv` and `CHECKLIST.md`, `r43` comparisons, upstream `git log -L` and tracker duplicate checks, `xenidx.py` `similar`/`query` variant analysis, `FINDINGS.md`, `SUMMARY.md`, `STATUS`, `ledger_check.py` validation, and sync to `aws`): `ai-gateway/gemini/gemini-4-neon` (xhigh, 0 refusal fallbacks).
- Defensive audit / source review only: no submitted patches, public prose, lab tests, or PoC code were written.
