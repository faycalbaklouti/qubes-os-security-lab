BLOCKING: none

NON-BLOCKING:
- Smallest fix | Save each local qube's firewall with temporary rules before scheduling any resume, so expired rules disappear from QubesDB and future deadlines are recalculated. The diff does only that.
- State ownership | `Firewall.save()` owns expiry filtering and scheduling (`qubes/firewall.py:525-533,552-560`). `qubes/api/internal.py:410-414` repeats the domain selection at lines 423-427 and 437-441; line 416 checks for temporary rules and line 417 calls the owner. Keep the separate pass so every save precedes the first resume.
- Existing helpers | I searched for `rule.expire`, `_expire_rules`, `firewall.save`, `vm_firewall_reload` and domain iterators. `_expire_rules()` also reloads from disk; `vm_firewall_reload()` only fires the change event. Neither replaces `save()` here. The test reuses `create_mockvm()` and `call_mgmt_func()` at `qubes/tests/api_internal.py:64,83`.
- Deletions and tests | Delete no hunk, branch or test. The exception handler at `qubes/api/internal.py:418-419` kept a malformed firewall file from stopping other qubes in the live run. `qubes/tests/api_internal.py:222-246` checks selective saving and ordering for one qube, not merely a guard. It failed on the base, passed on the reviewed tree and failed after reverting the fix. `TC_10_Firewall` already covers expiry itself.
- Scope | No operator, default, API contract or existing assertion changes. The shared fixture gains an empty firewall at `qubes/tests/api_internal.py:76`. Resume now loads firewall configurations even for halted and previously paused qubes. The old timer remains scheduled. The live proof shows QubesDB updated after 0.9 seconds, but nftables followed after 29.6 seconds; retain that distinction.

CHOICE: n/a

VERDICT: ship
