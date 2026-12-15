#!/usr/bin/env python3
"""Run qubes-firewall's own init()/apply_rules()/cleanup() against real
nftables in a throwaway firewall namespace and check whether a qube whose
only rule is "drop" can reach the outside while the service is stopped,
and while it restarts.

usage: sudo python3 i5_netns_stop_restart.py <qubes-core-agent-linux checkout>
exit 0 if the blocked qube never gets a packet out, 1 otherwise.
"""
import os
import subprocess
import sys
import time

SRC = os.path.abspath(sys.argv[1])
sys.path.insert(0, SRC)
sys.path.insert(0, os.path.join(SRC, 'test-packages'))
from qubesagent import test_firewall  # noqa: E402

PID = os.getpid()
NS = {k: 'l1b5_{}_{}'.format(k, PID) for k in ('blk', 'ok', 'fw', 'ext')}
BLK_IP, OK_IP, GW_IP = '10.137.0.10', '10.137.0.11', '10.138.0.1'
EXT_IP = '192.0.2.2'


def sh(*args, inp=None, check=True):
    r = subprocess.run(list(args), input=inp, text=True,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if check and r.returncode:
        raise RuntimeError('{}: {}'.format(args, r.stdout))
    return r.stdout


def nsx(ns, *args, **kw):
    return sh('ip', 'netns', 'exec', NS[ns], *args, **kw)


class Worker(test_firewall.NftablesWorker):
    """The upstream test suite's worker (dummy QubesDB), but its nft input
    is loaded into the firewall namespace for real."""

    def run_nft(self, nft_input):
        super().run_nft(nft_input)
        nsx('fw', 'nft', '-f', '-', inp=nft_input)

    def dns_addresses(self, family=None):
        return []

    def conntrack_get_connections(self, family, source):
        return []


def setup():
    for ns in NS.values():
        sh('ip', 'netns', 'add', ns)
    for n, (q, ip) in enumerate((('blk', BLK_IP), ('ok', OK_IP))):
        vif = 'vif{}.0'.format(10 + n)
        sh('ip', 'link', 'add', vif, 'netns', NS['fw'], 'type', 'veth',
           'peer', 'name', 'eth0', 'netns', NS[q])
        nsx(q, 'ip', 'link', 'set', 'lo', 'up')
        nsx(q, 'ip', 'addr', 'add', ip + '/32', 'dev', 'eth0')
        nsx(q, 'ip', 'link', 'set', 'eth0', 'up')
        nsx(q, 'ip', 'route', 'add', GW_IP, 'dev', 'eth0')
        nsx(q, 'ip', 'route', 'add', 'default', 'via', GW_IP)
        nsx('fw', 'ip', 'link', 'set', vif, 'group', '2', 'up')
        nsx('fw', 'ip', 'addr', 'add', GW_IP + '/32', 'dev', vif)
        nsx('fw', 'ip', 'route', 'add', ip + '/32', 'dev', vif)
    sh('ip', 'link', 'add', 'eth0', 'netns', NS['fw'], 'type', 'veth',
       'peer', 'name', 'eth0', 'netns', NS['ext'])
    nsx('fw', 'sysctl', '-qw', 'net.ipv4.ip_forward=1')
    nsx('fw', 'ip', 'link', 'set', 'lo', 'up')
    nsx('fw', 'ip', 'link', 'set', 'eth0', 'group', '1', 'up')
    nsx('fw', 'ip', 'addr', 'add', '192.0.2.1/24', 'dev', 'eth0')
    nsx('ext', 'ip', 'link', 'set', 'lo', 'up')
    nsx('ext', 'ip', 'link', 'set', 'eth0', 'up')
    nsx('ext', 'ip', 'addr', 'add', EXT_IP + '/24', 'dev', 'eth0')
    nsx('ext', 'ip', 'route', 'add', 'default', 'via', '192.0.2.1')
    base = ''.join(open(os.path.join(SRC, 'network', f)).read()
                   for f in ('qubes-antispoof.nft', 'qubes-ipv4.nft'))
    base += '\nadd element ip qubes allowed { "vif10.0" . %s, ' \
            '"vif11.0" . %s }\n' % (BLK_IP, OK_IP)
    nsx('fw', 'nft', '-f', '-', inp=base)
    nsx('ext', 'nft', '-f', '-', inp='''
table ip cnt {
  counter blk {}
  counter ok {}
  chain pre {
    type filter hook prerouting priority -300; policy accept;
    udp dport 9998 counter name blk
    udp dport 9999 counter name ok
  }
}''')


def probe():
    """one UDP packet from each qube; return what reached the outside"""
    before = {c: count(c) for c in ('blk', 'ok')}
    # sys-firewall masquerades, so tell the qubes apart by port
    for q, port in (('blk', 9998), ('ok', 9999)):
        nsx(q, 'python3', '-c',
            'import socket; socket.socket(socket.AF_INET, socket.SOCK_DGRAM)'
            '.sendto(b"x", ("%s", %d))' % (EXT_IP, port))
    time.sleep(0.2)
    return {c: count(c) - before[c] for c in ('blk', 'ok')}


def count(c):
    txt = nsx('ext', 'nft', 'list', 'counter', 'ip', 'cnt', c)
    return int(txt.split('packets ')[1].split()[0])


def start(w):
    """what FirewallWorker.main() does up to the main loop"""
    w.chains = {4: set(), 6: set()}
    w.init()
    w.apply_rules(BLK_IP, [{'action': 'drop'}])
    w.apply_rules(OK_IP, [{'action': 'accept'}])


def main():
    print('nft version:', sh('nft', '--version').strip())
    leaked = 0
    try:
        setup()
        w = Worker()
        steps = []
        start(w)
        steps.append(('service running', probe()))
        w.cleanup()
        steps.append(('after stop (cleanup)', probe()))
        start(Worker())
        steps.append(('after start again', probe()))
        w2 = Worker()
        w2.cleanup()
        mid = probe()
        start(w2)
        steps.append(('restart: between stop and start', mid))
        steps.append(('restart: after start', probe()))
        start(Worker())
        steps.append(('second start without stop (crash restart)', probe()))
        for name, res in steps:
            print('{:42} blocked qube: {}  allowed qube: {}'.format(
                name, res['blk'], res['ok']))
            leaked += res['blk']
        print(nsx('fw', 'nft', 'list', 'table', 'ip', 'qubes-firewall'))
    finally:
        for ns in NS.values():
            sh('ip', 'netns', 'del', ns, check=False)
    print('RESULT:', 'PASS (blocked qube never got out)' if leaked == 0 else
          'FAIL ({} packet(s) from the blocked qube got out)'.format(leaked))
    return 0 if leaked == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
