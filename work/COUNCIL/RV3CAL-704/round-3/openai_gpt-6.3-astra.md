BLOCKING: none

NON-BLOCKING:
- Smallest fix | Compare port ranges numerically and retain enough of each portless connection to delete only those the new rules block. The diff does only that.
- State ownership | `FirewallWorker.is_blocked()` owns the decision in `qubesagent/firewall.py:248-295`. Protocol normalization is at 250-251, port matching at 261-271, ICMP type matching at 273-274 and DNS matching at 288-290. `conntrack_get_connections()` parses the original direction at 223-244. `conntrack_drop()` builds the deletion command at 200-209. The existing loop at 656-660 remains the sole caller. No duplicate decision or scheduling path.
- Existing helpers and fixtures | Searched the supplied module and test diff for `conntrack`, `is_blocked`, `dstports`, `icmptype`, `dns_addresses` and `apply_rules_family`. `prepare_rules()` already defines the corresponding nft semantics at `qubesagent/firewall.py:561-615`. The tests reuse `TestNftablesWorker`, `WorkerCommon` and the existing `BytesIO` subprocess fixture pattern. No separate range matcher or DNS port constant appears in the supplied module.
- Deletions | Keep all three tests at `qubesagent/test_firewall.py:418-492`. Ports 18080 and 3000 expose different failures of string ordering. The portless and IPv6 cases distinguish allowed flows from blocked ones. None tests only a guard. `CI-ARMS.md` records all three failing by assertion on the base and after reverting the fix, with all 38 passing on the final tree.
- Scope | The inclusive range operators, rule order, default action and nft output stay unchanged. DNS compares against the string `'53'` so a missing port cannot raise `TypeError`. Existing tests at `qubesagent/test_firewall.py:609-610,633-651` gain only the fourth tuple field. Their expected decisions stay intact.
- Evidence | Use the three-commit and 38-test results in `CI-ARMS.md`, rather than the older two-commit and 37-test figures in `PLAN.md`. The supplied CI results establish command selection, not successful deletion on an installed system.

CHOICE: n/a

VERDICT: ship
