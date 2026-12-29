#!/usr/bin/env python3

import ipaddress
import socket
import subprocess
import sys
import types
import unittest
from pathlib import Path

REPOS = Path("./repos")
CORE_ADMIN = REPOS / "qubes-core-admin"
AGENT_LINUX = REPOS / "qubes-core-agent-linux"
WHONIX_FW = REPOS / "whonix-firewall"


class FakeQubesDB:
    def __init__(self):
        self.entries: dict[str, bytes] = {}
        self.writes: list[tuple[str, bytes]] = []

    def write(self, path: str, value):
        bval = value.encode("utf-8") if isinstance(value, str) else bytes(value)
        self.entries[path] = bval
        self.writes.append((path, bval))

    def read(self, path: str):
        return self.entries.get(path)

    def rm(self, path: str):
        if path.endswith("/"):
            for k in [k for k in self.entries if k.startswith(path)]:
                del self.entries[k]
        else:
            self.entries.pop(path, None)

    def multiread(self, prefix: str):
        return {k: v for k, v in self.entries.items() if k.startswith(prefix)}

    def list(self, prefix: str):
        return sorted(k for k in self.entries if k.startswith(prefix))


def load_agent_firewall():
    if "qubesdb" not in sys.modules:
        qdb_mod = types.ModuleType("qubesdb")
        qdb_mod.QubesDB = FakeQubesDB
        qdb_mod.Error = RuntimeError
        sys.modules["qubesdb"] = qdb_mod
    if str(AGENT_LINUX) not in sys.path:
        sys.path.insert(0, str(AGENT_LINUX))
    import qubesagent.firewall as qfw
    return qfw


def load_core_admin_net_and_fw():
    if str(CORE_ADMIN) not in sys.path:
        sys.path.insert(0, str(CORE_ADMIN))
    import qubes
    import qubes.firewall as ca_fw
    import qubes.vm.mix.net as ca_net
    return qubes, ca_fw, ca_net


class TestW19LinuxWhonixCompositions(unittest.TestCase):
    def test_w19_1_02_reload_connected_ips_visible_ip_mismatch(self):
        _, _, ca_net = load_core_admin_net_and_fw()
        qfw = load_agent_firewall()

        class DummyFeatures(dict):
            def check_with_template(self, key, default=None):
                return self.get(key, default)

        class DummyClient:
            def __init__(self, ip_str, fake_ip=None):
                self.ip = ipaddress.IPv4Address(ip_str)
                self.ip6 = None
                self.features = DummyFeatures()
                if fake_ip:
                    self.features["net.fake-ip"] = fake_ip

            @property
            def visible_ip(self):
                return ca_net.NetVMMixin.visible_ip._default_function(self)

            @property
            def visible_ip6(self):
                return ca_net.NetVMMixin.visible_ip6._default_function(self)

        class DummyNetVM:
            def __init__(self, clients):
                self.connected_vms = clients
                self.untrusted_qdb = FakeQubesDB()

        v1 = DummyClient("10.137.0.20", fake_ip="198.51.100.53")
        v2 = DummyClient("10.137.0.21", fake_ip=None)
        netvm = DummyNetVM([v1, v2])

        ca_net.NetVMMixin.reload_connected_ips(netvm)
        connected_raw = netvm.untrusted_qdb.read("/connected-ips").decode()
        self.assertEqual(connected_raw, "198.51.100.53 10.137.0.21")
        self.assertNotIn("10.137.0.20", connected_raw)

        worker = qfw.NftablesWorker()
        worker.qdb = netvm.untrusted_qdb
        captured_nft = []
        worker.run_nft = lambda s: captured_nft.append(s)
        worker.init()
        worker.update_connected_ips(4)
        nft_script = "\n".join(captured_nft)

        sh = "\n".join([
            "set -euo pipefail",
            "TDIR=$(mktemp -d)",
            'mount -t tmpfs tmpfs "$TDIR"',
            "for ns in v2 ext; do",
            '  touch "$TDIR/$ns"',
            '  unshare --net="$TDIR/$ns" ip link set lo up',
            "done",
            'ip link add vif2.0 address fe:ff:ff:ff:ff:ff type veth peer name eth0 netns "$TDIR/v2"',
            'ip link add eth0 address 00:16:3e:5e:6c:00 type veth peer name vif0 netns "$TDIR/ext"',
            'nsenter --net="$TDIR/v2" bash -c \'',
            "  ip link set eth0 address 00:16:3e:5e:6c:02 up",
            "  ip addr add 10.137.0.21/32 dev eth0",
            "  ip neigh replace 10.137.0.5 lladdr fe:ff:ff:ff:ff:ff dev eth0 nud permanent",
            "  ip route add 10.137.0.5 dev eth0 scope link",
            "  ip route add default via 10.137.0.5 dev eth0 onlink",
            "'",
            'nsenter --net="$TDIR/ext" bash -c \'',
            "  ip link set vif0 address fe:ff:ff:ff:ff:ff up",
            "  ip addr add 198.51.100.53/24 dev vif0",
            "  ip addr add 10.138.0.1/32 dev vif0",
            "  ip neigh replace 10.138.0.10 lladdr 00:16:3e:5e:6c:00 dev vif0 nud permanent",
            "  ip route add 10.138.0.10 dev vif0 scope link",
            "'",
            "ip link set lo up",
            "ip link set eth0 group 1 up",
            "ip addr add 10.138.0.10/32 dev eth0",
            "ip neigh replace 10.138.0.1 lladdr fe:ff:ff:ff:ff:ff dev eth0 nud permanent",
            "ip route add 10.138.0.1 dev eth0 scope link",
            "ip route add default via 10.138.0.1 dev eth0 onlink",
            "ip link set vif2.0 group 2 up",
            "ip neigh add 10.137.0.21 dev vif2.0 lladdr 00:16:3e:5e:6c:02 nud permanent",
            "ip route add 10.137.0.21 dev vif2.0",
            "ip addr add 10.137.0.5/32 dev vif2.0",
            "echo 1 > /proc/sys/net/ipv4/ip_forward",
            f"nft -f {AGENT_LINUX}/network/qubes-antispoof.nft",
            f"nft -f {AGENT_LINUX}/network/qubes-ipv4.nft",
            'nft \'add element ip qubes allowed { "vif2.0" . 10.137.0.21 }',
            "add element ip qubes downstream { 10.137.0.21 }'",
            "nft -f - <<'NFTEOF'",
            nft_script,
            "table ip qubes-firewall {",
            "  chain qbs-10-137-0-21 { accept; }",
            "  chain qubes-forward { ip saddr 10.137.0.21 jump qbs-10-137-0-21; }",
            "}",
            "NFTEOF",
            'if nsenter --net="$TDIR/v2" ping -c 1 -W 1 198.51.100.53 >/dev/null 2>&1; then',
            '  echo "EXTERNAL_HOST_REACHABLE_UNEXPECTED"',
            "  exit 1",
            "else",
            '  echo "CONFIRMED_BLACKHOLE:198.51.100.53"',
            "fi",
            'python3 - "$TDIR" <<\'PY\'',
            "import socket, subprocess, sys, threading",
            "tdir = sys.argv[1]",
            "leaked = []",
            "ready = threading.Event()",
            "def sniff():",
            "    r = subprocess.run(['nsenter', f'--net={tdir}/ext', 'python3', '-c',",
            "        'import socket, sys\\n'",
            "        'raw = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(0x0800))\\n'",
            "        'raw.bind((\"vif0\", 0))\\n'",
            "        'raw.settimeout(2.0)\\n'",
            "        'sys.stdout.write(\"R\\\\n\"); sys.stdout.flush()\\n'",
            "        'found = False\\n'",
            "        'while True:\\n'",
            "        '    try:\\n'",
            "        '        if b\"LEAK_TO_HALTED_REAL_IP\" in raw.recv(2048): found = True; break\\n'",
            "        '    except TimeoutError: break\\n'",
            "        'print(\"UPLINK_SAW_HALTED_VM_IP_PACKET=\" + str(found))'",
            "    ], stdout=subprocess.PIPE, text=True)",
            "    leaked.append(r.stdout)",
            "p = subprocess.Popen(['nsenter', f'--net={tdir}/ext', 'python3', '-c',",
            "    'import socket, sys\\n'",
            "    'raw = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(0x0800))\\n'",
            "    'raw.bind((\"vif0\", 0))\\n'",
            "    'raw.settimeout(2.0)\\n'",
            "    'sys.stdout.write(\"READY\\\\n\"); sys.stdout.flush()\\n'",
            "    'found = False\\n'",
            "    'while True:\\n'",
            "    '    try:\\n'",
            "    '        if b\"LEAK_TO_HALTED_REAL_IP\" in raw.recv(2048): found = True; break\\n'",
            "    '    except TimeoutError: break\\n'",
            "    'print(\"UPLINK_SAW_HALTED_VM_IP_PACKET=\" + str(found), flush=True)'",
            "], stdout=subprocess.PIPE, text=True)",
            "assert p.stdout.readline().strip() == 'READY'",
            "subprocess.run(['nsenter', f'--net={tdir}/v2', 'python3', '-c',",
            "    'import socket; socket.socket(socket.AF_INET, socket.SOCK_DGRAM).sendto(b\"LEAK_TO_HALTED_REAL_IP\", (\"10.137.0.20\", 7777))'",
            "], check=True)",
            "print(p.stdout.read().strip())",
            "p.wait(timeout=5)",
            "PY",
        ])
        res = subprocess.run(["unshare", "-Urnm", "bash", "-c", sh], capture_output=True, text=True, timeout=20)
        self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
        self.assertIn("CONFIRMED_BLACKHOLE:198.51.100.53", res.stdout)
        self.assertIn("UPLINK_SAW_HALTED_VM_IP_PACKET=True", res.stdout)

    def test_w19_1_03_live_netvm_switch_attach_before_firewall_reload(self):
        _, _, ca_net = load_core_admin_net_and_fw()
        events_order = []

        class DummyFirewall:
            def __init__(self, action):
                self.action = action

            def qdb_entries(self, addr_family=None):
                return {"policy": "drop", "0000": f"action={self.action}"}

        class DummyNetVM:
            def __init__(self, name):
                self.name = name
                self.untrusted_qdb = FakeQubesDB()
                self.connected_vms = []

            def is_running(self):
                return True

            def reload_connected_ips(self):
                events_order.append((self.name, "reload_connected_ips"))

            def set_mapped_ip_info_for_vm(self, vm):
                events_order.append((self.name, "set_mapped_ip_info"))

            def reload_firewall_for_vm(self, vm):
                events_order.append((self.name, "reload_firewall_for_vm", vm.firewall.action))
                ca_net.NetVMMixin.reload_firewall_for_vm(self, vm)

            def fire_event(self, event, **kwargs):
                if event == "net-domain-connect":
                    ca_net.NetVMMixin.on_net_domain_connect(self, event, kwargs["vm"])

        class DummyAppVM:
            def __init__(self):
                self.ip = ipaddress.IPv4Address("10.137.0.20")
                self.ip6 = None
                self.visible_ip = self.ip
                self.visible_gateway = ipaddress.IPv4Address("10.137.0.5")
                self.netvm = None
                self.firewall = DummyFirewall("accept")

            def is_running(self):
                return True

            def is_paused(self):
                return False

            def update_qdb_netvm_entries(self):
                events_order.append(("appvm", "update_qdb_netvm_entries"))

            def attach_network(self):
                qdb_at_attach = dict(self.netvm.untrusted_qdb.entries)
                events_order.append(("appvm", "attach_network_VIF_LIVE", qdb_at_attach.get("/qubes-firewall/10.137.0.20/0000")))

        netvm_a = DummyNetVM("sys-firewall-a")
        netvm_b = DummyNetVM("sys-firewall-b")
        vm = DummyAppVM()

        netvm_b.reload_firewall_for_vm(vm)
        self.assertEqual(netvm_b.untrusted_qdb.read("/qubes-firewall/10.137.0.20/0000"), b"action=accept")

        vm.netvm = netvm_a
        vm.firewall = DummyFirewall("drop")
        ca_net.NetVMMixin.on_firewall_changed(vm, "firewall-changed")
        self.assertEqual(netvm_a.untrusted_qdb.read("/qubes-firewall/10.137.0.20/0000"), b"action=drop")
        self.assertEqual(netvm_b.untrusted_qdb.read("/qubes-firewall/10.137.0.20/0000"), b"action=accept")

        events_order.clear()
        vm.netvm = netvm_b
        ca_net.NetVMMixin.on_property_set_netvm(vm, "property-set:netvm", "netvm", newvalue=netvm_b, oldvalue=netvm_a)

        attach_ev = [e for e in events_order if e[1] == "attach_network_VIF_LIVE"][0]
        reload_ev_idx = [i for i, e in enumerate(events_order) if e[1] == "reload_firewall_for_vm"][0]
        attach_ev_idx = events_order.index(attach_ev)

        self.assertLess(attach_ev_idx, reload_ev_idx)
        self.assertEqual(attach_ev[2], b"action=accept")

    def test_w19_1_04b_dualstack_single_family_dsthost_blackholes_family(self):
        qfw = load_agent_firewall()
        worker = qfw.NftablesWorker()
        worker.qdb = FakeQubesDB()
        addr6 = "fd09:24ef:4179::a89:14"
        worker.qdb.write(f"/qubes-firewall/{addr6}/policy", "drop")
        worker.qdb.write(f"/qubes-firewall/{addr6}/0000", "action=accept dsthost=ipv4only.example")
        worker.qdb.write(f"/qubes-firewall/{addr6}/0001", "action=accept dst6=2001:db8::/32")

        nft_batches = []
        worker.run_nft = lambda s: nft_batches.append(s)
        worker.log_error = lambda msg: None
        worker.dns_addresses = lambda family=None: ["fd09:24ef:4179::1"] if family == 6 else ["10.139.1.1"]
        worker.conntrack_get_connections = lambda family, src: set()

        orig_getaddrinfo = socket.getaddrinfo

        def fake_getaddrinfo(host, port, family=0, *args, **kwargs):
            if host == "ipv4only.example":
                if family == socket.AF_INET6:
                    raise socket.gaierror(socket.EAI_NODATA, "No address associated with hostname")
                return [(socket.AF_INET, socket.SOCK_STREAM, 6, "", ("93.184.216.34", 0))]
            return orig_getaddrinfo(host, port, family, *args, **kwargs)

        socket.getaddrinfo = fake_getaddrinfo
        try:
            worker.handle_addr(addr6)
        finally:
            socket.getaddrinfo = orig_getaddrinfo

        final_nft = nft_batches[-1]
        self.assertIn("reject with icmpv6 type admin-prohibited", final_nft)
        self.assertNotIn("2001:db8::/32", final_nft)

    def test_w19_1_05_whonix_gateway_qubes_firewall_feature_and_forward_bypass(self):
        feat_script = (AGENT_LINUX / "qubes-rpc" / "post-install.d" / "10-qubes-core-agent-features.sh").read_text()
        preset_text = (AGENT_LINUX / "vm-systemd" / "75-qubes-vm.preset").read_text()
        self.assertIn("enable qubes-firewall.service", preset_text)
        self.assertIn("if systemctl -q is-enabled qubes-firewall.service", feat_script)
        self.assertIn("qvm-features-request qubes-firewall=1", feat_script)

        sh = "\n".join([
            "set -euo pipefail",
            "TDIR=$(mktemp -d)",
            'mount -t tmpfs tmpfs "$TDIR"',
            'touch "$TDIR/ws"',
            'unshare --net="$TDIR/ws" ip link set lo up',
            'ip link add vif1.0 address fe:ff:ff:ff:ff:ff type veth peer name eth0 netns "$TDIR/ws"',
            'nsenter --net="$TDIR/ws" bash -c \'',
            "  ip link set eth0 address 00:16:3e:5e:6c:01 up",
            "  ip addr add 10.137.0.25/32 dev eth0",
            "  ip neigh replace 10.137.0.24 lladdr fe:ff:ff:ff:ff:ff dev eth0 nud permanent",
            "  ip route add 10.137.0.24 dev eth0 scope link",
            "  ip route add default via 10.137.0.24 dev eth0 onlink",
            "'",
            "ip link set lo up",
            "ip link set vif1.0 group 2 up",
            "ip neigh add 10.137.0.25 dev vif1.0 lladdr 00:16:3e:5e:6c:01 nud permanent",
            "ip route add 10.137.0.25 dev vif1.0",
            "ip addr add 10.137.0.24/32 dev vif1.0",
            "echo 0 > /proc/sys/net/ipv4/ip_forward",
            f"nft -f {AGENT_LINUX}/network/qubes-antispoof.nft",
            'nft \'add element ip qubes allowed { "vif1.0" . 10.137.0.25 }',
            "add element ip qubes downstream { 10.137.0.25 }'",
            f'sed -e \'s/iifname eth1/iifname "vif*"/g\' -e \'s/10\\.152\\.152\\.10/10.137.0.24/g\' {WHONIX_FW}/test-output/new/gateway-default.nft | nft -f -',
            "nft -f - <<'EOF'",
            "table ip qubes-firewall {",
            "  chain forward {",
            "    type filter hook forward priority 0; policy drop;",
            "    ct state established,related accept",
            '    meta iifname != "vif*" accept',
            "    jump qubes-forward",
            "  }",
            "  chain qubes-forward {",
            "    ip saddr 10.137.0.25 jump qbs-10-137-0-25",
            "  }",
            "  chain qbs-10-137-0-25 {",
            "    counter reject with icmp type admin-prohibited",
            "  }",
            "}",
            "EOF",
            'python3 - "$TDIR" <<\'PY\'',
            "import socket, subprocess, sys, threading",
            "tdir = sys.argv[1]",
            "s1 = socket.socket(socket.AF_INET, socket.SOCK_STREAM)",
            "s1.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)",
            "s1.bind(('0.0.0.0', 9040))",
            "s1.listen(1)",
            "s1.settimeout(3.0)",
            "def serve():",
            "    conn, _ = s1.accept()",
            "    data = conn.recv(64)",
            "    conn.sendall(b'TOR_TRANSPORT_OK:' + data)",
            "    conn.close()",
            "    s1.close()",
            "t = threading.Thread(target=serve)",
            "t.start()",
            "r = subprocess.run(['nsenter', f'--net={tdir}/ws', 'python3', '-c',",
            "    'import socket\\n'",
            "    's = socket.socket(socket.AF_INET, socket.SOCK_STREAM)\\n'",
            "    's.settimeout(2.0)\\n'",
            "    's.connect((\"93.184.216.34\", 443))\\n'",
            "    's.sendall(b\"BYPASSED_QVM_FIREWALL\")\\n'",
            "    'print(\"WS_RECV:\", s.recv(64).decode())\\n'",
            "    's.close()'",
            "], capture_output=True, text=True, check=True)",
            "print(r.stdout.strip())",
            "t.join(timeout=3.0)",
            "PY",
            "nft list chain ip qubes-firewall qbs-10-137-0-25",
        ])
        res = subprocess.run(["unshare", "-Urnm", "bash", "-c", sh], capture_output=True, text=True, timeout=20)
        self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
        self.assertIn("WS_RECV: TOR_TRANSPORT_OK:BYPASSED_QVM_FIREWALL", res.stdout)
        self.assertIn("counter packets 0 bytes 0 reject", res.stdout)

    def test_w19_1_06_whonix_timesync_fail_closed_loopback_tor_ports_bypass(self):
        sh = "\n".join([
            "set -euo pipefail",
            "ip link set lo up",
            f"nft -f {WHONIX_FW}/test-output/new/gateway-timesync.nft",
            "python3 - <<'PY'",
            "import socket",
            "servers = []",
            "for port in (9050, 9190, 9041):",
            "    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)",
            "    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)",
            "    srv.bind(('127.0.0.1', port))",
            "    srv.listen(2)",
            "    servers.append((port, srv))",
            "def test_connect(port):",
            "    c = socket.socket(socket.AF_INET, socket.SOCK_STREAM)",
            "    c.settimeout(1.0)",
            "    try:",
            "        c.connect(('127.0.0.1', port))",
            "        return 'CONNECTED'",
            "    except Exception as e:",
            "        return f'BLOCKED:{type(e).__name__}'",
            "    finally:",
            "        c.close()",
            "for port in (9050, 9190, 9041):",
            "    print(f'PORT_{port}={test_connect(port)}')",
            "for _, srv in servers:",
            "    srv.close()",
            "PY",
        ])
        res = subprocess.run(["unshare", "-Urnm", "bash", "-c", sh], capture_output=True, text=True, timeout=20)
        self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
        self.assertIn("PORT_9050=BLOCKED:", res.stdout)
        self.assertIn("PORT_9190=CONNECTED", res.stdout)
        self.assertIn("PORT_9041=CONNECTED", res.stdout)

    def test_clean_invariants_whonix_ipv6_antispoof_drop(self):
        sh = "\n".join([
            "set -euo pipefail",
            "TDIR=$(mktemp -d)",
            'mount -t tmpfs tmpfs "$TDIR"',
            'touch "$TDIR/ws"',
            'unshare --net="$TDIR/ws" ip link set lo up',
            'ip link add vif1.0 address fe:ff:ff:ff:ff:ff type veth peer name eth0 netns "$TDIR/ws"',
            "ip link set lo up",
            "ip link set vif1.0 group 2 up",
            'nsenter --net="$TDIR/ws" sysctl -qw net.ipv6.conf.eth0.accept_dad=0',
            'nsenter --net="$TDIR/ws" ip link set eth0 address 00:16:3e:5e:6c:01 up',
            f"nft -f {AGENT_LINUX}/network/qubes-antispoof.nft",
            f'sed -e \'s/iifname eth1/iifname "vif*"/g\' {WHONIX_FW}/test-output/new/gateway-default.nft | nft -f -',
            'nsenter --net="$TDIR/ws" ping -6 -c 1 -W 1 fe80::fcff:ffff:feff:ffff%eth0 >/dev/null 2>&1 || true',
            "nft list chain ip6 qubes antispoof",
        ])
        res = subprocess.run(["unshare", "-Urnm", "bash", "-c", sh], capture_output=True, text=True, timeout=20)
        self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
        self.assertNotIn("counter packets 0 bytes 0 drop", res.stdout)


if __name__ == "__main__":
    unittest.main(verbosity=2)
