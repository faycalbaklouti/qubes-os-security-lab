# PERF-QUBESD-START-MORE-entrypoints-pr-body, prose round 1: answers

Critic: openai/gpt-6.3-astra (cut and reader), RESULT clean with 0 open reader points. Author: anthropic/claude-opus-5-5. Final
text: body.final.md, style-check 0 FAIL (one WARN, the one-sentence disclosure).

Cuts: all 16 taken, with these changes in the final text:
- The three sentences that broke the 20 reads down, which the reader skimmed, became one: "Most come from building the
  Admin API method lists at import and from get_entry_point_one(), which reads again for each name it hasn't seen." It
  keeps where the reads come from, which the next paragraph ("All readers share the cache") relies on.
- The cut deleted "I installed each package in the lab and checked normal use.", which left the next sentence without
  its condition. It now starts "With each package installed in the lab,".
- "Cache each entry point group per process" became "qubesd now caches each entry point group per process" (style-check
  T6; the imperative read like a commit subject). "At startup, qubesd reads" went back to "Each qubesd start reads"
  (style-check T1).
- The disclosure is in the comma form used on #1046: one sentence, same content.

Reader:
- 5, drivers seen only after a restart: the visible text states it as the behaviour change. Every package that adds an
  entry point also adds a qubesd extension, which already needs the restart (proof page). Duplicate and missing names:
  test_000_duplicate_entry_points and test_001_missing_entry_point pass with the change (the "3 passed" line of the unit
  fold). Real hardware: the R4.3 rows ran on bare metal.
- 6, the skimmed read breakdown: merged into one sentence, see above. The disclosure stays.
- 7, whole-daemon start and variation: the restart row with min-max is in the table and the spread of the round
  medians is stated. The restart requirement is not something a unit test can show; the "Untested" line says what
  wasn't run.
