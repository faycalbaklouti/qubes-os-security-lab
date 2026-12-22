# Xen per-file audit: 22 December 2026

The audit finished its first pass over all guest-reachable and dom0-class chunks in scope across both Xen trees. All 1,225 leads received a source verdict, but 33 still needed lab retries on 22 December 2026.

These results are not Qubes Security Bulletins or Xen Security Advisories. A lab result does not by itself establish a security impact on Qubes OS 4.3.

## Scope and method

The audit used signed Xen releases and applied the Qubes dom0 patch sets in package order. `r44` covers the full scope for Xen 4.22.0-1. `r43` covers 105 files from Xen 4.19.6-9 that the newer review could not stand in for.

| Tree | Xen commit | Qubes commit |
|---|---|---|
| r44 | `d45d5687f1` | `9b0525df4bcc` |
| r43 | `54ee7c511a` | `60777e871b5a` |

The r44 build applied 64 dom0 patches. The r43 build applied 84.

Build records set the scope for the release hypervisor and selected dom0 tools. On r43, the audit reviewed files separately if they were outside r44 scope, changed by more than 20% of their lines, or touched by a Qubes release4.3 patch.

The first review recorded a verdict for each function in a chunk. A second reviewer assessed the leads and spot-checked sampled clean rows. The audit tracked lab results and reporting decisions separately from source verdicts.

| Class | Scope |
|---|---|
| G | Code reachable from a guest under the Qubes configuration in scope |
| D0 | Code reached only by dom0, the toolstack or hardware events |
| BOOT | Boot and platform initialization code |

## Coverage by tree and class

| Tree / class | Reviewed | Data only |
|---|---:|---:|
| r44 G | 265/265 | 0 |
| r44 D0 | 52/52 | 0 |
| r44 BOOT | 60/70 | 10 |
| r43 G | 84/84 | 0 |
| r43 D0 | 16/16 | 0 |
| r43 BOOT | 17/18 | 1 |

The audit intentionally skipped the 11 data-only BOOT chunks. They contain linker scripts and font bitmaps.

<details>
<summary>Which chunk ledgers took one pass or needed a redo?</summary>

| Tree / class | Written in one go | Redone |
|---|---:|---:|
| r44 G | 36 | 8 |
| r44 D0 | 49 | 0 |
| r44 BOOT | 58 | 1 |
| r43 G | 6 | 1 |
| r43 D0 | 16 | 1 |
| r43 BOOT | 14 | 0 |

</details>

### Function verdicts

The first pass marked 1,024 functions with leads. The 1,225 lead verdicts count reports, not functions: a function can have more than one lead, and verifiers can record additional variants. A clean row means the first pass found no lead for that function. “Not built” and “Unreachable” refer to the configuration and paths in scope.

| r44 verdict | G | D0 | BOOT |
|---|---:|---:|---:|
| Clean | 3833 | 82 | 30 |
| Lead | 614 | 109 | 73 |
| Not built | 464 | 22 | 129 |
| Unreachable | 1955 | 1038 | 991 |

| r43 verdict | G | D0 | BOOT |
|---|---:|---:|---:|
| Clean | 1121 | 17 | 5 |
| Lead | 183 | 31 | 14 |
| Not built | 93 | 19 | 13 |
| Unreachable | 460 | 241 | 160 |

### Calibration

The finders identified 3/3 previously known defects seeded for calibration, with 0 partial finds and 0 misses. All 3 calibration chunks finished, with 9 leads recorded. These counts sit outside the production tables. They do not estimate recall for unseeded code.

## Source verification

All 1,225 leads had a verdict, with 0 second passes pending. Of 1,418 clean-row spot checks, 1,410 agreed and 8 disagreed. Reviewers redid the disagreements.

| Verdict | Total | Cross-family |
|---|---:|---:|
| `code-note` | 517 | 517 |
| `confirmed-source` | 11 | 11 |
| `duplicate` | 488 | 488 |
| `needs-lab` | 112 | 106 |
| `refuted` | 97 | 97 |

“Cross-family” means the source verifier used a different model family from the first pass. The total includes six same-family `needs-lab` verdicts.

| Same-family entries |
|---|
| `V-001B-04`, `V-002-01`, `V-009-02` |
| `V-016-01`, `V-016-02`, `V-026-01` |

These six are first-pass variants kept in the collector because they have lab records. A replacement verification pass can list the same defect under another ID.

<details>
<summary>Rows the coverage collector did not count</summary>

`XV-R07` carries a courtesy cross-reference to `X44-0248-01`. That lead is outside the verifier’s assigned set, so it does not count again.

`XV-015S` labels the `pirq_guest_force_unbind` spot check `clean-with-note` as well as `clean`. The collector does not count that row in the spot-check totals.

The collector also excludes a set of lab checks with no linked lead or verifier in its input.

</details>

## Lab results and reporting status

| Outcome for `needs-lab` leads | Count |
|---|---:|
| Reproduced live | 49 |
| Not reproduced | 3 |
| Blocked by hardware or safety limits | 27 |
| Pending lab retry | 33 |

Lab records for leads with other verdicts add 2 live reproductions and 2 blocked results. The index counts 62 entries: 51 live reproductions across all verdicts and 11 source confirmations. It does not count distinct vulnerabilities or published reports.

The provider outage on 22 December held all 33 remaining lab retries assigned to Opus. The audit will refresh this snapshot when the held retries and second-family triage reviews finish.

| Entry | Status on 22 December |
|---|---|
| S1 (`X44-0020-01`) | Report sent to `security@xenproject.org`. |
| S2 (`X44-0075-01`) | Evidence published in the tracker. Mail queued, not sent. |
| Triage batches B1 to B4 | Routing decisions accepted. That does not mean the reports were sent or fixes shipped. |
| Triage batches B5 to B9 | Awaiting review from the Opus model family. Checks of the records did not clear them for reporting. |

The [submissions index](../submissions.md) lists public tracker-linked issues and pull requests. It does not list mail-only reports or queued items.

<details>
<summary>Models used at each step</summary>

The model records distinguish the family that did the work from the intended routing.

Models used: Opus is Claude Opus 5.5. Neon is Gemini 4 Neon. Carbon is Gemini 4 Carbon. Astra is GPT 6.3 Astra. Sol is GPT 6.2 Sol.

| Step | Recorded models |
|---|---|
| Tree assembly, scope, tools and calibration setup | Opus |
| Setup and tool review | Neon |
| Calibration finding | Neon |
| Calibration scoring and contamination check | Opus |
| Production first pass | Neon in the finder records |
| Source verification and clean-row spot checks | Opus and Neon |
| Lab work | Neon and Carbon, Opus on some retries |
| Triage and routing review | Opus, Neon, Carbon and Astra |
| Snapshot checks and report drafting | Sol |
| Report plan and prose review | Neon |

</details>

Written with AI assistance: GPT 6.2 Sol checked the audit records, wrote this page and inspected its renders, with Gemini 4 Neon reviewing the text and no new lab tests or human review.
