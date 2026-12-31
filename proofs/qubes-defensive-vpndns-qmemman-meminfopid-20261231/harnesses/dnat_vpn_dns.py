#!/usr/bin/env python3
"""Run get_dns_resolved() of qubes-setup-dnat-to-ns against a fake resolved.

Usage: dnat_vpn_dns.py TREE

TREE holds qubes-core-agent-linux. The real script is loaded with the real
dbus module, and only the system bus is replaced by an object that answers
the DNS and Domains properties of systemd-resolved. Each case lists the
servers that the downstream qubes must get, in order. Exit code 1 means at
least one case returned other servers, 0 means all cases matched.
"""
import importlib.machinery
import importlib.util
import os
import sys
from ipaddress import IPv4Address
from unittest import mock

tree = os.path.abspath(sys.argv[1])
agent = os.path.join(tree, "qubes-core-agent-linux")
sys.path.insert(0, os.path.join(agent, "test-packages"))

loader = importlib.machinery.SourceFileLoader(
    "dnat", os.path.join(agent, "network/qubes-setup-dnat-to-ns"))
spec = importlib.util.spec_from_loader("dnat", loader)
dnat = importlib.util.module_from_spec(spec)
loader.exec_module(dnat)

AF_INET = 2
ISP = (2, AF_INET, [192, 168, 1, 1])
VPN = (3, AF_INET, [10, 64, 0, 1])
GLOBAL = (0, AF_INET, [9, 9, 9, 9])
VPN_V6 = (3, 10, [0xfd] + [0] * 14 + [1])

CASES = [
    ("global server and a VPN link with ~.",
     [GLOBAL, VPN], [(3, ".", True)], ["10.64.0.1"]),
    ("uplink first and a VPN link with ~.",
     [ISP, VPN], [(3, ".", True)], ["10.64.0.1"]),
    ("VPN link with ~. and only an IPv6 server",
     [ISP, VPN_V6], [(3, ".", True)], []),
    ("global server and a link without ~.",
     [GLOBAL, ISP], [(2, "example.org", False)], ["9.9.9.9"]),
    ("two links without ~.",
     [ISP, VPN], [], ["192.168.1.1", "10.64.0.1"]),
]


class Resolve1:
    def __init__(self, dns, domains):
        self.props = {"DNS": dns, "Domains": domains}

    def Get(self, _iface, prop, dbus_interface=None):
        return self.props[prop]


class Bus:
    def __init__(self, dns, domains):
        self.resolve1 = Resolve1(dns, domains)

    def get_object(self, _service, _path):
        return self.resolve1


status = 0
for name, dns, domains, want in CASES:
    with mock.patch.object(dnat.dbus, "SystemBus",
                           return_value=Bus(dns, domains)):
        got = [str(addr) for addr in dnat.get_dns_resolved()]
    ok = got == want
    print("%s: %s -> %s, expected %s" % (
        "ok" if ok else "WRONG", name, got, want))
    if not ok:
        status = 1
sys.exit(status)
