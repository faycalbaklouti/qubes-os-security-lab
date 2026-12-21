# XV-013 summary

Second-family check of the 38 leads that the Gemini 4 Neon finder lanes XF44-0115 to XF44-0124 noted in r44 chunks X44-0115 to X44-0124 (x86 p2m, HAP, EPT, NPT, PoD, altp2m, nested HVM, mem_access). The reasoning is in VERIFY.md, with the verdict lines first. I reviewed code only: I ran no test and wrote no test or demonstration code.

## Counts

| Verdict | Leads |
|---|---:|
| needs-lab | 1 (X44-0122-04) |
| confirmed-source | 0 |
| code-note | 23 |
| duplicate | 10 |
| refuted | 4 (X44-0116-07, X44-0120-01, X44-0122-07, X44-0123-04) |
| total | 38 |

Variants (VARIANTS.md): 34 `similar` and 68 `query` searches, one for each lead not refuted, gave one new location. V-013-01 (`p2m_switch_domain_altp2m_by_id`, altp2m.c:505, a missing `array_index_nospec`) is a code-note.

Spot check (SPOTCHECK.tsv): 23 clean rows drawn with `shuf -n 3 --random-source=<(yes 013)`. That is three per lane, two for XF44-0116, which has two clean rows, and none for XF44-0118 and XF44-0121, which have none. 22 of 23 agree. The exception is `hap_update_paging_modes` (XF44-0117), which should have been a lead. It feeds the PoD lock-order `BUG()` chain that XV-007 verified as X44-0059-01, so XF44-0117 is in REDO.tsv. One agreeing row (`ept_p2m_uninit`, XF44-0120) has a wrong reason: `free_cpumask_var()` does not clear the pointer.

Ledgers: `ledger_check.py` gives OK for all ten. Every `LEDGER.times` has one line per row, spread over 3.9 to 23.8 minutes of sessions that lasted 20 to 45 minutes, so no lane fits "ledger written in one go". XF44-0117 and XF44-0124 appended rows in batches of 5 to 10 under one timestamp, and XF44-0119 in one-second bursts. I note this only; it does not meet the brief's REDO condition.

## What the orchestrator should know

- The one needs-lab lead, X44-0122-04: a guest in a PoD qube can make a single 4 KiB `XENMEM_decrease_reservation` free its whole PoD cache gap without preemption. It opens the gap by putting pages over PoD GFNs through `populate_physmap`, exchange or grant maps, and the drain is at p2m-pod.c:679-682. This is the XSA-27 and XSA-150 class of long-latency bug. The lab test should measure how long that one call holds the pCPU.
- X44-0122-01 is a release-build `BUG_ON()` that a stub domain can reach through the PoD superpage reset. It is our own earlier patch 11327-08 and upstream stable-4.22 `7c0d759cd9`, but neither r44 nor dev-qubes `119f9b8f47` has the fix yet.
- X44-0123-01 is XSA-538, which the r44 queue (qubes-vmm-xen `main` 9b0525d) still lacks. The tracker's R4.4 XSA-gap re-check already records that.
- scope.tsv says `XENMEM_access_op` is reachable "only from the stub domain on its target". In fact `mem_access_memop()` returns -ENODEV without a vm_event monitor ring (common/mem_access.c:54-56), and only dom0 can set one up, so no stub domain reaches it under Qubes defaults.
- Two finder claims are wrong in their reasons, though not in their verdicts. X44-0123-04 says `p2m_teardown()` locks only with `CONFIG_DEBUG`, but the guard is `CONFIG_HVM` (p2m-basic.c:150, 160). The `ept_p2m_uninit` row says the free clears the pointer, and it does not.
- Nothing here is ready to send out. Fourteen of the 23 code-notes need a feature Qubes never turns on: altp2m (Tech Preview; X44-0116-01 to 06, X44-0121-01), nested HVM (Experimental; X44-0118-01 to 03, X44-0124-01), or mem_access or altp2m (X44-0119-02, X44-0119-03, X44-0120-04). The other nine are robustness or domain-scoped bugs. Under the user's rule all of them stay as tracker material. I prepared no proof folder, queue item, patch or text, so no submission duplicate search was needed.

## Models, hosts, skills

All steps ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL `claude-opus-5-5`). My session transcript records that model for every assistant message, and no refusal fallback answered any part.

| Step | Model |
|---|---|
| Lead verification (38 leads, code reading, duplicate and XSA search) | anthropic/claude-opus-5-5 |
| Variant searches and their review | anthropic/claude-opus-5-5 |
| Spot check of 23 clean rows | anthropic/claude-opus-5-5 |
| Ledger and LEDGER.times checks | anthropic/claude-opus-5-5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | anthropic/claude-opus-5-5 |

The finder lanes' own transcripts (`/srv/lanes/<lane>/out.jsonl` on aws2) show only Google Gemini doing the review. Most turns are Gemini 4 Neon, and XF44-0120, 0122, 0123 and 0124 were partly on Gemini 4 Carbon (most of 0123). The one Claude Opus 5.5 line in some of them is a background memory-reflection run. So this check comes from another model family.

Hosts: aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) for the code reading, `ledger_check.py` and `xenidx.py` (4 threads). The lab host aws (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88), read only: the finder lane files, dev-qubes, qubes-vmm-xen and qubes-core-admin, the tracker, the setup lane's generated build config, and `objdump` of its release `xen-syms` for `ept_walk_table`.

skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T03:28Z. The description skills were not needed, because this lane writes no patch, commit message, submitted text, tracker note or proof README.

Files in this dir: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS, `xenidx-runs.txt` (raw search output) and `variants_run.py` (the search driver).
