import json
import pathlib
import re
import subprocess
import sys
import time

LOGDIR = pathlib.Path("/root/e2e/exp-u59/logs/steady")
LOGDIR.mkdir(parents=True, exist_ok=True)
UP = "e2e-exp-u59-up"
CLI = "e2e-exp-u59-cli"


def sh(cmd, timeout=300):
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    return r


def vm(name, cmd, user="root", timeout=180, inp=None):
    r = subprocess.run(
        ["qvm-run", "--no-gui", "-p", "-u", user, name, cmd],
        text=True, capture_output=True, timeout=timeout, input=inp,
    )
    return r


def wait_up(name, timeout=180):
    sh(f"qvm-start --skip-if-running {name}", timeout=timeout)
    t0 = time.time()
    while time.time() - t0 < timeout:
        if vm(name, "true", timeout=30).returncode == 0:
            return round(time.time() - t0, 2)
        time.sleep(2)
    raise RuntimeError(f"{name} did not answer qrexec within {timeout}s")


def parse_pcap(pcap_path, cli_ip4, cli_ip6, fw_ip4, fw_ip6):
    r = vm(UP, f"tcpdump -nn -tt -r {pcap_path} 2>/dev/null")
    lines = [l for l in r.stdout.splitlines() if l.strip()]
    counts = {
        "total_lines": len(lines),
        "allow_v4_tcp_8080": 0,
        "allow_v4_udp_9999": 0,
        "allow_v4_dns_udp": 0,
        "allow_v4_dns_tcp": 0,
        "allow_v6_tcp_8080": 0,
        "allow_v6_udp_9999": 0,
        "block_v4_tcp_80": 0,
        "block_v4_tcp_samehost_80": 0,
        "block_v4_udp_5555": 0,
        "block_v4_udp_samehost_5555": 0,
        "block_v4_dns_udp": 0,
        "block_v4_dns_tcp": 0,
        "block_v4_icmp_forb": 0,
        "block_v4_icmp_allowhost": 0,
        "block_v6_tcp_80": 0,
        "block_v6_tcp_samehost_80": 0,
        "block_v6_udp_5555": 0,
        "block_v6_udp_samehost_5555": 0,
        "block_v6_dns_udp": 0,
        "block_v6_dns_tcp": 0,
        "block_v6_icmp_forb": 0,
        "block_v6_icmp_allowhost": 0,
        "other_outbound": 0,
    }
    other_samples = []
    for l in lines:
        m = re.search(r"\b(IP6?)\s+(\S+)\s+>\s+(\S+):\s+(.*)$", l)
        if not m:
            continue
        fam, src, dst, rest = m.groups()
        dst_no_colon = dst.rstrip(":")
        src_host = re.sub(r"\.\d+$", "", src)
        if fam == "IP":
            if src_host not in (cli_ip4, fw_ip4):
                continue
        else:
            if src_host not in (cli_ip6, fw_ip6):
                continue
        is_syn = ("Flags [S]" in rest)
        is_udp = ("UDP" in rest or re.search(r"\b\d+\+\s", rest) is not None)
        is_icmp4 = ("ICMP echo request" in rest)
        is_icmp6 = ("ICMP6, echo request" in rest)
        if fam == "IP":
            if dst_no_colon == "203.0.113.10.8080" and is_syn:
                counts["allow_v4_tcp_8080"] += 1
            elif dst_no_colon == "203.0.113.10.9999":
                counts["allow_v4_udp_9999"] += 1
            elif dst_no_colon in ("10.139.1.1.53", "10.139.1.2.53") and is_syn:
                counts["allow_v4_dns_tcp"] += 1
            elif dst_no_colon in ("10.139.1.1.53", "10.139.1.2.53") and ("Flags [" not in rest):
                counts["allow_v4_dns_udp"] += 1
            elif dst_no_colon == "198.51.100.77.80" and is_syn:
                counts["block_v4_tcp_80"] += 1
            elif dst_no_colon == "203.0.113.10.80" and is_syn:
                counts["block_v4_tcp_samehost_80"] += 1
            elif dst_no_colon == "198.51.100.77.5555":
                counts["block_v4_udp_5555"] += 1
            elif dst_no_colon == "203.0.113.10.5555":
                counts["block_v4_udp_samehost_5555"] += 1
            elif dst_no_colon == "198.51.100.53.53" and is_syn:
                counts["block_v4_dns_tcp"] += 1
            elif dst_no_colon == "198.51.100.53.53" and ("Flags [" not in rest):
                counts["block_v4_dns_udp"] += 1
            elif dst_no_colon == "198.51.100.77" and is_icmp4:
                counts["block_v4_icmp_forb"] += 1
            elif dst_no_colon == "203.0.113.10" and is_icmp4:
                counts["block_v4_icmp_allowhost"] += 1
            elif "Flags [" in rest and not is_syn:
                pass
            else:
                counts["other_outbound"] += 1
                if len(other_samples) < 10:
                    other_samples.append(l)
        else:
            if dst_no_colon == "2001:db8:113::10.8080" and is_syn:
                counts["allow_v6_tcp_8080"] += 1
            elif dst_no_colon == "2001:db8:113::10.9999":
                counts["allow_v6_udp_9999"] += 1
            elif dst_no_colon == "2001:db8:100::77.80" and is_syn:
                counts["block_v6_tcp_80"] += 1
            elif dst_no_colon == "2001:db8:113::10.80" and is_syn:
                counts["block_v6_tcp_samehost_80"] += 1
            elif dst_no_colon == "2001:db8:100::77.5555":
                counts["block_v6_udp_5555"] += 1
            elif dst_no_colon == "2001:db8:113::10.5555":
                counts["block_v6_udp_samehost_5555"] += 1
            elif dst_no_colon == "2001:db8:100::53.53" and is_syn:
                counts["block_v6_dns_tcp"] += 1
            elif dst_no_colon == "2001:db8:100::53.53" and ("Flags [" not in rest):
                counts["block_v6_dns_udp"] += 1
            elif dst_no_colon == "2001:db8:100::77" and is_icmp6:
                counts["block_v6_icmp_forb"] += 1
            elif dst_no_colon == "2001:db8:113::10" and is_icmp6:
                counts["block_v6_icmp_allowhost"] += 1
            elif "Flags [" in rest and not is_syn:
                pass
            elif "ICMP6, neighbor" in rest or "ICMP6, router" in rest:
                pass
            else:
                counts["other_outbound"] += 1
                if len(other_samples) < 10:
                    other_samples.append(l)
    return counts, other_samples, r.stdout


def inspect_fw(fw, tag):
    cmd = r"""
echo "=== META ==="
hostname
cat /proc/sys/kernel/random/boot_id
uname -r
grep PRETTY_NAME /etc/os-release
(dpkg-query -W qubes-core-agent qubes-core-agent-networking nftables conntrack iproute2 socat tinyproxy systemd 2>/dev/null || rpm -q qubes-core-agent qubes-core-agent-networking nftables conntrack-tools iproute socat tinyproxy systemd)
echo "=== UNITS ==="
for u in qubes-firewall qubes-iptables qubes-antispoof qubes-network qubes-network-uplink qubes-network-uplink@eth0 qubes-updates-proxy systemd-resolved NetworkManager; do
  printf "%-32s active=%-10s enabled=%s\n" "$u" "$(systemctl is-active $u 2>&1 || true)" "$(systemctl is-enabled $u 2>&1 || true)"
done
echo "=== FAILED ==="
systemctl --failed --no-legend --no-pager || true
echo "=== SERVICES ==="
ls -la /run/qubes-service/ 2>&1 || true
echo "=== IP / ROUTES / NEIGH ==="
ip -br link
ip -br addr
ip -4 route
ip -6 route
ip neigh
echo "=== RESOLV.CONF ==="
cat /etc/resolv.conf 2>&1 || true
echo "=== SYSCTL ==="
sysctl net.ipv4.ip_forward net.ipv6.conf.all.forwarding net.ipv4.conf.all.rp_filter net.ipv6.conf.all.drop_unsolicited_na net.ipv6.conf.default.drop_unsolicited_na 2>&1 || true
echo "=== QUBESDB NET/FW ==="
qubesdb-multiread /qubes-netvm- 2>&1 || true
qubesdb-multiread /qubes-ip 2>&1 || true
qubesdb-multiread /qubes-firewall/ 2>&1 || true
echo "=== NFT RULESET ==="
nft list ruleset 2>&1 || true
echo "=== JOURNAL NET/FW ==="
journalctl -b -u qubes-firewall -u qubes-iptables -u qubes-antispoof -u qubes-network -u qubes-network-uplink@eth0 --no-pager 2>&1 | tail -n 80
"""
    r = vm(fw, cmd, timeout=60)
    (LOGDIR / f"{tag}-fw-inspect.txt").write_text(r.stdout + "\nSTDERR:\n" + r.stderr)
    return r.stdout


def run_steady_for_fw(fw, tag):
    print(f"=== Running steady-state test for {fw} ({tag}) ===", flush=True)
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-prefs {CLI} netvm {fw}")
    fw_boot = wait_up(fw)
    cli_boot = wait_up(CLI)
    time.sleep(5)

    vm(UP, "nft flush chain ip qubes dnat-dns 2>/dev/null || true")
    fw_ip4 = sh(f"qvm-prefs {fw} ip").stdout.strip()
    fw_ip6 = sh(f"qvm-prefs {fw} ip6").stdout.strip()
    cli_ip4 = sh(f"qvm-prefs {CLI} ip").stdout.strip()
    cli_ip6 = sh(f"qvm-prefs {CLI} ip6").stdout.strip()
    fw_xid = sh(f"qvm-prefs {fw} xid").stdout.strip()
    up_vif = f"vif{fw_xid}.0"

    inspect_fw(fw, tag)
    cli_diag = vm(CLI, "ip -br addr; ip -4 route; ip -6 route; cat /etc/resolv.conf; qubesdb-read /qubes-ip6 2>&1 || true")
    (LOGDIR / f"{tag}-cli-inspect.txt").write_text(cli_diag.stdout + cli_diag.stderr)

    up_if = vm(UP, f"ip -br link show {up_vif}; ip -4 route show dev {up_vif}; ip -6 route show dev {up_vif}")
    (LOGDIR / f"{tag}-up-vif.txt").write_text(up_if.stdout + up_if.stderr)

    pcap = f"/tmp/u59-{tag}.pcap"
    vm(UP, f"rm -f {pcap}; (timeout 180 tcpdump -nn -U -i {up_vif} -w {pcap} >/dev/null 2>&1 &) ; sleep 2; pgrep -a tcpdump")

    probe_script = pathlib.Path("/root/e2e/exp-u59/scripts/u59_probe.py").read_text()
    vm(CLI, "cat > /tmp/u59_probe.py", user="user", inp=probe_script)
    pr = vm(CLI, f"python3 /tmp/u59_probe.py steady {tag} 10 10.139.1.1 1", user="user", timeout=120)
    (LOGDIR / f"{tag}-probe.json").write_text(pr.stdout + ("\nSTDERR:\n" + pr.stderr if pr.stderr else ""))

    time.sleep(2)
    vm(UP, f"pkill -INT -f 'tcpdump -nn -U -i {up_vif}'; sleep 2")
    counts, other_samples, txt = parse_pcap(pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    (LOGDIR / f"{tag}-pcap.txt").write_text(txt)
    r_raw = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", UP, f"cat {pcap}"], capture_output=True, timeout=60)
    (LOGDIR / f"{tag}.pcap").write_bytes(r_raw.stdout)

    summary = {
        "tag": tag,
        "fw": fw,
        "fw_boot_s": fw_boot,
        "cli_boot_s": cli_boot,
        "fw_ip4": fw_ip4,
        "fw_ip6": fw_ip6,
        "cli_ip4": cli_ip4,
        "cli_ip6": cli_ip6,
        "up_vif": up_vif,
        "pcap_counts": counts,
        "other_samples": other_samples,
    }
    (LOGDIR / f"{tag}-summary.json").write_text(json.dumps(summary, indent=2))
    print(json.dumps(summary, indent=2), flush=True)

    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")


def inspect_netvm(netvm, tag):
    print(f"=== Inspecting NetVM role {netvm} ({tag}) ===", flush=True)
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-prefs {CLI} netvm {netvm}")
    wait_up(netvm)
    wait_up(CLI)
    time.sleep(4)
    inspect_fw(netvm, tag)
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {netvm}")


def main():
    targets = sys.argv[1:] or ["d13", "f44", "net-d13", "net-f44"]
    for t in targets:
        if t == "d13":
            run_steady_for_fw("e2e-exp-u59-fw-d13", "steady-d13min")
        elif t == "f44":
            run_steady_for_fw("e2e-exp-u59-fw-f44", "steady-f44min")
        elif t == "net-d13":
            inspect_netvm("e2e-exp-u59-net-d13", "netvm-d13min")
        elif t == "net-f44":
            inspect_netvm("e2e-exp-u59-net-f44", "netvm-f44min")


if __name__ == "__main__":
    main()
