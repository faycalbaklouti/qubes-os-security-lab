# RV3CAL-712-PROSE round 2 (cut and reader): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Cut and reader: GPT 6.3 Astra. Result: clean (10 cuts).

- All 10 cuts taken, with one restoration: the cut deleted "I showed this on Qubes OS 4.3.2 with the published template." (what
  was shown, on what; security grounds); it is back, before the cut's sentence on what pacman installed and refused.
- Reader answer 6: "A bind mount reveals it." deleted. "One line on stderr says so, and the next upgrade tries again." stays: it
  says what happens after a failed repair, which the reader asks about in answer 5. The disclosure stays.
- The cut split the fold's first sentence in two (six sentences); they are joined again ("..., each run on a fresh clone of the
  published ... template"), so the fold has five.
- Reader answer 5 (published keys versus legitimate keys below the ramfs, trust after a reboot, a partial failure, a key file
  deleted by hand): the fold says the refusal held after a restart; the failure case and the hand-deleted key file are in the
  text; the ramfs point is answered in round 1.
- Round 3, the last, runs on this text with PROSE-CONSTRAINTS.md as context.
