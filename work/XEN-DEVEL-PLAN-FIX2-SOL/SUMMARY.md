# Xen reporting plan, 22 December 2026

All nine REV2 corrections are in PLAN.tsv and REPORTS.md. CHANGES.md maps each correction to its rows and records the source checks. Nothing was posted, mailed, pushed or queued. No repository changed.

## Dispatch state at 12:02 UTC

| Record | Verified state |
|---|---|
| S1 | The queue receipt `done/XEN-X0020-mail.md` records the send at 2026-12-21T17:16:11Z to security@xenproject.org with no Cc. Message-ID `<email>`. No resend. |
| S1 tracking | The existing `sec:mid` assignment remains with `XEN-QI-W-X0020`. Its 22 Dec STATUS says paused. No filed issue or judge item was found. |
| S2 | Proof README exists at 0bb63c2fc19ff3d7c2d7244fe0fa2c0dc73562ee. The queue contains `items/XEN-X0075-mail.json` without a done receipt. No Qubes ticket for this DoS-only crash. |
| S3 through S8 | Six remaining records. S3, S4 and S8 retain verification gates. S5 is source-only. S6 and S7 have harness evidence, not live proof. |
| Qubes issues | The 11:16:54 UTC snapshot lists #11325, #11431, #11435 and #11437 as open. #11403 concerns the Qubes QEMU patch. The six closures are in the action log and corresponding done records. |
| Public route | 19 new topics, three follow-ups and five rows needing no new mail. The plan does not lift the pause on non-security submissions. |

The tracker copy of `ops/completion-2026-12-12/ACTIONS.md` ends at 14:23 UTC on 21 Dec. Lines 1114 to 1119 confirm the six closures. Neither that copy nor the resubmission log contains the later S1 send. The dated done receipt, not the earlier verdict, establishes delivery to the outgoing mail system.

## Verification

- The TSV retains all 85 IDs in order. Two explicit address columns follow the original 15 fields. A dash denotes no planned mail. N9's author copy is separate from the generated Cc in both records.
- Python checked the files on disk. No requested stale phrase remains. All 11 security rows match eight report sections. The 12 security commit subjects match Git. The S1 and S2 proof links resolve to tracker blobs.
- For all 22 public sections, Python extracted each full path from Code and ran `scripts/get_maintainer.pl --no-git` with one `-f` per path. It compared the list address to To and the remaining names and addresses to Cc, including duplicates. All 93 entries matched across 32 path references to 27 distinct files. The N9 extra address matched the Git author.
- Git resolved 53 Xen references and checked containment against the seven pinned heads in REPORTS.md. The source checks included all three S6 functions on each head. No new runtime or guest tests ran.
- The remote report copy had masked addresses and Message-IDs. The previous local original matched it after the same masking. The previous local and remote plans matched byte for byte. The original review supplied the two item 23 identifiers. This was a record correction, not a fresh archive search or a new submission.

## Internal style checks

The public issue checker is not a TSV validator. It flagged the missing prose trailer, internal source IDs and dated proof paths in PLAN.tsv. REPORTS.md had no warnings. Its four flags all refer to the existing public proof directory dated 12 Dec. The plan retains these exact links for verification. These records are not ready-to-send text.

| TSV warning | Disposition |
|---|---|
| S6 semicolons (205), S11 semicolons (22) | These separate independent facts and file references within a field. |
| S6 sentence length (74) | The checker reads tab-separated columns as a sentence. Splitting records across lines would break the TSV. |
| S11 parentheses (74) | These preserve identifiers, function notation and scope qualifiers in the original fields. |
| W12 possessives (7) | These distinguish ownership across domains and appear together when the checker joins columns. |
| W11 identifier density (7) | The raw row needs the source, commit and recipient identifiers for verification. |

No submission was prepared. Any later mail needs its own writer, checks and review.

## Provenance

The transcripts showed one model per step with no fallback. No subagents ran. This lane did not write fix code, public prose or a patch. The model list stays here because this internal record supplies the provenance for later writers.

skills loaded: clear-human-communication, qubes-code-quality with references/repos/xen.md, qubes-description-quality 2026-12-22T11:53:58Z. Git guidance loaded at 11:55 UTC.

Models used: Claude Opus 5.5 for the previous revision. Gemini 4 Neon for REV2. GPT-6.3 Astra for input comparison, history and branch checks, recipients, queue verification, internal records and self-checks.

Written with AI assistance: GPT-6.3 Astra revised and checked the internal records without a manual test.
