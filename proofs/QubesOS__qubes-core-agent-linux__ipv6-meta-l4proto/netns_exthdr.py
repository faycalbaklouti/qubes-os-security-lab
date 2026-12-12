#!/usr/bin/env python3
"""Forward IPv6 packets with and without a Destination Options header
through the nftables rules qubes-firewall generates, in throwaway network
namespaces, and count what reaches the far side.

usage: sudo python3 i2_netns_exthdr.py <qubes-core-agent-linux checkout>
exit 0 if every packet a drop rule covers is blocked, 1 otherwise.
"""
import os
import subprocess
import sys
import time

SRC = os.path.abspath(sys.argv[1])
sys.path.insert(0, SRC)
sys.path.insert(0, os.path.join(SRC, 'test-packages'))
from qubesagent.test_firewall import NftablesWorker  # noqa: E402

VM_IP = 'fd09:24ef:4179::a89:a'
GW_IP = 'fd09:24ef:4179::a89:1'
EXT_IP = '2001:db8:1::2'
PID = os.getpid()
NS = {k: 'l1b_{}_{}'.format(k, PID) for k in ('vm', 'fw', 'ext')}

RULES = [
    {'action': 'drop', 'proto': 'udp'},
    {'action': 'drop', 'proto': 'tcp', 'dstports': '80-80'},
    {'action': 'drop', 'proto': 'icmp', 'icmptype': '128'},
    {'action': 'accept'},
]


def sh(*args, inp=None, check=True):
    r = subprocess.run(list(args), input=inp, text=True,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if check and r.returncode:
        raise RuntimeError('{}: {}'.format(args, r.stdout))
    return r.stdout


def nsx(ns, *args, **kw):
    return sh('ip', 'netns', 'exec', NS[ns], *args, **kw)


SENDER = r'''
import socket, sys
opt = bytes([0, 0, 1, 4, 0, 0, 0, 0])  # Destination Options, one PadN
ext = sys.argv[1] == "dstopts"
dst = "%s"
u = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
if ext: u.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
u.sendto(b"x", (dst, 9999))
t = socket.socket(socket.AF_INET6, socket.SOCK_STREAM)
if ext: t.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
t.settimeout(0.3)
try: t.connect((dst, 80))
except OSError: pass
i = socket.socket(socket.AF_INET6, socket.SOCK_RAW, socket.IPPROTO_ICMPV6)
if ext: i.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
i.sendto(bytes([128, 0, 0, 0, 0, 1, 0, 1]), (dst, 0))
''' % EXT_IP

EXT_NFT = '''
table ip6 cnt {
  counter udp9999 {}
  counter tcp80 {}
  counter echo {}
  chain pre {
    type filter hook prerouting priority -300; policy accept;
    meta l4proto udp udp dport 9999 counter name udp9999
    meta l4proto tcp tcp dport 80 counter name tcp80
    meta l4proto ipv6-icmp icmpv6 type echo-request counter name echo
  }
}
'''


def counters():
    out = {}
    for c in ('udp9999', 'tcp80', 'echo'):
        txt = nsx('ext', 'nft', 'list', 'counter', 'ip6', 'cnt', c)
        out[c] = int(txt.split('packets ')[1].split()[0])
    return out


def setup(rules_nft, init_nft, chain_nft):
    for ns in NS.values():
        sh('ip', 'netns', 'add', ns)
    sh('ip', 'link', 'add', 'vif10.0', 'netns', NS['fw'], 'type', 'veth',
       'peer', 'name', 'eth0', 'netns', NS['vm'])
    sh('ip', 'link', 'add', 'eth0', 'netns', NS['fw'], 'type', 'veth',
       'peer', 'name', 'eth0', 'netns', NS['ext'])
    nsx('fw', 'sysctl', '-qw', 'net.ipv6.conf.all.forwarding=1')
    for ns in NS:
        nsx(ns, 'ip', 'link', 'set', 'lo', 'up')
    nsx('vm', 'ip', 'addr', 'add', VM_IP + '/128', 'dev', 'eth0', 'nodad')
    nsx('vm', 'ip', 'link', 'set', 'eth0', 'up')
    nsx('vm', 'ip', 'route', 'add', GW_IP + '/128', 'dev', 'eth0')
    nsx('vm', 'ip', 'route', 'add', 'default', 'via', GW_IP, 'dev', 'eth0',
        'onlink')
    nsx('fw', 'ip', 'link', 'set', 'vif10.0', 'group', '2', 'up')
    nsx('fw', 'ip', 'link', 'set', 'eth0', 'group', '1', 'up')
    nsx('fw', 'ip', 'addr', 'add', GW_IP + '/128', 'dev', 'vif10.0', 'nodad')
    nsx('fw', 'ip', 'route', 'add', VM_IP + '/128', 'dev', 'vif10.0')
    nsx('fw', 'ip', 'addr', 'add', '2001:db8:1::1/64', 'dev', 'eth0', 'nodad')
    nsx('ext', 'ip', 'addr', 'add', EXT_IP + '/64', 'dev', 'eth0', 'nodad')
    nsx('ext', 'ip', 'link', 'set', 'eth0', 'up')
    nsx('ext', 'ip', 'route', 'add', 'default', 'via', '2001:db8:1::1')
    base = ''.join(open(os.path.join(SRC, 'network', f)).read()
                   for f in ('qubes-antispoof.nft', 'qubes-ipv6.nft'))
    full = '\n'.join([
        base, init_nft, chain_nft, rules_nft,
        'add element ip6 qubes allowed { "vif10.0" . %s }' % VM_IP,
        'add element ip6 qubes downstream { %s }' % VM_IP,
    ])
    nsx('fw', 'nft', '-f', '-', inp=full)
    nsx('ext', 'nft', '-f', '-', inp=EXT_NFT)


def main():
    w = NftablesWorker()
    w.init()
    init_nft = w.loaded_rules[0]
    w.loaded_rules.clear()
    chain = w.chain_for_addr(VM_IP)
    w.create_chain(VM_IP, chain, 6)
    chain_nft = w.loaded_rules[0]
    rules_nft, _ = w.prepare_rules(chain, RULES, 6)
    print('nft version:', sh('nft', '--version').strip())
    print('qvm-firewall rules:', RULES)
    print('generated chain:\n' + rules_nft)
    try:
        setup(rules_nft, init_nft, chain_nft)
        result = {}
        for mode in ('plain', 'dstopts'):
            before = counters()
            nsx('vm', 'python3', '-c', SENDER, mode, check=False)
            time.sleep(0.2)
            after = counters()
            result[mode] = {k: after[k] - before[k] for k in after}
            print('{:8} packets reaching the outside: {}'.format(
                mode, result[mode]))
        print(nsx('fw', 'nft', 'list', 'chain', 'ip6', 'qubes-firewall',
                  chain))
    finally:
        for ns in NS.values():
            sh('ip', 'netns', 'del', ns, check=False)
    leaked = sum(result['plain'].values()) + sum(result['dstopts'].values())
    print('RESULT:', 'PASS (nothing leaked)' if leaked == 0 else
          'FAIL ({} packet(s) passed drop rules)'.format(leaked))
    return 0 if leaked == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
