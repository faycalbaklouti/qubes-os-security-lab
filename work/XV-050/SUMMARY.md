# XV-050 summary

XF43-0118 (Gemini 4 Neon) reviewed chunk X43-0118, r43's `xen/include/xen/byteorder/little_endian.h:1-102`, and noted no lead. I checked all 12 functions again from the code and agree with every ledger row. Eleven helpers aren't compiled. The one that is, `__le32_to_cpup()`, runs only in the boot-time xz decompressor for dom0's kernel and is freed with the init sections. No guest, stub domain or driver domain reaches any of this code, and neither r44 nor dev-qubes has the file any more.

## Verdicts

| Verdict | Leads |
|---|---:|
| refuted | 0 |
| code-note | 0 |
| needs-lab | 0 |
| confirmed-source | 0 |
| duplicate | 0 |

XF43-0118's FINDINGS.md has no `## LEAD` line, so VERIFY.md has no VERDICT line. Its one remark outside the leads isn't a defect. That remark is about a const-dropping cast in three big-endian helpers (lines 69, 77 and 85). The callee takes a `const` pointer and only reads through it, and none of the three helpers is compiled (VERIFY.md, section 5).

VARIANTS.md has no variant search, because there is no lead and my own pass found no defect. It lists no new location.

## Spot check and ledger

- **Clean rows:** the ledger has none (11 `not-built`, 1 `unreachable`). So `shuf -n 3 --random-source=<(yes 050)` over the clean rows returns nothing, and so does the extra sample of 3 that the one-go rule asks for.
- **Re-check instead:** I re-checked all 12 rows (SPOTCHECK.tsv) and agree with 12 of 12. The 11 `not-built` rows match the DWARF of `xen-syms` and the callers I found. The `unreachable` row gives the reason the BOOT brief expects ("boot only"). No row misses a guest-supplied value.
- **Gate:** `ledger_check.py X43-0118 LEDGER.tsv` printed `OK X43-0118 rows=12` (exit 0) on the lab host and on aws2. Both hosts have the same `ledger_check.py` (sha256 `b9c53bd64333...`).
- **LEDGER.times:** 12 lines, one per function, all stamped 2026-12-21T08:23:06Z. The session ran from 08:16:06Z (`started.at`) to 08:26:09Z (`ended.at`), so the ledger was written in one go. SPOTCHECK.tsv says so on each row. No checked row is wrong, so REDO.tsv has only its header, as the brief says for this case.

## Models

| Step | Model (from the transcripts) |
|---|---|
| First review (findings, ledger, class notes) by XF43-0118 | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`): all 16 assistant messages in its session file and in `/srv/lanes/XF43-0118/out.jsonl` |
| Memory-reflection run inside XF43-0118 (not review work) | `anthropic/claude-opus-5-5`, one `reflection-run-1` record at 08:25:11Z, after that lane's STATUS |
| This second review: source checks of all 12 functions and their callers, newer-code and duplicate checks, spot check, ledger checks, every file in this lane dir | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): all 17 assistant messages of this lane when SUMMARY.md was written; no refusal fallback answered |

The two reviews come from different model families. The finder has no Claude message in its review work, and this lane has no Gemini message.

## Hosts and notes

- **aws2** (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): source reads in `/srv/lanes/xenwave/trees/r43`, transcripts and `ledger_check.py`. Scratch files are under `/srv/lanes/XV-050/`.
- **Lab host** (`ssh aws`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): dev-qubes history in `/srv/qubes-lab/repos/xen`, tracker and lane-record searches, `ledger_check.py`, and this lane dir.
- **Skills:** skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T08:30Z. This lane writes no submitted text, tracker note or proof README, so the description skills weren't needed.
- **Scope:** nothing was posted, pushed, mailed or queued, and no test or demonstration code was written or run.
