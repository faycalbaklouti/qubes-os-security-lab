import sys
sys.path.insert(0, "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-agent-linux")
sys.path.insert(0, "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-agent-linux/test-packages")

from io import BytesIO
from unittest.mock import patch
from qubesagent.test_firewall import FirewallWorker, NftablesWorker

print("=== TEST C2A: FirewallWorker.is_blocked() dstports string comparison ===")
w = FirewallWorker()
# Case 1: Admin adds drop rule for privileged ports 1-1024 before accept
rules_drop_priv = [
    {"proto": "tcp", "dstports": "1-1024", "action": "drop"},
    {"action": "accept"},
]
for port in ("22", "80", "443"):
    res = w.is_blocked(rules_drop_priv, ("tcp", "1.1.1.1", port), {})
    print(f"drop 1-1024 + accept, port={port}: is_blocked={res} (expected True)")
    assert res is False, "Expected bug: string comparison returns False"

# Case 2: Admin adds drop rule for 80-443 before accept
rules_drop_web = [
    {"proto": "tcp", "dstports": "80-443", "action": "drop"},
    {"action": "accept"},
]
res_443 = w.is_blocked(rules_drop_web, ("tcp", "1.1.1.1", "443"), {})
print(f"drop 80-443 + accept, port=443: is_blocked={res_443} (expected True)")
assert res_443 is False

# Case 3: Temporary full-access rule expires, leaving only unprivileged ports 1024-65535 allowed
rules_allow_unpriv = [
    {"proto": "tcp", "dstports": "1024-65535", "action": "accept"},
    {"action": "drop"},
]
for port in ("22", "25", "53", "443"):
    res = w.is_blocked(rules_allow_unpriv, ("tcp", "1.1.1.1", port), {})
    print(f"accept 1024-65535 + drop, port={port}: is_blocked={res} (expected True)")
    assert res is False

print("\n=== TEST C2B: conntrack_get_connections() skips ICMP/ICMPv6/GRE/6in4 ===")
conntrack_sample = (
    b"icmp     1 29 src=10.137.0.10 dst=1.1.1.1 type=8 code=0 id=1234 "
    b"src=1.1.1.1 dst=10.138.38.122 type=0 code=0 id=1234 mark=0 use=1\n"
    b"gre      47 179 src=10.137.0.10 dst=1.1.1.1 srckey=0x0 dstkey=0x0 "
    b"src=1.1.1.1 dst=10.138.38.122 srckey=0x0 dstkey=0x0 [ASSURED] mark=0 use=1\n"
    b"unknown  41 599 src=10.137.0.10 dst=1.1.1.1 "
    b"src=1.1.1.1 dst=10.138.38.122 [ASSURED] mark=0 use=1\n"
)
with patch("subprocess.Popen") as mock_popen:
    mock_popen.return_value.__enter__.return_value.stdout = BytesIO(conntrack_sample)
    conns = w.conntrack_get_connections(4, "10.137.0.10")
    print(f"conntrack_get_connections on ICMP+GRE+6in4: {conns}")
    assert conns == set()

print("\n=== TEST C2C: conntrack_get_connections() + is_blocked() DNAT DNS mismatch ===")
# In sys-net,resolv.conf has 10.0.2.3 (w.dns_addresses(4) = ["1.1.1.1", "2.2.2.2"]),
# while conntrack -L has pre-DNAT dst=10.139.1.1!
dns_ct = (
    b"udp      17 29 src=10.137.0.10 dst=10.139.1.1 sport=44444 dport=53 "
    b"src=1.1.1.1 dst=10.0.2.15 sport=53 dport=44444 mark=0 use=1\n"
)
with patch("subprocess.Popen") as mock_popen:
    mock_popen.return_value.__enter__.return_value.stdout = BytesIO(dns_ct)
    conns = w.conntrack_get_connections(4, "10.137.0.10")
    con = next(iter(conns))
    rules_drop_dns = [
        {"proto": "udp", "specialtarget": "dns", "action": "drop"},
        {"action": "accept"},
    ]
    blocked = w.is_blocked(rules_drop_dns, con, {})
    print(f"con={con}, dns_addresses={w.dns_addresses(4)}, drop specialtarget=dns -> is_blocked={blocked} (expected True)")
    assert blocked is False

print("\n=== TEST C4: QubesWhonixExtension template switch & feature-set ===")
# Use isolated mock classes matching test-packages in qubes-core-admin-addon-whonix
sys.path.insert(0, "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-admin-addon-whonix/test-packages")
sys.path.insert(0, "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-admin-addon-whonix")
import qubes.ext
import qubes.vm
import qubes.ext
import qubes.vm.templatevm
qubes.ext.handler = lambda *a, **k: (lambda f: f)
import qubeswhonix

class DummyFeatures(dict):
    def __init__(self, vm, initial=None):
        super().__init__(initial or {})
        self.vm = vm
    def check_with_template(self, key, default=None):
        if key in self:
            return self[key]
        tpl = getattr(self.vm, "template", None)
        if tpl is not None:
            return tpl.features.check_with_template(key, default)
        return default

class DummyVM(qubes.vm.LocalVM):
    def __init__(self, app, name, template=None, netvm=None, default_dispvm=None, template_for_dispvms=False, features=None):
        self.app = app
        self.name = name
        self.template = template
        self.netvm = netvm
        self.default_dispvm = default_dispvm
        self.template_for_dispvms = template_for_dispvms
        self.tags = set()
        self.features = DummyFeatures(self, features)

class DummyTemplateVM(DummyVM, qubes.vm.templatevm.TemplateVM):
    pass

class DummyApp:
    def __init__(self):
        self.domains = {}

app = DummyApp()
fedora_tpl = DummyTemplateVM(app, "fedora-44-xfce")
whonix_ws_tpl = DummyTemplateVM(app, "whonix-workstation-18", features={"whonix-ws": True})
sys_firewall = DummyVM(app, "sys-firewall")
sys_whonix = DummyVM(app, "sys-whonix", features={"whonix-gw": True})
default_dvm = DummyVM(app, "default-dvm", template=fedora_tpl, netvm=sys_firewall, template_for_dispvms=True)
whonix_dvm = DummyVM(app, "whonix-workstation-18-dvm", template=whonix_ws_tpl, netvm=sys_whonix, template_for_dispvms=True)

for v in (fedora_tpl, whonix_ws_tpl, sys_firewall, sys_whonix, default_dvm, whonix_dvm):
    app.domains[v.name] = v

ext = qubeswhonix.QubesWhonixExtension()

# AppVM initially created on fedora-44-xfce, then switched to whonix-workstation-18
vm = DummyVM(app, "my-anon", template=fedora_tpl, netvm=sys_firewall, default_dispvm=default_dvm)
app.domains[vm.name] = vm
ext.on_domain_add(app, "domain-add", vm)
assert "anon-vm" not in vm.tags

# Switch template to whonix-workstation-18
old_tpl = vm.template
vm.template = whonix_ws_tpl
ext.on_property_set_template(vm, "property-set:template", "template", whonix_ws_tpl, old_tpl)
print(f"After template switch to whonix-workstation-18: tags={vm.tags}, netvm={vm.netvm.name}, default_dispvm={vm.default_dispvm.name}")
assert "anon-vm" in vm.tags
assert vm.netvm is sys_firewall  # BUG: still clearnet sys-firewall!
assert vm.default_dispvm is default_dvm  # BUG: still clearnet default-dvm!

# StandaloneVM newly marked whonix-ws=1
sa = DummyVM(app, "my-whonix-sa", template=None, netvm=sys_firewall, default_dispvm=default_dvm)
app.domains[sa.name] = sa
sa.features["whonix-ws"] = True
ext.on_whonix_ws_feature_set(sa, "domain-feature-set:whonix-ws", "whonix-ws", True, None)
print(f"After StandaloneVM whonix-ws=1: tags={sa.tags}, netvm={sa.netvm}, default_dispvm={sa.default_dispvm}")
assert "anon-vm" not in sa.tags  # BUG: anon-vm tag missing until qubesd restart!
print("ALL PYTHON INVARIANT ASSERTIONS CONFIRMED")
