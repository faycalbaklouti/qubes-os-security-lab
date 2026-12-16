# Responses, round 1 (plan), PR 548

BLOCKING
1. Cost of the filter. Accepted: main() sets app.cache_enabled = True (qvm_device.py:771) and DeviceCollection caches assignments, so the filter iterates the selected qubes' cached assignments again; no new Admin API call.
2. Rows vs assignments. Accepted: the text says the listing keeps the rows of devices assigned to or provided by a selected qube; a kept row still shows all its frontends (test_001 expects that). Title and commit subject stay "list only the selected qubes' assignments", which the commit body now qualifies.
3. Folds. Accepted.

NON-BLOCKING
- Filter inside _load_devices(). Rejected: it changes the loader the actual-device listing shares and needs the selection passed through _load_lines(); the critic's own fallback is the posted filter. Kept.
- Redundant comment. Accepted: removed; the existing comment above already says why all qubes are queried.
- test_001 and test_005 with test_007. Accepted: run in the same unit arms.
- Live proof. The code change is a removed comment only; the 4.3.36-backport live run stays valid and is named as such, with its USB and passthrough limits.
- Commit body tense and no revision metadata. Accepted.
- Separate commits, no trailer, Fixes last, [bug:low]. Accepted.
