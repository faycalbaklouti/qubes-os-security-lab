# XV-025 summary

Second review of the 27 leads noted by the Gemini 4 Neon finder lanes XF44-0235 to XF44-0244, all in libxl (the dom0 toolstack library) of tree r44, plus a sample of the functions they marked clean. XF44-0235, XF44-0238 and XF44-0244 noted no leads. Verdicts and reasoning are in VERIFY.md, the new location in VARIANTS.md, and the sample in SPOTCHECK.tsv. REDO.tsv has only its header.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 5 | X44-0236-01, X44-0236-02, X44-0240-02, X44-0242-01, X44-0243-02 |
| confirmed-source | 0 | |
| code-note | 11 | X44-0236-03, X44-0240-03, X44-0241-02, X44-0241-05, X44-0241-06, X44-0241-07, X44-0241-08, X44-0241-09, X44-0242-02, X44-0242-04, X44-0242-05 |
| duplicate | 9 | X44-0237-01 (of X44-0236-02), X44-0239-01 (qubes-issues#6829, fix queued by RESUBMIT-V3-core-admin-1029), X44-0240-01 (of X44-0242-01), X44-0241-03 (EXP-U67 finding-02), X44-0241-04 (tracker IGD OpRegion patch 07/13), X44-0242-03 (tracker C-03), X44-0243-01 (tracker advisory 31 item 7), X44-0243-03 (of X44-0236-01), X44-0243-04 (of X44-0242-02) |
| refuted | 2 | X44-0240-04, X44-0241-01 |

Variants: one new location, V-025-01, unchecked xenstore reads in `libxl__device_pci_remove_xenstore`, rated code-note. 75 xenidx searches were run (25 `similar` and 50 `query`, k=10).

## The needs-lab items, in order of interest

1. X44-0242-01: `libxl__ev_qmp` calls its callback a second time from the Connected state when the stub domain sends garbage or closes. On a PCI hot-attach this registers the same retry timer twice, which corrupts libxl's timer lists inside libvirtd and leaves a timer pointing at freed memory: a use-after-free in a root process in dom0. The CD-ROM half is also lead X44-0220-01 in XV-023's batch.
2. X44-0240-02: a hot-attach that the stub domain makes fail leaves the stub domain's iomem, ioport and IRQ grants for the device. If the user then attaches that device to another qube, the old stub domain can still reach its BARs. This is the same class as XSA-476.
3. X44-0243-02: the QMP read loop never returns while the stub domain keeps sending events, so libvirtd's event loop and every libxl call hang.
4. X44-0236-01: QMP replies are parsed onto the long-lived operation gc with a quadratic slot search, so one 1 MiB message can stall the toolstack for minutes, and repeated events grow its memory.
5. X44-0236-02: error logs pretty-print untrusted replies with no bound, about 250 times the input size and three copies at the peak.

All five need a stub domain that is already compromised and a dom0 user action on that running HVM: a PCI hot-attach or a CD-ROM change. That is the only time dom0 talks QMP to a running stub domain under Qubes (VERIFY.md, fact 5). Items 1 and 2 can corrupt memory or cross into another qube. Items 3 to 5 are availability-only for the host toolstack. The Qubes threat model does not count those, but Xen's SUPPORT.md covers Linux stub domains for effects beyond the serviced guest, so a lab result would decide whether they go to Xen. Each item's VERIFY.md section says what a test should observe.

## Sample of clean rows

`shuf -n 3 --random-source=<(yes 025)` over each ledger's clean rows gave 30 rows, three per lane; XF44-0243 has exactly three clean rows. I re-read all 30 functions and agree with all 30 clean verdicts. Each takes only dom0-owned input, or has its guest-reachable part recorded as a lead against the function where the defect is: `qmp_ev_callback_writable`'s assert belongs to X44-0243-01, and the JSON callbacks' allocation cost belongs to X44-0236-01. One observation from `qmp_ev_parse_error_messages` adds to X44-0242-01 and is not a missed lead.

## Ledger audit

- `ledger_check.py` passed on all ten ledgers with exit 0: X44-0235 20 rows, X44-0236 55, X44-0237 11, X44-0238 24, X44-0239 20, X44-0240 38, X44-0241 35, X44-0242 51, X44-0243 8, X44-0244 65.
- Every `LEDGER.times` exists, has one line per row, is in order, and lies inside its lane's session (`started.at` to the transcript's last write on aws2). The stamps span 23 to 51% of the sessions.
- XF44-0235, XF44-0237, XF44-0238, XF44-0239, XF44-0241 and XF44-0243 stamped rows one at a time, with median gaps of 10 to 60 s.
- XF44-0236, XF44-0240, XF44-0242 and XF44-0244 stamped in 8 to 10 batches of 1 to 15 rows spread over 7 to 13 minutes.
- No ledger was written in one go, so no lane goes to REDO.

## Model independence

- All assistant messages of the ten finder lanes are `ai-gateway gemini/gemini-4-neon`: 70, 38, 37, 71, 50, 56, 101, 56, 46 and 50 messages for XF44-0235 to XF44-0244. The only Claude string in their transcripts is the refusal-fallback chain record.
- This lane ran on `anthropic claude-opus-5-5`, 80 assistant messages when this file was written, with no refusal fallback. The two families are independent.

## Model record

| Step | Model |
|---|---|
| Findings (the 27 leads, ledgers, clean verdicts) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), lanes XF44-0235 to XF44-0244 |
| Verification of every lead, duplicate search, reach analysis | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), this lane |
| Variant searches (xenidx runs and reading of the hits) | Claude Opus 5.5, this lane |
| Spot checks of 30 clean rows | Claude Opus 5.5, this lane |
| Ledger gate and timing audit, transcript model counts | Claude Opus 5.5, this lane |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, NOTES.md, this file | Claude Opus 5.5, this lane |
| Tests | none (source review only) |

## Files in R/XV-025/

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, NOTES.md, `variant_runs.py` and `variant-runs.tsv` (the xenidx runs), SUMMARY.md, and STATUS. Nothing was queued, posted or published; no proof folder.
