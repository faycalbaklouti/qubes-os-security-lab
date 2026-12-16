BLOCKING: none

NON-BLOCKING:
- Smallest fix | Return from `on_domain_spawn()` when the GUI service is disabled or the VM belongs to another GUI qube. The production diff does only that.
- State ownership | `DAEMONLauncher.__init__()` stores `enabled_services` at `qubesadmin/tools/qvm_start_daemon.py:549`. The sole changed filter is at lines 887–888. Feature checks at 891–894 and stubdomain scheduling at 895–899 remain unchanged. No duplicate filter or scheduling path was added.
- Existing helpers | Searched `qubesadmin` for GUI service predicates, `on_domain_spawn` and scheduling helpers. `on_domain_start()` at lines 914–915 already uses the equivalent positive condition. `is_watched()` at 1103–1112 handles watch selection only. No shared GUI eligibility helper exists. Both tests reuse `QubesTestCase`, `expected_calls` and `assertAllCalled()`.
- Deletions | None. `qubesadmin/tests/tools/qvm_start_daemon.py:768–793` detects unexpected Admin API calls and scheduling in an audio-only qube. Lines 795–829 verify scheduling for a locally served HVM. Neither test merely exercises a guard. The positive test catches an unconditional early return.
- Scope | Changing `in` to `not in` and `and` to `or` preserves the existing decision whenever `guivm` is enabled. No defaults, interfaces or existing tests change. The supplied shape check reports zero failures and warnings for tree `9b6534d2e73bbbe617ddc56a038ec62ce7d42058`. I verified the patched file hashes against the mbox; I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
