# XV-046 summary

This is the second review, by another model family, of the leads that lanes XF44-0355 to XF44-0364 reported. The chunks are X44-0355 to X44-0364: the boot-time decompressors (lz4, LZO, LZMA, XZ, zstd), NUMA, PDX, per-CPU areas and boot warnings. The review also spot-checks the lanes' ledgers.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 2 | X44-0357-04, X44-0358-01 |
| code-note | 0 | |
| needs-lab | 0 | |
| confirmed-source | 0 | |
| duplicate | 6 | X44-0355-01, X44-0355-02, X44-0357-01, X44-0357-02, X44-0357-03, X44-0357-05 |

- **Duplicates:** the six duplicates are real defects in boot-only code that only the trusted dom0 kernel image can trigger. Each would be a code-note on its own. The tracker already records each one: as a patch for five of them (p1-xen-419/0006, p1-xen-419/0011, s1-xen-boot/0010, s1-xen-boot/0014), and as review finding F3 for the unbounded output of unlzma.
- **Reach:** no HVM or PVH qube, stub domain or driver domain can reach any of the eight. They run only while Xen builds dom0, from `.init` objects that `init_done()` frees.
- **Newer code:** dev-qubes 119f9b8f47 has the same code, and so does r43. No XSA touches these files.
- **Refuted:**
  - X44-0357-04: after the end of the input, unlzma re-reads `buffer[0]` and fails at the end of the current symbol. The out-of-bounds read needs a zero-length input, which `decompress()` never passes.
  - X44-0358-01: the broken streaming branch of `unlzo()` needs a fill callback, and no built caller passes one.
- **Variants:** there are two new locations, both in the r43 dom0 libxenguest LZ4 path, which the wave left out of scope (VARIANTS.md V-046-01 and V-046-02). Both are duplicates of tracker patch s1-xen-boot/0010, and under Qubes defaults that code only decodes kernels that dom0 supplies.
- **Nothing to submit:** nothing goes to the judge queue, and there is no proof folder to publish.

## Spot check

- **Clean rows:** the ten ledgers have one clean row in total, `__mfn_valid` in XF44-0357. The D0/BOOT finder brief makes `unreachable` with a named boot-only or dom0-only caller the normal verdict, and the lanes used it for every other function without a lead. The formal sample, drawn with `shuf -n 3` (and `-n 6` for one-go ledgers) and `--random-source=<(yes 046)` over the clean rows, therefore has 1 row. I agree with it: 1 of 1.
- **Supplementary sample:** this is my addition, so that the nine lanes without clean rows are not left unchecked. It is 3 `unreachable` rows per lane, drawn the same way over the `unreachable` rows: 27 rows, and I agree with all 27 (27 of 27). For each row I checked that no guest-chosen value reaches the function and that it has no clear memory-safety bug. XF44-0355 has neither clean nor unreachable rows (2 lead, 2 not-built), so nothing was sampled there.
- **Gate:** `ledger_check.py` reports OK for all ten ledgers (4, 23, 43, 10, 14, 30, 21, 18, 30 and 37 rows).
- **LEDGER.times:** every file spans at most 71 seconds, and seven of them have a single time for all rows, inside sessions of 8 to 17 minutes. So all ten ledgers were written in one go. The rule then calls for 6 clean rows per lane, but no lane has more than one. Every sampled row says "ledger written in one go" in its reason column.
- **REDO:** no sampled row was wrong, so REDO.tsv has only its header.

| Lane | Lane start | STATUS written | LEDGER.times |
|---|---|---|---|
| XF44-0355 | 07:45:49 | 07:55:50 | 07:54:28 (one time) |
| XF44-0356 | 07:45:53 | 07:57:19 | 07:54:49 to 07:55:58 |
| XF44-0357 | 07:45:57 | 08:00:19 | 07:58:17 (one time) |
| XF44-0358 | 07:46:01 | 08:03:34 | 08:00:29 to 08:01:26 |
| XF44-0359 | 07:46:05 | 07:54:32 | 07:53:06 (one time) |
| XF44-0360 | 07:46:09 | 07:57:42 | 07:55:11 to 07:56:22 |
| XF44-0361 | 07:51:32 | 07:59:51 | 07:58:45 (one time) |
| XF44-0362 | 07:51:36 | 08:01:48 | 07:59:34 (one time) |
| XF44-0363 | 07:51:40 | 08:05:06 | 08:03:43 (one time) |
| XF44-0364 | 07:51:43 | 08:07:40 | 08:06:48 (one time) |

All times are UTC on 21 Dec 2026. Lane start comes from started.at on aws2, and STATUS from the file's mtime on aws.

## Models

| Step | Model |
|---|---|
| Lead verification: code reading, reach, effect, newer code, duplicate search | anthropic/claude-opus-5-5 |
| Variant search: choosing and running the xenidx queries, reading the hits | anthropic/claude-opus-5-5 (xenidx uses the local Qwen3-Embedding-0.6B index) |
| Spot check, ledger gate, LEDGER.times check | anthropic/claude-opus-5-5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | anthropic/claude-opus-5-5 |

- **My transcript:** all 119 model-tagged records in my own out.jsonl name claude-opus-5-5 (`PI_MODEL=claude-opus-5-5`, `PI_PROVIDER=anthropic`). No turn was declined, so no fallback model answered any part.
- **Finder transcripts:** every assistant record in the ten finder lanes' out.jsonl is gemini/gemini-4-neon. Their only Claude mentions are the refusal-fallback chain record, a memory-reflection side run, and tool output that quotes lane files. So this review is by another model family.

## Notes

- **Skills:** skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T08:12Z. This lane wrote no patch, commit message, submitted text, tracker note or proof README. The files here are internal records, so the SKILL.md files of the writing skills and style-check were not needed.
- **Hosts:**
  - aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): trees, xenidx, ledger copies, writing.
  - aws lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88): read-only use of the lane dirs, the tracker and the dev-qubes clone, plus writes to R/XV-046/ only.
  - No lab or VM was started, and no test or demonstration code was written.
- **xenidx:** the raw output of all 17 runs is in `xenidx/`, and `xenidx/runs.sh` reruns them.
- **Follow-up for the tracker:** verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md:95 says that unxz.c and unzstd.c pass explicit output bounds. In the in-memory mode Xen uses they don't: `out_size` is `SIZE_MAX` (unxz.c:184-186), and the end of the address space (unzstd.c:166). That is the same interface property as F3 and lead X44-0321-04. It doesn't change any verdict here.
