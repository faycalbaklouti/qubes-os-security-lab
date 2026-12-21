# XV-020 summary

I re-checked all 15 leads that the Gemini 4 Neon lanes XF44-0186 to XF44-0195 noted in `xen/arch/x86/time.c`, `rangeset.c`, `rcupdate.c`, `sched/credit.c` and `sched/credit2.c`. None is a new security issue under the Qubes defaults. Six are duplicates: our own reported `stime2tsc()` overflow, XSA-552, an earlier verifier's urgent-count result, and three upstream fixes made after 4.22.0. Eight are real defects that only dom0, or a scheduler Qubes doesn't use, can reach. One, the RCU idle window, needs a lab test.

The variant search found one new location that needs a lab test (V-020-01). Since upstream commit 5eedd1fa1d (Jan 2026), the HPET broadcast code wraps its nanosecond-to-tick conversion for deadlines more than 2^32 ticks away. On the deep C-state entry path, a wrapped value of 0 makes the CPU spin forever with interrupts off. A guest's far-future timer supplies the deadline. It affects r44 and dev-qubes but not r43, and only hosts whose CPUs lack an always-running APIC timer use that code. hpet.c is in chunk X44-0277, which is classed D0, a class that misses this guest path.

All 21 sampled clean rows hold up and every ledger passes the gate. Every LEDGER.times has one line per function, spread over its session, so no lane needs a redo. Nothing was queued.

skills loaded: clear-human-communication, qubes-code-quality (references/repos/xen.md) 2026-12-21T04:18Z

## Verdict counts

| Verdict | Leads | Variants (V-020-xx) |
|---|---:|---:|
| refuted | 0 | 0 |
| code-note | 8 | 1 (V-020-02) |
| needs-lab | 1 (X44-0190-02) | 1 (V-020-01) |
| confirmed-source | 0 | 0 |
| duplicate | 6 | 2 (V-020-03, V-020-04) |
| total | 15 | 4 |

By lane: XF44-0186 has 1 lead (a duplicate), XF44-0187 has 1 (a duplicate), XF44-0190 has 2 (a duplicate and a needs-lab), XF44-0192 has 1 (a code-note), XF44-0193 has 7 (five code-notes, two duplicates) and XF44-0195 has 3 (two code-notes, one duplicate). XF44-0188, 0189, 0191 and 0194 noted no leads. The needs-lab count in STATUS is 2: one lead and one variant.

## Items for the orchestrator

| Item | What it is | Suggested next step |
|---|---|---|
| V-020-01 | HPET broadcast: a wrapped tick count of 0 on the force path hangs a CPU (hpet.c:167-178). It is an upstream regression from 5eedd1fa1d, in r44 and dev-qubes only | A lab lane on hardware or a nested setup that uses HPET broadcast. The deterministic part (`ns2ticks()` stays under `UINT32_MAX` for long deadlines) is cheap to show |
| X44-0190-02 | The RCU idle bit stays set while `do_IRQ_guest()` and softirqs run, so a stub domain can free pirq radix nodes under a lockless lookup | A lab lane with instrumentation and an injected delay. Without the delay, a long run is expected to show nothing |
| X44-0187-01 | XSA-552 is still missing from qubes-vmm-xen `main` (9b0525d, R4.4 development) | Already tracked as EXP-U67-N01; nothing new |
| X44-0190-01, X44-0193-05, X44-0193-07, V-020-03 | Upstream fixes made after 4.22.0 (4e3c0eeac5, 314d360390, f38e8cb85a, f294e3abe4), all in 4.22.1 | Already listed in the tracker's stable-4.22 comparison; they arrive with 4.22.1 |

None of the code-notes is a security issue. Credit1 doesn't run under the Qubes defaults, and the two credit2 code-notes need dom0 to set soft affinity or remove CPUs. Under the 14 Dec rule for non-security findings they are tracker notes at most, so no queue item was prepared.

## Sample of clean rows

I drew three clean rows per lane with `shuf -n 3 --random-source=<(yes 020)`; the commands and output are in `SAMPLE.txt`. Three lanes have no clean rows: XF44-0188 (three TSC functions reached only from dom0 or at boot, all marked unreachable) and XF44-0192 and XF44-0193 (credit1, unreachable under the defaults). In the other seven lanes I agree with all 21 rows. A few would also fit `unreachable` (host-only time calibration, budget code that runs only for capped domains), which changes nothing. `SPOTCHECK.tsv` gives the reasons.

## Ledgers

`ledger_check.py` prints OK for all ten ledgers (`LEDGER-GATE.txt`). Every LEDGER.times has one line per function. Its times fall into 3 to 13 distinct timestamps spread over 1.4 to 13 minutes of the session. The 1.4 minutes are XF44-0188's three rows, each at its own time, and the largest batch is 11 rows of small helpers. So no ledger was written in one go, and REDO.tsv has only its header.

## Files

| File | Content |
|---|---|
| VERIFY.md | 15 verdict lines, then one section per lead |
| VARIANTS.md | 4 new locations with verdicts, and the hits that add nothing |
| SPOTCHECK.tsv, REDO.tsv | the 21 sampled rows; no redo |
| SAMPLE.txt, LEDGER-GATE.txt | the sample draw, the gate output and the timing check |
| XENIDX-RUNS.txt | all 45 xenidx runs |
| DEVQ-DIFF.txt | r44 against dev-qubes 119f9b8f47 for every function the leads name, plus whole-file diffs |

## Models used

| Step | Model |
|---|---|
| First review (findings and ledgers) of XF44-0186 to 0195 | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), every assistant message in each lane's `out.jsonl` |
| Lead verification, variant search, spot checks, ledger checks and these notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), every assistant message of this lane (255 in `out.jsonl`); no refusal fallback answered |

No text for publication, patch or queue item was prepared, so style-check and council.py had nothing to check.
