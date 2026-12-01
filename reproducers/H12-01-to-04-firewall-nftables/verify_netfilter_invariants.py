#!/usr/bin/env python3
"""
Defensive local netns verification of Qubes OS 4.3.2 nftables invariants.
Uses temporary named netns qsr_* cleaned up via finally blocks (zero host/VM impact).
"""
import os
import subprocess
import sys
import time

SRC_DIR = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-agent-linux"
sys.path.insert(0, SRC_DIR)
sys.path.insert(0, os.path.join(SRC_DIR, "test-packages"))

from qubesagent.test_firewall import NftablesWorker

def run_cmd(args, input_str=None, check=True):
    r = subprocess.run(
        args, check=False, text=True, input=input_str,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT
    )
    if check and r.returncode != 0:
        print("CMD FAILED:", args, r.stdout)
        raise RuntimeError(r.stdout)
    return r

def test_c1_ipv6_exthdr():
    print("=== NETNS VERIFICATION C1: IPv6 nexthdr vs meta l4proto ===")
    w = NftablesWorker()
    w.init()
    init_nft = w.loaded_rules[0]
    w.loaded_rules.clear()
    w.create_chain("fd09:24ef:4179::a89:a", "qbs-fd09-24ef-4179--a89-a", 6)
    chain_nft = w.loaded_rules[0]

    rules = [
        {"proto": "udp", "action": "drop"},
        {"proto": "tcp", "dstports": "80-80", "action": "drop"},
        {"action": "accept"},
    ]
    unpatched_rules_nft, _ = w.prepare_rules("qbs-fd09-24ef-4179--a89-a", rules, 6)
    patched_rules_nft = unpatched_rules_nft.replace("ip6 nexthdr ", "meta l4proto ")

    antispoof_nft = open(os.path.join(SRC_DIR, "network/qubes-antispoof.nft")).read()
    ipv6_nft = open(os.path.join(SRC_DIR, "network/qubes-ipv6.nft")).read()

    pid = os.getpid()
    ns_vm, ns_fw, ns_ext = f"qsr_vm_{pid}", f"qsr_fw_{pid}", f"qsr_ext_{pid}"

    for label, rules_nft in [("UNPATCHED (ip6 nexthdr)", unpatched_rules_nft), ("PATCHED (meta l4proto)", patched_rules_nft)]:
        try:
            for ns in (ns_vm, ns_fw, ns_ext):
                run_cmd(["sudo", "ip", "netns", "add", ns])
            run_cmd(["sudo", "ip", "link", "add", "vif10.0", "netns", ns_fw, "type", "veth", "peer", "name", "eth0", "netns", ns_vm])
            run_cmd(["sudo", "ip", "link", "add", "eth0", "netns", ns_fw, "type", "veth", "peer", "name", "eth0", "netns", ns_ext])

            for sysctl_kv in ("net.ipv6.max_hbh_opts_length=0", "net.ipv6.max_dst_opts_length=0", "net.ipv6.conf.all.forwarding=1"):
                run_cmd(["sudo", "ip", "netns", "exec", ns_fw, "sysctl", "-qw", sysctl_kv], check=sysctl_kv.endswith("forwarding=1"))

            run_cmd(["sudo", "ip", "-n", ns_vm, "addr", "add", "fd09:24ef:4179::a89:a/128", "dev", "eth0", "nodad"])
            run_cmd(["sudo", "ip", "-n", ns_vm, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_vm, "link", "set", "eth0", "up"])
            run_cmd(["sudo", "ip", "-n", ns_vm, "route", "add", "fd09:24ef:4179::a89:1/128", "dev", "eth0"])
            run_cmd(["sudo", "ip", "-n", ns_vm, "route", "add", "default", "via", "fd09:24ef:4179::a89:1", "dev", "eth0", "onlink"])

            run_cmd(["sudo", "ip", "-n", ns_fw, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_fw, "link", "set", "vif10.0", "group", "2", "up"])
            run_cmd(["sudo", "ip", "-n", ns_fw, "link", "set", "eth0", "group", "1", "up"])
            run_cmd(["sudo", "ip", "-n", ns_fw, "addr", "add", "fd09:24ef:4179::a89:1/128", "dev", "vif10.0", "nodad"])
            run_cmd(["sudo", "ip", "-n", ns_fw, "route", "add", "fd09:24ef:4179::a89:a/128", "dev", "vif10.0"])
            run_cmd(["sudo", "ip", "-n", ns_fw, "addr", "add", "2001:db8:1::1/64", "dev", "eth0", "nodad"])

            run_cmd(["sudo", "ip", "-n", ns_ext, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_ext, "link", "set", "eth0", "up"])
            run_cmd(["sudo", "ip", "-n", ns_ext, "addr", "add", "2001:db8:1::2/64", "dev", "eth0", "nodad"])
            run_cmd(["sudo", "ip", "-n", ns_ext, "route", "add", "default", "via", "2001:db8:1::1", "dev", "eth0"])

            full_nft = "\n".join([
                antispoof_nft, ipv6_nft, init_nft, chain_nft, rules_nft,
                'add element ip6 qubes allowed { "vif10.0" . fd09:24ef:4179::a89:a }',
                'add element ip6 qubes downstream { fd09:24ef:4179::a89:a }',
            ])
            run_cmd(["sudo", "ip", "netns", "exec", ns_fw, "nft", "-f", "-"], input_str=full_nft)

            ext_nft = """
table ip6 ext_cnt {
  counter udp_rx {}
  counter tcp80_rx {}
  chain in_cnt {
    type filter hook input priority 0; policy accept;
    udp dport 9999 counter name udp_rx
    tcp dport 80 counter name tcp80_rx
  }
}
"""
            run_cmd(["sudo", "ip", "netns", "exec", ns_ext, "nft", "-f", "-"], input_str=ext_nft)

            send_plain = """
import socket
s = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
try: s.sendto(b"plain", ("2001:db8:1::2", 9999))
except OSError: pass
"""
            run_cmd(["sudo", "ip", "netns", "exec", ns_vm, "python3", "-c", send_plain])
            c_plain = run_cmd(["sudo", "ip", "netns", "exec", ns_ext, "nft", "list", "counter", "ip6", "ext_cnt", "udp_rx"]).stdout

            send_dstopts = """
import socket
# Valid RFC 8200 8-byte Destination Options header: NextHdr(0), HdrExtLen(0 -> 8 bytes), PadN(type=1, len=4, 4 zeros)
opt = bytes([0, 0, 1, 4, 0, 0, 0, 0])
s = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
try: s.sendto(b"dstopts", ("2001:db8:1::2", 9999))
except OSError: pass

t = socket.socket(socket.AF_INET6, socket.SOCK_STREAM)
t.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, opt)
t.settimeout(0.2)
try: t.connect(("2001:db8:1::2", 80))
except OSError: pass
"""
            run_cmd(["sudo", "ip", "netns", "exec", ns_vm, "python3", "-c", send_dstopts])
            time.sleep(0.05)
            c_udp = run_cmd(["sudo", "ip", "netns", "exec", ns_ext, "nft", "list", "counter", "ip6", "ext_cnt", "udp_rx"]).stdout
            c_tcp = run_cmd(["sudo", "ip", "netns", "exec", ns_ext, "nft", "list", "counter", "ip6", "ext_cnt", "tcp80_rx"]).stdout
            print(f"[{label}]")
            print("  after plain UDP:", [l.strip() for l in c_plain.splitlines() if "packets" in l][0])
            print("  after IPV6_DSTOPTS UDP:", [l.strip() for l in c_udp.splitlines() if "packets" in l][0])
            print("  after IPV6_DSTOPTS TCP:80:", [l.strip() for l in c_tcp.splitlines() if "packets" in l][0])
        finally:
            for ns in (ns_vm, ns_fw, ns_ext):
                run_cmd(["sudo", "ip", "netns", "del", ns], check=False)

def test_c3_upstream_forward():
    print("\n=== NETNS VERIFICATION C3: Upstream eth0 -> VPN/LAN Forward & Masquerade ===")
    w = NftablesWorker()
    w.init()
    init_nft = w.loaded_rules[0]

    antispoof_nft = open(os.path.join(SRC_DIR, "network/qubes-antispoof.nft")).read()
    ipv4_unpatched = open(os.path.join(SRC_DIR, "network/qubes-ipv4.nft")).read()
    ipv4_patched = ipv4_unpatched.replace(
        "type filter hook forward priority filter; policy accept;\n      jump custom-forward\n      ct state invalid counter drop\n      ct state related,established accept\n      oifgroup 2 counter drop",
        "type filter hook forward priority filter; policy drop;\n      jump custom-forward\n      ct state invalid counter drop\n      ct state related,established accept\n      oifgroup 2 counter drop\n      iifgroup 2 accept"
    )

    pid = os.getpid()
    ns_up, ns_vpn, ns_corp, ns_app = f"qsr_up_{pid}", f"qsr_vpn_{pid}", f"qsr_corp_{pid}", f"qsr_app_{pid}"

    for label, ipv4_nft, dnat_iif in [("UNPATCHED", ipv4_unpatched, ""), ("PATCHED", ipv4_patched, "iifgroup 2 ")]:
        try:
            for ns in (ns_up, ns_vpn, ns_corp, ns_app):
                run_cmd(["sudo", "ip", "netns", "add", ns])
            run_cmd(["sudo", "ip", "link", "add", "eth0", "netns", ns_vpn, "type", "veth", "peer", "name", "vif_vpn", "netns", ns_up])
            run_cmd(["sudo", "ip", "link", "add", "wg0", "netns", ns_vpn, "type", "veth", "peer", "name", "eth0", "netns", ns_corp])
            run_cmd(["sudo", "ip", "link", "add", "vif20.0", "netns", ns_vpn, "type", "veth", "peer", "name", "eth0", "netns", ns_app])

            run_cmd(["sudo", "ip", "-n", ns_vpn, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "link", "set", "eth0", "group", "1", "up"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "link", "set", "wg0", "group", "0", "up"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "link", "set", "vif20.0", "group", "2", "up"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "addr", "add", "10.137.0.20/32", "dev", "eth0"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "route", "add", "10.138.1.1", "dev", "eth0", "scope", "link"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "route", "add", "default", "via", "10.138.1.1", "dev", "eth0", "onlink"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "addr", "add", "10.99.0.1/24", "dev", "wg0"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "addr", "add", "10.137.0.20/32", "dev", "vif20.0"])
            run_cmd(["sudo", "ip", "-n", ns_vpn, "route", "add", "10.137.0.50/32", "dev", "vif20.0"])
            for kv in ("net.ipv4.ip_forward=1", "net.ipv4.conf.all.rp_filter=1", "net.ipv4.conf.eth0.rp_filter=1"):
                run_cmd(["sudo", "ip", "netns", "exec", ns_vpn, "sysctl", "-qw", kv])

            run_cmd(["sudo", "ip", "-n", ns_up, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_up, "link", "set", "vif_vpn", "up"])
            run_cmd(["sudo", "ip", "-n", ns_up, "addr", "add", "10.138.1.1/32", "dev", "vif_vpn"])
            run_cmd(["sudo", "ip", "-n", ns_up, "route", "add", "10.137.0.20/32", "dev", "vif_vpn", "scope", "link"])
            run_cmd(["sudo", "ip", "-n", ns_up, "route", "add", "10.99.0.0/24", "via", "10.137.0.20", "dev", "vif_vpn"])
            run_cmd(["sudo", "ip", "-n", ns_up, "route", "add", "10.139.1.1/32", "via", "10.137.0.20", "dev", "vif_vpn"])

            run_cmd(["sudo", "ip", "-n", ns_corp, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_corp, "link", "set", "eth0", "up"])
            run_cmd(["sudo", "ip", "-n", ns_corp, "addr", "add", "10.99.0.2/24", "dev", "eth0"])

            run_cmd(["sudo", "ip", "-n", ns_app, "link", "set", "lo", "up"])
            run_cmd(["sudo", "ip", "-n", ns_app, "link", "set", "eth0", "up"])
            run_cmd(["sudo", "ip", "-n", ns_app, "addr", "add", "10.137.0.50/32", "dev", "eth0"])
            run_cmd(["sudo", "ip", "-n", ns_app, "route", "add", "10.137.0.20", "dev", "eth0", "scope", "link"])
            run_cmd(["sudo", "ip", "-n", ns_app, "route", "add", "default", "via", "10.137.0.20", "dev", "eth0", "onlink"])

            vpn_nft = "\n".join([
                antispoof_nft, ipv4_nft, init_nft,
                f"""
table ip qubes {{
  chain dnat-dns {{
    type nat hook prerouting priority dstnat; policy accept;
    {dnat_iif}ip daddr 10.139.1.1 udp dport 53 dnat to 10.99.0.2
  }}
}}
add element ip qubes allowed {{ "vif20.0" . 10.137.0.50 }}
add element ip qubes downstream {{ 10.137.0.50 }}
table ip qubes-firewall {{
  chain prerouting {{ iifname != "vif*" ip saddr {{ 10.137.0.50 }} drop; }}
  chain postrouting {{ oifname != "vif*" ip daddr {{ 10.137.0.50 }} drop; }}
  chain qbs-10-137-0-50 {{ accept; }}
  chain qubes-forward {{ ip saddr 10.137.0.50 jump qbs-10-137-0-50; }}
}}
"""
            ])
            run_cmd(["sudo", "ip", "netns", "exec", ns_vpn, "nft", "-f", "-"], input_str=vpn_nft)

            corp_nft = """
table ip corp_cnt {
  counter from_vpn_masq {}
  counter dns_from_vpn_masq {}
  chain in_cnt {
    type filter hook input priority 0; policy accept;
    ip saddr 10.99.0.1 udp dport 8888 counter name from_vpn_masq
    ip saddr 10.99.0.1 udp dport 53 counter name dns_from_vpn_masq
  }
}
"""
            run_cmd(["sudo", "ip", "netns", "exec", ns_corp, "nft", "-f", "-"], input_str=corp_nft)

            probe = """
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.sendto(b"probe", ("10.99.0.2", 8888))
s.sendto(b"dnsprobe", ("10.139.1.1", 53))
"""
            run_cmd(["sudo", "ip", "netns", "exec", ns_up, "python3", "-c", probe])
            time.sleep(0.05)
            c1 = run_cmd(["sudo", "ip", "netns", "exec", ns_corp, "nft", "list", "counter", "ip", "corp_cnt", "from_vpn_masq"]).stdout
            c2 = run_cmd(["sudo", "ip", "netns", "exec", ns_corp, "nft", "list", "counter", "ip", "corp_cnt", "dns_from_vpn_masq"]).stdout
            ping_res = run_cmd(["sudo", "ip", "netns", "exec", ns_app, "ping", "-c", "1", "-W", "1", "10.99.0.2"], check=False)
            print(f"[{label}]")
            print("  upstream->VPN masqueraded:", [l.strip() for l in c1.splitlines() if "packets" in l][0])
            print("  upstream->dnat-dns->VPN masqueraded:", [l.strip() for l in c2.splitlines() if "packets" in l][0])
            print("  legitimate downstream AppVM->VPN ping rc:", ping_res.returncode)
        finally:
            for ns in (ns_up, ns_vpn, ns_corp, ns_app):
                run_cmd(["sudo", "ip", "netns", "del", ns], check=False)

def test_c2b_icmp_conntrack_persist():
    print("\n=== NETNS VERIFICATION C2B: Established ICMP flow survives qvm-firewall drop-all reload ===")
    w = NftablesWorker()
    w.init()
    init_nft = w.loaded_rules[0]
    antispoof_nft = open(os.path.join(SRC_DIR, "network/qubes-antispoof.nft")).read()
    ipv4_nft = open(os.path.join(SRC_DIR, "network/qubes-ipv4.nft")).read()

    pid = os.getpid()
    ns_vm, ns_fw, ns_ext = f"qsr_vm_{pid}", f"qsr_fw_{pid}", f"qsr_ext_{pid}"
    try:
        for ns in (ns_vm, ns_fw, ns_ext):
            run_cmd(["sudo", "ip", "netns", "add", ns])
        run_cmd(["sudo", "ip", "link", "add", "vif10.0", "netns", ns_fw, "type", "veth", "peer", "name", "eth0", "netns", ns_vm])
        run_cmd(["sudo", "ip", "link", "add", "eth0", "netns", ns_fw, "type", "veth", "peer", "name", "eth0", "netns", ns_ext])

        run_cmd(["sudo", "ip", "-n", ns_vm, "link", "set", "lo", "up"])
        run_cmd(["sudo", "ip", "-n", ns_vm, "link", "set", "eth0", "up"])
        run_cmd(["sudo", "ip", "-n", ns_vm, "addr", "add", "10.137.0.10/32", "dev", "eth0"])
        run_cmd(["sudo", "ip", "-n", ns_vm, "route", "add", "10.138.1.1", "dev", "eth0", "scope", "link"])
        run_cmd(["sudo", "ip", "-n", ns_vm, "route", "add", "default", "via", "10.138.1.1", "dev", "eth0", "onlink"])

        run_cmd(["sudo", "ip", "-n", ns_fw, "link", "set", "lo", "up"])
        run_cmd(["sudo", "ip", "-n", ns_fw, "link", "set", "vif10.0", "group", "2", "up"])
        run_cmd(["sudo", "ip", "-n", ns_fw, "link", "set", "eth0", "group", "1", "up"])
        run_cmd(["sudo", "ip", "-n", ns_fw, "addr", "add", "10.138.1.1/32", "dev", "vif10.0"])
        run_cmd(["sudo", "ip", "-n", ns_fw, "route", "add", "10.137.0.10/32", "dev", "vif10.0"])
        run_cmd(["sudo", "ip", "-n", ns_fw, "addr", "add", "198.51.100.1/24", "dev", "eth0"])
        run_cmd(["sudo", "ip", "netns", "exec", ns_fw, "sysctl", "-qw", "net.ipv4.ip_forward=1"])

        run_cmd(["sudo", "ip", "-n", ns_ext, "link", "set", "lo", "up"])
        run_cmd(["sudo", "ip", "-n", ns_ext, "link", "set", "eth0", "up"])
        run_cmd(["sudo", "ip", "-n", ns_ext, "addr", "add", "198.51.100.2/24", "dev", "eth0"])
        run_cmd(["sudo", "ip", "-n", ns_ext, "route", "add", "default", "via", "198.51.100.1", "dev", "eth0"])

        fw_nft = "\n".join([
            antispoof_nft, ipv4_nft, init_nft,
            'add element ip qubes allowed { "vif10.0" . 10.137.0.10 }',
            'add element ip qubes downstream { 10.137.0.10 }',
            'table ip qubes-firewall {\n  chain qbs-10-137-0-10 { accept; }\n  chain qubes-forward { ip saddr 10.137.0.10 jump qbs-10-137-0-10; }\n}',
        ])
        run_cmd(["sudo", "ip", "netns", "exec", ns_fw, "nft", "-f", "-"], input_str=fw_nft)

        icmp_script = """
import socket, struct, sys
seq = int(sys.argv[1])
msg = sys.argv[2].encode()
def csum(b):
    if len(b) % 2: b += b"\\x00"
    s = sum(struct.unpack("!" + "H"*(len(b)//2), b))
    s = (s >> 16) + (s & 0xffff)
    s += s >> 16
    return (~s) & 0xffff
s = socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_ICMP)
hdr = struct.pack("!BBHHH", 8, 0, 0, 0x4242, seq)
pkt = struct.pack("!BBHHH", 8, 0, csum(hdr + msg), 0x4242, seq) + msg
s.sendto(pkt, ("198.51.100.2", 0))
s.settimeout(1.0)
resp = s.recv(1024)
print("ECHO_REPLY_OK" if msg in resp and resp[20] == 0 else "BLOCKED")
"""
        r1 = run_cmd(["sudo", "ip", "netns", "exec", ns_vm, "python3", "-c", icmp_script, "1", "before-lockdown"]).stdout.strip()

        lock_nft = "flush chain ip qubes-firewall qbs-10-137-0-10\ntable ip qubes-firewall {\n  chain qbs-10-137-0-10 { reject with icmp type admin-prohibited; }\n}\n"
        run_cmd(["sudo", "ip", "netns", "exec", ns_fw, "nft", "-f", "-"], input_str=lock_nft)

        new_ping = run_cmd(["sudo", "ip", "netns", "exec", ns_vm, "ping", "-c", "1", "-W", "1", "198.51.100.2"], check=False)
        r2 = run_cmd(["sudo", "ip", "netns", "exec", ns_vm, "python3", "-c", icmp_script, "2", "after-drop-all-lockdown"]).stdout.strip()
        print(f"  before lockdown: {r1}")
        print(f"  after drop-all lockdown (new ICMP id): rc={new_ping.returncode} (blocked)")
        print(f"  after drop-all lockdown (existing ICMP id=0x4242): {r2}")
    finally:
        for ns in (ns_vm, ns_fw, ns_ext):
            run_cmd(["sudo", "ip", "netns", "del", ns], check=False)

if __name__ == "__main__":
    test_c1_ipv6_exthdr()
    test_c3_upstream_forward()
    test_c2b_icmp_conntrack_persist()
