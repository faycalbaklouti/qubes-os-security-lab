import json
import os
import pathlib
import subprocess
import sys
import time
import types
import logging

import pytest

SRC = pathlib.Path(os.environ["QUBES_SRC"]).resolve()
sys.path.insert(0, str(SRC))

qubesdb_stub = types.ModuleType("qubesdb")
class FakeQubesDB:
    def read(self, k): return None
    def write(self, k, v): pass
    def rm(self, k): pass
qubesdb_stub.QubesDB = FakeQubesDB
qubesdb_stub.Error = Exception
sys.modules["qubesdb"] = qubesdb_stub

import qubesagent.firewall as qfw

TAG = os.environ.get("NS_TAG", f"qh1204_{os.getpid()}")
NS_VM = f"{TAG}_vm"
NS_FW = f"{TAG}_fw"
NS_EXT = f"{TAG}_ext"


def run_cmd(args, ns=None, inp=None, check=True):
    cmd = (["ip", "netns", "exec", ns] if ns else []) + list(args)
    res = subprocess.run(cmd, input=inp, text=True, capture_output=True, timeout=30)
    if check and res.returncode != 0:
        raise AssertionError(f"cmd failed {cmd}: {res.stdout}\n{res.stderr}")
    return res


def get_counter(ns, name):
    res = run_cmd(["nft", "-j", "list", "counter", "ip6", "ext_obs", name], ns=ns)
    for item in json.loads(res.stdout)["nftables"]:
        if "counter" in item:
            return item["counter"]["packets"]
    raise AssertionError(f"counter {name} missing")


def test_ipv6_exthdr_padn_cannot_bypass_protocol_drop_rules():
    assert os.geteuid() == 0, "must run as root"
    for ns in (NS_VM, NS_FW, NS_EXT):
        subprocess.run(["ip", "netns", "del", ns], capture_output=True)
    try:
        for ns in (NS_VM, NS_FW, NS_EXT):
            run_cmd(["ip", "netns", "add", ns])
            run_cmd(["ip", "link", "set", "lo", "up"], ns=ns)
        run_cmd(["ip", "link", "add", "vif10.0", "netns", NS_FW, "type", "veth",
                 "peer", "name", "eth0", "netns", NS_VM])
        run_cmd(["ip", "link", "add", "eth0", "netns", NS_FW, "type", "veth",
                 "peer", "name", "eth0", "netns", NS_EXT])

        run_cmd(["sysctl", "-qw", "net.ipv6.conf.all.forwarding=1"], ns=NS_FW)

        run_cmd(["ip", "-6", "addr", "add", "fd09:24ef:4179::a89:a/128", "dev", "eth0", "nodad"], ns=NS_VM)
        run_cmd(["ip", "link", "set", "eth0", "up"], ns=NS_VM)
        run_cmd(["ip", "-6", "route", "add", "fd09:24ef:4179::a89:1/128", "dev", "eth0"], ns=NS_VM)
        run_cmd(["ip", "-6", "route", "add", "default", "via", "fd09:24ef:4179::a89:1", "dev", "eth0", "onlink"], ns=NS_VM)

        run_cmd(["ip", "link", "set", "vif10.0", "group", "2", "up"], ns=NS_FW)
        run_cmd(["ip", "link", "set", "eth0", "group", "1", "up"], ns=NS_FW)
        run_cmd(["ip", "-6", "addr", "add", "fd09:24ef:4179::a89:1/128", "dev", "vif10.0", "nodad"], ns=NS_FW)
        run_cmd(["ip", "-6", "route", "add", "fd09:24ef:4179::a89:a/128", "dev", "vif10.0"], ns=NS_FW)
        run_cmd(["ip", "-6", "addr", "add", "2001:db8:1::1/64", "dev", "eth0", "nodad"], ns=NS_FW)

        run_cmd(["ip", "link", "set", "eth0", "up"], ns=NS_EXT)
        run_cmd(["ip", "-6", "addr", "add", "2001:db8:1::2/64", "dev", "eth0", "nodad"], ns=NS_EXT)
        run_cmd(["ip", "-6", "route", "add", "default", "via", "2001:db8:1::1", "dev", "eth0"], ns=NS_EXT)

        # Build nft rules from real NftablesWorker
        class CollectNftWorker(qfw.NftablesWorker):
            def __init__(self):
                self.qdb = FakeQubesDB()
                self.log = logging.getLogger("h12_04")
                self.chains = {4: set(), 6: set()}
                self.snippets = []
            def run_nft(self, s):
                self.snippets.append(s)
            @staticmethod
            def dns_addresses(family=None):
                return []

        w = CollectNftWorker()
        w.init()
        chain = w.chain_for_addr("fd09:24ef:4179::a89:a")
        w.create_chain("fd09:24ef:4179::a89:a", chain, 6)
        rules_nft, _ = w.prepare_rules(chain, [
            {"proto": "udp", "action": "drop"},
            {"proto": "tcp", "dstports": "80-80", "action": "drop"},
            {"action": "accept"},
        ], 6)

        full_nft = "\n".join([
            (SRC / "network/qubes-antispoof.nft").read_text(),
            (SRC / "network/qubes-ipv6.nft").read_text(),
            *w.snippets,
            rules_nft,
            'add element ip6 qubes allowed { "vif10.0" . fd09:24ef:4179::a89:a }',
            'add element ip6 qubes downstream { fd09:24ef:4179::a89:a }',
        ])
        run_cmd(["nft", "-c", "-f", "-"], ns=NS_FW, inp=full_nft)
        run_cmd(["nft", "-f", "-"], ns=NS_FW, inp=full_nft)

        ext_obs = """
table ip6 ext_obs {
  counter udp_rx {}
  counter tcp80_rx {}
  counter tcp443_rx {}
  chain in_obs {
    type filter hook input priority 0; policy accept;
    udp dport 9999 counter name udp_rx
    tcp dport 80 counter name tcp80_rx
    tcp dport 443 counter name tcp443_rx
  }
}
"""
        run_cmd(["nft", "-f", "-"], ns=NS_EXT, inp=ext_obs)

        # Send plain UDP (blocked), IPV6_DSTOPTS PadN UDP & TCP:80 (must ALSO be blocked!),
        # IPV6_HOPOPTS PadN UDP (must ALSO be blocked!), and allowed TCP:443 (must pass!)
        sender = """
import socket
padn = bytes([0, 0, 1, 4, 0, 0, 0, 0])

# 1. Plain UDP (control)
s0 = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
try: s0.sendto(b"plain", ("2001:db8:1::2", 9999))
except OSError: pass

# 2. Destination Options PadN UDP
s1 = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
s1.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, padn)
try: s1.sendto(b"dstopts", ("2001:db8:1::2", 9999))
except OSError: pass

# 3. Hop-by-Hop Options PadN UDP
s2 = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
s2.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_HOPOPTS, padn)
try: s2.sendto(b"hopopts", ("2001:db8:1::2", 9999))
except OSError: pass

# 4. Destination Options PadN TCP:80
t80 = socket.socket(socket.AF_INET6, socket.SOCK_STREAM)
t80.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, padn)
t80.settimeout(0.15)
try: t80.connect(("2001:db8:1::2", 80))
except OSError: pass

# 5. Allowed TCP:443 with Destination Options (sentinel proving forwarding works)
t443 = socket.socket(socket.AF_INET6, socket.SOCK_STREAM)
t443.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, padn)
t443.settimeout(0.15)
try: t443.connect(("2001:db8:1::2", 443))
except OSError: pass
"""
        run_cmd([sys.executable, "-c", sender], ns=NS_VM)
        time.sleep(0.05)

        udp_rx = get_counter(NS_EXT, "udp_rx")
        tcp80_rx = get_counter(NS_EXT, "tcp80_rx")
        tcp443_rx = get_counter(NS_EXT, "tcp443_rx")
        assert tcp443_rx >= 1, "Allowed TCP:443 sentinel did not reach ext"
        assert udp_rx == 0, f"IPv6 extension-header UDP bypassed drop rule: udp_rx={udp_rx}"
        assert tcp80_rx == 0, f"IPv6 extension-header TCP:80 bypassed drop rule: tcp80_rx={tcp80_rx}"
    finally:
        for ns in (NS_VM, NS_FW, NS_EXT):
            subprocess.run(["ip", "netns", "del", ns], capture_output=True)
