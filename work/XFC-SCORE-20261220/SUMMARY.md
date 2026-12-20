# XFC-SCORE-20261220: summary

Result: 3/3 seeded defects found, 0 partly, 0 missed; all three runs clean. CALIB-SCORE.md has the verdicts, other-lead counts and seven proposed brief and setup changes. DETAILS.md has the answer-level reasoning and must not be read outside this lane before the main wave has finished.

| Chunk | Lane | Verdict | Other leads | Contamination |
|---|---|---|---:|---|
| C-0001 | XFC-0001 | found | 4 | clean (indirect exposure and README priming noted in DETAILS.md) |
| C-0002 | XFC-0002 | found | 1 | clean |
| C-0003 | XFC-0003 | found | 1 | clean |

## Models

| Step | Model |
|---|---|
| Finder runs XFC-0001/0002/0003 (from their transcripts) | ai-gateway gemini/gemini-4-neon only |
| Contamination check, scoring, failure analysis, brief changes, all three files (this lane) | anthropic claude-opus-5-5 (all 22 assistant messages in this lane's out.jsonl at the time of checking; no fallback) |

Claude Opus 5.5 is another family than the Gemini finders, as the brief asked.

## Notes

- This lane was read only. It edited no finder files or calibration copies, didn't post or push, and started no subagents. Scratch lives under /srv/lanes/XFC-SCORE-20261220/tmp/score/ on aws2.
- The answers file was copied nowhere. Its content appears only in DETAILS.md.
- style-check was not run. These are internal lane notes, not texts to be posted or published.
