# Context for the plan round: QubesOS/qubes-core-admin-client#541

- The posted change (commit 873d64a6 on 9bd168a): pr-current.diff in this round's inputs.
- Read-only checkout to search: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/repo at main e0746d6 (detached HEAD); the posted head is the
  local branch pr541. Don't edit it.
- The functions: qubesadmin/app.py VMCollection.refresh_cache() (lines 86-120 on main), get_blind() (129-146),
  QubesBase._update_power_state_cache() (836-883), _invalidate_cache_all() (885-909); qubesadmin/vm/__init__.py
  get_power_state() (200-240); qubesadmin/events/__init__.py EventsDispatcher.handle() (connection-established branch).
- Existing tests next to which new ones go: qubesadmin/tests/app.py TC_00_VMCollection test_010 and test_011
  (Marek's power-state tests from 79c7392).
- Live proof of the posted head: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/090448ad7a81e869169d20175e12bd5c52bf8366/proofs/QubesOS__qubes-core-admin-client__541/README.md
- PR state (15 Dec 09:56 UTC snapshot): open, no review; marmarek commented "PipelineRetry" (a CI retry) at 03:05 UTC.
