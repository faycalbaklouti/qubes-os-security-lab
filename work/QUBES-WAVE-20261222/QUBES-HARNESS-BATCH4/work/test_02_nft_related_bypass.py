#!/usr/bin/env python3
import ctypes
import hashlib
import os
import select
import socket
import struct
import subprocess
import sys
import uuid

TREE_R44 = "<lanes>/qubeswave/trees/r44/qubes-core-agent-linux"
TREE_R43 = "<lanes>/qubeswave/trees/r43/qubes-core-agent-linux"

IPV4_NFT_R44 = f"{TREE_R44}/network/qubes-ipv4.nft"
IPV6_NFT_R44 = f"{TREE_R44}/network/qubes-ipv6.nft"
ANTISPOOF_NFT_R44 = f"{TREE_R44}/network/qubes-antispoof.nft"

IPV4_NFT_R43 = f"{TREE_R43}/network/qubes-ipv4.nft"
IPV6_NFT_R43 = f"{TREE_R43}/network/qubes-ipv6.nft"
ANTISPOOF_NFT_R43 = f"{TREE_R43}/network/qubes-antispoof.nft"


def sha256(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def csum16(data: bytes) -> int:
    if len(data) % 2:
        data += b"\x00"
    s = sum(struct.unpack(f"!{len(data) // 2}H", data))
    while s >> 16:
        s = (s & 0xFFFF) + (s >> 16)
    return (~s) & 0xFFFF


def build_ipv4_hdr(
    src: str, dst: str, proto: int, payload_len: int, ident: int = 0x1111, ttl: int = 64
) -> bytes:
    hdr = struct.pack(
        "!BBHHHBBH4s4s",
        0x45,
        0,
        20 + payload_len,
        ident,
        0,
        ttl,
        proto,
        0,
        socket.inet_aton(src),
        socket.inet_aton(dst),
    )
    chk = csum16(hdr)
    return hdr[:10] + struct.pack("!H", chk) + hdr[12:]


def build_icmp4_msg(icmp_type: int, code: int, ident: int, seq: int, payload: bytes) -> bytes:
    hdr = struct.pack("!BBHHH", icmp_type, code, 0, ident, seq) + payload
    chk = csum16(hdr)
    return struct.pack("!BBHHH", icmp_type, code, chk, ident, seq) + payload


def build_udp_hdr(
    src: str, dst: str, sport: int, dport: int, payload: bytes
) -> bytes:
    length = 8 + len(payload)
    pseudo = struct.pack(
        "!4s4sBBH",
        socket.inet_aton(src),
        socket.inet_aton(dst),
        0,
        socket.IPPROTO_UDP,
        length,
    )
    hdr = struct.pack("!HHHH", sport, dport, length, 0)
    chk = csum16(pseudo + hdr + payload) or 0xFFFF
    return struct.pack("!HHHH", sport, dport, length, chk) + payload


def build_forged_icmp4_unreach(
    outer_src: str, outer_dst: str, inner_pkt: bytes, marker: bytes
) -> bytes:
    icmp_body = inner_pkt + marker
    icmp_hdr = struct.pack("!BBHI", 3, 3, 0, 0) + icmp_body
    chk = csum16(icmp_hdr)
    icmp_pkt = struct.pack("!BBHI", 3, 3, chk, 0) + icmp_body
    return build_ipv4_hdr(outer_src, outer_dst, socket.IPPROTO_ICMP, len(icmp_pkt)) + icmp_pkt


def build_ipv6_hdr(
    src: str, dst: str, nxt: int, payload_len: int, hlim: int = 64
) -> bytes:
    return struct.pack(
        "!IHBB16s16s",
        0x60000000,
        payload_len,
        nxt,
        hlim,
        socket.inet_pton(socket.AF_INET6, src),
        socket.inet_pton(socket.AF_INET6, dst),
    )


def icmp6_csum(src: str, dst: str, icmp6_pkt: bytes) -> int:
    pseudo = (
        socket.inet_pton(socket.AF_INET6, src)
        + socket.inet_pton(socket.AF_INET6, dst)
        + struct.pack("!I3xB", len(icmp6_pkt), socket.IPPROTO_ICMPV6)
    )
    return csum16(pseudo + icmp6_pkt)


def build_icmp6_echo(
    src: str, dst: str, icmp_type: int, ident: int, seq: int, payload: bytes
) -> bytes:
    raw = struct.pack("!BBHHH", icmp_type, 0, 0, ident, seq) + payload
    chk = icmp6_csum(src, dst, raw)
    return struct.pack("!BBHHH", icmp_type, 0, chk, ident, seq) + payload


def build_icmp6_unreach_payload(
    outer_src: str, outer_dst: str, inner_ipv6_pkt: bytes, marker: bytes
) -> bytes:
    raw = struct.pack("!BBHI", 1, 4, 0, 0) + inner_ipv6_pkt + marker
    chk = icmp6_csum(outer_src, outer_dst, raw)
    return struct.pack("!BBHI", 1, 4, chk, 0) + inner_ipv6_pkt + marker


def run(cmd: list[str], check: bool = True) -> subprocess.CompletedProcess:
    r = subprocess.run(cmd, capture_output=True, text=True)
    if check and r.returncode != 0:
        raise RuntimeError(f"cmd={cmd} rc={r.returncode} stderr={r.stderr}")
    return r


def ns_run(ns: str, cmd: list[str], check: bool = True) -> subprocess.CompletedProcess:
    return run(["ip", "netns", "exec", ns] + cmd, check=check)


def configure_qubes_firewall_in_ns(
    ns: str,
    rules_map: dict,
    connected_v4: list[str],
    connected_v6: list[str],
    do_init: bool = True,
) -> None:
    code = "\n".join(
        [
            "import sys, types",
            "qdb_mod = types.ModuleType('qubesdb')",
            "qdb_mod.QubesDB = lambda: types.SimpleNamespace(read=lambda k: None)",
            "sys.modules['qubesdb'] = qdb_mod",
            f"sys.path.insert(0, {TREE_R44!r})",
            "from qubesagent.firewall import NftablesWorker",
            "class HarnessFirewallWorker(NftablesWorker):",
            "    def get_connected_ips(self, family):",
            f"        return {connected_v6!r} if family == 6 else {connected_v4!r}",
            "    def dns_addresses(self, family):",
            "        return []",
            "    def conntrack_get_connections(self, family, source):",
            "        return []",
            "    def update_dns_info(self, source, dns):",
            "        pass",
            "w = HarnessFirewallWorker()",
            f"if {do_init!r}:",
            "    w.init()",
            "w.update_connected_ips(4)",
            "w.update_connected_ips(6)",
            f"for addr, rules in {rules_map!r}.items():",
            f"    if not {do_init!r}:",
            "        w.chains[6 if ':' in addr else 4].add(w.chain_for_addr(addr))",
            "    w.apply_rules(addr, rules)",
        ]
    )
    ns_run(ns, [sys.executable, "-c", code])


def get_mac(ns: str, dev: str) -> str:
    return ns_run(ns, ["cat", f"/sys/class/net/{dev}/address"]).stdout.strip()


def setup_topology(names: dict[str, str]) -> None:
    for ns in names.values():
        run(["ip", "netns", "add", ns])
        ns_run(ns, ["ip", "link", "set", "lo", "up"])

    ns_run(names["a"], ["ip", "link", "add", "eth0", "type", "veth", "peer", "name", "vif1.0", "netns", names["fw"]])
    ns_run(names["b"], ["ip", "link", "add", "eth0", "type", "veth", "peer", "name", "vif2.0", "netns", names["fw"]])
    ns_run(names["fw"], ["ip", "link", "add", "eth0", "type", "veth", "peer", "name", "vif3.0", "netns", names["net"]])
    ns_run(names["net"], ["ip", "link", "add", "wan0", "type", "veth", "peer", "name", "eth0", "netns", names["wan"]])

    for ns in (names["fw"], names["net"]):
        ns_run(ns, ["sysctl", "-qw", "net.ipv4.ip_forward=1"])
        ns_run(ns, ["sysctl", "-qw", "net.ipv6.conf.all.forwarding=1"])

    for ns in names.values():
        ns_run(ns, ["sysctl", "-qw", "net.ipv6.conf.all.accept_dad=0"])
        ns_run(ns, ["sysctl", "-qw", "net.ipv6.conf.default.accept_dad=0"])

    for ns_key, v4, v6 in [
        ("a", "10.137.0.10", "fd09:24ef:4179::a"),
        ("b", "10.137.0.11", "fd09:24ef:4179::b"),
    ]:
        ns_run(names[ns_key], ["ip", "link", "set", "eth0", "up"])
        ns_run(names[ns_key], ["ip", "addr", "add", f"{v4}/32", "dev", "eth0"])
        ns_run(names[ns_key], ["ip", "route", "add", "10.137.0.5/32", "dev", "eth0"])
        ns_run(names[ns_key], ["ip", "route", "add", "default", "via", "10.137.0.5", "dev", "eth0"])
        ns_run(names[ns_key], ["ip", "-6", "addr", "add", f"{v6}/128", "dev", "eth0", "nodad"])
        ns_run(names[ns_key], ["ip", "-6", "route", "add", "fd09:24ef:4179::5/128", "dev", "eth0"])
        ns_run(names[ns_key], ["ip", "-6", "route", "add", "default", "via", "fd09:24ef:4179::5", "dev", "eth0"])

    for vif, v4, v6 in [
        ("vif1.0", "10.137.0.10", "fd09:24ef:4179::a"),
        ("vif2.0", "10.137.0.11", "fd09:24ef:4179::b"),
    ]:
        ns_run(names["fw"], ["ip", "link", "set", "dev", vif, "group", "2", "up"])
        ns_run(names["fw"], ["ip", "addr", "add", "10.137.0.5/32", "dev", vif])
        ns_run(names["fw"], ["ip", "route", "add", f"{v4}/32", "dev", vif])
        ns_run(names["fw"], ["ip", "-6", "addr", "add", "fd09:24ef:4179::5/128", "dev", vif, "nodad"])
        ns_run(names["fw"], ["ip", "-6", "route", "add", f"{v6}/128", "dev", vif])

    ns_run(names["fw"], ["ip", "link", "set", "dev", "eth0", "group", "1", "up"])
    ns_run(names["fw"], ["ip", "addr", "add", "10.138.1.5/32", "dev", "eth0"])
    ns_run(names["fw"], ["ip", "route", "add", "10.138.1.1/32", "dev", "eth0"])
    ns_run(names["fw"], ["ip", "route", "add", "default", "via", "10.138.1.1", "dev", "eth0"])

    ns_run(names["net"], ["ip", "link", "set", "dev", "vif3.0", "group", "2", "up"])
    ns_run(names["net"], ["ip", "addr", "add", "10.138.1.1/32", "dev", "vif3.0"])
    ns_run(names["net"], ["ip", "route", "add", "10.138.1.5/32", "dev", "vif3.0"])
    ns_run(names["net"], ["ip", "route", "add", "10.137.0.0/24", "via", "10.138.1.5", "dev", "vif3.0"])

    ns_run(names["net"], ["ip", "link", "set", "dev", "wan0", "up"])
    ns_run(names["net"], ["ip", "addr", "add", "198.51.100.1/24", "dev", "wan0"])

    ns_run(names["wan"], ["ip", "link", "set", "dev", "eth0", "up"])
    ns_run(names["wan"], ["ip", "addr", "add", "198.51.100.10/24", "dev", "eth0"])
    ns_run(names["wan"], ["ip", "addr", "add", "198.51.100.99/24", "dev", "eth0"])
    ns_run(names["wan"], ["ip", "route", "add", "default", "via", "198.51.100.1", "dev", "eth0"])

    mac_a = get_mac(names["a"], "eth0")
    mac_b = get_mac(names["b"], "eth0")
    mac_vif1 = get_mac(names["fw"], "vif1.0")
    mac_vif2 = get_mac(names["fw"], "vif2.0")
    mac_fw_eth0 = get_mac(names["fw"], "eth0")
    mac_vif3 = get_mac(names["net"], "vif3.0")

    for gw in ("10.137.0.5", "fd09:24ef:4179::5"):
        ns_run(names["a"], ["ip", "neigh", "replace", gw, "dev", "eth0", "lladdr", mac_vif1, "nud", "permanent"])
        ns_run(names["b"], ["ip", "neigh", "replace", gw, "dev", "eth0", "lladdr", mac_vif2, "nud", "permanent"])
    for vif, mac, v4, v6 in [
        ("vif1.0", mac_a, "10.137.0.10", "fd09:24ef:4179::a"),
        ("vif2.0", mac_b, "10.137.0.11", "fd09:24ef:4179::b"),
    ]:
        ns_run(names["fw"], ["ip", "neigh", "replace", v4, "dev", vif, "lladdr", mac, "nud", "permanent"])
        ns_run(names["fw"], ["ip", "neigh", "replace", v6, "dev", vif, "lladdr", mac, "nud", "permanent"])
    ns_run(names["fw"], ["ip", "neigh", "replace", "10.138.1.1", "dev", "eth0", "lladdr", mac_vif3, "nud", "permanent"])
    ns_run(names["net"], ["ip", "neigh", "replace", "10.138.1.5", "dev", "vif3.0", "lladdr", mac_fw_eth0, "nud", "permanent"])

    for nft_file in (IPV4_NFT_R44, IPV6_NFT_R44, ANTISPOOF_NFT_R44):
        ns_run(names["fw"], ["nft", "-f", nft_file])
        ns_run(names["net"], ["nft", "-f", nft_file])

    ns_run(
        names["fw"],
        [
            "nft",
            'add element ip qubes allowed { "vif1.0" . 10.137.0.10, "vif2.0" . 10.137.0.11 }; '
            "add element ip qubes downstream { 10.137.0.10, 10.137.0.11 }; "
            'add element ip6 qubes allowed { "vif1.0" . fd09:24ef:4179::a, "vif2.0" . fd09:24ef:4179::b }; '
            "add element ip6 qubes downstream { fd09:24ef:4179::a, fd09:24ef:4179::b }",
        ],
    )
    ns_run(
        names["net"],
        [
            "nft",
            'add element ip qubes allowed { "vif3.0" . 10.138.1.5 }; '
            "add element ip qubes downstream { 10.138.1.5 }",
        ],
    )

    configure_qubes_firewall_in_ns(
        names["fw"],
        {
            "10.137.0.10": [{"action": "drop"}],
            "10.137.0.11": [{"action": "drop"}],
            "fd09:24ef:4179::a": [{"action": "drop"}],
            "fd09:24ef:4179::b": [{"action": "drop"}],
        },
        ["10.137.0.10", "10.137.0.11"],
        ["fd09:24ef:4179::a", "fd09:24ef:4179::b"],
        do_init=True,
    )
    configure_qubes_firewall_in_ns(
        names["net"],
        {"10.138.1.5": [{"action": "accept"}]},
        ["10.138.1.5"],
        [],
        do_init=True,
    )


def teardown_topology(names: dict[str, str]) -> None:
    for ns in names.values():
        run(["ip", "netns", "del", ns], check=False)


def open_ns_socket(ns: str, family: int, socktype: int, proto: int) -> socket.socket:
    cur_ns = os.open("/proc/self/ns/net", os.O_RDONLY)
    target_ns = os.open(f"/var/run/netns/{ns}", os.O_RDONLY)
    libc = ctypes.CDLL("libc.so.6", use_errno=True)
    CLONE_NEWNET = 0x40000000
    try:
        if libc.setns(target_ns, CLONE_NEWNET) != 0:
            raise OSError(ctypes.get_errno(), "setns target")
        return socket.socket(family, socktype, proto)
    finally:
        libc.setns(cur_ns, CLONE_NEWNET)
        os.close(target_ns)
        os.close(cur_ns)


def drain_socket(sock: socket.socket) -> None:
    while select.select([sock], [], [], 0.05)[0]:
        sock.recvfrom(4096)


def recv_with_marker(sock: socket.socket, marker: bytes, timeout: float = 0.5) -> tuple[bool, bytes]:
    deadline_step = timeout
    while select.select([sock], [], [], deadline_step)[0]:
        data, _ = sock.recvfrom(4096)
        if marker in data:
            return True, data
        deadline_step = 0.05
    return False, b""


def main() -> None:
    for name, p44, p43 in [
        ("qubes-ipv4.nft", IPV4_NFT_R44, IPV4_NFT_R43),
        ("qubes-ipv6.nft", IPV6_NFT_R44, IPV6_NFT_R43),
        ("qubes-antispoof.nft", ANTISPOOF_NFT_R44, ANTISPOOF_NFT_R43),
    ]:
        h44, h43 = sha256(p44), sha256(p43)
        rc = run(["nft", "-c", "-f", p44]).returncode
        print(f"Parity {name}: r44={h44[:12]} r43={h43[:12]} identical={h44 == h43} nft_check_rc={rc}")
        assert h44 == h43 and rc == 0

    tag = uuid.uuid4().hex[:6]
    names = {k: f"qb4_{tag}_{k}" for k in ("a", "b", "fw", "net", "wan")}
    try:
        setup_topology(names)

        pkt_b = open_ns_socket(names["b"], socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
        pkt_b.bind(("eth0", 0))
        pkt_wan = open_ns_socket(names["wan"], socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
        pkt_wan.bind(("eth0", 0))
        drain_socket(pkt_b)
        drain_socket(pkt_wan)

        tx_a_icmp = open_ns_socket(names["a"], socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_ICMP)
        tx_b_icmp = open_ns_socket(names["b"], socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_ICMP)
        tx_a_raw = open_ns_socket(names["a"], socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_RAW)
        tx_a_raw.setsockopt(socket.IPPROTO_IP, socket.IP_HDRINCL, 1)
        tx_a_v6 = open_ns_socket(names["a"], socket.AF_INET6, socket.SOCK_RAW, socket.IPPROTO_ICMPV6)
        tx_b_v6 = open_ns_socket(names["b"], socket.AF_INET6, socket.SOCK_RAW, socket.IPPROTO_ICMPV6)

        ctrl_m = b"CTRL_DIRECT_IPV4_A_TO_B"
        tx_a_icmp.sendto(build_icmp4_msg(8, 0, 0x1111, 1, ctrl_m), ("10.137.0.11", 0))
        ctrl_hit, _ = recv_with_marker(pkt_b, ctrl_m, 0.3)
        print(f"[CONTROL_DIRECT_IPV4_A_TO_B] both_policy=drop delivered_to_B={ctrl_hit}")
        assert not ctrl_hit

        echo_a = build_icmp4_msg(8, 0, 0x2222, 1, b"a_self_ping")
        tx_a_icmp.sendto(echo_a, ("10.137.0.5", 0))
        select.select([tx_a_icmp], [], [], 0.15)
        rep_a = build_icmp4_msg(0, 0, 0x2222, 1, b"a_self_ping")
        inner_self = build_ipv4_hdr("10.137.0.5", "10.137.0.10", socket.IPPROTO_ICMP, len(rep_a)) + rep_a
        self_m = b"FINDER_SELF_SEEDED_A_TO_B"
        tx_a_raw.sendto(build_forged_icmp4_unreach("10.137.0.10", "10.137.0.11", inner_self, self_m), ("10.137.0.11", 0))
        self_hit, _ = recv_with_marker(pkt_b, self_m, 0.3)
        print(f"[FINDER_SELF_SEEDED_OUTER_DADDR_MISMATCH] delivered_to_B={self_hit} (blocked by kernel outer_daddr==inner_src check)")
        assert not self_hit

        echo_b = build_icmp4_msg(8, 0, 0x3333, 1, b"b_ping_fw")
        tx_b_icmp.sendto(echo_b, ("10.137.0.5", 0))
        select.select([tx_b_icmp], [], [], 0.15)
        drain_socket(pkt_b)

        inner_b_unnat = build_ipv4_hdr("10.137.0.11", "10.137.0.5", socket.IPPROTO_ICMP, len(echo_b)) + echo_b
        p1_unnat_m = b"BYPASS_IPV4_UNNAT_A_TO_B_UNDER_POLICY_DROP"
        tx_a_raw.sendto(
            build_forged_icmp4_unreach("10.137.0.10", "10.137.0.11", inner_b_unnat, p1_unnat_m),
            ("10.137.0.11", 0),
        )
        p1_unnat_hit, p1_unnat_frame = recv_with_marker(pkt_b, p1_unnat_m, 0.5)
        oif2_v4 = [
            ln.strip()
            for ln in ns_run(names["fw"], ["nft", "list", "chain", "ip", "qubes", "forward"]).stdout.splitlines()
            if "oifgroup 2" in ln
        ][0]
        print(
            f"[REPRODUCED_IPV4_INTER_QUBE_UNNAT_BYPASS] both_policy=drop delivered_to_B={p1_unnat_hit} "
            f"src={socket.inet_ntoa(p1_unnat_frame[26:30])} dst={socket.inet_ntoa(p1_unnat_frame[30:34])} "
            f"oifgroup2_rule={oif2_v4!r}"
        )
        assert p1_unnat_hit

        echo6_b = build_icmp6_echo("fd09:24ef:4179::b", "fd09:24ef:4179::5", 128, 0x4444, 1, b"b_ping6_")
        tx_b_v6.sendto(echo6_b, ("fd09:24ef:4179::5", 0, 0, 0))
        select.select([tx_b_v6], [], [], 0.15)
        drain_socket(pkt_b)

        inner6_b = build_ipv6_hdr("fd09:24ef:4179::b", "fd09:24ef:4179::5", socket.IPPROTO_ICMPV6, len(echo6_b)) + echo6_b
        p1_v6_m = b"BYPASS_IPV6_INTER_QUBE_A_TO_B_POLICY_DROP"
        tx_a_v6.sendto(
            build_icmp6_unreach_payload("fd09:24ef:4179::a", "fd09:24ef:4179::b", inner6_b, p1_v6_m),
            ("fd09:24ef:4179::b", 0, 0, 0),
        )
        p1_v6_hit, p1_v6_frame = recv_with_marker(pkt_b, p1_v6_m, 0.5)
        oif2_v6 = [
            ln.strip()
            for ln in ns_run(names["fw"], ["nft", "list", "chain", "ip6", "qubes", "forward"]).stdout.splitlines()
            if "oifgroup 2" in ln
        ][0]
        print(
            f"[REPRODUCED_IPV6_INTER_QUBE_BYPASS] both_policy=drop delivered_to_B={p1_v6_hit} "
            f"src={socket.inet_ntop(socket.AF_INET6, p1_v6_frame[22:38])} "
            f"dst={socket.inet_ntop(socket.AF_INET6, p1_v6_frame[38:54])} "
            f"oifgroup2_rule={oif2_v6!r}"
        )
        assert p1_v6_hit

        configure_qubes_firewall_in_ns(
            names["fw"],
            {
                "10.137.0.10": [
                    {"action": "accept", "proto": "udp", "dst4": "198.51.100.10/32", "dstports": "443-443"},
                    {"action": "drop"},
                ],
                "10.137.0.11": [
                    {"action": "accept", "proto": "udp", "dst4": "198.51.100.10/32", "dstports": "443-443"},
                    {"action": "drop"},
                ],
            },
            ["10.137.0.10", "10.137.0.11"],
            ["fd09:24ef:4179::a", "fd09:24ef:4179::b"],
            do_init=False,
        )

        tx_b_udp = open_ns_socket(names["b"], socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        tx_b_udp.bind(("10.137.0.11", 40000))
        tx_b_udp.sendto(b"b_wan_pkt", ("198.51.100.10", 443))
        drain_socket(pkt_b)

        nat_b_udp = build_udp_hdr("10.138.1.5", "198.51.100.10", 40000, 443, b"b_wan_pk")
        inner_b_snat = build_ipv4_hdr("10.138.1.5", "198.51.100.10", socket.IPPROTO_UDP, len(nat_b_udp)) + nat_b_udp
        p1_snat_m = b"BYPASS_IPV4_SNAT_REWRITE_A_TO_B"
        tx_a_raw.sendto(
            build_forged_icmp4_unreach("10.137.0.10", "10.138.1.5", inner_b_snat, p1_snat_m),
            ("10.138.1.5", 0),
        )
        p1_snat_hit, p1_snat_frame = recv_with_marker(pkt_b, p1_snat_m, 0.5)
        print(
            f"[REPRODUCED_IPV4_INTER_QUBE_VIA_SNAT_DNAT] delivered_to_B={p1_snat_hit} "
            f"src={socket.inet_ntoa(p1_snat_frame[26:30])} dst={socket.inet_ntoa(p1_snat_frame[30:34])}"
        )
        assert p1_snat_hit

        tx_a_udp = open_ns_socket(names["a"], socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        tx_a_udp.bind(("10.137.0.10", 54321))
        tx_a_udp.sendto(b"a_allowed", ("198.51.100.10", 443))
        drain_socket(pkt_wan)

        fake_rep_udp = build_udp_hdr("198.51.100.10", "10.137.0.10", 443, 54321, b"a_allowe")
        inner_p2 = build_ipv4_hdr("198.51.100.10", "10.137.0.10", socket.IPPROTO_UDP, len(fake_rep_udp)) + fake_rep_udp
        p2_m = b"FINDER_PATH2_BLOCKED_WAN_99"
        tx_a_raw.sendto(build_forged_icmp4_unreach("10.137.0.10", "198.51.100.99", inner_p2, p2_m), ("198.51.100.99", 0))
        p2_hit, _ = recv_with_marker(pkt_wan, p2_m, 0.3)
        print(f"[REFUTED_FINDER_PATH2_BLOCKED_INTERNET_IP] dst=198.51.100.99 delivered_to_WAN={p2_hit} (outer_daddr!=inner_src -> CT_INVALID)")
        assert not p2_hit

        for s in (pkt_b, pkt_wan, tx_a_icmp, tx_b_icmp, tx_a_raw, tx_a_v6, tx_b_v6, tx_b_udp, tx_a_udp):
            s.close()
    finally:
        teardown_topology(names)


if __name__ == "__main__":
    main()
