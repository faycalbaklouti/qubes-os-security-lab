# Qubes OS per-file audit: 23 December 2026

The audit completed its first pass over all 171 cross-boundary chunks in scope across 14 Qubes OS repositories on the R4.4 development branches. The R4.3 delta and supporting R4.4 reviews are still open.

Harnesses reproduced all 36 batch entries, including 29 net-new entries. These source-bound results do not confirm security impact. Independent source review and live testing are pending.

## Scope and method

The audit covers parts of the trusted computing base, including the GUI, qrexec, QubesDB, device proxies and core administration. Each chunk groups source functions and script blocks for first-pass review.

| Tree | Scope |
|---|---|
| `r44` | `main` at pinned commits in 14 repositories |
| `r43` | `release4.3` at pinned commits in 11 of those repositories |

The R4.3 pass covers material differences from the newer tree, not a second full review. The revision manifest has no `release4.3` pin for the input proxy or either Split GPG repository. The chunk counts exclude tests, fuzzers, docs, packaging, CI and build-time generators.

An independent review accepted the setup but did not assess the production leads.

## Coverage by tree and class

| Tree and class | Pinned | 23 Dec. |
|---|---:|---:|
| R4.4 cross-boundary (`G`) | 171/171 | 171/171 |
| R4.3 differences (`R43D`) | 46/99 | 67/99 |
| R4.4 supporting (`S`) | 0/38 | 0/38 |
| Total | 217/308 | 238/308 |

The coverage check found every in-scope function or script block in exactly one chunk. This check verifies the index, not whether the review found every defect.

<details>
<summary>File and entry counts</summary>

| Class | Files in scope | Entries in scope |
|---|---:|---:|
| `G` | 348 | 3,109 |
| `R43D` | 109 | 2,160 |
| `S` | 89 | 314 |

The snapshot at `fa1cfe60d96e` covers 3,916 of 5,583 entries, including 807 from R4.3. The later tally covers 4,661 entries, including 1,552 from R4.3.

</details>

### Calibration

The blind pilot detected two of three known defects, QSB-089 and QSB-124. It flagged code in the QSB-056 case but missed the bulletin's diagnosis. The audit revised the review instructions before the production pass. This small pilot does not estimate recall on new code.

## Source verification

The pinned snapshot records 457 leads: 364 from the R4.4 cross-boundary pass and 93 from the R4.3 delta. The later tally records 514 leads: 364 from R4.4 and 150 from R4.3. Those totals count candidate reports, not distinct defects.

Source verification by a second model family is pending. Neither the setup review nor harness testing substitutes for it.

## Harness results and reporting status

Each batch reproduced all 12 entries in its harnesses. The batches refuted none.

| Batch | Net-new | Duplicate |
|---|---:|---:|
| First | 10 | 2 |
| Second | 11 | 1 |
| Third | 8 | 4 |
| Total | 29 | 7 |

Some entries group related leads. The seven duplicate entries cover work already tracked or submitted.

The C sanitizer, Python and shell harnesses ran outside a live Qubes OS system. They do not establish reachability across a trust boundary or confirm that the behavior affects both releases.

Live tests on Qubes OS 4.3.2 and R4.4 are pending. The [submissions index](../submissions.md) lists reports and fixes that already went upstream.

<details>
<summary>Models used at each step</summary>

| Step | Model |
|---|---|
| Audit setup | Gemini 4 Neon |
| Setup review | GPT 6.3 Astra |
| Calibration and first-pass review | Gemini 4 Neon (Gemini 4 Carbon fallback on one chunk) |
| Harness testing | Gemini 4 Neon |
| Second-family source review | Pending |
| Coverage page and render checks | GPT 6.2 Sol |
| Prose and visual review | Gemini 4 Neon (final review pending) |

</details>

Written with AI assistance: GPT 6.2 Sol checked the audit records, wrote this page and inspected its renders, with no new Qubes OS tests or human review.
