# Responses, council RESUBMIT-V3-core-admin-PR-1036-shape round 1 (shape, tree dbab1ff6)

Written by Claude Opus 5.5, 2026-12-16. Result: blocking, one valid critique (GPT 6.3 Astra, shrink, 1 blocking point). `git diff --shortstat` against e4f81ba1 before this round: 2 files, 42 insertions.

Triage (C3.8): the blocking point goes back to step 2 of the brief (planned again, see below); (b), (c), (d): none.

- BLOCKING, `qubes/api/internal.py:410-414`: the new loop repeats the `AdminVM` and `LocalVM` filters of the resume loop; the resume loop creates tasks that run only at the `await` after it, so the saves can move into that loop before the `previously_paused` check. **Not dismissed.** The earlier rework kept a step of its own so the order stays visible; C3.7 says to extend an existing loop instead of adding one with the same filter, and the repository guide's Avoid list cites marmarek on our #999 against extra passes in this same firewall-expiry area. Moving the save changes `qubes/api/internal.py`, so the published live proof would no longer cover the shipped code. Both options, their costs and the maintainers' evidence are in PLAN.md (item RESUBMIT-V3-core-admin-PR-1036-rework), decided by its plan round.
- NON-BLOCKING, keep `save()` rather than `_expire_rules()`, keep the fixture line and the test: accepted.
- NON-BLOCKING, the `assertIsNone(ret)` line repeats an assertion of another test: rejected. Every `call_mgmt_func` test in `TC_00_API_Misc` checks the return value of its own call; the line follows the file's form.
- NON-BLOCKING, scope (halted qubes' files are loaded, a warning per resume for a broken file, the old timer fires once more, the firewall qube's delay): accepted; all four are limits in FACTS.md.
