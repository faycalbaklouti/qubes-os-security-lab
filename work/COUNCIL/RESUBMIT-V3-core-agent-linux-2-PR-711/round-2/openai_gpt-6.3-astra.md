BLOCKING: none

NON-BLOCKING:
- The smallest fix is to delete UDP and TCP port 53 mappings for the Qubes DNS addresses after successfully replacing the DNS rules. The diff does only that. | Keep the single hunk in `network/qubes-setup-dnat-to-ns:151–161`.
- `install_firewall_rules()` owns the chain at `network/qubes-setup-dnat-to-ns:84`. Lines 86–94 collect the addresses, 116–129 generate the matching rules, 141–142 skip unchanged rules, 151 installs them, and 156–161 clear the mappings. | Keep the single cleanup loop shared by the DNAT and drop cases.
- Searched for `conntrack`, `qubesdb_dns`, `dnat-dns`, `DNS_PORT` and the script's callers. `qubesagent/firewall.py:200–204` requires a source address; `network/vif-route-qubes:51–57` is a shell helper. Neither directly serves this operation. | Keep the existing address list and the destination-only deletion.
- `qubesagent/test_firewall.py:521–535` tests connection parsing, not DNS transitions. The patch adds or changes no tests. | No guard-only tests or branches to remove.
- `network/qubes-setup-dnat-to-ns:151` changes an `nft` failure from its original exit status to a Python exception and exit status 1. The callers retain their success, unchanged and failure distinctions. Lines 158–161 ignore deletion failures, following `qubesagent/firewall.py:200–204`. No defaults, rule operators or other ports change. | Keep the existing failure convention and scope.

CHOICE: n/a

VERDICT: ship
