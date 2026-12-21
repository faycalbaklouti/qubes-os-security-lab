# XV-040 summary

I re-checked all 25 leads that the Gemini 4 Neon lanes XF44-0307 to XF44-0313, XF43-0083 and XF43-0084 noted in the cpufreq core and ondemand governor, `PHYSDEVOP_pci_device_reset`, vPCI, xenstored live update and the ACPI idle driver. XF44-0315 (sha2-256.c) noted none. None is a new security issue under the Qubes defaults, and the D0 class of all ten chunks holds. Every lead needs dom0: a privileged hypercall, a debug key, a PVH dom0's own config or MMIO writes, or a xenstore control request, sometimes together with firmware data or a device that stops answering.

Sixteen leads are real defects that only dom0 can trigger (code-notes). Eight are duplicates: three of earlier verifier results and five of other leads in this batch. One is refuted. The variant search (72 xenidx runs plus greps) found no new location.

The three sampled clean rows hold up. All ten ledgers pass the gate, but nine lanes wrote their whole ledger in one to three batches instead of one row per function, so they are in REDO.tsv. Nothing was queued.

skills loaded: qubes-code-quality (SKILL.md and references/repos/xen.md) 2026-12-21T07:25Z

## Verdict counts

| Verdict | Leads | Variants (V-040-xx) |
|---|---:|---:|
| refuted | 1 (X44-0311-02) | 0 |
| code-note | 16 | 0 |
| needs-lab | 0 | 0 |
| confirmed-source | 0 | 0 |
| duplicate | 8 | 0 |
| total | 25 | 0 |

The duplicates: X44-0307-04 is XV-036's X44-0261-01 (unchecked `platform_limit`), X44-0311-04 is XV-005's X44-0039-02 (handler published before it is filled), and X43-0084-01 is XV-020's X44-0190-02 (RCU idle window in r43). The other five repeat a lead of this batch: X44-0308-03 and X44-0313-01 are X44-0307-02, X44-0308-04 is X44-0307-03, X44-0312-01 is X44-0310-03, and X44-0312-02 is X44-0310-02. The two earlier needs-lab items keep their verdicts, so STATUS counts 0 new needs-lab.

By lane: XF44-0307 has 5 leads (4 code-notes, 1 duplicate), XF44-0308 has 4 (2 code-notes, 2 duplicates), XF44-0309 has 1 (code-note), XF44-0310 has 5 (code-notes), XF44-0311 has 4 (2 code-notes, 1 refuted, 1 duplicate), XF44-0312 has 2 (duplicates), XF44-0313 has 1 (duplicate), XF43-0083 has 1 (code-note) and XF43-0084 has 2 (1 duplicate, 1 code-note).

## Notes for the orchestrator

None of the code-notes is a security issue, so under the 14 Dec rule for non-security findings they are tracker notes at most, and no queue item was prepared. Three stand out for a tracker note:

| Lead | What it is | Why it stands out |
|---|---|---|
| X44-0307-01 | `cpufreq_del_cpu()` frees a policy whose ondemand timer is still armed, when the governor was started on a domain that isn't fully online | A plausible real crash on r43 AMD hosts, the only default setup with ondemand: `smt=off` with firmware `_PSD` domains that span both threads of a core, then a governor change with `xenpm`, then S3 or a CPU offline. Unchanged in dev-qubes. |
| X43-0084-02 | Qubes patch 0627 (0625 on r44) calls the CPU-up notifier for every present CPU, including CPUs without a per-CPU area | A defect in a Qubes patch rather than upstream code. It needs the non-default `mwait-idle-acpi` option and an offline CPU without a per-CPU area, for example with `mce=0`. |
| X44-0310-01 | vPCI skips MSI and MSI-X cleanup when the device reads all ones, leaving a stale entry that every MMIO intercept reads | A 4.22 regression (r43 freed the state unconditionally). It matters only with a PVH dom0. |

X44-0307-02, X44-0307-03 and X44-0307-05 also have r43 copies reported by XF43-0095 (X43-0095-04, -05 and -03), which no verifier has judged yet. The same fix covers both trees, so one verdict can serve each pair.

## Sample of clean rows

I drew three clean rows per lane with `shuf -n 3 --random-source=<(yes 040)`; `SAMPLE.txt` has the commands and output. Only XF43-0084 has clean rows (17), so the sample is three rows, and I agree with all three (`stime_ticks_elapsed`, `mwait`, `acpi_idle_bm_check`).

The other nine lanes marked every non-lead function `unreachable` (or `not-built`), which fits D0 chunks. That would leave them without any check, so I also drew three `unreachable` rows per lane with the same seed: 23 rows from eight lanes, since XF44-0309's only row is its lead. I agree with all 23. One reason is loose: `cpufreq_frequency_table_target()` does run on every ondemand sample, with a target that guest load affects. But no guest chooses a value there, and the table walk is bounded, so nothing is missed. `SPOTCHECK.tsv` gives all 26 rows with reasons.

## Ledgers

`ledger_check.py` prints OK for all ten ledgers (`LEDGER-GATE.txt`). Every LEDGER.times has one line per function, but the times show the lanes didn't write a row after each function, as their brief asked. Seven lanes have every time within 82 seconds. Three of them have a single timestamp for the whole ledger (XF44-0313, XF43-0083, and XF43-0084 with 36 rows), and XF44-0315's two timestamps are one second apart. XF44-0310 and XF44-0312 wrote one batch per file, 4.9 and 6.0 minutes apart, in sessions of about 16 minutes. These nine lanes are in REDO.tsv with the reason `ledger written in one go`. XF44-0309's chunk has a single function, so its one line can't be spread and it isn't listed. The rows I sampled hold up, so the redo is about the required process, not about wrong rows.

## Files

| File | Content |
|---|---|
| VERIFY.md | 25 verdict lines, then one section per lead |
| VARIANTS.md | no new location; the hits read for each lead and why they add nothing |
| SPOTCHECK.tsv | the 3 sampled clean rows and the 23 extra `unreachable` rows |
| REDO.tsv | nine lanes whose ledgers were written in one go |
| SAMPLE.txt, LEDGER-GATE.txt | the sample draws, the gate output and the timing counts |
| XENIDX-RUNS.txt, xenidx-summary.txt | all 72 xenidx runs, and a short list of hits per lead |
| DEVQ-DIFF.txt | r44 against dev-qubes 119f9b8f47 for the files the leads touch |
| R43-R44-FUNCDIFF.txt | r43 against r44 for every function the leads name |
| NOTES.md | lane notes |

## Models used

| Step | Model |
|---|---|
| First review (findings and ledgers) of the ten lanes | Gemini 4 Neon (`ai-gateway` `gemini/gemini-4-neon`), every assistant message in each lane's `out.jsonl` on aws2 (95 to 155 per lane) |
| Lead verification, variant search, spot checks, ledger checks and these notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), every assistant message of this lane (415 records in `out.jsonl` at 08:22Z); no refusal fallback answered |

No text for publication, patch or queue item was prepared, so style-check and council.py had nothing to check.
