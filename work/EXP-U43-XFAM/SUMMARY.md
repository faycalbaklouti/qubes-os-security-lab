# EXP-U43-XFAM: cross-family review of the qubes-mcp findings

All five findings from EXP-U43 are real, and none is a duplicate. Findings 01, 02 and 04 hold as security issues at low priority. Findings 03 and 05 stay `bug:low`. One sub-claim is downgraded: the anonymity-gate half of finding 01. Finding 01 also drops from `sec:mid` to `sec:low`, because in the project's own README setup the hub already has an open qube on the lead's router. The three queued issue texts need the corrections listed at the end of VERDICTS.md before a judge posts them. The verdict line per finding is the table at the top of VERDICTS.md.

Target: alex-schose/qubes-mcp v1.2.0, `9bf3b7df5118df678fe6c02333120580f17542f5`, still upstream `main` on 14 Dec 2026.

## Which model did which part

| Lane | Model, as measured from transcripts | What it did |
|---|---|---|
| EXP-U43 (finder) | 77% Google Gemini 4 Neon, 23% Anthropic Claude Fable 5.2 | Setup and harness analysis on Fable 5.2. After a refusal fallback, Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) did the final source review, findings 04 and 05, every patch, the live bare-metal runs and the write-up. |
| EXP-U43-ver (verifier) | 100% Google Gemini 4 Neon | Re-ran all five findings live on a second bare-metal host, widened finding 04 (the hub's `GetDate` and every `Notifications` probe), showed the finder's finding-04 patch was incomplete, and queued three `new-issue` items. |
| EXP-U43-XFAM (this lane) | 100% Anthropic Claude Opus 5.5 (`anthropic/claude-opus-5-5`; 32 assistant messages in the session file, 95 assistant entries in `out.jsonl`, no refusal, no fallback) | This review: read both lanes' evidence, the qubes-mcp code and design documents at 9bf3b7d, the shipped Qubes 4.3.2 policy (read-only on the bare-metal host) and the shipped qubes-desktop-linux-common source. It also searched GitHub anonymously, then wrote VERDICTS.md and this file. |

The verdicts come from a model family that the verifier didn't use. The finder's Anthropic share was its early setup, before the findings and patches came from Gemini.

## What this lane did not do

It wrote no code or patch, booted no lab and ran no live test; the existing bare-metal logs settle every verdict (VERDICTS.md, "Reruns"). It changed no JUDGE-QUEUE item: the corrections are written down for the judge instead. It posted nothing, pushed nothing and started no subagent.

## Files

`VERDICTS.md`: the count line, one row per finding, the four security grounds for each, the verifier-downgrade check, the duplicate search, where each security finding goes and whether a tested fix exists, and the changes the judge must make to the three queued items.
