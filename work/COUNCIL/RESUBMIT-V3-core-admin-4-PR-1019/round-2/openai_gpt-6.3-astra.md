BLOCKING: none

NON-BLOCKING:
- Smallest fix: allow empty payloads on the two setters by changing `wants_payload=True` to `None` at `qubes/api/admin.py:2354,2730`. | The production diff does only that.
- `AbstractQubesAPI.execute` owns payload validation (`qubes/api/__init__.py:289–296`). The two decorators declare separate endpoint contracts. `vm_firewall_set` owns rule replacement (`qubes/api/admin.py:2359–2375`), and `vm_notes_set` passes the decoded value to `set_notes` (`qubes/api/admin.py:2735–2768`). | Keep both declarations. No duplicated computation, filtering or scheduling.
- Searched for `wants_payload=None`, `expected payload`, both setters, `call_mgmt_func` and existing empty-value tests. The [property and feature setters](https://github.com/QubesOS/qubes-core-admin/blob/d6f47cb426bfe65aff8cc444d37cde7e147d5c3d/qubes/api/admin.py#L1535-L1542) already use this contract (`qubes/api/admin.py:347,1537`). | Reuse the existing dispatcher and `call_mgmt_func` fixture (`qubes/tests/api_admin.py:146–158`) as written.
- `qubes/tests/api_admin.py:2634–2641,4057–4065` check that the notes setter receives `""` and that the firewall replaces its rules with `[]` and saves them. Neither merely exercises a guard. The recorded runs show both failing before the fix, passing on tree `47280d1d9b50bb7daa09331e68da5c96b7bbaebe`, and failing again after revert. | Delete no hunks, branches or tests.
- Only empty payloads on these two methods change from rejection to acceptance. Nonempty payloads, permissions, argument checks, firewall defaults and operators remain unchanged. The existing notes test gains a case without losing any assertions. | No further changes.

CHOICE: n/a

VERDICT: ship
