# RESUBMIT-V3-ISSUES-other-1 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (qubes-code-quality not needed: no code changes) 2026-12-16T01:52Z
writer model: anthropic/claude-opus-5-5 (PI_MODEL; family.note: Fable unavailable at start)

## Writer runs (16 Dec)
- prose_writer.py timed out at 1800 s for all five items, twice (high, then medium thinking). The debug run showed the writer session finishing in about 20 s and reaching agent_idle, but omo didn't exit. Used work/run-one.sh (same command and environment, stops omo after agent_idle, same text extraction).
- heads#2280: Opus declined twice (cyber policy); gateway Opus and Fable 5.1 returned 404. Held, see ISSUE-heads-2280/STOPPED.md.
- Council: two prose rounds per item, all clean; RESPONSES.md in each round folder (copied to R/COUNCIL/<item>/round-N/).
