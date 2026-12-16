# RESPONSES: council RESUBMIT-V3-core-admin-PR-1000-rules-shape, round 1 (shape)

Author of the code: Claude Opus 5.5 (this lane; one-line change on Claude Fable 5.2's fix commit of 14 Dec).
Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra). Verdict: ship, BLOCKING: none.
Tree reviewed: 4a031e1883fe1fc82abddb701e2534179a0dd2a3 (head 9c1a42fd).

- Smallest fix, diff does only that: agreed, nothing to change.
- Owner of the state, keep filtering and expiry in Firewall.save(): agreed; this is the reason the guard is not moved into save() (FACTS-save.md).
- Existing clone, loader and fixture reused: agreed, nothing to change.
- The test checks persistence, not the guard: agreed, that is intended (it reloads from disk and checks the template's rule).
- .rules keeps the equality semantics, default rules need no file: agreed, nothing to change.
