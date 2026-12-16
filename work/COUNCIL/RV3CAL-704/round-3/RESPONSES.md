# RV3CAL-704 round 3 (shape, tree d043d638f57ea4a906011df39d0ece921630d469): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Critic: GPT 6.3 Astra (another family than the code's
author). Result: clean, ship. `git diff --shortstat` against main before and after: 2 files changed, 120 insertions(+),
26 deletions(-). Tree unchanged.

- Smallest fix, ownership (`is_blocked()`, `conntrack_get_connections()`, `conntrack_drop()`, one caller): agreed.
- Helpers and fixtures searched; `prepare_rules()` defines the nft side; the tests reuse `TestNftablesWorker` and the
  `BytesIO` subprocess pattern: agreed.
- Deletions: none; the three tests stay (18080 and 3000 catch the two string-order failures; the portless and IPv6 cases
  tell allowed flows from blocked ones): agreed.
- Scope: no change to operators, rule order, defaults or nft output; DNS compares with the string '53'; existing tests gain
  only the fourth tuple field: agreed.
- Evidence: the 38-test and three-commit results are the current ones; PLAN.md's older figures are superseded by
  DECISION.md and FACTS.md. The installed-system proof is in the proof folder (see round 2, point 1).
