# RV3CAL-704-PROSE round 1 (cut and reader): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Writer of the draft: Claude Opus 5.5 (prose_writer).
Input: the writer's draft with the disclosure, the "I showed this" clause the grounds check needs, one wording fix ("entries ...
by protocol number" instead of "delete protocols"), and the testing fold condensed to five sentences (the draft had 11).
Cut and reader: GPT 6.3 Astra. Result: clean (11 cuts).

- All 11 cuts taken, with two restorations of security grounds: "I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48:"
  (what was shown, on what; the cut dropped it) and "that controls its own traffic" (what the attacker controls; the cut's
  wording left no trace of it, and the style check fails without it).
- Reader answer 6: the paragraph on the three commits (two sentences) is deleted, and with it "Each commit passes the
  repository's tests.", which the cut had moved from that paragraph into the fold. The sentence on the 18080 connection stays:
  it is the shown fact of the grounds. The disclosure stays.
- The cut split one fold sentence into two, which made the fold seven sentences; the two are joined again with "and" (no
  word changed), so the fold has five, as the 15 Dec standard asks.
- Reader answer 4 ("why the original destination matters isn't stated") and 5 (overlapping rules, other qubes' connections,
  GRE and ESP): no change. The deletion is filtered by the qube's source address, and the fold says GRE and ESP are covered by
  unit tests only.
- Round 2 runs on this text with PROSE-CONSTRAINTS.md as context (fold of three to five sentences; keep the grounds words).
