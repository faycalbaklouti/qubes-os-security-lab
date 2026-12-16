## Model record (from the transcripts and council records)

This lane's transcripts on aws2 (`attempt-1/out.jsonl`, the run that ended at 02:30 UTC on provider errors, and the resumed session of 02:37 UTC, `PI_MODEL=claude-opus-5-5`): every assistant message is `claude-opus-5-5`; no refusal fallback answered. The writer gate fell back from Fable 5.2 at 00:40 and 02:37 UTC (`family.note`).

### QubesOS/qubes-core-agent-windows#20

| Step | Model | Record |
|---|---|---|
| Finding (qubes-issues#11363) | not recorded (AI audit) | RESUBMIT-ATTRIB lists no finding model |
| Patch (tree `8e31a0db`) | Claude Opus 5.5 | first written by lane RESUBMIT-CODE-core-agent-windows, 15 Dec (its council records name `anthropic/claude-opus-5-5` as author; no readable transcript); written again in this lane's session of 16 Dec 06:2x UTC (`PI_MODEL=claude-opus-5-5`, edit tool on `main` in `work/pr20-v3`), commit `ab69bc76`, same tree; replaces the posted commit by Gemini 4 Carbon |
| Commit message (reworded) | Claude Opus 5.5 | this lane |
| Build and live tests (stock, this commit, stock again) | Claude Opus 5.5 | lane RESUBMIT-CODE-core-agent-windows, 15 Dec |
| Reviews | GPT 6.3 Astra (shape, this lane); GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (rounds 1 to 4 of the earlier council) | COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20, COUNCIL/RESUBMIT-CODE-core-agent-windows-20 |
| Fact sheet, proof README edits, push notes | Claude Opus 5.5 | this lane |
| PR body | Claude Opus 5.5 (prose_writer.py, fourth draft, `claude-opus-5-5`), cut and reader test by GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20-body/round-2 |

### QubesOS/qubes-core-agent-windows#21

| Step | Model | Record |
|---|---|---|
| Plan, decision, fact sheet | Claude Opus 5.5 | this lane |
| Plan critique | GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-core-agent-windows-PR-21/round-1 |
| Prototype and its UAC run cited in the comment | Claude Opus 5.5 | lane RESUBMIT-CODE-core-agent-windows (run 3, 15 Dec 16:08 UTC) |
| Comment | Claude Opus 5.5 (prose_writer.py), cut and reader test by GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-core-agent-windows-PR-21/round-2 |

### QubesOS/qubes-core-agent-windows#19

| Step | Model | Record |
|---|---|---|
| Finding (qubes-issues#11362) | not recorded (AI audit) | RESUBMIT-ATTRIB: finding by unknown |
| Verification | Claude Opus 5.5 | RESUBMIT-ATTRIB |
| Patch (tree `3c528710`) | Claude Opus 5.5 (this lane; `ReadClientString()` from the Claude Opus 5.5 audit lane of 4 Dec) | replaces the posted commit, partly written by Gemini 4 Carbon (`prov19/`) |
| Identification-level test client, build, five live arms | Claude Opus 5.5 | this lane, 16 Dec |
| Reviews | GPT 6.3 Astra (round 1 plan, round 2 patch, round 3 shape: `ship`) | COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19 |
| Decision, fact sheet, push notes, proof README | Claude Opus 5.5 | this lane |
| PR body | Claude Opus 5.5 (prose_writer.py, second draft, `claude-opus-5-5`), cut and reader test by GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19-body/round-1 |
