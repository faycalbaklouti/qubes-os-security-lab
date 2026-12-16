Context for the shape round on QubesOS/qubes-core-admin#1019 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-4).

Tree under review: 47280d1d9b50bb7daa09331e68da5c96b7bbaebe (two commits on main d6f47cb4: the fix, then its tests); main has moved since only in qubes/tests/api_admin.py (56b3b941), and the branch merges cleanly into main fb2b66d8.
Symptom: on main, qubesd answers an empty payload for admin.vm.firewall.Set and admin.vm.notes.Set with "expected payload", so deleting the last firewall rule, cloning or restoring a qube with an empty rule list, and qvm-notes --delete fail. Regression from 0843cf91.
Owner: the @qubes.api.method declaration; wants_payload alone decides whether b"" reaches the handler. wants_payload=None is what admin.vm.feature.Set and admin.vm.property.Set use for values that may be empty. Both handlers already treat b"" as an empty list or empty notes.
style-check --kind shape: 0 failures, 0 warnings (4 changed non-test code lines).
