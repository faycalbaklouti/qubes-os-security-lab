# Responses, council RESUBMIT-V3-core-admin-PR-1015-prose round 1 (prose, cut-only)

Written by Claude Opus 5.5, 2026-12-16. Result: clean (the cut and the reader test). The text still does not go out: `style-check --kind pr-body` on the draft FAILs `security-grounds` ("missing: what they control"), because its lead says what the attacker can reach, not what it controls, and a cut-only round cannot add words. The draft also wrote a bare "#11372", which GitHub would resolve inside qubes-core-admin, and one sentence read as if the change itself discards disposables that are still starting.

All three come from the fact sheet, so the author fixed FACTS.md (the lead must say the attacker controls what runs in the disposable; references written with their repository; the refresh fact phrased as the reason the change avoids that path) and had prose_writer.py write the text again. Round 2 runs on that new draft.
