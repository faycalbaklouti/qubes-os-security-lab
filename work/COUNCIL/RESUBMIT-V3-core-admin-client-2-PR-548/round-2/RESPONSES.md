# Responses, round 2 (patch), PR 548 (RESULT: blocking)

BLOCKING
1. Test commit describes the wrong end. Accepted: body now "Keep the device assigned to the selected qube. Skip the device assigned only to another qube."
2. Arm log with a nonexistent test. Accepted: rerun with test_001_list_assigned_required, test_005_list_assignments_pci_with_sbdf and test_007_list_assignments_of_other_vms (logs/unit-arms-548.log of this round).

NON-BLOCKING
- Symptom first in the fix commit. Accepted: it opens with "qvm-device CLASS list -s QUBE prints assignments unrelated to QUBE."
- Test subject. Accepted: "tests: check that list -s skips unrelated assignments".
- Plan cost statement. Accepted (corrected in round 1's responses and PLAN.md: cached reads).
- Extend lines directly. Rejected: same behaviour, and it rewrites the posted code for no user-visible gain.
- "This shouldn't be listed" comment. Rejected with evidence: the module's existing test_001 and test_002 use the same comment before the call whose output must not appear, so test_007 follows the module's own idiom.
- 4.3.36 backport named as such in the PR's verification fold. Accepted.
Tree unchanged (a107a71c); new commits 4a5ba6b, 7086b2f.
