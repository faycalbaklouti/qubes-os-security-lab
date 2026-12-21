# XV-036 summary

I re-checked all 16 leads that the Gemini 4 Neon lanes XF44-0261 to XF44-0268, XF44-0271 and XF44-0272 noted in the cpufreq drivers, `apic.c` and the machine-check code. None is a new security issue under the Qubes defaults. Fifteen are real defects that only dom0, firmware tables that dom0 passes on, or hardware machine checks reach: thirteen code-notes, and two that repeat another lead of this batch on the same code path. The sixteenth, X44-0264-01, is reachable from a guest and is our own `stime2tsc()` finding, already reported to the Xen security team on 16 Dec. No lead needs a lab test.

The variant search found one new location, V-036-01, a third use of the same unchecked `platform_limit` in `pmstat.c`. Its HPET hit was already recorded as V-020-01. All 30 sampled rows hold up, and every ledger passes the gate. But every lane's `LEDGER.times` puts all its rows into one to four writes, within at most 285 s near the end of the session, so all ten lanes are in `REDO.tsv` under the `ledger written in one go` rule. Nothing was queued.

skills loaded: qubes-code-quality (references/repos/xen.md) 2026-12-21T06:49Z. The SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication were not needed: this lane writes no patch, commit message, submitted text, tracker note or proof README, so style-check was not run.

## Verdict counts

| Verdict | Leads | Variants (V-036-xx) |
|---|---:|---:|
| refuted | 0 | 0 |
| code-note | 13 | 1 (V-036-01) |
| needs-lab | 0 | 0 |
| confirmed-source | 0 | 0 |
| duplicate | 3 | 0 |
| total | 16 | 1 |

By lane: XF44-0261 has 2 leads (both code-notes), XF44-0262 has 3 (code-notes), XF44-0264 has 1 (a duplicate of the reported timer finding), XF44-0266 has 1 (a code-note), XF44-0267 has 5 (three code-notes, and two duplicates of XF44-0268 leads), XF44-0268 has 3 (code-notes) and XF44-0271 has 1 (a code-note). XF44-0263, 0265 and 0272 noted no leads.

## Items for the orchestrator

Under the 14 Dec rule for non-security findings these are tracker notes at most. Grouped by the change that would fix them:

| Fix | Leads | What breaks |
|---|---|---|
| range-check `platform_limit` in `set_px_pminfo()` | X44-0261-01, X44-0262-02, V-036-01 | dom0's `_PPC` index reads past the P-state array in both verify hooks and wraps the reported usable count |
| map through `freq_table[].index` in `extract_io()` | X44-0261-02 | wrong or never-written current frequency with skipped `_PSS` entries (SYSTEM_IO, `acpi_pstate_strict` or mixed CPUs) |
| keep `_PSS` positions in powernow's table, and set `policy->cur` from a real entry | X44-0262-01, X44-0262-03 | Px statistics writes past `pt[]` and `trans_pt[]` when a hardware P-state number is `>= state_count`; bogus current frequency |
| check the lookup result in `mc_memerr_dhandler()` | X44-0266-01 | a memory error on conventional RAM below 1 MiB (owned by dom_io) crashes an Intel host with a NULL dereference |
| free the old `mca_allbanks` only after readers are done | X44-0267-01 | read after free when a CPU with more banks comes online during a #MC, the poller or `do_mca` |
| fix the `end1` bound in `x86_mcinfo_reserve()`, and bound both walks by `mi_nentries` | X44-0267-02, X44-0267-03, X44-0268-03 | an 8-byte overrun into the telemetry slot's padding and walks past the record (Intel with extended MSRs) |
| bound `XEN_MC_physcpuinfo` and `XEN_MC_msrinject` in `do_mca()` | X44-0268-01 (with X44-0267-04), X44-0268-02 (with X44-0267-05) | dom0-only heap overflow of 304 bytes per missing slot; stack reads and writes past `curop` |
| mark acked telemetry entries | X44-0271-01 | concurrent duplicate acks from dom0 free an entry during a fetch and hit `BUG_ON()` |

X44-0264-01 needs nothing new. It is EXP-U19-02 (tracker `proofs/xenproject__xen__stime2tsc-overflow`), and it is still unfixed in dev-qubes and staging.

## Sample of clean rows

Only XF44-0263 and XF44-0264 have rows marked clean (five each). I drew three from each with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 036)`, in file order (`SAMPLE.txt`). The other eight lanes marked every function that isn't a lead as `unreachable` (plus four `not-built` rows). So that their sample isn't empty, I drew three `unreachable` rows from each with the same command and seed, as substitutes. I agree with all 30 rows (`SPOTCHECK.tsv`): the 6 clean rows are clean, and the 24 substitutes are correctly unreachable for guests. Two substitute rows carry correct dom0-only notes that aren't leads under the lane brief: the reserved bit 16 of `mcinj_flags` lets dom0 make Xen read the AMD HWCR MSR on Intel, and the threadid mask in `x86_mc_get_cpu_info()` is wrong for more than two siblings.

## Ledgers

`ledger_check.py` prints `OK` for all ten ledgers (`LEDGER-GATE.txt`). Each `LEDGER.times` has one line per ledger row, but none is spread over its session:

| Lane | Rows | Distinct times | Span | First row after | Session |
|---|---:|---:|---:|---:|---:|
| XF44-0261 | 41 | 2 | 46 s | 10.7 min | 14.0 min |
| XF44-0262 | 30 | 2 | 23 s | 12.4 min | 16.1 min |
| XF44-0263 | 18 | 1 | 0 s | 11.9 min | 13.2 min |
| XF44-0264 | 43 | 3 | 285 s | 7.0 min | 14.4 min |
| XF44-0265 | 25 | 4 | 101 s | 8.8 min | 12.3 min |
| XF44-0266 | 17 | 3 | 41 s | 10.1 min | 12.7 min |
| XF44-0267 | 39 | 4 | 159 s | 9.3 min | 14.7 min |
| XF44-0268 | 8 | 1 | 0 s | 11.1 min | 13.1 min |
| XF44-0271 | 23 | 3 | 23 s | 11.2 min | 13.3 min |
| XF44-0272 | 14 | 1 | 0 s | 9.5 min | 10.8 min |

Session start is `started.at` on aws2 and its end is the STATUS time. By the rule all ten are redone. The leads and the sampled rows all checked out, so the redo is about the process the rule enforces, not about a wrong verdict found here.

## Models

| Step | Model |
|---|---|
| first review (finding, ledgers) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), every assistant message of all ten lanes' `out.jsonl` |
| lead verification, variant search, clean-row sample, ledger audit, these notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), every assistant message of this lane's transcript; no refusal fallback answered |

## Hosts and scope

aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): code reading in the r44 and r43 trees, xenidx, ledger checks. Lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88): dev-qubes diffs, tracker and lane-record searches. Upstream staging files came from raw.githubusercontent.com and `git ls-remote`, not the GitHub API.

Not done, by design: no tests, test code or labs, and no queue items. The lanes' class changes (`CLASS.md` of XF44-0263, 0264 and 0271) were not reviewed here.

## Files

`VERIFY.md` (verdict lines first), `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `DEVQ-DIFF.txt` (dev-qubes, staging and r43 comparisons of every lead line), `LEDGER-GATE.txt`, `SAMPLE.txt`, `XENIDX-RUNS.txt`, `STATUS`.
