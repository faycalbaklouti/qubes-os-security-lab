# XV-010 summary

This lane is the second review, from another model family, of the 11 leads that the Gemini 4 Neon reviewer lanes XF44-0323, XF44-0084, XF44-0086, XF44-0087, XF44-0088, XF44-0089, XF44-0090, XF44-0091, XF44-0092 and XF44-0093 found in Xen chunks X44-0323, X44-0084, X44-0086 to X44-0093. It also covers their similar code, a sample of 26 functions they marked clean, and their ledgers. Every verdict comes from reading the code. No test was run, no test code was written, nothing was queued, and there is no proof folder.

## Verdicts

| Verdict | Leads | Which |
|---|---:|---|
| duplicate | 4 | X44-0087-01 (XSA-551), X44-0091-01 (tracker EXP-U71-F01), X44-0091-02 (tracker EXP-U56-F01, already reported to the Xen security team), X44-0092-02 (XSA-543) |
| code-note | 6 | X44-0087-02, X44-0087-03, X44-0087-04, X44-0088-01, X44-0089-01, X44-0092-01 |
| refuted | 1 | X44-0090-01 |
| needs-lab | 0 | |
| confirmed-source | 0 | |

Lanes XF44-0323, XF44-0084, XF44-0086 and XF44-0093 have no leads. The other leads come from XF44-0087 (4), XF44-0088, XF44-0089 and XF44-0090 (1 each), XF44-0091 and XF44-0092 (2 each).

Variants (VARIANTS.md): 3 new locations. V-010-01 (`pv_emulate_privileged_op()` accepts a CS descriptor with both L and DB set) and V-010-02 (`pv_ro_page_fault()` assumes 64-bit code) are the other parts of XSA-551, which neither Qubes tree carries. V-010-03 is **needs-lab**: `set_debugreg()` stores to `v->arch.dr[reg]` with a guest-chosen 32-bit index and no `array_access_nospec()`, while the read side `x86emul_read_dr()` has it. That is a speculative-store gap a PV stub domain can reach, and it is not confined to the calling vCPU's state. The first check is a disassembly of `set_debugreg()` in the shipped hypervisors. The STATUS count of needs-lab covers leads only, as in the other XV lanes, so V-010-03 appears here and not in it.

## What the orchestrator may want to act on

- V-010-03 (needs-lab): the disassembly check of the shipped r44 and r43 `xen-syms` described in VARIANTS.md. It is hardening without a demonstrated leak, so under the claim bar it is a non-security tracker note unless a lab result says otherwise.
- X44-0092-01: the error path of `create_grant_p2m_mapping()` keeps a grant entry in the p2m after the grant references are dropped. Under Qubes defaults no guest can make that step fail (altp2m is off, and an IOMMU failure crashes the mapping domain). With altp2m active the guest can keep a mapping of a frame it no longer holds a grant for. That is worth an upstream note outside Qubes defaults; Qubes isn't affected.
- XSA-551 is missing from both Qubes trees (qubes-vmm-xen main 9b0525d and release4.3 60777e8). The tracker already records this in N1-xen-fresh/qubes-packaging-status.md, so nothing new is needed. The advisory says "Only HVM and PVH guests can leverage the vulnerability", but only PV vCPUs reach the code.
- The code-notes are inside-the-guest or dom0-only defects (a wrong GS base under FRED, an off-by-one in a #PF address, a CPU-policy mix-up on the toolstack path, a stale trap-bounce flag that only a debug build checks). Under the 14 Dec decision they are tracker material at most.

## Clean-row sample and ledgers

Sample: `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 010)` per lane gives 26 functions; XF44-0086 has only 2 clean rows and XF44-0092 has none. I agree with all 26 (SPOTCHECK.tsv). One clean row has a note: `ptwr_emulated_read()` ignores the segment base, which affects only the guest's own validated page-table write, and the reviewer's reason already says so.

`ledger_check.py` gives OK for all 10 ledgers. Every LEDGER.times file exists, has one line per ledger row (the two duplicate names are `#ifdef` variants that the chunk lists twice), and has distinct times spread over its session. The largest batch is 10 of 27 rows in one second (XF44-0091); the short bursts are compiled-out stubs. REDO.tsv therefore has only its header.

## Model record

| Step | Model |
|---|---|
| Verdicts for all 11 leads, the reasoning in VERIFY.md | Claude Opus 5.5 (`claude-opus-5-5`) |
| Variant search (index runs and reading of the hits), VARIANTS.md | Claude Opus 5.5 |
| Re-review of the 26 sampled clean rows, SPOTCHECK.tsv | Claude Opus 5.5 |
| `ledger_check.py` and LEDGER.times checks, REDO.tsv, this summary | Claude Opus 5.5 |

Counted from this session's transcript (out.jsonl): 22 assistant messages on the direct `anthropic` route (02:42-02:52Z). After connection resets (12 errored turns) the retry engine moved the session to the `ai-gateway-anthropic` route of the same model, which produced 83 messages (02:59-03:29Z) and 3 errored turns. One of those errors was a provider safety stop, and the refusal fallback reran that turn on `ai-gateway-anthropic/claude-opus-5-5`. No Gemini or GPT model answered any turn of this lane. Attempt 1 (02:03-02:36Z) also ran on Claude Opus 5.5 only (480 messages), ended after 20 errored turns and wrote nothing to the lab host.

The second-family condition holds. The transcripts of all ten reviewer lanes contain only `ai-gateway/gemini/gemini-4-neon` messages (31 to 108 per lane), and this lane contains only Claude Opus 5.5.

## Hosts and inputs

- aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): code reading in /srv/lanes/xenwave/trees/{r44,r43}, the index runs, `ledger_check.py`.
- Lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88): the reviewer lane dirs, read only and copied once with tar (identical to attempt 1's copies), QubesOS/xen dev-qubes 119f9b8f47, the upstream xen.git clone (staging 4d908c5ec8), the tracker, and the earlier lane records.

## Files in this lane dir

VERIFY.md (the verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, NOTES.md, `idx/` (the 30 index outputs and `queries.tsv`), and STATUS.
