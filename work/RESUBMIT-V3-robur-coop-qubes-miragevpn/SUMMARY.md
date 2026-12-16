# RESUBMIT-V3-robur-coop-qubes-miragevpn: summary

Lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5; all 286 assistant messages in out.jsonl, no refusal fallback). Fable 5.2 is constrained.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:13Z (no compaction since)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [robur-coop/qubes-miragevpn#25](https://github.com/robur-coop/qubes-miragevpn/pull/25) | rewrite (the old code is by Gemini; I wrote the same two lines again, so the tree is identical) | 2 -> 1 (fix and hash together: 602c9b12, tree 24db84bb) | 2 files, +3/-3 -> 2 files, +3/-3 | no unit tests in the repository; CI is the reproducible build plus the hash comparison; the tree equals the tested tree, so the earlier Docker builds (d984370d x2) and the bare-metal run (0/3 -> 3/3, regression same) apply | proof-for-publish/robur-coop__qubes-miragevpn__25-rework/ (addendum, links the original proof at tracker 64c342320) | JUDGE-QUEUE/items/RESUBMIT-V3-robur-coop-qubes-miragevpn-PR-25.json (pr-revision) |

## Council

- Round 1 (plan, GPT 6.3 Astra): blocking, 3 points. Accepted: one commit instead of two, a direct tree check, and commands plus the build check in the folds. Rejected with a reason: a new Podman build or live run (same source tree, pinned build; aws3 and aws4 unreachable).
- Round 2 (shape, GPT 6.3 Astra): ship for tree 24db84bbb48fc349623af4167d55e1b7b50f6aa4.
- Round 3 (cut-only prose, GPT 6.3 Astra): clean. 7 cuts in the body, none in the title, taken unchanged.

## Models per step

- Finding: Gemini 4 Carbon (attribution.json).
- Verification: Claude Opus 5.5 (L6-e2e-mirage, attribution.json); the tree check is mine (Claude Opus 5.5).
- Code: Claude Opus 5.5 (this lane); it replaces the Gemini 4 Carbon patch from L6b.
- Review: earlier Claude Opus 5.5 (MV); this lane's council GPT 6.3 Astra.
- Text: body by Claude Fable 5.1 (prose_writer), cut by GPT 6.3 Astra; facts, commit message, title and disclosure by Claude Opus 5.5.
- Kind judgement: [bug:mid] kept (the original judge is unknown); GPT 6.3 Astra agreed in round 1.

## Style-check WARNs answered

- commit-msg: "an unprefixed subject is a capitalized sentence". The repository's subjects are lowercase ("update hashsum", "add an exception catcher in the transmitter as well"), so the subject stays lowercase.
- Proof README: S6 long sentence on the disclosure line. It has to be one sentence.
- Body and shape: none.

## Open points for the judge

- The Testing and verification fold has six sentences plus the link line, one more than the three-to-five target. Round 3 was the last round.
- No new build of the final tree was run here (the tree is identical; the KVM hosts were unreachable).
- Issue #24 has its own held rework item (proof page model table missing). This PR's proof addendum gets its table from the models field.
