# XV-021 summary

This lane is the second, other-family review of the eight leads that Gemini 4 Neon finders noted in chunks X44-0196 to X44-0205. None of the eight is a security issue under Qubes defaults, and none needs a lab run. Two are duplicates of earlier findings. One, the log-tag injection, is confirmed from the source as a minor bug. Five are real defects that only dom0 can trigger, or whose effect stays inside Xen's own log. The sample of clean rows agreed 30 of 30, all ten ledgers pass the gate, and no lane needs a redo.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| code-note | 5 | X44-0196-01, X44-0200-01, X44-0202-02, X44-0202-03, X44-0202-04 |
| confirmed-source | 1 | X44-0202-01 |
| duplicate | 2 | X44-0199-01 (XEN-KITS-stime2tsc, already reported to security@xenproject.org on 16 Dec), X44-0204-01 (X44-0041-04) |
| needs-lab | 0 | |
| refuted | 0 | |

XF44-0197, XF44-0198, XF44-0201, XF44-0203 and XF44-0205 had no leads.

Two leads are worth a tracker note for upstream Xen, although Qubes doesn't reach them:

- **X44-0196-01:** Credit2's `csched2_unit_remove()` leaves a parked unit linked on the domain's parked list while the replenish timer keeps running. That leads to a use-after-free in Xen at teardown, or to a vCPU that never runs again after a cpupool move. It needs a Credit2 cap, which only dom0 can set and Qubes never sets. Upstream supports caps.
- **X44-0200-01:** waitqueue wakeups panic the host when CET shadow stacks are on, because wait.c restores the stack but not the shadow stack. Only a vm_event monitor ring set up by dom0 reaches it. Upstream marks introspection "not security supported".

X44-0202-01 lets any PVH or HVM qube print its port 0xE9 lines at warning level instead of the debug level that release builds drop. The lines still carry the `(dN)` prefix and go through the shared rate limit. It is a minor bug with no security impact. Because non-security submissions are on hold, it should become a tracker note only.

## Variants

24 `xenidx.py` runs (one `similar` and two `query` runs per lead, top 15 hits each) and a grep for level-tag formats found one location: V-021-01, the same tag injection in `guest_console_write()` (console.c:808). It is refuted, because no domain other than dom0 can call `CONSOLEIO_write` under Qubes defaults, and dom0 takes the direct path. The other similar code is already covered by an earlier lead: X44-0022-01 for the other `stime2tsc()` entries, X44-0179-02 for `ioports_deny_access()`, X44-0041-04 for `memory_type_changed()`. The rest is correct code.

## Sample of clean rows

The sample is 3 clean rows per lane, drawn with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 021)`, 30 rows in all. I agree with all 30. One row has a wrong reason but the right verdict. XF44-0196's `csched2_free_udata` claims the unit is off all lists when freed, which lead X44-0196-01 shows is false for parked units. The defect belongs to `csched2_unit_remove()` and is already a lead, so it needs no redo.

## Ledger checks

`ledger_check.py` passes on all ten ledgers (`OK X44-0196 rows=23` to `OK X44-0205 rows=49`).

Each LEDGER.times has one line per function. The lines are spread over each lane's review work, not written at the end. Each transcript shows 7 to 18 separate append calls, interleaved with reading the next part of the source. Some lanes stamped one batch of rows per append; the largest single batch is 24 of 75 rows in XF44-0198. These lanes ran only 8 to 23 minutes, so a span of 5 to 13 minutes covers most of the review.

| Lane | Rows | Distinct times | Largest batch | Ledger span (min) | Session to last row (min) |
|---|---:|---:|---:|---:|---:|
| XF44-0196 | 23 | 23 | 1 | 7.5 | 10.7 |
| XF44-0197 | 46 | 46 | 1 | 10.2 | 14.8 |
| XF44-0198 | 75 | 7 | 24 | 4.9 | 8.3 |
| XF44-0199 | 63 | 11 | 11 | 13.0 | 16.3 |
| XF44-0200 | 25 | 25 | 1 | 8.8 | 11.7 |
| XF44-0201 | 24 | 6 | 8 | 9.8 | 17.0 |
| XF44-0202 | 59 | 8 | 14 | 7.5 | 9.9 |
| XF44-0203 | 82 | 11 | 22 | 10.3 | 13.6 |
| XF44-0204 | 20 | 20 | 1 | 13.0 | 23.1 |
| XF44-0205 | 49 | 9 | 9 | 5.5 | 8.5 |

REDO.tsv has only its header.

## Model record

| Step | Model |
|---|---|
| Verification of the 8 leads (reach, defect, effect, newer code, earlier reports) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Variant search and review of the hits | Claude Opus 5.5 |
| Re-review of the 30 sampled clean rows | Claude Opus 5.5 |
| Ledger gate, LEDGER.times and transcript checks | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | Claude Opus 5.5 |

All 200 assistant messages in this session's transcript up to 04:57 UTC are `anthropic/claude-opus-5-5`. No refusal fallback answered any part. The writer gate picked Opus 5.5 because Fable was unavailable at start (`family.note`). The reviewed finder lanes ran only on `ai-gateway/gemini/gemini-4-neon`: 177, 135, 147, 159, 117, 108, 96, 165, 258 and 114 assistant messages for XF44-0196 to XF44-0205.

## Lane notes

- skills loaded: qubes-code-quality (references/repos/xen.md) 2026-12-21T04:20Z. This lane writes no patch, commit message, submitted text, tracker note or proof README. Its files are internal review notes, so the description skills and `style-check` didn't apply, and there are no FAIL or WARN results to answer.
- Hosts: the lane host aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) ran the reading of the trees, the index queries and the checks. The lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88) was used read-only for the dev-qubes clone, the tracker and the earlier lane records.
- Nothing was queued, published, posted or mailed. The lane has no proof-for-publish folder, no tests ran and no code was written.
- Raw index output is in `idx/`.
