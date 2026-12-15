#!/usr/bin/env python3
"""Print the full IPv6 ruleset (base files + qubes-firewall chain) that a
qubes-core-agent-linux checkout generates for a blacklist-style rule set."""
import os
import sys

SRC = os.path.abspath(sys.argv[1])
sys.path.insert(0, SRC)
sys.path.insert(0, os.path.join(SRC, 'test-packages'))
from qubesagent.test_firewall import NftablesWorker  # noqa: E402

VM_IP = 'fd09:24ef:4179::a89:a'
RULES = [
    {'action': 'drop', 'proto': 'udp'},
    {'action': 'drop', 'proto': 'tcp', 'dstports': '80-80'},
    {'action': 'drop', 'proto': 'icmp', 'icmptype': '128'},
    {'action': 'accept'},
]
w = NftablesWorker()
w.init()
w.create_chain(VM_IP, w.chain_for_addr(VM_IP), 6)
rules_nft, _ = w.prepare_rules(w.chain_for_addr(VM_IP), RULES, 6)
base = ''.join(open(os.path.join(SRC, 'network', f)).read()
               for f in ('qubes-antispoof.nft', 'qubes-ipv6.nft'))
print('\n'.join([base] + w.loaded_rules + [rules_nft]))
