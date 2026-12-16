# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1017-body round 2 (prose, cut-only)

Author: Claude Opus 5.5 (prose_writer.py text after round 1). Cutter and reader: GPT 6.3 Astra. Title: no cut.

Cuts: all 4 taken, with one restoration:
- Restored "This was shown on a main build in a Qubes OS 4.3.2 dom0:" before "the policy refused". The cut removed what was shown and where, a required security ground of a [sec:*] PR (D4.1; style-check FAIL security-grounds without it). This is the only difference from cut-body.md (and a trailing newline).
style-check on the final body: 0 failures, 0 warnings.

Reader points (no open points):
5. Both valid forms still work and unknown options with +deferred are refused: the fold says other lookups worked the same and "two similar arguments" (one of them "+test-secret+deferred+x") ended with ProtocolError; the proof page lists every argument. Which revision was installed: the fold says main d6f47cb4, and the proof page gives the installed file's hash, which matches the fix commit.
7. The decisive-lines fold shows the refusal, the read before the fix and the rejection after.
