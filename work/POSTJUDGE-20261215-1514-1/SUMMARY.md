# POSTJUDGE-20261215-1514-1: summary

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from this session's PI_MODEL). skills loaded: qubes-code-quality (C8 and references/repos/qubes-core-admin.md), qubes-description-quality (style-check) 2026-12-15T15:29:45Z. Nothing was posted, pushed, mailed or signed by this lane.

| Item | Decision | Reason | Style checks |
|---|---|---|---|
| EXP-U36-01-FABLE-pr (new-pr, QubesOS/qubes-core-admin, "Set active_template before template changes [sec:low]") | post | Body and title equal council round 7's clean artifacts with only the proof permalinks and issue number 11418 filled in. The bundle head 46b326be has the shape-reviewed tree 38f107f4 on fb2b66d8, which is still upstream main's tip. All 16 links return 200 and every folded result line is in the published logs. No duplicate, and the issue thread is quiet. | pr-body (and --sec): 0 FAIL, 1 WARN; commit-msg: 0 FAIL, 0 WARN; shape: 0 FAIL, 1 WARN |

Verdict: `JUDGE-QUEUE/verdicts/EXP-U36-01-FABLE-pr.json`. Approved bytes: pr.md sha256 62b1d765c80df041f2d4acfd40cd2763e716f8d34a978cbbc8ccd037d719eddc, pr-title.txt 299ba4b688e6d589ecdb3f97e5ef69b5f46287b3edd70190bf30a1a4e521dc60, fix.bundle 6d42e3502bf538108297da5cac08f19246e5fa742b62c06890a1f0cdb20d11fa, head 46b326bed444de5008f0aaad2fc383fb8f2c3b33, tree 38f107f496626a5c92541174a4bcc3f8f54e8b49, branch fix/active-template-pre-set (not yet on the fork), base main. The commit is unsigned, and the posting judge signs it as C5.4 says.

## Answers to the warnings

- S6 long sentence on the `Models used:` line: the disclosure rule asks for one plain line, so it stays as it is.
- Shape size, 31 changed non-test lines: 17 are code (a 6-line helper, a 7-line handler, a 3-line call and one changed condition), and the rest are docstring and blank lines. All three shape critics in round 5 kept them.

## Steps and models (from the transcripts on aws2; lanes4 has none of these lanes)

| Step | Model(s) |
|---|---|
| Finding (EXP-U36) | Claude Fable 5.2 (348 messages), Gemini 4 Neon (102), Gemini 4 Carbon (153). Gemini wrote internal notes and a patch spec only |
| Verification (EXP-U36-ver) | GPT 6.3 Astra (168), Gemini 4 Neon (141), Gemini 4 Carbon (39) |
| Live stock/patched/reverted run | Claude Fable 5.2 (attempt 6), then Claude Opus 5.5 (repeat of section G, teardown) |
| Patch and tests | Claude Fable 5.2 (every edit to appvm.py, dispvm.py and the test) |
| Commit message revision, PR text, proof README | Claude Opus 5.5 |
| Council | round 5 shape: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (ship); round 7 prose: GPT 6.3 Astra, Gemini 4 Neon (ready), Carbon timed out |
| This judgement | Claude Opus 5.5 |

## Files

- `style-check-pr-body.txt`, `style-check-pr-body-sec.txt`, `style-check-commit-msg.txt`, `style-check-shape.txt`: the checker output on the approved bytes.
- `verdict.json`: a copy of the verdict.
