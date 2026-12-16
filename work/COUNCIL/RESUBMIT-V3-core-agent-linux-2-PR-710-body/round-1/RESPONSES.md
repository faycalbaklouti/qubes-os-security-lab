# RESUBMIT-V3-core-agent-linux-2-PR-710-body round 1 (prose, cut-only): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The draft was written by prose_writer.py (model claude-opus-5-5)
from PR-710/FACTS.md; I moved the `Fixes` line below the folds and added the disclosure sentence before the round.
Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. The title doesn't change.

## Cuts (7 applied)

All 7 taken. None removed a required fact: the symptom, the cause, the three runtime changes, the test commit, the
three arms and the untested Debian scope are still in the text.

## Restored facts or words changed after the cut

- Deleted the sentence "If you prefer strict blocking, I'll drop that line." (an offer, which T4 rules out). The
  sentence before it, "The pre-nftables disabled rules did not accept established input.", stays and tells a
  maintainer where the behaviour differs from the old rules. No other change; PR-710/body.md is the cut text with
  that one sentence removed.

## Reader answers

None open.
