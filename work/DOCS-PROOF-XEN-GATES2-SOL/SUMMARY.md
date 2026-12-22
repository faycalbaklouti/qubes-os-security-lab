# Xen proof pages for orchestrator review

The patch adds four standalone proof pages and four companion text excerpts. It does not change a tracker index or contain an advisory, upstream patch, or reproduction instructions. Nothing was submitted or published by this lane.

| Proof page | What the evidence supports |
| --- | --- |
| `xenproject__xen__amd-iommu-intremap-rid` | The unmodified release and debug builds stopped during interrupt setup with an aliased requestor. A non-aliased debug control booted. The HPET path was checked in source only. |
| `xenproject__xen__xenconsoled-shared-ts-flag` | Both timestamp modes lost an opening timestamp and gained a mid-line timestamp under interleaved output. The single-guest control logged seven timestamped lines. |
| `xenproject__xen__msix-pba-longs-bytes` | The logging-only diagnostic build omitted the last page of the two-page range. Its single-page control was correct. The unmodified debug build reported read-only enforcement on the first page and on the single-page control. |
| `xenproject__xen__hvm-pinned-cacheattr-flush-on-err` | The diagnostic build took different maintenance paths after failed calls with and without CPU self-snoop. Valid pin, update and delete calls succeeded in both runs. |

The source is `XEN-DEVEL-GATES2-20261222/RESULTS.md`, `SUMMARY.md`, and the corresponding log files. The proof pages use the recorded Xen 4.22.0 release tag and Qubes Xen packaging revision, not a claimed Qubes OS package installation. The runs were nested with KSM disabled. No fresh lab run or fix verification was performed. The evidence does not establish a security boundary crossing or impact on a shipped Qubes OS installation.

`BASE.txt` identifies the exact tracker commit. Its tree was reconstructed from the lab's original object IDs because the full clone transfer did not finish. `FILES.txt` lists all eight additions. `CHECKS.md` records the applicability, evidence, style and render checks. There are no before screenshots because none of the paths existed at the base.

The staged patch SHA-256 is `74e95efeab523b6f4e137d168fbb484b1c343e3a62f2d35e7b762075ba64864c`. Round 2 was clean with no open reader points. The revision took the cuts in the source pages, distinguished logged IOMMU initialization from the reported dom0 boot, and kept the limits on the evidence and all per-page disclosures.

Round 3 reviewed that exact patch and finished clean with zero cuts and zero open reader points. `COUNCIL.md` is the final council record. The reader correctly noted that the restricted excerpts are not enough to rerun or independently establish all four effects. The complete internal logs are the verification source. The user excluded reproduction details from this handoff. The KSM state, build revision, scope and disclosure are repeated so each page can stand alone.

## Model provenance

| Step | Actual model | Record |
| --- | --- | --- |
| Source checks, diagnostic instrumentation and live verification | Gemini 4 Neon | Source lane transcript audit: `ai-gateway/gemini/gemini-4-neon`, no fallback |
| Proof prose, excerpt verification, layout and handoff notes | GPT 6.2 Sol | Writer session model `openai/gpt-6.2-sol` |
| Plan critique | Gemini 4 Neon | Round 1 record identifies `gemini/gemini-4-neon` |
| Prose cut and reader passes | Gemini 4 Neon | Rounds 2 and 3 accepted `ai-gateway/gemini/gemini-4-neon`; the council checks the actual model before accepting either pass |
