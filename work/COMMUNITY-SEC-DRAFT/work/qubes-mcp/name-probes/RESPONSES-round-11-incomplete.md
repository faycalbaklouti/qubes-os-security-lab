# Responses to the incomplete round 11: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Answered by Claude Fable 5.2 on 15 Dec 2026 (the session returned to it; the reviewed text is the Claude Opus 5.5 revision of 14 Dec, 22:02 UTC, kept as `issue-round-11-incomplete.md`). Result: incomplete (1 valid critique, 0 blocking points). anthropic/claude-fable-5-2: ready. GPT 6.3 Astra and Gemini 4 Carbon returned empty answers and Gemini 4 Neon only a progress note, in the provider outage of 14 Dec at about 22:13 UTC (`INCOMPLETE.md` in the round folder). The round doesn't count and is run again as round 11.

The reviewed text also predates one mechanical change: every line link into a Markdown file now carries `?plain=1` (four links in the issue, ten on the proof page), so that GitHub opens the cited lines.

## anthropic/claude-fable-5-2 (non-blocking)

The six changes of round 10 introduced no error. No change for that part.

1. W7, "With those rules, four of the 13 tests": the antecedent is two paragraphs back since the new paragraph break. Fixed with your wording: "With the prototype rules, four of the 13 tests in `tests/test_policy.py` fail."
2. W7, second fold, "The proof page links that run." Fixed with your wording: "The proof page links the trace of that reinstall."
3. Optional: "The prototype refuses the date service to callers tagged `anon-vm`" reads like a new refusal, though Qubes already refuses it (line 34 of `90-default.policy`). Fixed with your wording, since the round is run again anyway: "To keep the date service refused to callers tagged `anon-vm`, as Qubes refuses it, the prototype needs a rule whose source is `@tag:anon-vm`."
4. The proof page still said "hit" and "miss". Fixed with your wordings: the heading is "What a refused call and a missing name cost", and the two list items read "So each refused call should raise that notice in dom0." and "A call for a missing name is an allow that runs in dom0, so it should raise neither a notice nor a dialog."
5. Posting step. As POSTING.md items 1 and 7.

Choice (both options, no recommendation, one question per service): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
