# XV-035 summary

I reviewed the 27 leads that the Gemini 4 Neon finder lanes XF43-0079 to XF43-0082, XF44-0258 and XF44-0259 noted. XF43-0077, XF43-0078, XF44-0257 and XF44-0260 noted none. Every lead has a verdict line in VERIFY.md. No lead is a new guest-reachable defect with an effect on Xen, the host or another qube under Qubes defaults. Three leads repeat needs-lab leads that earlier verifiers already hold, and one Qubes patch bug crashes R4.4's Xen at boot for users of an opt-in option. The variant search found no new location. All 20 sampled clean rows hold. Five lanes are in REDO.tsv because their LEDGER.times was written in one go.

## Verdicts

| Verdict | Leads |
|---|---:|
| duplicate | 13 |
| code-note | 11 |
| refuted | 3 (X43-0080-02, X43-0080-04, X43-0081-02) |
| needs-lab | 0 |
| confirmed-source | 0 |

The 13 duplicates break down as follows:

- **Earlier verifier records (6):** X44-0242-01, X44-0240-02, X44-0240-03, X44-0240-04 and X44-0241-02 in XV-025, and X44-0190-02 in XV-020. The r43 code behind them is identical to r44.
- **Tracker items or our own submissions (5):** QubesOS/qubes-vmm-xen#224, advisory 31 items 2 and 3, the libxenvchan blocking note, and patch 07/13 of advisory 08.
- **XSA-514 (1):** with XV-027's X44-0256-01 and advisory 60.
- **Another lead of the same function (1):** X43-0079-05 is X43-0079-04.

In each duplicate line I also give my own reading. Three of them read as needs-lab, and they are the needs-lab leads the earlier lanes already hold: X43-0079-01 (X44-0242-01), X43-0080-01 (X44-0240-02) and X44-0259-01 (X44-0190-02). My reading of X43-0079-06 is refuted, as XV-025 had it. The rest read as code-note.

## What the orchestrator may want to act on

1. **X44-0259-02 is a real crash in Qubes patch 0625 (R4.4).** With the opt-in Xen option `mwait-idle-acpi`, on an Intel family-6 CPU that Xen's built-in C-state table doesn't cover, dom0's C-state upload at boot makes Xen write `__initdata` and `__ro_after_init` data and call an `__init` function after boot. That's a fatal page fault. dev-qubes `b80d15b058` carries the same code. r43's version of the patch (0627) doesn't have the problem. Only dom0 triggers it and it isn't a security issue, so under the 14 Dec decision it is a tracker note for the qubes-vmm-xen patch, not a submission.
2. **X43-0081-01 is our open PR QubesOS/qubes-vmm-xen#224.** The finder's guest trigger, filling gntalloc's 1,024-grant limit through lingering peer mappings, doesn't hold, because `__del_gref()` lowers the count even while the peer still maps the page. A lingering mapping does keep a dom0 grant-table entry busy on the deferred list, though. So a qube that reconnects qubesdb and keeps mapping could, in principle, fill dom0's grant table and make every dom0 vchan server init fail into this code. That's unverified, and worth adding as a question to #224's lab test.
3. **The vchan-socket-proxy leads X43-0082-01, -02, -06, -07 and -08 aren't in the tracker.** Each only affects the QMP channel of the attacking HVM, plus at most dom0 CPU time that matches the attacker's own. One tracker note for the proxy's robustness would cover them.
4. **XV-026 hasn't finished yet.** It verifies the r44 copies of the vchan leads (X44-0246, X44-0247), which are byte-identical code. Its verdicts should agree with mine, or the difference should be resolved.

## Spot check and ledgers

The fixed random source (`shuf -n 3 --random-source=<(yes 035)`) gave 20 clean rows: three each from XF43-0078, XF43-0079, XF43-0080, XF43-0081, XF44-0258 and XF44-0259, and the only two from XF43-0082. XF43-0077, XF44-0257 and XF44-0260 have no clean rows (all their rows are `unreachable`). I agree with all 20 (SPOTCHECK.tsv), and none misses a guest-supplied value. XF43-0079's clean `do_pci_add` row notes a real dom0-only error-code overwrite in its reason, which the finder brief allows.

`ledger_check.py` passes for all ten ledgers (`OK <chunk> rows=<n>`).

LEDGER.times:

| Lane | Rows | Distinct times | Spread | Result |
|---|---:|---:|---|---|
| XF44-0257 | 8 | 2 | 40 s | redo |
| XF44-0258 | 36 | 3 | 59 s | redo |
| XF44-0259 | 36 | 1 | 0 s | redo |
| XF44-0260 | 8 | 1 | 0 s | redo |
| XF43-0080 | 38 | 8 | 7.4 min of 16.3 | redo, borderline |
| XF43-0079 | 41 | 7 | 17.9 min of 31.6 | kept; batches of 4 to 9 rows, spread over the session |
| XF43-0077, -0078, -0081, -0082 | 4, 20, 26, 10 | one per row | 3 to 8 min | fine |

The four r44 lanes were told to stamp each row as they wrote it (their prompt, step 2), so their ledgers fail the rule. Their sampled clean rows and their leads still held up, so a redo would mainly fix the record.

## Model record

| Step | Model |
|---|---|
| Finding (all ten finder lanes) | Gemini 4 Neon (`ai-gateway` `gemini/gemini-4-neon`), every assistant message in each lane's transcript on aws2: XF43-0077 46, XF43-0078 74, XF43-0079 84, XF43-0080 38, XF43-0081 60, XF43-0082 34, XF44-0257 18, XF44-0258 23, XF44-0259 30, XF44-0260 30 |
| Verification, duplicate search, variant search, spot checks, ledger checks, and all text in this lane | Claude Opus 5.5 (`anthropic` `claude-opus-5-5`), all 111 assistant messages of this session's transcript; no refusal fallback answered |
| Semantic search | `xenidx.py` with Qwen3-Embedding-0.6B, run locally on aws2 |

No code, patch, test or submission text was written in this lane, so no style check applied. Nothing is queued and nothing is for publishing.

## Files

- `VERIFY.md`: verdict lines first, then the facts the verdicts share and one section per lead.
- `VARIANTS.md`: no new location; the hits read per lead.
- `SPOTCHECK.tsv`: 20 rows.
- `REDO.tsv`: 5 lanes.
- `NOTES.md`: skills, hosts, tree hashes.
- `variants/`: the 69 raw search outputs, their specs (`runs.tsv`), the loop (`run.sh`) and the digest (`hits-summary.txt`).
- `STATUS`.
