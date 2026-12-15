# POSTJUDGE-20261215-1445-1

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, from PI_MODEL of this session). Skills loaded: qubes-description-quality, qubes-submission-council (plus the queue README step 3) 2026-12-15T14:50Z. Nothing was edited, posted or claimed; no subagents; council.py was not re-run (every round existed).

| Item | Decision | Reason | style-check |
|---|---|---|---|
| EXP-U36-01-FABLE-issue (new-issue, QubesOS/qubes-issues, [sec:low]) | post | The body is council round 7's text with only the two placeholders filled (checked by substitution and byte comparison). The two 404 links that held it at 14:33Z now resolve, and all 5 links return 200. The fold is the published log, so every number is on the linked page. No duplicate: our #11372 covers preloaded disposables. | issue: 0 FAIL, 1 WARN |
| EXP-U38-FABLE-BODY-qubes-manager-escape-rich-text-pr (new-pr, QubesOS/qubes-manager, [sec:mid]) | post | The body and title match text council round 6 (clean) byte for byte. Bundle f0808070 has tree d9ac6b06, which got "ship" in the shape round. Its parent is upstream main at the final read, and the branch isn't on the fork yet. Every stated result is on the proof page, and no issue or PR by anyone covers this bug. The other text for this PR stays in the held PATCH item. | pr-body: 0 FAIL, 1 WARN; commit-msg: 0/0; shape: 0 FAIL, 1 WARN |

## Warnings
- Both bodies: S6 long sentence on the `Models used:` line. That line has a fixed list format, so I left it as it is.
- EXP-U38 shape: 38 changed non-test code lines, over the 30-line guide. The reason is recorded in COUNCIL/EXP-U38-FABLE-PATCH/round-4/TREE.txt: seven call sites and one 12-line helper, half of it docstring.

## Steps and models (from transcripts on aws2 and on this host)
| Step | EXP-U36-01 issue | EXP-U38 PR |
|---|---|---|
| Finding | EXP-U36: Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon | EXP-U38: Claude Opus 5.5 (its 10 Gemini 4 Neon fallback turns all errored with no output) |
| Verification | EXP-U36-ver: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the live re-run in EXP-U36-01-FABLE: Fable 5.2 and Opus 5.5 | EXP-U38-ver: Gemini 4 Neon, Gemini 4 Carbon |
| Patch and tests | (PR item, not judged here) | EXP-U38-FABLE-PATCH: Claude Fable 5.2 only |
| Code review | n/a | patch council: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (round 4 shape: ship) |
| Text | EXP-U36-01-FABLE main run: Claude Opus 5.5 (attempts 1-6 mostly Fable 5.2) | EXP-U38-FABLE-BODY: Fable 5.2 (attempt 1), Fable 5.1 (attempt 2), Opus 5.5 (attempt 4, main run) |
| Text review | council: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (round 2's "Fable" critic actually ran as Opus; round 3's failed) | council: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon |
| Judge | Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane) |

No mail items were assigned. Style-check outputs: style-check-*.txt in this folder.
