# XV-SW01 summary

The similar-code search ran for all 35 leads, and every search is on record, including the 31 that found nothing new. It found four new locations: three code-notes and one refuted candidate. None needs a lab test, and no ledger was sampled, so nothing needs a redo.

| Item | Count |
|---|---:|
| Leads searched | 35 (8 from XV-003, 1 from XV-004, 2 from XV-006, 5 from XV-014, 8 from XV-017, 7 from XV-028, 4 from XV-029) |
| xenidx.py runs | 106 (35 similar, 70 query, 1 added similar for X43-0019-02), all exit 0 |
| Hit rows checked | 1,060 |
| Extra checks with saved output | 13 (grep, callers and scan runs in runs/extra/), plus the targeted reads named per lead in NOTES.md |
| New locations | 4 |
| code-note | 3: V-SW01-01, V-SW01-02, V-SW01-03 |
| refuted | 1: V-SW01-04 |
| needs-lab, confirmed-source, duplicate | 0 |
| SPOTCHECK.tsv, REDO.tsv | header only (this lane samples no ledgers) |

## New locations

| Id | Lead searched | Location | Verdict | What it is |
|---|---|---|---|---|
| V-SW01-01 | X44-0027-09 | xen/arch/x86/cpu/vpmu_intel.c:612 | code-note | A 64-bit PV guest's vPMU event selects and FIXED_CTR_CTRL keep the ring-0 (OS) bits on Intel and AMD, so its counters count Xen's own execution. Needs vpmu=1. |
| V-SW01-02 | X44-0027-10 | xen/arch/x86/hvm/hvm.c:4702 | code-note | HVMOP_altp2m_vcpu_enable_notify and disable_notify pause a caller-chosen sibling vCPU through vmx_vmcs_enter() without hypercall_deadlock_mutex, so two vCPUs naming each other hang two CPUs. Needs Xen's altp2m option and a limited or mixed altp2m domain. |
| V-SW01-03 | X44-0160-03 | xen/drivers/vpci/vpci.c:500 | code-note | vPCI looks up dom_xen's device list under the hardware domain's pci_lock while pci_remove_device() frees a hidden device under dom_xen's lock. dom0 only, and only for a PVH dom0. |
| V-SW01-04 | X44-0162-02 | xen/common/memory.c:1641 | refuted | XENMEM_maximum_ram_page returns max_page to every guest, but that is documented public ABI and gives one coarse number. |

All four are present in r44, r43 and dev-qubes 119f9b8f47 (the interface for V-SW01-04). VARIANTS.md and VERIFY.md have the code, reach and effect for each.

## Matches that were already recorded

Several hits matched a lead's pattern but are already leads, so they were not added: X43-0018-03, X44-0040-01, X44-0169-03, X44-0125-01, X44-0132-03, X44-0157-01, X44-0170-01, the reserved-device-memory family (X44-0159-02, X44-0130-03, X44-0130-04, X44-0132-08, X44-0133-01, X44-0157-02, X43-0046-03, X43-0047-02), and r43's copy of X44-0052-01. NOTES.md names which lead's search hit each one. One observation outside every pattern is also in NOTES.md, not recorded as a variant: any PV domain can take the global PMU owner through XENOPROF_get_buffer in r43, which only matters with vpmu=1.

## What the original verifiers left

For 23 of the 35 leads the original verifier's raw xenidx output exists: XV-003 and XV-006 in XENIDX-RUNS.txt, XV-014 in xenidx-runs.tsv, XV-004 in variants/raw.tsv, and XV-028 in variants/variants-raw.tsv (36 hit rows for each of its seven leads). Those lanes' VARIANTS.md files don't record which hits were checked for these leads, or why they were ruled out. XV-017 (eight leads) and XV-029 (four leads) left no run output that names these leads. This lane's runs and checks are its own and don't rely on any of those records.

## Models

| Step | Model |
|---|---|
| Reading the leads and verdicts, all 106 xenidx.py runs, the extra checks, checking all 1,060 hits, the four verdicts, and every file in this lane dir | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |

Source: this session's transcript, 119 assistant messages, all `anthropic/claude-opus-5-5` (counted 2026-12-21T10:03Z). No refusal fallback answered, no subagent was started, nothing was posted, and no lab or bare-metal host was used.

## Files

SWEEP.tsv (one row per lead: commands, hits checked, new variants), VARIANTS.md and VERIFY.md (the four locations), NOTES.md (method, hosts, skills line, and the per-hit record for every lead), runs/ (the raw output of every xenidx.py run, the runner script, and runs/extra/ for the grep, callers and scan checks), SPOTCHECK.tsv and REDO.tsv (headers only), STATUS.
