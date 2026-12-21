# XV-039 summary

I reviewed, as the second model family, the 23 leads that Gemini 4 Neon reviewers noted in chunks X44-0296, -0297 and -0299 to -0306: the RTDS scheduler, vm_event, ACPI power management and the serial, EHCI and xHCI debug console drivers. None of them needs a lab test. Under Qubes defaults, every lead needs dom0, the Xen boot command line, firmware or a configuration Qubes doesn't use. The one lead that any guest can reach (X44-0299-03) is already recorded as V-017-05.

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| code-note | X44-0296-02, -0296-03, -0297-01, -0299-01, -0299-02, -0301-01, -0301-02, -0301-03, -0301-04, -0302-01, -0306-01, -0306-03, -0306-04, -0306-05 | 14 |
| duplicate | X44-0296-01 (V-020-03), -0299-03 (V-017-05), -0300-01 (X44-0307-03, X43-0091-02), -0300-02 (X43-0095-06), -0300-03 (X43-0095-03), -0303-01 (X43-0092-01), -0303-02 (X43-0092-02), -0304-01 (X43-0093-03), -0306-02 (X43-0094-01) | 9 |
| needs-lab | none | 0 |
| confirmed-source | none | 0 |
| refuted | none | 0 |

Every lead describes a real defect in the code; none is refuted. Seven of the duplicates point at leads of the r43 lanes XF43-0091 to XF43-0095, which no verifier has judged yet. I checked the r44 copy of each, and my reasoning in VERIFY.md applies to both trees. One tracker note per defect should cover both trees.

The defects most worth a short upstream bug report, by effect:

| Lead | What breaks | Who can trigger it |
|---|---|---|
| X44-0299-01 | Enabling vm_event monitoring on a PV domain reads `NULL + 0xe0` and crashes Xen | dom0 only |
| X44-0296-02 | RTDS uses another CPU's scratch cpumask without that CPU's lock, which can trip credit2's `BUG_ON` | dom0 sets up an RTDS pool; guests then drive the wake-ups |
| X44-0306-01 | The xHCI console calls `printk()` while holding its own serial lock, so the CPU deadlocks | needs `dbgp=xhci`, used by Qubes developers |
| V-039-01 | The default credit2 scheduler's run-queue dump can race vCPU creation and destruction | dom0 debug key `r` |

## Variants

69 `xenidx.py` runs (a `similar` and two `query` runs per lead, top 15 each) gave two new locations, both code-notes: V-039-01 (`csched2_dump()`, the credit2 copy of X44-0296-03) and V-039-02 (`sched_adjust()`, the common root of X44-0297-01). The `cpufreq_limit_change()` hotplug race and the cpumask leak in `sched_move_domain_cleanup()` turned up too, but they are already X44-0307-03 and a tracker note (`work/XF44-0021/SUMMARY.md:19`).

## Spot-check and ledgers

The ten ledgers have only two `clean` rows between them: the D0 lanes mark every function that isn't a lead `unreachable` or `not-built`. So the required sample is those two rows: `vm_event_check_ring` (XF44-0299) and `serial_puts` (XF44-0305). I agree with both. To make the check say more, I also drew one `unreachable` row per lane with the same random source (`shuf -n 1 --random-source=<(yes 039)`). I agree with all ten. Agreement is 2 of 2 required rows and 10 of 10 extra rows. I also agree with the class changes claimed in XF44-0299 (two functions to G) and XF44-0306 (nine to BOOT, three to NB).

`ledger_check.py` passes for all ten ledgers. In every LEDGER.times, all rows were written in one burst of 0 to 97 seconds near the end of an 11 to 24 minute session, so all ten lanes are in REDO.tsv with the reason `ledger written in one go`. No spot-check row needs a redo.

## Model record

| Step | Model |
|---|---|
| Lead verification, variant search, spot-check, ledger checks, all files in this dir | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max): all 67 assistant messages in my transcript so far are `claude-opus-5-5`, with no refusal fallback |
| Original reviews (the ten XF44 lanes) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh): every assistant message in their transcripts |

skills loaded: none needed (internal review records only; no patch, code or text meant for submission) 2026-12-21T07:23Z. No item was queued, so council.py and style-check were not run, and there is no proof folder to publish.

## Files

| File | What it holds |
|---|---|
| VERIFY.md | The 23 verdict lines first, then the reasoning for each lead with r44 file:line |
| VARIANTS.md | V-039-01 and V-039-02, then the hits that add nothing |
| SPOTCHECK.tsv | The 2 required rows and 10 extra rows |
| REDO.tsv | The ten lanes whose LEDGER.times was written in one go |
| XENIDX-RUNS.txt | All 69 index runs with their hits |
