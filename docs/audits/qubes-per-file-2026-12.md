# Qubes OS per-file audit: 23 December 2026

The first pass covered 308 of 308 chunks and 5,583 of 5,583 source entries (100%). The scope includes R4.4 cross-boundary and supporting code and the parts of R4.3 that differ materially.

Seven harness batches exercised 84 entries. Two follow-up sweeps found 18 candidate variants, and an independent second-model-family review assessed 71 entries. These results don't establish security impact on a running Qubes OS system.

## Scope and method

The audit covers parts of the trusted computing base, including the GUI, qrexec, QubesDB, device proxies and core administration. Each chunk groups source functions and script blocks for first-pass review.

| Tree | Scope |
|---|---|
| `r44` | `main` at pinned commits in 14 repositories |
| `r43` | `release4.3` at pinned commits in 11 of those repositories |

The R4.3 pass covers material differences from the newer tree, not a second full review. The revision manifest has no `release4.3` pin for the input proxy or either Split GPG repository. The chunk counts exclude tests, fuzzers, docs, packaging, CI and build-time generators.

An independent review accepted the setup but did not assess the production leads.

## First-pass coverage

| Scope | Chunks | Entries |
|---|---:|---:|
| R4.4 cross-boundary (348 files) | 171 | 3,109 |
| R4.3 differences (109 files) | 99 | 2,160 |
| R4.4 supporting (89 files) | 38 | 314 |

No chunks failed. The coverage check found every in-scope function or script block in exactly one chunk and reported no problems. The check verifies the index, not whether the review found every defect.

The first pass logged 572 candidate leads: 364 from cross-boundary code, 206 from R4.3 differences and 2 from R4.4 supporting code. It rated 311 as high confidence and did not flag 408 as possible duplicates. These counts are candidate reports, not distinct verified defects. The tracker snapshot at `a27425967` records the coverage totals.

### Calibration

The blind pilot detected two of three known defects, QSB-089 and QSB-124. It flagged code in the QSB-056 case but missed the bulletin's diagnosis. The audit revised the review instructions before the production pass. This small pilot does not estimate recall on new code.

## Harness results and variant sweeps

The harnesses exercised 84 entries against pinned R4.4 and R4.3 source trees. They recorded 71 new reproductions and 13 duplicates. They refuted none at this stage.

| Batch | Net-new | Duplicate |
|---|---:|---:|
| 1 | 10 | 2 |
| 2 | 11 | 1 |
| 3 | 8 | 4 |
| 4 | 10 | 2 |
| 5 | 11 | 1 |
| 6 | 10 | 2 |
| 7 | 11 | 1 |
| Total | 71 | 13 |

Some entries group related leads. The C sanitizer, Python and shell harnesses ran outside a live Qubes OS system. The results don't show whether the behavior crosses a trust boundary or affects both releases.

Two sweeps looked for similar behavior across all 14 repositories. The first used 29 findings from batches 1 to 3 and found 8 candidate variants. The second used 42 findings from batches 4 to 7 and found 10.

## Independent review

A second model family reviewed 71 entries in seven runs with no fallback. Those runs covered batches 1 and 2, batches 4 to 7, and the first variant sweep. Batch 7 covered 11 entries but did not verify release impact or security claims.

| Verdict | Entries |
|---|---:|
| Confirmed in source | 14 |
| Needs live verification | 24 |
| Code note | 17 |
| Duplicate | 13 |
| Refuted | 3 |

The review gave no security grades on harness evidence alone. The 71 entries exclude Batch 3 because that run fell back to the same model family that tested the harnesses. Batch 3 covered 8 entries.

## What remains

The other first-pass leads still need independent review. The follow-up covers Batch 3, the 10 candidates from the second sweep, and a stratified sample of 259 R4.4 cross-boundary functions marked clean.

Live tests are still pending on real hardware or in virtual machines running Qubes OS 4.3.2 or R4.4. The audit has not sent any issue or pull request upstream from this wave. Each item needs a decision on kind and priority before submission. The [submissions index](../submissions.md) tracks work from earlier audits.

<details>
<summary>Models used at each step</summary>

| Step | Model |
|---|---|
| Audit setup | Gemini 4 Neon |
| Setup review | GPT 6.3 Astra |
| Calibration and first-pass review | Gemini 4 Neon (Gemini 4 Carbon fallback on four chunks) |
| Harness batches 1 to 7 | Gemini 4 Neon (Gemini 4 Carbon fallback in batches 4 and 6) |
| Variant sweeps 1 and 2 | Gemini 4 Neon |
| Independent evidence review | GPT 6.3 Astra (71 entries across seven runs, no fallback) |
| Batch 3 review (not independent) | GPT 6.3 Astra (80 messages), then Gemini 4 Neon (21) after a refusal |
| Pending independent follow-up | Claude Opus 5.5 (planned) |
| Coverage page and render checks | GPT 6.2 Sol |
| Prose and visual review of this update | Gemini 4 Neon |

</details>

Written with AI assistance: GPT 6.2 Sol updated this page from verified audit records and checked its renders, reviewed by Gemini 4 Neon, with no new live Qubes OS tests or human review.
