#!/usr/bin/env python3
# Defensive regression test for Whonix/whonix-firewall enable-firewall firewall_lockdown().
# Runs in isolated Linux network namespaces (no external network traffic).
import subprocess
import sys
import time

SCRIPT = sys.argv[1]
LABEL = sys.argv[2] if len(sys.argv) > 2 else "run"
NS_WS = "u15_ws"
NS_GW = "u15_gw"
NS_EXT = "u15_ext"

def run(cmd, check=True):
    return subprocess.run(cmd, shell=True, check=check, capture_output=True, text=True)

def cleanup():
    for ns in (NS_WS, NS_GW, NS_EXT):
        run(f"ip netns del {ns}", check=False)

def run_leak_phase(ip_forward: int, source_ns: str, cycles: int = 25):
    run(f"ip netns exec {NS_GW} sysctl -q -w net.ipv4.ip_forward={ip_forward}")
    init_nft = "\n".join([
        "add table inet filter",
        "add chain inet filter input { type filter hook input priority 0; policy drop; }",
        "add chain inet filter forward { type filter hook forward priority 0; policy drop; }",
        "add chain inet filter output { type filter hook output priority 0; policy drop; }",
        "add table inet nat",
        "add chain inet nat prerouting { type nat hook prerouting priority -100; }",
        "add table ip6 nat",
        "add chain ip6 nat output { type nat hook output priority -100; }",
        "",
    ])
    subprocess.run(["ip", "netns", "exec", NS_GW, "nft", "-f", "-"],
                   input=init_nft, text=True, check=True)

    recv_code = (
        "import socket, time, sys\n"
        "s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)\n"
        "s.bind(('192.0.2.2', 9999))\n"
        "s.settimeout(0.1)\n"
        "count = 0\n"
        "end = time.monotonic() + float(sys.argv[1])\n"
        "while time.monotonic() < end:\n"
        "    try:\n"
        "        s.recvfrom(1024)\n"
        "        count += 1\n"
        "    except socket.timeout:\n"
        "        pass\n"
        "print(count)\n"
    )
    send_code = (
        "import socket, time, sys\n"
        "s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)\n"
        "end = time.monotonic() + float(sys.argv[1])\n"
        "attempts = 0\n"
        "accepted = 0\n"
        "while time.monotonic() < end:\n"
        "    attempts += 1\n"
        "    try:\n"
        "        s.sendto(b'LEAK_TEST', ('192.0.2.2', 9999))\n"
        "        accepted += 1\n"
        "    except OSError:\n"
        "        pass\n"
        "    time.sleep(0.0005)\n"
        "print(f'{attempts} {accepted}')\n"
    )
    dur = 2.0
    p_recv = subprocess.Popen(
        ["ip", "netns", "exec", NS_EXT, "python3", "-c", recv_code, str(dur + 0.5)],
        stdout=subprocess.PIPE, text=True
    )
    time.sleep(0.15)
    p_send = subprocess.Popen(
        ["ip", "netns", "exec", source_ns, "python3", "-c", send_code, str(dur)],
        stdout=subprocess.PIPE, text=True
    )

    lockdown_cmd = (
        "set -euo pipefail\n"
        "nftables_cmd=nft\n"
        f"eval \"$(awk '/^firewall_lockdown\\(\\) \\{{/ , /^\\}}/' '{SCRIPT}')\"\n"
        f"for i in $(seq 1 {cycles}); do\n"
        "  firewall_lockdown\n"
        "done\n"
    )
    t0 = time.monotonic()
    r_ld = subprocess.run(["ip", "netns", "exec", NS_GW, "bash", "-c", lockdown_cmd],
                          capture_output=True, text=True)
    dt = time.monotonic() - t0
    if r_ld.returncode != 0:
        raise RuntimeError(f"firewall_lockdown failed rc={r_ld.returncode}: {r_ld.stderr}")

    sent_out, _ = p_send.communicate()
    recv_out, _ = p_recv.communicate()
    attempts, accepted = map(int, sent_out.strip().split())
    tables = run(f"ip netns exec {NS_GW} nft list tables").stdout.strip().splitlines()
    ruleset = run(f"ip netns exec {NS_GW} nft list table inet filter").stdout.strip()
    return {
        "dt": dt,
        "attempts": attempts,
        "accepted": accepted,
        "leaked": int(recv_out.strip()),
        "tables": tables,
        "has_ip6_nat": any("table ip6 nat" in t for t in tables),
        "drop_ok": (
            "hook input priority filter; policy drop;" in ruleset
            and "hook forward priority filter; policy drop;" in ruleset
            and "hook output priority filter; policy drop;" in ruleset
        ),
    }

cleanup()
try:
    for ns in (NS_WS, NS_GW, NS_EXT):
        run(f"ip netns add {ns}")
        run(f"ip netns exec {ns} ip link set lo up")

    run("ip link add veth_ws type veth peer name vif0")
    run(f"ip link set veth_ws netns {NS_WS}")
    run(f"ip link set vif0 netns {NS_GW}")
    run(f"ip netns exec {NS_WS} ip addr add 10.137.0.2/24 dev veth_ws")
    run(f"ip netns exec {NS_WS} ip link set veth_ws up")
    run(f"ip netns exec {NS_WS} ip route add default via 10.137.0.1")
    run(f"ip netns exec {NS_GW} ip addr add 10.137.0.1/24 dev vif0")
    run(f"ip netns exec {NS_GW} ip link set vif0 up")

    run("ip link add eth0_gw type veth peer name veth_ext")
    run(f"ip link set eth0_gw netns {NS_GW}")
    run(f"ip link set veth_ext netns {NS_EXT}")
    run(f"ip netns exec {NS_GW} ip addr add 192.0.2.1/24 dev eth0_gw")
    run(f"ip netns exec {NS_GW} ip link set eth0_gw up")
    run(f"ip netns exec {NS_EXT} ip addr add 192.0.2.2/24 dev veth_ext")
    run(f"ip netns exec {NS_EXT} ip link set veth_ext up")
    run(f"ip netns exec {NS_EXT} ip route add default via 192.0.2.1")

    print(f"=== [{LABEL}] Script: {SCRIPT} ===")

    res_out = run_leak_phase(ip_forward=0, source_ns=NS_GW, cycles=25)
    print(f"  Phase 1 (OUTPUT, ip_forward=0, 25 lockdowns in {res_out['dt']:.3f}s): attempts={res_out['attempts']} sendto_ok={res_out['accepted']} leaked_to_ext={res_out['leaked']} stale_ip6_nat={res_out['has_ip6_nat']} drop_ok={res_out['drop_ok']}")

    res_fwd = run_leak_phase(ip_forward=1, source_ns=NS_WS, cycles=25)
    print(f"  Phase 2 (FORWARD, ip_forward=1, 25 lockdowns in {res_fwd['dt']:.3f}s): attempts={res_fwd['attempts']} sendto_ok={res_fwd['accepted']} leaked_to_ext={res_fwd['leaked']} stale_ip6_nat={res_fwd['has_ip6_nat']} drop_ok={res_fwd['drop_ok']}")
    print(f"  Tables remaining after lockdown: {res_fwd['tables']}")

    run(f"ip netns exec {NS_GW} nft flush ruleset")
    reg_cmd = (
        "set -euo pipefail\n"
        "nftables_cmd=nft\n"
        f"eval \"$(awk '/^firewall_lockdown\\(\\) \\{{/ , /^\\}}/' '{SCRIPT}')\"\n"
        "firewall_lockdown\n"
    )
    r_reg = subprocess.run(["ip", "netns", "exec", NS_GW, "bash", "-c", reg_cmd],
                           capture_output=True, text=True)
    reg_ruleset = run(f"ip netns exec {NS_GW} nft list table inet filter").stdout.strip()
    reg_ok = (r_reg.returncode == 0 and "policy drop;" in reg_ruleset)
    print(f"  Phase 3 (clean-slate lockdown regression, no pre-existing ip6 nat): rc={r_reg.returncode} drop_ok={reg_ok}")

    failed = (
        res_out["leaked"] > 0
        or res_fwd["leaked"] > 0
        or res_out["has_ip6_nat"]
        or res_fwd["has_ip6_nat"]
        or not res_out["drop_ok"]
        or not res_fwd["drop_ok"]
        or not reg_ok
    )
    if failed:
        print(f"RESULT: FAIL (output_leaked={res_out['leaked']}, forward_leaked={res_fwd['leaked']}, stale_ip6_nat={res_out['has_ip6_nat']})")
        sys.exit(1)
    else:
        print("RESULT: PASS (0 packets leaked on OUTPUT and FORWARD, stale ip6 nat removed, clean-slate policy drop intact)")
        sys.exit(0)
finally:
    cleanup()
