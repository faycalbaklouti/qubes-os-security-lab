# XV-018 lane notes

skills loaded: qubes-code-quality (opening rules, and its Xen guide references/repos/xen.md), clear-human-communication 2026-12-21T05:29Z
guide read: xen (references/repos/xen.md), in this session before the first read of the Xen trees; the skill openings were read again at 05:29Z, before the notes were written

## Inputs used

- Reviewer lane dirs `R/XF44-0166` to `R/XF44-0175` (copied read-only to aws2 scratch): LEDGER.tsv, LEDGER.times, FINDINGS.md, SUMMARY.md, STATUS. Their transcripts on aws2 (`/srv/lanes/XF44-01xx/out.jsonl`) were used only to read the session times and the model of each message.
- `/srv/lanes/xenwave`: trees r44 and r43, chunks.tsv, xsa-history.tsv, earlier-reviews.tsv, r43-diff-functions.tsv, ledger_check.py, xenidx.py.
- dev-qubes: QubesOS/xen `119f9b8f47` in `/srv/qubes-lab/repos/xen` on the lab host (git log and show for the commits named in VERIFY.md; copies of the files involved for diffs).
- qubes-vmm-xen `origin/main` (9b0525d) and `origin/release4.3` on the lab host, for the XSA patch files.
- Earlier records: XV-001B, XV-005, XV-012, XV-016, XV-017, EXP-U24-ver, EXP-U39 and EXP-U39-ver lane dirs, and tracker advisories 37 and 80 and proofs `xenproject__xen__quarantine-mfn0-wipe` and `QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap`. The keyword search over all lane records and the tracker (27 function names, 1,008 file hits) is in `keyword-hits.tsv`.

## Method

- Leads: read each LEAD section and the code at the cited lines, the callers and the checks before them; compared r44 with dev-qubes and r43; searched the XSA history, the tracker and earlier lane records.
- Variants: `variants/run_variants.sh` (60 xenidx runs), output in `variants/V01.txt` to `V20.txt`.
- Clean-row sample: per lane, `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 018)`.
- Gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-01xx LEDGER.tsv`, which printed `OK` for all ten ledgers (rows 8, 22, 22, 28, 27, 8, 22, 89, 92, 7).

## LEDGER.times against the session

| Lane | Session (started.at to transcript end) | Rows | Distinct times | Largest batch | First to last row | Flagged |
|---|---|---:|---:|---:|---|---|
| XF44-0166 | 03:10:15-03:27:18 | 8 | 8 | 1 | 03:17:57-03:23:28 | no |
| XF44-0167 | 03:10:19-03:33:22 | 22 | 22 | 1 | 03:13:40-03:26:24 | no |
| XF44-0168 | 03:15:42-03:37:00 | 22 | 22 | 1 | 03:17:42-03:29:59 | no |
| XF44-0169 | 03:15:46-03:37:49 | 28 | 6 | 9 | 03:19:13-03:27:28 | no: six batches in file order over 8 min 15 s |
| XF44-0170 | 03:15:50-03:40:08 | 27 | 27 | 1 | 03:17:53-03:32:20 | no |
| XF44-0171 | 03:15:53-03:31:26 | 8 | 8 | 1 | 03:23:06-03:27:27 | no |
| XF44-0172 | 03:15:57-03:29:00 | 22 | 11 | 5 | 03:18:59-03:23:56 | no: half the rows have their own time; the shared ones are not-built rows |
| XF44-0173 | 03:21:23-03:57:41 | 89 | 4 | 28 | 03:30:51-03:43:22 | yes |
| XF44-0174 | 03:21:27-03:41:15 | 92 | 9 | 22 | 03:32:40-03:37:28 | yes |
| XF44-0175 | 03:21:30-03:29:33 | 7 | 7 | 1 | 03:23:49-03:26:24 | no |

I used the bar XV-017 applied to XF44-0162 (40 rows at 7 times within 5 min 23 s of a 16-minute session): a lane is flagged when its rows came in a few large batches within a short part of the session.

## Other observations

- XF44-0170's ledger marks three functions as `lead` but FINDINGS.md has two LEAD lines. The third row, `iommu_queue_free_pgtable()`, is part of both X44-0170-01 and X44-0170-02, so no finding is missing.
- XF44-0174 has no clean rows (91 not-built, 1 unreachable), so it has no sampled row.
- Two earlier attempts at this turn were declined by Claude Opus 5.5 (a usage-policy refusal or provider safety stop) and were re-run on the same model. Their tool calls only read files and made the scratch copy of the reviewer lane dirs. No other model answered in this lane.
