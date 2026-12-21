# XV-005 summary

I reviewed again all 38 leads that the ten Gemini 4 Neon reviewer lanes XF44-0038 to XF44-0047 noted in Xen chunks X44-0038 to X44-0047: the hvm.c tail, the HVM intercept, I/O, IRQ, MMIO, MTRR, nested-HVM, PM timer, RTC and stdvga files, and the SVM files. Two leads need a lab test, 11 duplicate earlier reports (three of them public XSAs that the shipped Qubes queues don't carry), 24 are code-notes and one is refuted. The variant search added three code-notes. The spot check agreed with 25 of 27 clean rows, and the two disagreements are in REDO.tsv.

## Verdicts

| Verdict | Leads |
|---|---:|
| needs-lab | 2 |
| confirmed-source | 0 |
| code-note | 24 |
| duplicate | 11 |
| refuted | 1 |
| Total | 38 |
| New variants (VARIANTS.md), all code-note | 3 |

The two needs-lab leads:

- X44-0039-02: `hvm_next_io_handler()` makes a new I/O handler slot visible before `msixtbl_init()` fills it in. A running HVM qube that keeps its vCPUs doing port I/O when dom0 hot-attaches its first MSI-X device can make Xen call through a NULL `ops` pointer. Nothing in the tracker records it.
- X44-0040-02: `hvm_set_pci_link_route()` uses `hvm_irq->dpci` under `irq_lock` while `arch_pci_clean_pirqs()` frees it under `event_lock`. A stub domain still running during its target's teardown can write into freed memory. This is the same situation as XSA-509, whose fix covers only `pt_irq_create_bind()`.

Duplicates the orchestrator may want to act on: X44-0039-01 is XSA-549 and X44-0039-03 is XSA-510. Neither r44 (4.22.0-1) nor r43 (4.19.6-9) carries those fixes, and r44 also lacks the XSA-509 fix. The Qubes XSA tracker marks XSA-549 and XSA-510 "No". The tracker already notes XSA-510 as unpatched (ENTRY-XEN-20261217) and has advisory 45 for the XSA-549 bug, and XEN-RECHECK-20261221 item 34 already suggests R4.4 pick up the newer fixes. X44-0040-01 is our own advisory 37 (S1B-01), which is still unfixed upstream.

Several code-notes would hit Xen or the host if someone enabled a setting that Qubes leaves off:

- X44-0040-03: a pCPU hang, needs HVM PIRQs.
- X44-0038-02: a NULL dereference by the stub domain on a dying target, needs altp2m.
- X44-0044-02 and X44-0044-03: stale Xen mapping and AVIC bits from L1, need nested HVM on AMD.
- X44-0046-02: a `BUG_ON` reachable from dom0's vm_event monitor.

X44-0041-04 is a 4.22 regression from upstream 2d779cabdd and isn't present in r43.

How I mapped the categories (VERIFY.md, "What I checked against"): a real defect that only a dom0-chosen, non-default setting makes reachable is a code-note that names the setting. A missing `array_index_nospec()` whose speculative value feeds only a compare, a branch or a store is a code-note under XSA-289's definition of a gadget. Both rules are easy to remap if the orchestrator reads the categories differently.

## Spot check of clean rows

I took 3 clean rows per lane with `shuf -n 3 --random-source=<(yes 005)`, fewer where a lane has fewer clean rows: XF44-0044 has 1 and XF44-0045 has 2. That gives 27 rows, and I agree with 25.

The two disagreements are both nested SVM. `nsvm_vcpu_destroy()` (XF44-0044) unmaps the virtual VMCB too late to let the domain be destroyed, which upstream fixed in 4d069a84ee and r44 and r43 lack. `svm_vmexit_do_clgi()` (XF44-0045) has no CPL check, which its own row describes. Both lanes are in REDO.tsv.

## Ledger checks

`ledger_check.py` passes for all ten ledgers (`OK X44-00nn` with 12, 36, 40, 44, 31, 11, 30, 3, 52 and 29 rows). Every `LEDGER.times` has one line per ledger row. The spans run from 8.0 to 22.3 minutes, except XF44-0045, which spans 1.7 minutes for its 3 functions. So none was written in one go, and none is in REDO.tsv for that reason.

XF44-0039, XF44-0040, XF44-0044 and XF44-0046 did write in same-second batches: 10, 9, 8 and 9 distinct timestamps for 36, 40, 30 and 52 rows. XF44-0046 covered 52 functions in 9.2 minutes. Its three sampled rows were right.

## Models, hosts and records

Every step of this lane ran on Claude Opus 5.5, from my own transcript: 28 assistant messages on `anthropic/claude-opus-5-5`, then the rest on `ai-gateway-anthropic/claude-opus-5-5` after a provider fallback at 02:54:49Z. That covers checking each lead against the code, the variant searches, the spot check, the ledger checks and all files here. No refusal fallback to another family happened. The ten reviewer transcripts on aws2 show only `ai-gateway/gemini/gemini-4-neon`, so this review is from another model family.

| Step | Model |
|---|---|
| Lead verification (VERIFY.md) | Claude Opus 5.5 |
| Variant search and review (VARIANTS.md) | Claude Opus 5.5, with the Qwen3-Embedding-0.6B index of `xenidx.py` for the searches |
| Spot check, ledger and timing checks | Claude Opus 5.5 |
| Findings under review | Gemini 4 Neon (reviewer lanes) |

The previous attempt of this lane, also Claude Opus 5.5, ended on proxy errors before writing any result. I reused only its scratch copies. The reviewer files under `tmp/in` have the same md5 as on the lab host, and the dev-qubes files under `tmp/devq` match `git show 119f9b8f47:<path>` for all 13 files I read.

skills loaded: qubes-code-quality (with references/repos/xen.md), qubes-description-quality, clear-human-communication 2026-12-21T02:43Z. This lane writes no patch, commit message, submitted text, tracker note or proof README, so the style check doesn't apply and nothing is queued.

Hosts: aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) for the reading, the index queries and the scratch files, and the lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88) for the dev-qubes clone, the tracker and the lane dir. I started no VM and ran no test. I took no lock, started no subagent, and posted nothing.

## Files

- `VERIFY.md`: the 38 verdict lines, then my reasoning per lead with file:line.
- `VARIANTS.md`: V-005-01 to V-005-03, and what the search found for each lead.
- `SPOTCHECK.tsv`: 27 sampled clean rows.
- `REDO.tsv`: 2 rows.
- `xenidx-runs.txt`: all 111 `similar` and `query` runs.
- `xv_batch.py`: the script that ran them in one process.
