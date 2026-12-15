# Context for plan round 2: QubesOS/qubes-core-admin-client#541

- The posted change (commit 873d64a6 on 9bd168a): pr-current.diff. Draft code for option B as the plan describes it (on main e0746d6, not committed yet): draft-B.diff. The patch round will judge the code; this round judges the plan.
- Round 1 (incomplete: two of three critiques) and the author's answers: RESPONSES.md in this round's inputs.
- Read-only checkout to search: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-main (main e0746d6). Don't edit it.
- The functions on main: qubesadmin/app.py VMCollection.refresh_cache() lines 86-120, get_blind() 129-147, QubesBase._update_power_state_cache() 837-884, _invalidate_cache_all() 886-911; qubesadmin/vm/__init__.py get_power_state() 200-240; qubesadmin/events/__init__.py EventsDispatcher.handle() lines 262-300; qubesadmin/tools/qvm_start_daemon.py on_connection_established() 934-972.
- qubesd side (qubes-core-admin main fb2b66d8, not on this host): qubes/api/admin.py vm_list() always writes "state=" (lines 152-164); qubes/vm/__init__.py: name = qubes.property("name", type=str, write_once=True, ...) lines 260-266.
- Existing tests next to which the new ones go: qubesadmin/tests/app.py TC_00_VMCollection test_010 and test_011 (from Marek's 79c7392), test_012 (object identity).
- Live proof of the posted head: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/090448ad7a81e869169d20175e12bd5c52bf8366/proofs/QubesOS__qubes-core-admin-client__541/README.md
- PR state (snapshot 15 Dec 11:00 UTC): open, no review; marmarek commented "PipelineRetry" at 03:05 UTC; GitLab CI on the merge with main passed checks:pylint and checks:tests (pipeline 3199844322).
