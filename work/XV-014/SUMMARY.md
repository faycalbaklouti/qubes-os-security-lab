# XV-014: summary

All 32 leads of XF44-0125 to XF44-0134 have a verdict in `VERIFY.md`. None is refuted. One needs a lab test (X44-0134-01), two are confirmed from the source with low weight, twelve are code-notes, and seventeen repeat a known XSA, an upstream commit, a tracker item or another lane's lead. The variant search found two more copies of the X44-0134-01 pattern, both in code that the Qubes x86 build doesn't compile. All 20 sampled clean rows hold up, all ten ledgers pass the gate, and no lane needs a redo.

## Verdicts

| Verdict | Leads | Which |
|---|---:|---|
| needs-lab | 1 | X44-0134-01 |
| confirmed-source | 2 | X44-0130-02, X44-0133-01 |
| code-note | 12 | X44-0126-01, X44-0130-03, -05, -06, -07, -08, X44-0131-01, -02, X44-0132-01, -05, -06, -09 |
| duplicate | 17 | see below |
| refuted | 0 | |

Duplicates, by what they repeat:

| Reference | Leads |
|---|---|
| XSA-535 (fixed in r43, missing in r44 and dev-qubes) | X44-0125-01, X44-0125-02, X44-0132-03 |
| XSA-537 (same) | X44-0132-07 |
| XSA-540 (missing in both trees; not reachable with grant tables v1, the Qubes default) | X44-0125-04 |
| XSA-550 (missing in both trees) | X44-0130-01 |
| XSA-511 (missing in both trees) | X44-0134-02 |
| upstream `4565af2182` and `1c07278d90` (non-XSA, missing in both trees) | X44-0125-03, X44-0132-04 |
| tracker advisory 22, EXP-U4-04, 11327-09 | X44-0126-02; X44-0132-02 and X44-0133-02; X44-0133-03 |
| earlier wave leads | X44-0125-05 (X44-0108-03, XV-012), X44-0129-01 (X44-0007-01, XV-001B) |
| other leads of this group | X44-0130-04 and X44-0132-08 (both X44-0133-01) |

Variants (`VARIANTS.md`): V-014-01 (`alloc_color_heap_page()`) and V-014-02 (`prepare_staticmem_pages()`), both refuted because they are Arm-only and not built.

## For the orchestrator

- **X44-0134-01, needs-lab.** While a qube is being built, `populate_physmap()` defers the safety TLB flush. The deferred check reads `need_tlbflush` after `alloc_heap_pages()` has already zeroed it through the union with `type_info`, so the flush never runs. That is true in r43 and r44, and has been since the deferral was added in 2016. A PV domain, such as the stub domain of a compromised HVM qube, can keep a writable TLB entry for a page it freed, and that page can go into a new qube without a flush. `VERIFY.md` describes a counter-only lab check. The XSA-511 patch removes this path and is in staging, dev-qubes, stable-4.22 and stable-4.19. The Qubes XSA tracker rates XSA-511 as not affecting Qubes, so R4.3's 4.19.6-9 doesn't carry it. If the lab check confirms the missing flush, that rating needs a second look. X44-0137-02 (chunk X44-0137, not yet verified) is the same defect, and the two should go to one lab lane.
- **Confirmed from source, low weight.** X44-0130-02: any HVM or PVH qube in 32-bit mode can print an unrate-limited host line per hypercall (log flooding only). X44-0133-01: `XENMEM_reserved_device_memory_map` has no privilege check, so any qube reads the host's firmware-reserved ranges. On AMD it can also make Xen walk up to `ivrs_bdf_entries` BDFs per call. Related leads in other chunks, not yet verified: X44-0157-02, X44-0159-02, X44-0162-01 and X44-0162-02. If X44-0162-01 (an out-of-bounds read behind the same call) holds, X44-0133-01 weighs more.
- **Code-notes that would make upstream bug reports (non-security, so tracker notes only).** The `relinquish_p2m_mapping()` regression from `ac607edc2e` (X44-0108-03 and X44-0125-05). The multi-batch compat exchange failing (X44-0130-05). The wrong EAX after a failed copy-out on a pending continuation (X44-0130-07). The missing probe guard in the compat RDM callback (X44-0130-03). The missing re-check of the stash once the creation flag flips (X44-0132-01). The exchange fail-path `tot_pages` leak (X44-0132-05). The missing `nr_exchanged` alignment check in the native exchange (X44-0132-06). None is reachable by an untrusted qube with effect beyond itself.
- **Packaging state.** r44 (R4.4 development, 4.22.0 plus `main`) lacks XSA-511, 535, 537, 540 and 550 and the two non-XSA fixes. `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap` already records that. r43 (4.19.6-9) lacks XSA-511, 540 and 550. Per the rules, nothing was queued.

## Spot checks and ledgers

20 clean rows were drawn with `shuf -n 3 --random-source=<(yes 014)`: three from each of XF44-0125, -0126, -0129, -0132, -0133 and -0134, and the two XF44-0128 has. XF44-0127 (9 rows, all unreachable), XF44-0130 (2 leads) and XF44-0131 (1 lead) have no clean rows. I agree with all 20 (`SPOTCHECK.tsv`). One row, `paging_mark_dirty`, doesn't list the PV-writable M2P value it reads. The same ledger's rows for `set_pfn_logdirty` and `paging_mark_pfn_dirty` treat that value as guest-supplied, so this is not a redo. I also read the nine unreachable rows of XF44-0127 (the `shadow/none.c` stubs), and they are right.

`ledger_check.py` prints OK for all ten ledgers (`ledger-gate.txt`). Every lane has a `LEDGER.times` with one line per ledger row:

| Lane | Rows | First and last time (UTC) | Pattern |
|---|---:|---|---|
| XF44-0125 | 15 | 02:10:28 - 03:01:52 | spread |
| XF44-0126 | 34 | 02:08:59 - 02:19:10 | six bursts, rows one second apart |
| XF44-0127 | 9 | 02:07:09 - 02:12:01 | 15 to 68 s apart; the session itself took about 10 minutes |
| XF44-0128 | 2 | 02:20:54 - 02:26:40 | spread |
| XF44-0129 | 24 | 02:14:39 - 02:20:55 | 13 write times, 2 to 4 rows each |
| XF44-0130 | 2 | 02:13:19 - 02:22:37 | spread |
| XF44-0131 | 1 | 02:22:15 | one function |
| XF44-0132 | 21 | 02:20:37 - 03:07:40 | spread |
| XF44-0133 | 7 | 02:20:05 - 02:29:47 | spread |
| XF44-0134 | 24 | 02:17:33 - 02:51:26 | spread |

No file is missing, and none has all its times within a few minutes, so `REDO.tsv` has only its header. XF44-0126 and XF44-0129 wrote their rows in batches rather than one at a time. Their sampled rows were correct, so I recorded the pattern and didn't ask for a redo.

## Models

| Step | Model |
|---|---|
| Lead verification, newer-code and duplicate checks, verdicts (`VERIFY.md`) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Variant search (`VARIANTS.md`, `xenidx-runs.tsv`) | Claude Opus 5.5, driving `xenidx.py` (its index uses the embedding model Qwen3-Embedding-0.6B) |
| Spot checks (`SPOTCHECK.tsv`), ledger gate and timing review (`REDO.tsv`, `ledger-gate.txt`) | Claude Opus 5.5 |
| These notes | Claude Opus 5.5 |

My transcript has 87 assistant messages at the time of writing, all `anthropic/claude-opus-5-5`, with no refusal and no fallback. The finder lanes ran on Gemini: Gemini 4 Neon throughout, and from their 02:39 resume also Gemini 4 Carbon in XF44-0125, -0128, -0130, -0132, -0133 and -0134. Six of their transcripts have one line each that names Claude Opus 5.5, which is at most one message per lane. So this review is from another family for all ten lanes.

## Scope and method

- Source reading only, with no tests and no demonstration code, as the brief asks. I read r44 and r43 under `/srv/lanes/xenwave/trees`, dev-qubes `119f9b8f47` (`/srv/qubes-lab/repos/xen`), and upstream `staging` `4d908c5ec8`, `stable-4.22` and `stable-4.19` (`XEN-WAVE-SETUP-20261219/work/xen.git`). Fixes were matched by grepping each branch for the fix's own code.
- Nothing was queued, posted or mailed, and no subagent was started. I didn't run `style-check`, because these files are internal lane records and no text for posting was prepared.
- Files in this lane dir: `VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `ledger-gate.txt`, `xenidx-runs.tsv`, `NOTES.md` (lane notes with the skills line) and `STATUS`.
