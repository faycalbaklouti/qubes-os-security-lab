import json
import pathlib
import re
import subprocess
import time

LOGDIR = pathlib.Path("/root/e2e/exp-u59/logs/extra_min")
LOGDIR.mkdir(parents=True, exist_ok=True)
UP = "e2e-exp-u59-up"
CLI = "e2e-exp-u59-cli"


def sh(cmd, timeout=180):
    return subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)


def vm(name, cmd, user="root", timeout=120, inp=None):
    return subprocess.run(
        ["qvm-run", "--no-gui", "-p", "-u", user, name, cmd],
        text=True, capture_output=True, timeout=timeout, input=inp,
    )


def wait_up(name, timeout=120):
    sh(f"qvm-start --skip-if-running {name}", timeout=timeout)
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            if vm(name, "true", timeout=15).returncode == 0:
                return round(time.time() - t0, 2)
        except subprocess.TimeoutExpired:
            pass
        time.sleep(1)
    raise RuntimeError(f"{name} did not come up")


def run_f3b(fw, short):
    print(f"=== [{short}] F3b: active client streaming WHILE fw boots with 12s qubes-firewall delay ===", flush=True)
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    sh(f"qvm-prefs {CLI} netvm {fw}")
    wait_up(fw)
    wait_up(CLI)
    fw_ip4 = sh(f"qvm-prefs {fw} ip").stdout.strip()
    fw_ip6 = sh(f"qvm-prefs {fw} ip6").stdout.strip()
    cli_ip4 = sh(f"qvm-prefs {CLI} ip").stdout.strip()
    cli_ip6 = sh(f"qvm-prefs {CLI} ip6").stdout.strip()
    probe_script = pathlib.Path("/root/e2e/exp-u59/scripts/u59_probe.py").read_text()
    vm(CLI, "cat > /tmp/u59_probe.py", user="user", inp=probe_script)
    vm(fw, "mkdir -p /rw/config/qubes-firewall.d && printf '#!/bin/sh\\nsleep 12\\n' > /rw/config/qubes-firewall.d/00-u59-delay.sh && chmod 755 /rw/config/qubes-firewall.d/00-u59-delay.sh && sync")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    tag = f"{short}-F3b-overlap-boot"
    pcap = f"/tmp/u59-{tag}.pcap"
    vm(UP, f"pkill -f 'tcpdump -nn -U -i any' 2>/dev/null || true; rm -f {pcap}; (timeout 180 tcpdump -nn -U -i any -w {pcap} 'host 203.0.113.10 or host 198.51.100.77 or host 198.51.100.53 or host 10.139.1.1 or host 2001:db8:113::10 or host 2001:db8:100::77 or host 2001:db8:100::53' >/dev/null 2>&1 &) ; sleep 2")

    proc = subprocess.Popen(
        ["qvm-run", "--no-gui", "-p", "-u", "user", CLI, f"python3 /tmp/u59_probe.py stream {tag} 35 10.139.1.1 1"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(2)
    t_fw0 = time.time()
    p_fw = subprocess.Popen(["qvm-start", fw], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)

    mid_snap = ""
    for _ in range(30):
        try:
            r = vm(fw, "printf 't=%.2f ' $(date +%s.%N); systemctl is-active qubes-firewall qubes-network | paste -sd' '; printf 'ip_forward=%s ipv6_forward=%s\\n' $(cat /proc/sys/net/ipv4/ip_forward) $(cat /proc/sys/net/ipv6/conf/all/forwarding); ip -s -br link | grep vif || true", timeout=5)
            if r.returncode == 0:
                mid_snap += r.stdout
                if "activating inactive" in r.stdout or "ip_forward=0" in r.stdout:
                    time.sleep(2)
                    r2 = vm(fw, "printf 't2=%.2f ' $(date +%s.%N); systemctl is-active qubes-firewall qubes-network | paste -sd' '; printf 'ip_forward=%s ipv6_forward=%s\\n' $(cat /proc/sys/net/ipv4/ip_forward) $(cat /proc/sys/net/ipv6/conf/all/forwarding); ip -s -br link | grep vif || true; nft list tables | paste -sd' '", timeout=5)
                    mid_snap += r2.stdout
                    break
        except subprocess.TimeoutExpired:
            pass
        time.sleep(1)

    p_fw.communicate(timeout=120)
    time.sleep(16)
    after_snap = vm(fw, "systemctl is-active qubes-firewall qubes-network | paste -sd' '; printf 'ip_forward=%s ipv6_forward=%s\\n' $(cat /proc/sys/net/ipv4/ip_forward) $(cat /proc/sys/net/ipv6/conf/all/forwarding); ip -s -br link | grep vif || true", timeout=20).stdout
    vm(CLI, "pkill -INT -f u59_probe.py || true", user="user", timeout=15)
    c_out, c_err = proc.communicate(timeout=20)
    vm(UP, f"pkill -INT -f 'tcpdump -nn -U -i any -w {pcap}'; sleep 2")
    txt = vm(UP, f"tcpdump -nn -tt -r {pcap} 2>/dev/null").stdout
    (LOGDIR / f"{tag}-pcap.txt").write_text(txt)
    r_raw = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", UP, f"cat {pcap}"], capture_output=True, timeout=60)
    (LOGDIR / f"{tag}.pcap").write_bytes(r_raw.stdout)
    (LOGDIR / f"{tag}-state.txt").write_text(f"t_fw0={t_fw0:.3f}\n=== MID ===\n{mid_snap}\n=== AFTER ===\n{after_snap}\n=== CLI ===\n{c_out}\n{c_err}")

    allow_c = 0
    block_c = 0
    seen = set()
    for l in txt.splitlines():
        m = re.match(r"^(\d+\.\d+)\s+\S+\s+In\s+(IP6?)\s+(\S+)\s+>\s+(\S+):\s+(.*)$", l)
        if not m:
            continue
        ts, fam, src, dst, rest = m.groups()
        dst_c = dst.rstrip(":")
        src_h = re.sub(r"\.\d+$", "", src)
        if fam == "IP" and src_h not in (cli_ip4, fw_ip4):
            continue
        if fam == "IP6" and src_h not in (cli_ip6, fw_ip6):
            continue
        k = (ts, src, dst_c, rest[:35])
        if k in seen:
            continue
        seen.add(k)
        if dst_c in ("203.0.113.10.9999", "10.139.1.1.53", "10.139.1.2.53", "2001:db8:113::10.9999"):
            allow_c += 1
        elif dst_c in ("198.51.100.77.5555", "198.51.100.53.53", "198.51.100.77.80", "2001:db8:100::77.5555", "2001:db8:100::53.53", "2001:db8:100::77.80"):
            block_c += 1

    vm(fw, "rm -f /rw/config/qubes-firewall.d/00-u59-delay.sh && sync")
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    res = {"case": tag, "allow_total": allow_c, "blocked_total": block_c, "mid_snap": mid_snap.strip()}
    print(json.dumps(res, indent=2), flush=True)
    return res


def run_netvm_live(netvm, short):
    print(f"=== [{short}] NetVM direct-client forwarding enforcement ===", flush=True)
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {netvm}")
    sh(f"qvm-prefs {CLI} netvm {netvm}")
    wait_up(netvm)
    wait_up(CLI)
    time.sleep(3)

    setup_veth = (
        "set -euo pipefail\n"
        "ip netns del u59up 2>/dev/null || true\n"
        "ip link del u59ext 2>/dev/null || true\n"
        "ip netns add u59up\n"
        "ip link add u59ext type veth peer name u59peer\n"
        "ip link set u59peer netns u59up\n"
        "ip addr add 192.0.2.2/30 dev u59ext\n"
        "ip -6 addr add 2001:db8:ffff::2/126 dev u59ext\n"
        "ip link set u59ext group 1 up\n"
        "ip -n u59up addr add 192.0.2.1/30 dev u59peer\n"
        "ip -n u59up -6 addr add 2001:db8:ffff::1/126 dev u59peer\n"
        "ip -n u59up link set u59peer up\n"
        "ip -n u59up link set lo up\n"
        "for a in 203.0.113.10/32 198.51.100.77/32 198.51.100.53/32 10.139.1.1/32; do ip -n u59up addr add $a dev lo; done\n"
        "for a in 2001:db8:113::10/128 2001:db8:100::77/128 2001:db8:100::53/128; do ip -n u59up -6 addr add $a dev lo; done\n"
        "ip route replace default via 192.0.2.1 dev u59ext\n"
        "ip -6 route replace default via 2001:db8:ffff::1 dev u59ext\n"
        "printf 'nameserver 10.139.1.1\\n' > /etc/resolv.conf\n"
        "/usr/lib/qubes/qubes-setup-dnat-to-ns || true\n"
        "systemctl reload qubes-firewall || true\n"
        "sleep 1\n"
    )
    r_sv = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", netvm, "bash", "-s"], text=True, capture_output=True, timeout=60, input=setup_veth)

    sniffer = (
        "import json, socket, struct, sys, time\n"
        "s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(3))\n"
        "s.bind(('u59peer', 0))\n"
        "s.settimeout(0.5)\n"
        "end = time.time() + float(sys.argv[1])\n"
        "counts = {}\n"
        "while time.time() < end:\n"
        "    try:\n"
        "        pkt, addr = s.recvfrom(65535)\n"
        "    except socket.timeout:\n"
        "        continue\n"
        "    if addr[2] == socket.PACKET_OUTGOING:\n"
        "        continue\n"
        "    if len(pkt) < 34:\n"
        "        continue\n"
        "    eth = struct.unpack('!H', pkt[12:14])[0]\n"
        "    if eth == 0x0800:\n"
        "        ihl = (pkt[14] & 0x0f) * 4\n"
        "        proto = pkt[14 + 9]\n"
        "        dst = socket.inet_ntoa(pkt[14 + 16:14 + 20])\n"
        "        dport = struct.unpack('!H', pkt[14 + ihl + 2:14 + ihl + 4])[0] if proto in (6, 17) and len(pkt) >= 14 + ihl + 4 else 0\n"
        "        k = f'v4:{proto}:{dst}:{dport}'\n"
        "        counts[k] = counts.get(k, 0) + 1\n"
        "    elif eth == 0x86dd and len(pkt) >= 54:\n"
        "        proto = pkt[14 + 6]\n"
        "        dst = socket.inet_ntop(socket.AF_INET6, pkt[14 + 24:14 + 40])\n"
        "        dport = struct.unpack('!H', pkt[14 + 40 + 2:14 + 40 + 4])[0] if proto in (6, 17) and len(pkt) >= 58 else 0\n"
        "        k = f'v6:{proto}:{dst}:{dport}'\n"
        "        counts[k] = counts.get(k, 0) + 1\n"
        "print(json.dumps(counts, indent=2, sort_keys=True), flush=True)\n"
    )
    vm(netvm, "cat > /tmp/u59_sniff.py", inp=sniffer)
    p_sn = subprocess.Popen(
        ["qvm-run", "--no-gui", "-p", "-u", "root", netvm, "ip netns exec u59up python3 /tmp/u59_sniff.py 16"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(2)
    probe_script = pathlib.Path("/root/e2e/exp-u59/scripts/u59_probe.py").read_text()
    vm(CLI, "cat > /tmp/u59_probe.py", user="user", inp=probe_script)
    pr = vm(CLI, f"python3 /tmp/u59_probe.py steady {short}-netvm 5 10.139.1.1 1", user="user", timeout=60)
    sn_out, sn_err = p_sn.communicate(timeout=40)
    (LOGDIR / f"{short}-netvm-live.txt").write_text(f"=== SETUP ===\n{r_sv.stdout}\n{r_sv.stderr}\n=== SNIFF ===\n{sn_out}\n{sn_err}\n=== PROBE ===\n{pr.stdout}\n{pr.stderr}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {netvm}")
    print(f"[{short}-netvm] sniff:\n{sn_out.strip()}", flush=True)
    return {"case": f"{short}-netvm", "sniff": sn_out.strip()}


def main():
    out = {
        "d13_f3b": run_f3b("e2e-exp-u59-fw-d13", "d13min"),
        "f44_f3b": run_f3b("e2e-exp-u59-fw-f44", "f44min"),
        "d13_netvm": run_netvm_live("e2e-exp-u59-net-d13", "d13min"),
        "f44_netvm": run_netvm_live("e2e-exp-u59-net-f44", "f44min"),
    }
    (LOGDIR / "extra-summary.json").write_text(json.dumps(out, indent=2))
    print("EXTRA_MIN_DONE", flush=True)


if __name__ == "__main__":
    main()
