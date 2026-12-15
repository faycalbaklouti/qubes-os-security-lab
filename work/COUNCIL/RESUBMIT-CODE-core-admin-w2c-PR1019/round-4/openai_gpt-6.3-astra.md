BLOCKING: none

NON-BLOCKING:
- Smallest fix | Allow empty payloads on the two affected setters. The production diff does only that.
- State ownership | `AbstractQubesAPI.execute()` owns payload validation (`qubes/api/__init__.py:289-296`). The declarations at `qubes/api/admin.py:2354,2730` select that existing behavior independently. `vm_firewall_set()` and `vm_notes_set()` retain their respective writes at lines 2374-2375 and 2768. No duplicated computation, filtering or scheduling.
- Existing helpers and fixtures | Searched for `wants_payload=None`, `expected payload`, both setter names and their tests. The property and feature setters already use this convention (`qubes/api/admin.py:347,361,1537`). Both tests reuse `AdminAPITestCase.call_mgmt_func()` (`qubes/tests/api_admin.py:146-158`).
- Deletions | None. The notes case (`qubes/tests/api_admin.py:2634-2641`) checks that the setter receives an empty string. The firewall test (`4057-4065`) checks that the default accept rule is removed and the firewall alone is saved. Neither merely exercises a guard. The supplied results show both fail on base code and 299 tests pass on the revised tree.
- Scope | No changes to operators, defaults, permissions, nonempty payload handling or existing assertions. The commit message resolves the round-3 wording points. The renamed test appears in the supplied unit results; updating the PR body's traces remains a separate publication step.
- Reviewed tree | `47280d1d9b50bb7daa09331e68da5c96b7bbaebe` matches the supplied patch and the recorded unit-test tree. The production file matches the current PR head. `git diff --check` passed. I did not rerun the unit or live tests.

CHOICE: n/a
VERDICT: ship
