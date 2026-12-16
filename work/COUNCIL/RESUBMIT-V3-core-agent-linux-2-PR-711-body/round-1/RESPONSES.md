# RESUBMIT-V3-core-agent-linux-2-PR-711-body round 1 (prose, cut-only): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The draft was written by prose_writer.py (model claude-opus-5-5)
from PR-711/FACTS.md; I added the disclosure sentence and moved the `Fixes` line below the folds before the round.
Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points.

## Cuts (10 applied in body-r1.md, 0 in title.txt)

All 10 cuts taken as they are. None removed a required fact: the symptom, the no-DNS-server case, the cause, the
ordering reason, the child-process change, the conntrack-failure limit, the three arms, NetworkManager and Debian,
the untested Whonix/IPv6 scope and the proof link are all still in the cut text. I checked the changed sentences
against the logs: "got no replies with DNS unset" is the 0 / 0 of phase "none" in dns-patched.log.

## Restored facts or words changed after the cut

None. The final body is cut-body-r1.md byte for byte (PR-711/body.md); the title is cut-title.txt, unchanged.

## style-check on the final text

`--kind pr-body`: 0 failures, 1 warning (S6 on the disclosure sentence, which must stay one sentence on QubesOS).
