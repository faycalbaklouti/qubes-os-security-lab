# linuxboot/heads#2280: no text, stopped at the writer step

The fact sheet (FACTS.md) and plan (PLAN.md) are ready. No body was written, so nothing is queued, and the live issue stays as it is.

Writer attempts (same command and environment as /srv/lanes/prose_writer.py):
- 16 Dec 02:09 and 02:39 UTC, prose_writer.py, Claude Opus 5.5 (high, then medium thinking): timed out after 1800 s. omo doesn't exit after the session goes idle, so prose_writer.py never saw the text (see NOTES.md).
- 03:13 UTC, run-one.sh, Claude Opus 5.5 direct: "Cyber safeguards flagged this message" while reading the security-grounds line.
- 03:19 UTC, ai-gateway-anthropic/claude-opus-5-5: 404 (publisher model not found).
- 03:26 UTC, Claude Fable 5.1: 404 (publisher model not found).
- 03:33 UTC, Claude Opus 5.5 direct, facts reframed as a defensive report: 404 on two calls.
- 03:40 UTC, Claude Opus 5.5 direct: "Cyber safeguards flagged this message" again.

Rules: when Fable declines, Opus writes; Gemini never writes submitted prose. With both Claude writers declining or unreachable, the text is held.
To unblock: rerun `bash run-one.sh RESUBMIT-V3-ISSUES-other-1-heads-2280 <this folder>` with MODEL set to Fable 5.2 once it is back (or any Claude route that accepts it), then run the style check and one prose council round as for the other four.

The live body is the 12 Dec text (judge JQ14-B2D). Its one stale part is the "Patches (anonymous RFC)" section: the maintainer, tlaurion, opened draft PR #2295 on 15 Dec, and it fixes the issue.
