#!/usr/bin/env python3
# Deterministic comparison of get_dns_resolved() on origin/main vs the IF5 commit,
# using the same fake dbus/qubesdb modules as the IF5 unit tests (no live system).
import importlib.machinery, importlib.util, sys, types, subprocess, os
from unittest import mock
from ipaddress import IPv4Address
E = os.path.dirname(os.path.abspath(__file__))
def src(rev):
    # saved copies of network/qubes-setup-dnat-to-ns (git show <rev>:network/qubes-setup-dnat-to-ns)
    return os.path.join(E, {"origin/main": "qubes-setup-dnat-to-ns.main.py",
                            "if5/fix/dnat-dns-default-route-resolved": "qubes-setup-dnat-to-ns.if5-33e5bd82.py"}[rev])
class FakeDBusException(Exception):
    def __init__(self, name='org.freedesktop.DBus.Error.Failed'):
        super().__init__(name); self._name = name
    def get_dbus_name(self): return self._name
def load(path):
    fq = types.ModuleType('qubesdb'); fq.QubesDB = object
    fd = types.ModuleType('dbus'); fd.exceptions = types.SimpleNamespace(DBusException=FakeDBusException); fd.SystemBus = object
    loader = importlib.machinery.SourceFileLoader('m' + str(abs(hash(path))), path)
    spec = importlib.util.spec_from_loader(loader.name, loader); mod = importlib.util.module_from_spec(spec)
    with mock.patch.dict(sys.modules, {'qubesdb': fq, 'dbus': fd}): loader.exec_module(mod)
    return mod
class Bus:
    def __init__(s, dns, mode, links): s.dns, s.mode, s.links = dns, mode, links
    def get_object(s, _svc, path):
        if path == '/org/freedesktop/resolve1': return Mgr(s.dns, s.mode)
        return Link(*s.links[int(path.rsplit('/', 1)[1])])
class Mgr:
    def __init__(s, dns, mode): s.dns, s.mode = dns, mode
    def Get(s, _i, prop, dbus_interface=None):
        return {'DNS': s.dns, 'ResolvConfMode': s.mode}[prop]
    def GetLink(s, ifindex, dbus_interface=None): return f'/org/freedesktop/resolve1/link/{ifindex}'
class Link:
    def __init__(s, dr, sm): s.dr, s.sm = dr, sm
    def Get(s, _i, prop, dbus_interface=None): return {'DefaultRoute': s.dr, 'ScopesMask': s.sm}[prop]
def ip(a): return bytes(int(x) for x in a.split('.'))
scen = {
 "A 59736122 case: Tailscale direct mode writes /etc/resolv.conf=100.100.100.100; eth0 uplink DNS registered per link":
   ([(0,2,ip('100.100.100.100')), (2,2,ip('10.139.1.1')), (2,2,ip('10.139.1.2'))], 'foreign', {2: (True, 1)}),
 "B user-set nameserver <public-ip> in /etc/resolv.conf of a plain ProxyVM; eth0 uplink DNS per link":
   ([(0,2,ip('<public-ip>')), (2,2,ip('10.139.1.1')), (2,2,ip('10.139.1.2'))], 'foreign', {2: (True, 1)}),
 "C NM full-tunnel 1-DNS VPN after resolv.conf settled (IF5 scenario 1)":
   ([(0,2,ip('10.64.0.1')), (0,2,ip('10.139.1.1')), (0,2,ip('10.139.1.2')), (2,2,ip('10.139.1.1')), (2,2,ip('10.139.1.2')), (7,2,ip('10.64.0.1'))], 'foreign', {2: (False, 1), 7: (True, 1)}),
}
mods = {"origin/main": load(src("origin/main")), "IF5 33e5bd82": load(src("if5/fix/dnat-dns-default-route-resolved"))}
for name, (dns, mode, links) in scen.items():
    print("==", name)
    for label, mod in mods.items():
        with mock.patch.object(mod.dbus, 'SystemBus', return_value=Bus(dns, mode, links)):
            print(f"   {label:13s} -> {[str(a) for a in mod.get_dns_resolved()]}")
