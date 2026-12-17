# POSTJUDGE-20261217-2243-1

Judge: anthropic/claude-opus-5-5 (every assistant message of this session). Checked at 2026-12-17T22:49:04Z.

| Item | Decision | Reason | Style-check |
|---|---|---|---|
| EXP-U48-01-FABLE (new-pr, fwupd/fwupd, "qubes: Require a PKCS#7 signature on downloaded metadata [sec:low]") | post | Hold fix 1 corrected the model disclosure on the PR and the proof page, and the transcripts confirm it. Code, tree, council, proof and style checks pass on body sha256 d5bdac7e, head b28e27ba2, tree 86a283b0. | pr-body 0 FAIL / 1 WARN; commit-msg 0/0 and 0/0; shape 0 FAIL / 1 WARN |

WARN answers:
- pr-body S6 long_sentence (line 106): this is the one-sentence `Written with AI assistance:` disclosure, and the rule requires one sentence.
- shape size (65 non-test lines): PLAN.md weighs the smaller options (libjcat introspection, calling refresh first) and gives the reasons for rejecting them. The chosen change mirrors the downstream Qubes patch 0011 method, and the shape review (GPT 6.3 Astra) said ship.

Note for the record: the harness trace fold shortens 04-harness.txt line 31 by dropping `sha256=c4b7c9ae6ed0d215`; the result it shows is unchanged and visible on the page.

Style-check outputs: style/pr-body.txt, style/commit-msg-fix.txt, style/commit-msg-tests.txt, style/shape.txt.

## Steps and models (from transcripts)

| Step | Model | Evidence |
|---|---|---|
| First finding | earlier audit run (EXP-U3, 12 Dec), model not recorded | item models record, earlier hold |
| Test preparation | Gemini 4 Neon, Gemini 4 Carbon | EXP-U48 attempt-1: 87 Neon, 39 Carbon turns |
| Live reproduction | Claude Opus 5.5 | EXP-U48 final: 624 + 183 Opus turns (69 Neon) |
| Errored turns, no output | Kimi K3.1 (39), Fable 5.2 (3), Fable 5.1 (93 in SG-EXP-U48-01 attempt-1) | every one has stopReason error and no content |
| Verification | Gemini 4 Neon | EXP-U48-ver: 54/54 turns |
| Plan, patch, tests, PR text, proof README, hold fix | Claude Opus 5.5 | SG-EXP-U48-01 attempt-2 372/372 and final 114/114 turns |
| Patch, shape and text reviews | GPT 6.3 Astra | council records (actual model recorded) |
| This judgement | Claude Opus 5.5 | this lane's out.jsonl |

No mail items were in this batch. No council round was re-run.
