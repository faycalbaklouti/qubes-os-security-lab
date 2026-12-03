import os
import pathlib
import socket
import subprocess
import sys
import time
import types
import logging

import pytest

SRC = pathlib.Path(os.environ["QUBES_SRC"]).resolve()
sys.path.insert(0, str(SRC))

# Minimal qubesdb stub for running real NftablesWorker in isolated netns
qubesdb_stub = types.ModuleType("qubesdb")
class FakeQubesDB:
    def __init__(self):
        self.entries = {
            "/qubes-netvm-primary-dns": b"10.139.1.1",
            "/qubes-netvm-secondary-dns": b"10.139.1.2",
        }
    def read(self, key):
        return self.entries.get(key)
    def write(self, key, val):
        self.entries[key] = val.encode() if isinstance(val, str) else val
    def rm(self, key):
        if key.endswith("/"):
            for k in list(self.entries):
                if k.startswith(key):
                    del self.entries[k]
        else:
            self.entries.pop(key, None)
    def multiread(self, prefix):
        return {k: v for k, v in self.entries.items() if k.startswith(prefix)}
    def list(self, prefix):
        return [k for k in self.entries if k.startswith(prefix)]
qubesdb_stub.QubesDB = FakeQubesDB
qubesdb_stub.Error = Exception
sys.modules["qubesdb"] = qubesdb_stub

import qubesagent.firewall as qfw

TAG = os.environ.get("NS_TAG", f"q11321_{os.getpid()}")
NS_VM = f"{TAG}_vm"
NS_FW = f"{TAG}_fw"
NS_EXT = f"{TAG}_ext"


def run_cmd(args, ns=None, inp=None, check=True):
    cmd = (["ip", "netns", "exec", ns] if ns else []) + list(args)
    res = subprocess.run(cmd, input=inp, text=True, capture_output=True, timeout=30)
    if check and res.returncode != 0:
        raise AssertionError(f"cmd failed {cmd}: {res.stdout}\n{res.stderr}")
    return res


class NetnsNftWorker(qfw.NftablesWorker):
    def __init__(self, ns_fw):
        self.ns_fw = ns_fw
        self.qdb = FakeQubesDB()
        self.log = logging.getLogger("q11321")
        self.chains = {4: set(), 6: set()}

    def run_nft(self, nft_input):
        run_cmd(["nft", "-f", "-"], ns=self.ns_fw, inp=nft_input)

    @staticmethod
    def dns_addresses(family=None):
        return ["1.1.1.1"] if family == 4 else ["2001:4860:4860::8888"]


@pytest.fixture
def netns_env():
    assert os.geteuid() == 0, "must run as root"
    for ns in (NS_VM, NS_FW, NS_EXT):
        subprocess.run(["ip", "netns", "del", ns], capture_output=True)
    try:
        for ns in (NS_VM, NS_FW, NS_EXT):
            run_cmd(["ip", "netns", "add", ns])
            run_cmd(["ip", "link", "set", "lo", "up"], ns=ns)
        run_cmd(["ip", "link", "add", "vif1.0", "netns", NS_FW, "type", "veth",
                 "peer", "name", "eth0", "netns", NS_VM])
        run_cmd(["ip", "link", "add", "eth0", "netns", NS_FW, "type", "veth",
                 "peer", "name", "eth0", "netns", NS_EXT])

        run_cmd(["ip", "addr", "add", "10.137.0.10/24", "dev", "eth0"], ns=NS_VM)
        run_cmd(["ip", "link", "set", "eth0", "up"], ns=NS_VM)
        run_cmd(["ip", "route", "add", "default", "via", "10.137.0.1"], ns=NS_VM)

        run_cmd(["ip", "link", "set", "vif1.0", "group", "2", "up"], ns=NS_FW)
        run_cmd(["ip", "link", "set", "eth0", "group", "1", "up"], ns=NS_FW)
        run_cmd(["ip", "addr", "add", "10.137.0.1/24", "dev", "vif1.0"], ns=NS_FW)
        run_cmd(["ip", "addr", "add", "10.138.0.2/24", "dev", "eth0"], ns=NS_FW)
        run_cmd(["sysctl", "-qw", "net.ipv4.ip_forward=1"], ns=NS_FW)

        run_cmd(["ip", "addr", "add", "10.138.0.1/24", "dev", "eth0"], ns=NS_EXT)
        run_cmd(["ip", "link", "set", "eth0", "up"], ns=NS_EXT)
        run_cmd(["ip", "route", "add", "default", "via", "10.138.0.2"], ns=NS_EXT)

        # Load real qubes-ipv4.nft + flowtable offload (as vif-route-qubes does)
        run_cmd(["nft", "-f", str(SRC / "network/qubes-ipv4.nft")], ns=NS_FW)
        accel_nft = """
table inet qubes-nat-accel {
   flowtable qubes-accel {
      hook ingress priority filter
      devices = { vif1.0, eth0 }
   }
   chain qubes-accel {
      type filter hook forward priority filter + 5; policy accept;
      meta l4proto { tcp, udp } iifgroup 2 oifgroup 1 flow add @qubes-accel
   }
}
"""
        run_cmd(["nft", "-f", "-"], ns=NS_FW, inp=accel_nft)

        # Run worker.init() inside NS_FW so subprocess conntrack calls execute inside NS_FW
        yield NS_VM, NS_FW, NS_EXT
    finally:
        for ns in (NS_VM, NS_FW, NS_EXT):
            subprocess.run(["ip", "netns", "del", ns], capture_output=True)


def fw_exec(ns_fw, rules_repr):
    script = f"""
import sys, types, logging
sys.path.insert(0, {str(SRC)!r})
qubesdb_stub = types.ModuleType("qubesdb")
class FakeQubesDB:
    def read(self, k):
        return b"10.139.1.1" if "primary" in k else (b"10.139.1.2" if "secondary" in k else None)
    def write(self, k, v): pass
    def rm(self, k): pass
qubesdb_stub.QubesDB = FakeQubesDB
qubesdb_stub.Error = Exception
sys.modules["qubesdb"] = qubesdb_stub
import qubesagent.firewall as qfw
w = qfw.NftablesWorker()
w.qdb = FakeQubesDB()
w.log = logging.getLogger("test")
try:
    w.init()
except Exception:
    pass
w.chains[4].discard(w.chain_for_addr("10.137.0.10"))
# Ensure chain exists cleanly
try:
    w.create_chain("10.137.0.10", w.chain_for_addr("10.137.0.10"), 4)
except Exception:
    w.chains[4].add(w.chain_for_addr("10.137.0.10"))
w.apply_rules("10.137.0.10", {rules_repr!r})
"""
    return run_cmd([sys.executable, "-c", script], ns=ns_fw)


def test_tcp_port_range_and_offload_evicted_on_tighten(netns_env):
    ns_vm, ns_fw, ns_ext = netns_env
    fw_exec(ns_fw, [{"action": "accept"}])

    # Start TCP echo server on port 443 in NS_EXT
    srv = subprocess.Popen(
        ["ip", "netns", "exec", ns_ext, sys.executable, "-c",
         "import socket\n"
         "s=socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)\n"
         "s.bind(('10.138.0.1', 443)); s.listen(2)\n"
         "c,_=s.accept()\n"
         "while True:\n"
         "  d=c.recv(64)\n"
         "  if not d: break\n"
         "  c.sendall(b'pong:' + d)\n"],
    )
    try:
        time.sleep(0.15)
        # Client in NS_VM establishes TCP:443 (which also enters [OFFLOAD] flowtable!)
        # then waits for tightening signal file and tries sending more data on SAME socket
        sig_file = f"/tmp/{TAG}_tightened"
        if os.path.exists(sig_file):
            os.unlink(sig_file)
        cli = subprocess.Popen(
            ["ip", "netns", "exec", ns_vm, sys.executable, "-c",
             f"import os, socket, sys, time\n"
             f"c=socket.socket(); c.settimeout(1.2); c.connect(('10.138.0.1', 443))\n"
             f"for _ in range(3):\n"
             f"  c.sendall(b'hi'); assert c.recv(64) == b'pong:hi'\n"
             f"open({sig_file!r} + '.ready', 'w').write('1')\n"
             f"while not os.path.exists({sig_file!r}): time.sleep(0.02)\n"
             f"try:\n"
             f"  c.sendall(b'after'); r = c.recv(64)\n"
             f"  print('STILL_OPEN', r); sys.exit(1)\n"
             f"except OSError:\n"
             f"  print('BLOCKED'); sys.exit(0)\n"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        deadline = time.monotonic() + 5
        while not os.path.exists(sig_file + ".ready"):
            assert time.monotonic() < deadline
            time.sleep(0.02)

        ct_before = run_cmd(["conntrack", "-L", "--family", "ipv4"], ns=ns_fw).stdout
        assert "dport=443" in ct_before

        # Tighten to allow ONLY 1024-65535 and drop everything else (443 must be blocked & evicted!)
        fw_exec(ns_fw, [
            {"proto": "tcp", "dstports": "1024-65535", "action": "accept"},
            {"action": "drop"},
        ])
        ct_after = run_cmd(["conntrack", "-L", "--family", "ipv4"], ns=ns_fw).stdout
        open(sig_file, "w").write("1")
        out, err = cli.communicate(timeout=5)
        for f in (sig_file, sig_file + ".ready"):
            if os.path.exists(f):
                os.unlink(f)

        assert "dport=443" not in ct_after, f"TCP:443 conntrack survived tightening: {ct_after}"
        assert cli.returncode == 0, f"Established TCP:443 flow still passed traffic: {out} {err}"
    finally:
        srv.kill()
        srv.wait()


def test_icmp_icmptype_and_portless_gre_evicted_on_tighten(netns_env):
    ns_vm, ns_fw, ns_ext = netns_env
    fw_exec(ns_fw, [{"action": "accept"}])

    # Create active ICMP echo (type=8) and GRE (proto 47) conntrack entries from NS_VM
    run_cmd(["ping", "-c", "1", "-W", "1", "10.138.0.1"], ns=ns_vm)
    run_cmd([sys.executable, "-c",
             "import socket\n"
             "g=socket.socket(socket.AF_INET, socket.SOCK_RAW, 99)\n"
             "g.sendto(b'\\x00\\x00\\x08\\x00gre', ('10.138.0.1', 0))\n"], ns=ns_vm)

    ct_before = run_cmd(["conntrack", "-L", "--family", "ipv4"], ns=ns_fw).stdout
    assert "icmp" in ct_before and "type=8" in ct_before
    assert "99" in ct_before

    # Tighten with selective icmptype=8 drop ahead of accept: ICMP echo must be evicted while GRE stays!
    fw_exec(ns_fw, [
        {"proto": "icmp", "icmptype": "8", "action": "drop"},
        {"action": "accept"},
    ])
    ct_mid = run_cmd(["conntrack", "-L", "--family", "ipv4"], ns=ns_fw).stdout
    assert "type=8" not in ct_mid, f"ICMP echo survived icmptype=8 drop: {ct_mid}"
    assert "99" in ct_mid, f"Allowed GRE flow was wrongly evicted: {ct_mid}"

    # Now tighten to full drop: portless GRE flow must ALSO be evicted!
    fw_exec(ns_fw, [{"action": "drop"}])
    ct_final = run_cmd(["conntrack", "-L", "--family", "ipv4"], ns=ns_fw).stdout
    assert "10.137.0.10" not in ct_final, f"Portless GRE conntrack survived full drop: {ct_final}"
