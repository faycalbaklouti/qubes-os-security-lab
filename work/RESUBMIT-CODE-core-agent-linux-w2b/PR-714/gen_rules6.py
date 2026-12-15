import socket

import qubesagent.firewall as firewall


class Worker(firewall.NftablesWorker):
    def __init__(self):
        self.dns = ['2001::1', '2001::2']

    def resolve_dns(self, host, family):
        return [(socket.AF_INET6, 0, 0, '', ('2001:67c:2e8:25::c100:b33', 0, 0, 0))]

    def dns_addresses(self, family=None):
        return set(self.dns)


RULES = [
    {'action': 'accept', 'proto': 'tcp', 'dstports': '80-80', 'dst6': 'a::b/128'},
    {'action': 'accept', 'proto': 'tcp', 'dsthost': 'ripe.net'},
    {'action': 'accept', 'specialtarget': 'dns'},
    {'action': 'drop', 'proto': 'udp', 'specialtarget': 'dns'},
    {'action': 'drop', 'proto': 'icmp', 'icmptype': '128'},
    {'action': 'drop', 'proto': 'udp'},
    {'action': 'drop'},
]

print('table ip6 qubes-firewall {')
print('  set dns-addr { type ipv6_addr; }')
print('  chain qbs-test { }')
print('}')
print(Worker().prepare_rules('qbs-test', RULES, 6)[0])
