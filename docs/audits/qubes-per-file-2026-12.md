# Qubes OS per-file audit: 24 December 2026

The audit accounted for all 572 of 572 leads (100%). The first pass reviewed 5,583 source entries in 308 chunks across R4.4 and the parts of R4.3 that differ materially.

Tracker commit `b1b88d93a` records the completed lead accounting. The live Qubes OS verification queue holds 157 candidates.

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

Finders completed 308/308 chunks, including all 38 supporting (S-class) chunks. No chunks were missing or failed. The coverage check found every in-scope function or script block in exactly one chunk. The check verifies the index, not whether the review found every defect.

The raw ledgers contain 735 `lead` rows. The audit grouped them into 572 unique rows in `ALL-LEADS.tsv` and collapsed 101 repeated explicit IDs. No explicit IDs were missing.

Of the 572 leads, 364 came from R4.4 cross-boundary code, 206 from R4.3 differences and 2 from R4.4 supporting code. Reviewers rated 311 as high confidence and did not flag 408 as possible duplicates. These counts describe candidate reports, not distinct verified defects.

### Calibration

The blind pilot detected two of three known defects, QSB-089 and QSB-124. It flagged code in the QSB-056 case but missed the bulletin's diagnosis. The audit revised the review instructions before the production pass. This small pilot does not estimate recall on new code.

## Harness results and variant sweeps

The 12 harness batches recorded 113 reproductions, 27 duplicates and no refutations against pinned R4.4 and R4.3 source trees.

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
| 12 | 8 | 4 |
| Total | 113 | 27 |

Some entries group related leads. The C sanitizer, Python and shell harnesses ran outside a live Qubes OS system. The results don't show whether the behavior crosses a trust boundary or affects both releases.

The first three sweeps checked 105 earlier findings for similar behavior across all 14 repositories. The 24 variants from those sweeps are candidates, not additional reproductions.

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

## Lead accounting

The harness batches covered 176 lead IDs. The harness results count grouped entries, not lead IDs. Reviewers triaged the remaining 396 leads in four groups. P1 and P2 are priorities for live verification, not security ratings.

| Group | Records | Leads | P1 | P2 | `bug-note` | Duplicate |
|---|---|---:|---:|---:|---:|---:|
| Harness batches | `QUBES-HARNESS-BATCH1..12` | 176 | | | | |
| High, `dup_hint=no` | `QUBES-SKIP-HI-1..2-NEON` | 72 | 7 | 18 | 2 | 45 |
| Medium, `dup_hint=no` | `QUBES-SKIP-MED-1..3-NEON` | 131 | 6 | 42 | 13 | 70 |
| Low, `dup_hint=no` | `QUBES-SKIP-LOW-NEON` | 34 | 0 | 9 | 14 | 11 |
| `dup_hint=yes` | `QUBES-SKIP-DUPY-1..2-NEON` | 159 | 0 | 15 | 6 | 138 |
| Total | | 572 | | | | |

## Clean-row spot checks

Reviewers completed 440/440 checks of entries the first pass marked clean.

| Scope | Checked |
|---|---:|
| R4.4 cross-boundary (`r44 G`) | 259/259 |
| R4.3 differences (`r43 R43D`) | 181/181 |

Reviewers triaged all 95 possible missed defects from the spot checks. They recorded 67 bug notes, 24 code notes and 3 duplicates. The remaining entry was a P2 `sec-candidate`. It refers to `Backup.__init__` in `Q44-G-0092` and is not a confirmed security finding.

## Upstream changes on 23 December

[qubes-gui-daemon#192] fixed the mutual-recursion part of one icon-receiver lead on `main`. On `main`, [qubes-core-agent-linux#704] fixed three of six conntrack problems, and [#710] blocked ICMPv6 Router Advertisements when IPv6 is off, leaving the IPv6-on case and `release4.3` open. Two conditional regressions and one intra-qube hardening note from [qubes-core-agent-linux#694] stay in the tracker only.

## What remains

The follow-up reviews of Batches 3, 10 and 11 left independent verification incomplete. Lead accounting is complete, but it does not replace independent review or live testing.

The live verification queue (`live-qubes-queue.tsv`) holds 157 candidates: 25 at P1 and 132 at P2. The same model family as the first pass triaged 97 recovered candidates and marked them `needs-second-family-or-live`. The audit does not assign them a `[sec:*]` label before live Qubes OS verification.

A new Qubes OS 4.3.2 test system is being installed under nested KVM so live verification can begin. The audit has opened no upstream issues or pull requests from this wave. The [submissions index](../submissions.md) tracks work from earlier audits.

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
| Partial follow-up reviews of Batches 3, 10 and 11 | GPT 6.2 Sol |
| Triage of leads not covered by harness batches, including the 97 recovered candidates | Gemini 4 Neon (same family as the first pass) |
| R4.4 cross-boundary clean-row spot checks | 258/259 by GPT 6.2 Sol (`gpt-6.2-sol`), 1 by Gemini Helium (`gemini-helium`) |
| R4.3 differences clean-row spot checks | 181/181 by GPT 6.2 Sol (`gpt-6.2-sol`) |
| Triage of possible missed defects | GPT 6.2 Sol and Gemini 4 Neon |
| Earlier coverage page and render checks | GPT 6.2 Sol |
| Earlier prose and visual review | Gemini 4 Neon |
| 24 December coverage update | GPT 6.2 Sol |

</details>

Written with AI assistance: GPT 6.2 Sol used records by Gemini 4 Neon, Gemini 4 Carbon, Gemini Helium and GPT 6.3 Astra, with no new live tests or human review.
