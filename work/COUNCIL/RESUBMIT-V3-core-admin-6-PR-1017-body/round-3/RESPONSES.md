# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1017-body round 3 (prose, cut-only)

Author: Claude Opus 5.5 (the text after round 2; only the proof link went back to PROOF_URL so the publisher links the new proof commit). Cutter and reader: GPT 6.3 Astra. Context: the revised proof README (section "Which branches have the bug"). Title: no cut.

Cuts: all 4 taken, with one restoration:
- Cut 1 replaced "This was shown on a main build in a Qubes OS 4.3.2 dom0: the policy refused" with "On a build of main, the policy refused". Restored the original words: where the bypass was shown is a required security ground of a [sec:*] PR (D4.1), and style-check FAILs security-grounds ("missing: what was shown") without them, as in round 2. This is the only difference from cut-body.md (plus a trailing newline).
style-check --kind pr-body on the final body: 0 failures, 0 warnings.

Reader points: no open points. Answer 7 (which build ran on 4.3.2, same policy before and after) is in the fold ("qubes-core-dom0 from main d6f47cb4", three runs under one policy) and on the proof page.
