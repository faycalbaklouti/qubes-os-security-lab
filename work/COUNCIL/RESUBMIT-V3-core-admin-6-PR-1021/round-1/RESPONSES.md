# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1021 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## BLOCKING

1. Does the 14 Dec run prove option A? Yes, checked in this lane. The run's package swap log records xen.xml sha256 6957aa19 for stock 4.3.53 and aecbb127 for the changed package, and block.xml 4cc40831 in both. Applying the fix commit's three-line diff (bc5ae00e, tree d00d40cb) to v4.3.53's xen.xml gives sha256 aecbb1270ea50b6d..., the installed file; block.xml is stock, so the run tested A, not C. The tree is byte-identical to the held rework (3fda70f6), so per the 15 Dec brief a commit split needs no new end-to-end run. Accepted: this lane re-runs test_617 in three arms on the new commits, the module on the merge into today's main fb2b66d8, and CI's black, pylint, mypy and full suite on both commits and the base. The 14 Dec run already covers writable devices, explicit read-only, dynamic attach and detach (normal-use cases R1 to R6 on the published page).
2. Folds and disclosure. Accepted: bold Testing and verification fold first (release, installed package, result, normal use, limits, proof link), plain decisive-line folds, no Fixes line (no issue exists), the one-sentence disclosure last.

## NON-BLOCKING

1. Keep the check in xen.xml's required-device loop. Agreed; the reason for the third "device.mode == 'r'" place is in DECISION.md.
2. test_617 in TC_90_QubesVM, after the fix. Agreed.
3. Subjects. Accepted in part: the fix lives in templates/libvirt/xen.xml, so the "ext/block:" prefix is wrong. New fix subject "Honor backend read-only mode for required block devices" (55 characters, unprefixed like 69% of this repository's subjects). The tests subject is already shortened to "tests: check required read-only block devices" (45).
4. Symptom wording and the dynamic-attach claim. Accepted: FACTS.md leads with "a qube can write to a required block device that its backend reports read-only" and says dynamic attach makes such a device read-only in pre_attachment_internal(), instead of a blanket claim.
5. The limitation. Accepted with the critic's wording.
6. [bug:low]. Agreed.

## Decision
Code A (tree 3fda70f6 split into fix and tests, fix subject reworded). Text 1 with the one limitation from 2.
