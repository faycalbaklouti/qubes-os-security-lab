# XV-038 summary

skills loaded: none, 2026-12-21T07:11Z. This lane writes internal lane notes only: no patch, commit message, submitted text, tracker note or proof README.

I checked the 23 leads that the ten reviewer lanes XF44-0284, -0285, -0287, -0288, -0289, -0291, -0292, -0293, -0294 and -0295 wrote (XF44-0285 has none). I read the code at each lead in r44, its callers and locks, the dev-qubes code, `xsa-history.tsv`, the tracker and the earlier lane records. Then I ran the similar-code search, re-reviewed sampled ledger rows and re-ran the ledger checks.

None of the leads is refuted. Every defect is real in the code, and none can be triggered by a qube under Qubes defaults: they need dom0, the serial console, a boot-time path, or a non-default option (`psr=`, `watchdog`, `sched=null`, `sched-gran=`, extra cpupools, vm_event). The only lead with any guest-side reach is X44-0294-01. A device-model stub domain can make the racy read of `d->cpupool` through `XEN_DOMCTL_getdomaininfo`, but only dom0's cpupool teardown can free the pool under it, and the worst result is a stale 32-bit value. So it is a code-note.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| code-note | 14 | X44-0287-01, X44-0287-02, X44-0288-03, X44-0289-03, X44-0291-01, X44-0293-02, X44-0294-01, X44-0294-02, X44-0294-03, X44-0294-04, X44-0295-01, X44-0295-02, X44-0295-03, X44-0295-04 |
| duplicate | 9 | X44-0284-01 (X43-0098-01), X44-0288-01 (X44-0287-01), X44-0288-02 (X44-0287-02), X44-0289-01 (X44-0280-01), X44-0289-02 (X44-0299-02), X44-0292-01 (XF43-0090 notes 1 and 3), X44-0293-01 (held kit XKe2e2-xen-xen-hypfs-path-buffer), X44-0294-05 (XF44-0023 note 1), X44-0295-05 (V-020-04, fixed in dev-qubes by f38e8cb85a) |
| needs-lab | 0 | |
| confirmed-source | 0 | |
| refuted | 0 | |

Every duplicate is also a real defect that would be a code-note on its own. X43-0098-01, X44-0280-01 and X44-0299-02 have no verifier verdict yet; this lane confirms them in the code as part of checking their duplicates.

VARIANTS.md adds one new location, V-038-01, a code-note. `csched2_dump()`, in Qubes' default scheduler, walks domain unit lists under `prv->lock` only, so the `r` debug key can hit a unit that vCPU creation has not set up yet, or one that vCPU destruction has freed. It is the credit2 copy of X44-0295-04 (null) and X44-0296-03 (RTDS).

Newer code: QubesOS/xen `dev-qubes` HEAD `119f9b8f47a2` has every lead location unchanged except X44-0295-05, which `f38e8cb85a` fixes; r44 does not have that fix. r43 has the same code for all the leads I compared.

Corrections to the reviewers' own analysis, none of which changes a class:

- X44-0291-01: under Qubes defaults the notifier that gets skipped is the passthrough dpci one, whose `CPU_UP_CANCELED` case does nothing, so there is no effect. The timer use-after-free the reviewer describes needs the `watchdog` option.
- X44-0288-02: the `CPU_UP_CANCELED` part cannot run today, because the same cursor bug means PSR's notifier never receives that event.
- X44-0294-02: the directory entry header is 16 bytes, not 14. The size mismatch is still real for pools with IDs of 8 digits or more.
- The reviewers did not find these earlier records: X43-0098-01 (for X44-0284-01), X44-0280-01 (for X44-0289-01) and X44-0299-02 (for X44-0289-02).

## Sampled rows

Only two lanes have rows marked `clean`; the other eight marked every function `unreachable` or `lead`. `shuf -n 3 --random-source=<(yes 038)` over the clean rows picked:

- all 3 clean rows of XF44-0285;
- 3 of the 4 clean rows of XF44-0291.

All 6 agree with the reviewers. For each of the eight lanes without clean rows, I also re-checked one `unreachable` row, picked the same way, to test their reach calls. All 8 agree. Agreement: 14 of 14, so no lane needs a redo for a missed lead or a missed guest-supplied value.

## Ledger checks

`ledger_check.py` passes on all ten ledgers (`OK X44-<chunk> rows=<n>`, exit 0).

LEDGER.times has one line per function in every lane, but nine lanes wrote theirs in one go:

- 0284, 0285 and 0293: two timestamps within 20 to 39 seconds;
- 0287, 0288, 0291, 0292, 0294 and 0295: a single timestamp for every row;
- each set falls 8 to 21 minutes into sessions of 11 to 25 minutes.

Those nine lanes are in REDO.tsv with the reason `ledger written in one go`. XF44-0289 wrote three batches, one per file (9 rows at 06:49:33Z, 4 at 06:52:00Z, 11 at 06:58:58Z), spread over 9.5 minutes of a 21-minute session. That is not "within a few minutes", so it is not in REDO.tsv, but its rows were still not written one function at a time.

## Model record

| Step | Model (from the transcripts) |
|---|---|
| Lead verification, dev-qubes and earlier-report checks, variant search, spot checks, ledger checks, all files in this lane | anthropic/claude-opus-5-5. All assistant messages in this lane's out.jsonl are from it (319 when counted just before these files were copied); no refusal fallback answered. |
| The ten reviewer lanes being checked | ai-gateway gemini/gemini-4-neon, and only that model in every lane (assistant messages: 0284 110, 0285 90, 0287 115, 0288 120, 0289 185, 0291 180, 0292 145, 0293 175, 0294 135, 0295 150) |

So this check comes from a different model family than every reviewer it checks.

## Hosts and files

The analysis and the index runs ran on aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`). The dev-qubes comparison and the tracker and lane searches ran on the lab host (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`), read only. No lab, VM, test or build was started.

Files in this lane dir:

- VERIFY.md, VARIANTS.md, SPOTCHECK.tsv and REDO.tsv;
- `xenidx/`: the 69 index outputs, the script and a summary of the top hits;
- `evidence/`: the comparison and search scripts with their outputs, and the line-number list used in VERIFY.md.

Nothing was queued, and there is nothing to publish.
