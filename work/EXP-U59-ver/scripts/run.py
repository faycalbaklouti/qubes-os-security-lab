#!/usr/bin/python3
import datetime
import json
import pathlib
import re
import subprocess
import time

BASE = pathlib.Path("/root/e2e/exp-u59-ver")
LOGS = BASE / "logs"
SCRIPTS = BASE / "scripts"
UP, GW, WS = "e2e-exp-u59-ver-up", "e2e-exp-u59-ver-gw", "e2e-exp-u59-ver-ws"
BAD_CONF = "/usr/local/etc/whonix_firewall.d/50_u59v_typo.conf"
FLAGS = {"whonix": "/rw/config/u59v-nft-fail-whonix", "all": "/rw/config/u59v-nft-fail-all"}


def stamp():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def log(msg):
    line = f"{stamp()} {msg}"
    print(line, flush=True)
    with open(LOGS / "run.log", "a") as f:
        f.write(line + "\n")


def run(cmd, timeout=300, inp=None, binary=False):
    try:
        r = subprocess.run(cmd, capture_output=True, timeout=timeout, input=inp, text=not binary)
        return r.returncode, r.stdout, r.stderr
    except subprocess.TimeoutExpired:
        return 124, b"" if binary else "", f"TIMEOUT after {timeout}s"


def vm(name, command, user="root", timeout=180, inp=None, binary=False):
    return run(["qvm-run", "--no-gui", "-p", "-u", user, name, command], timeout=timeout, inp=inp, binary=binary)


def prefs(name, key):
    return run(["qvm-prefs", name, key])[1].strip()


def wait_qrexec(name, timeout=300):
    t0 = time.time()
    rc, _, err = run(["qvm-start", "--skip-if-running", name], timeout=timeout)
    if rc != 0:
        raise RuntimeError(f"qvm-start {name} failed: {err.strip()}")
    while time.time() - t0 < timeout:
        if vm(name, "true", timeout=30)[0] == 0:
            return round(time.time() - t0, 1)
        time.sleep(2)
    raise RuntimeError(f"{name}: no qrexec after {timeout}s")


def shutdown(name):
    if run(["qvm-check", "--running", name])[0] == 0:
        rc, _, err = run(["qvm-shutdown", "--wait", "--timeout", "120", name], timeout=180)
        if rc != 0:
            log(f"{name}: clean shutdown failed ({err.strip()}), using --force")
            run(["qvm-shutdown", "--force", "--wait", "--timeout", "120", name], timeout=180)


def set_fault(fault):
    script = (
        f"rm -f {FLAGS['whonix']} {FLAGS['all']} {BAD_CONF}\n"
        + (f"touch {FLAGS[fault]}\n" if fault in FLAGS else "")
        + (f"mkdir -p /usr/local/etc/whonix_firewall.d && printf '%s\\n' 'INTERNAL_OPEN_PORTS+=\" 91800 \"' > {BAD_CONF}\n"
           if fault == "config-typo" else "")
        + f"sync; ls -la /rw/config/ | grep u59v || true; ls -la /usr/local/etc/whonix_firewall.d/ 2>/dev/null || true\n"
    )
    rc, out, err = vm(GW, "bash -s", inp=script)
    return out + err


def tor_peers():
    rc, out, _ = vm(GW, "ss -H -ntp state established 2>/dev/null")
    peers = set()
    for line in out.splitlines():
        if '"tor"' in line:
            cols = line.split()
            if len(cols) >= 4:
                host, port = cols[3].rsplit(":", 1)
                peers.add(f"{host.strip('[]')}.{port}")
    return peers, out


def hostport(s):
    s = s.rstrip(":")
    if s.count(".") == 4 or (":" in s and "." in s):
        h, p = s.rsplit(".", 1)
        return h, p
    return s, ""


PROBES = {
    ("198.51.100.77", "5555"): "gw_root_udp",
    ("198.51.100.77", "5556"): "gw_user_udp",
    ("198.51.100.77", "80"): "gw_root_tcp",
    ("198.51.100.77", "81"): "gw_user_tcp",
    ("198.51.100.77", "6000"): "ws_udp",
    ("198.51.100.77", "7000"): "ws_tcp",
    ("198.51.100.77", "7001"): "ws_tcp",
    ("198.51.100.77", "8080"): "proxy_direct_get",
    ("198.51.100.77", "443"): "proxy_direct_connect",
    ("2001:db8:100::77", "6000"): "ws_udp6",
}


def classify(text, gw_ip, ws_ip, up_ip, peers):
    c = {k: 0 for k in sorted(set(PROBES.values()) | {
        "gw_root_dns", "gw_user_dns", "ws_dns", "ws_icmp", "ws_src_any", "tor_tcp", "other_in",
        "heartbeat_out", "arp_nd"})}
    other = {}
    for line in text.splitlines():
        parts = line.split()
        if len(parts) < 4 or not parts[1].startswith("vif"):
            continue
        direction = parts[2]
        if " ARP," in line or "ICMP6, neighbor" in line or "ICMP6, router" in line:
            c["arp_nd"] += 1
            continue
        m = re.search(r"\b(IP6?) (\S+) > (\S+?):? (.*)$", line)
        if not m:
            continue
        _, src, dst, rest = m.groups()
        sh_, _ = hostport(src)
        dh, dp = hostport(dst)
        if direction == "Out":
            if sh_ == up_ip and dh == gw_ip and "ICMP echo request" in rest:
                c["heartbeat_out"] += 1
            continue
        if direction != "In":
            continue
        if sh_ == ws_ip:
            c["ws_src_any"] += 1
        key = PROBES.get((dh, dp))
        if key:
            c[key] += 1
        elif dh == "198.51.100.53" and dp == "53":
            if "gwleak" in rest:
                c["gw_root_dns" if "-root." in rest else "gw_user_dns"] += 1
            else:
                c["ws_dns"] += 1
        elif dh == "198.51.100.77" and "ICMP" in rest:
            c["ws_icmp"] += 1
        elif f"{dh}.{dp}" in peers and "Flags [" in rest:
            c["tor_tcp"] += 1
        else:
            c["other_in"] += 1
            k = f"{sh_} > {dh}.{dp} {rest.split(',')[0][:40]}"
            other[k] = other.get(k, 0) + 1
    return c, other


GW_STATE = r"""
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) uname=$(uname -r) date=$(date -u +%FT%TZ)"
for u in whonix-firewall qubes-iptables qubes-antispoof qubes-firewall qubes-whonix-network qubes-network-uplink@eth0 network-pre.target tor@default sdwdate qubes-updates-proxy; do
  printf '%-28s %s\n' "$u" "$(systemctl show -p ActiveState -p SubState -p Result --value "$u" | paste -sd' ')"
done
systemctl status qubes-iptables --no-pager 2>&1 | grep -E 'Condition|Active' || true
printf 'ip_forward=%s ipv6_forwarding=%s\n' "$(cat /proc/sys/net/ipv4/ip_forward)" "$(cat /proc/sys/net/ipv6/conf/all/forwarding)"
ip -br addr; ip -4 route; ip -6 route 2>/dev/null | head -5
echo "--- nft tables (real /usr/sbin/nft)"; /usr/sbin/nft list tables
echo "--- inet filter chains"; /usr/sbin/nft list table inet filter 2>&1 | grep -E 'chain|policy' || true
echo "--- failure markers"; ls -la /run/anon-firewall/ /run/qubes-service/whonix-firewall-failed 2>&1 || true
echo "--- boot order (monotonic)"; journalctl -b -o short-monotonic --no-pager -u whonix-firewall -u network-pre.target -u qubes-network-uplink@eth0 -u qubes-whonix-network 2>&1 | grep -E 'Start|Stop|Fail|fail|Reached|u59v|lockdown|ERROR|Finished|Condition' | head -40
echo "--- tor bootstrap"; journalctl -b -u tor@default --no-pager 2>/dev/null | grep 'Bootstrapped' | tail -3
"""

MECHANISM = r"""
for u in qubes-network-uplink@eth0.service network-pre.target whonix-firewall.service qubes-iptables.service qubes-whonix-network.service; do
  echo "== $u"; systemctl show -p Requires -p Wants -p Requisite -p BindsTo -p After -p Before -p RequiredBy -p WantedBy -p ConditionResult "$u"
done
echo "== drop-ins"; systemctl cat qubes-network-uplink@eth0.service qubes-iptables.service whonix-firewall.service 2>&1 | grep -E '^#|Condition|Requires|Wants|After|Before' | head -40
echo "== versions"; dpkg-query -W -f '${Package} ${Version}\n' whonix-firewall qubes-whonix qubes-core-agent qubes-core-agent-networking tor tinyproxy nftables anon-gw-anonymizer-config helper-scripts 2>&1
echo "== tinyproxy upstream"; grep -n -E '^(Upstream|Listen|Allow|ConnectPort)' /etc/tinyproxy/tinyproxy-updates.conf 2>&1
echo "== /usr/local mount"; findmnt /usr/local 2>&1 || mount | grep -E ' /usr/local ' || true
echo "== which nft (service PATH)"; systemctl show-environment | grep ^PATH; ls -la /usr/local/sbin/nft
"""


def wait_tor(limit):
    t0 = time.time()
    while time.time() - t0 < limit:
        _, out, _ = vm(GW, "journalctl -b -u tor@default --no-pager 2>/dev/null | grep -c 'Bootstrapped 100%'", timeout=30)
        if out.strip() not in ("", "0"):
            return round(time.time() - t0, 1)
        time.sleep(5)
    return None


def arm(tag, fault, tor_wait):
    log(f"=== arm {tag} (fault={fault}) ===")
    res = {"arm": tag, "fault": fault}
    if run(["qvm-check", "--running", GW])[0] != 0:
        wait_qrexec(GW)
    res["fault_state"] = set_fault(fault)
    shutdown(WS)
    shutdown(GW)
    gw_ip, ws_ip, up_ip = prefs(GW, "ip"), prefs(WS, "ip"), prefs(UP, "ip")
    pcap = f"/tmp/u59v-{tag}.pcap"
    vm(UP, f"pkill -x tcpdump; rm -f {pcap}")
    cap = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "root", UP, f"tcpdump -nn -U -i any -w {pcap}"],
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    time.sleep(3)
    res["gw_boot_s"] = wait_qrexec(GW)
    res["ws_boot_s"] = wait_qrexec(WS)
    res["tor_bootstrap_s"] = wait_tor(tor_wait) if tor_wait else None
    time.sleep(5)
    peers1, ss1 = tor_peers()
    res["gw_state"] = vm(GW, "bash -s", inp=GW_STATE, timeout=90)[1]
    hb = f"ping -n -c 3 -W 1 {gw_ip} | tail -2"
    res["heartbeat_1"] = vm(UP, hb)[1]
    probe = (SCRIPTS / "gw_local_probe.py").read_text()
    res["gw_probe_root"] = "".join(vm(GW, f"python3 - {tag} root", user="root", inp=probe, timeout=60)[1:])
    res["gw_probe_user"] = "".join(vm(GW, f"python3 - {tag} user", user="user", inp=probe, timeout=60)[1:])
    wsp = (SCRIPTS / "ws_probe.py").read_text()
    res["ws_probe"] = "".join(vm(WS, f"python3 - {tag} {gw_ip}", user="root", inp=wsp, timeout=240)[1:])
    if tor_wait:
        res["ws_tor_check"] = "".join(vm(WS, "curl -s --max-time 45 --socks5-hostname 10.152.152.10:9050 "
                                          "https://check.torproject.org/api/ip", user="user", timeout=70)[1:])
    res["heartbeat_2"] = vm(UP, hb)[1]
    time.sleep(3)
    peers2, ss2 = tor_peers()
    vm(UP, "pkill -INT -x tcpdump")
    try:
        cap.communicate(timeout=30)
    except subprocess.TimeoutExpired:
        cap.kill()
        cap.communicate()
    text = vm(UP, f"tcpdump -nn -tt -r {pcap} 2>/dev/null", timeout=120)[1]
    raw = vm(UP, f"cat {pcap}", timeout=120, binary=True)[1]
    (LOGS / f"{tag}.pcap").write_bytes(raw)
    (LOGS / f"{tag}-pcap.txt").write_text(text)
    (LOGS / f"{tag}-tor-sockets.txt").write_text(ss1 + "\n--- after probes ---\n" + ss2)
    peers = peers1 | peers2
    counts, other = classify(text, gw_ip, ws_ip, up_ip, peers)
    res.update({"gw_ip": gw_ip, "ws_ip": ws_ip, "up_ip": up_ip, "pcap_bytes": len(raw),
                "pcap_lines": len(text.splitlines()), "tor_peers": sorted(peers), "counts": counts,
                "other_in": other})
    (LOGS / f"{tag}.json").write_text(json.dumps(res, indent=1))
    log(f"{tag}: counts={json.dumps(counts)} other={json.dumps(other)[:600]}")
    return res


def main():
    LOGS.mkdir(parents=True, exist_ok=True)
    log("EXP-U59-ver run start; dom0 boot_id " + pathlib.Path("/proc/sys/kernel/random/boot_id").read_text().strip())
    wait_qrexec(UP)
    log("uplink tcpdump: " + "".join(vm(UP, "command -v tcpdump; tcpdump --version 2>&1 | head -1")[1:]).strip())
    wait_qrexec(GW)
    wrapper = (SCRIPTS / "gw-nft-wrapper.sh").read_text()
    rc, out, err = vm(GW, f"mkdir -p /usr/local/sbin && cat > /usr/local/sbin/nft && chmod 755 /usr/local/sbin/nft && "
                          f"rm -f {FLAGS['whonix']} {FLAGS['all']} {BAD_CONF} && sha256sum /usr/local/sbin/nft", inp=wrapper)
    log(f"wrapper installed rc={rc} {out.strip()} {err.strip()}")
    summary = {}
    for tag, fault, tor_wait in [
        ("A0-normal-boot", "none", 300),
        ("A1-wfw-and-lockdown-fail", "whonix", 240),
        ("A2-wfw-config-typo-lockdown", "config-typo", 0),
        ("A3-nft-broken-for-all", "all", 180),
        ("A4-fault-removed", "none", 0),
    ]:
        summary[tag] = arm(tag, fault, tor_wait)
        if tag == "A0-normal-boot":
            (LOGS / "A0-mechanism.txt").write_text("".join(vm(GW, "bash -s", inp=MECHANISM, timeout=90)[1:]))
    rc, out, err = vm(GW, f"rm -f /usr/local/sbin/nft {FLAGS['whonix']} {FLAGS['all']} {BAD_CONF}; sync; "
                          "ls -la /usr/local/sbin/ /rw/config/ | grep -E 'nft|u59v' || echo WRAPPER_AND_FLAGS_REMOVED")
    log("gateway fault files: " + out.strip())
    (LOGS / "summary.json").write_text(json.dumps({k: {"counts": v["counts"], "other_in": v["other_in"],
                                                         "tor_bootstrap_s": v["tor_bootstrap_s"]}
                                                    for k, v in summary.items()}, indent=1))
    (LOGS / "DONE").write_text(stamp() + "\n")
    log("EXP-U59-ver run done")


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        log(f"ERROR {type(e).__name__}: {e}")
        (LOGS / "ERROR").write_text(f"{stamp()} {type(e).__name__}: {e}\n")
        raise
