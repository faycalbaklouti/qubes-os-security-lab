# Qubes OS per-file audit: 23 December 2026

The first pass reviewed all 5,583 source entries in scope across 308 chunks. The scope includes R4.4 cross-boundary and supporting code and the parts of R4.3 that differ materially.

Eleven harness batches covered 128 entries. Three follow-up sweeps found 24 candidate variants, and an independent review assessed 103 entries. Live Qubes OS tests are still pending. Tracker commit `89b997239` records the wave results.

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

The first pass logged 572 candidate leads: 364 from cross-boundary code, 206 from R4.3 differences and 2 from R4.4 supporting code. The reviewers rated 311 as high confidence and did not flag 408 as possible duplicates. These counts describe candidate reports, not distinct verified defects.

### Calibration

The blind pilot detected two of three known defects, QSB-089 and QSB-124. It flagged code in the QSB-056 case but missed the bulletin's diagnosis. The audit revised the review instructions before the production pass. This small pilot does not estimate recall on new code.

## Harness results and variant sweeps

The harnesses recorded 105 new reproductions, 23 duplicates and no refutations against pinned R4.4 and R4.3 source trees.

| Batch | Reproduced | Duplicates |
|---|---:|---:|
| 1 | 10 | 2 |
| 2 | 11 | 1 |
| 3 | 8 | 4 |
| 4 | 10 | 2 |
| 5 | 11 | 1 |
| 6 | 10 | 2 |
| 7 | 11 | 1 |
| 8 | 9 | 3 |
| 9 | 7 | 1 |
| 10 | 10 | 2 |
| 11 | 8 | 4 |
| Total | 105 | 23 |

Some entries group related leads. The C sanitizer, Python and shell harnesses ran outside a live Qubes OS system. The results don't show whether the behavior crosses a trust boundary or affects both releases.

Three sweeps checked 105 earlier findings for similar behavior across all 14 repositories. The 24 variants are candidates, not additional reproductions.

| Sweep | Findings checked | Candidate variants |
|---|---:|---:|
| 1 | 29 | 8 |
| 2 | 42 | 10 |
| 3 | 34 | 6 |
| Total | 105 | 24 |

## Independent review

An independent model assessed 103 entries in 11 runs without fallback. Those runs covered batches 1 and 2, batches 4 to 9, and all three variant sweeps. Batch 7 did not verify release impact, and Batch 9 did not assess cross-qube impact. None of these reviews tested a running Qubes OS system.

| Verdict | Entries |
|---|---:|
| Confirmed in source | 22 |
| Needs live verification | 28 |
| Code note | 31 |
| Duplicate | 19 |
| Refuted | 3 |

None of these verdicts assigned a security tag based on local harness evidence. The totals exclude Batch 3 and Batch 10 because those runs fell back to the model family that ran the harnesses. Neither Batch 11 review assigned technical verdicts.

## Upstream changes on 23 December

[qubes-gui-daemon#192] fixed the mutual-recursion part of one icon-receiver lead on `main`. On `main`, [qubes-core-agent-linux#704] fixed three of six conntrack problems, and [#710] blocked ICMPv6 Router Advertisements when IPv6 is off, leaving the IPv6-on case and `release4.3` open. Two conditional regressions and one intra-qube hardening note from [qubes-core-agent-linux#694] stay in the tracker only.

## What remains

Batch 3, Batch 10 and Batch 11 still await independent review by the model listed below. That review also covers the remaining first-pass leads and a stratified sample of 259 R4.4 cross-boundary functions marked clean.

The live verification queue holds 50 candidates: 12 at priority P1 and 38 at P2. Live tests are still pending on Qubes OS 4.3.2 and R4.4. The audit has opened no upstream issues or pull requests from this wave. The [submissions index](../submissions.md) tracks work from earlier audits.

[qubes-gui-daemon#192]: https://github.com/QubesOS/qubes-gui-daemon/pull/192
[qubes-core-agent-linux#704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[#710]: https://github.com/QubesOS/qubes-core-agent-linux/pull/710
[qubes-core-agent-linux#694]: https://github.com/QubesOS/qubes-core-agent-linux/pull/694

<details>
<summary>Models used at each step</summary>

| Step | Model |
|---|---|
| Audit setup | Gemini 4 Neon |
| Setup review | GPT 6.3 Astra |
| Calibration and first-pass review | Gemini 4 Neon (Gemini 4 Carbon fallback on four chunks) |
| Harness batches | Gemini 4 Neon |
| Harness fallbacks | Gemini 4 Carbon: 93 turns in Batch 4, 64 in Batch 6 and 19 in Batch 9 |
| Variant sweeps | Gemini 4 Neon |
| Independent evidence review | GPT 6.3 Astra (11 runs without fallback) |
| Batch 3 and Batch 10 reviews | GPT 6.3 Astra with Gemini 4 Neon fallback |
| Batch 11 record checks | GPT 6.3 Astra (no technical verdicts) |
| Upstream changes review | Gemini 4 Neon |
| Pending independent review described above | Claude Opus 5.5 (planned) |
| Coverage page and render checks | GPT 6.2 Sol |
| Prose and visual review | Gemini 4 Neon |

</details>

Written with AI assistance: GPT 6.2 Sol updated this page from verified audit records and checked its renders, reviewed by Gemini 4 Neon, with no new live Qubes OS tests or human review.
