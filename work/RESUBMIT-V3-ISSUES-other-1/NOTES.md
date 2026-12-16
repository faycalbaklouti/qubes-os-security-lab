# RESUBMIT-V3-ISSUES-other-1 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (qubes-code-quality not needed: no code changes) 2026-12-16T01:52Z
writer model: anthropic/claude-opus-5-5 (PI_MODEL; family.note: Fable unavailable at start)

## Writer runs (16 Dec)
- prose_writer.py timed out at 1800 s for all five items, twice (high, then medium thinking). The debug run showed the writer session finishing in about 20 s and reaching agent_idle, but omo didn't exit. Used work/run-one.sh (same command and environment, stops omo after agent_idle, same text extraction).
- heads#2280: Opus declined twice (cyber policy); gateway Opus and Fable 5.1 returned 404. Held, see ISSUE-heads-2280/STOPPED.md.
- Council: two prose rounds per item, all clean; RESPONSES.md in each round folder (copied to R/COUNCIL/<item>/round-N/).

## Hold fixes (16 Dec ~04:50-05:15Z, new session on claude-opus-5-5)
- This session didn't re-read the skill files. It used their tools on every text: style-check (qubes-description-quality) and council.py (qubes-submission-council). The rules came from the brief and the earlier session's notes.
- prose_writer.py now stops at agent_idle (no timeout this time).
