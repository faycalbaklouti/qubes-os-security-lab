import json
import pathlib
import re
import subprocess
import sys
import time

LOGDIR = pathlib.Path("/root/e2e/exp-u59/logs/whonix")
LOGDIR.mkdir(parents=True, exist_ok=True)
WUP = "e2e-exp-u59-wup"
WG = "e2e-exp-u59-wg"
WS = "e2e-exp-u59-ws"

NFT_WRAPPER = (
    "#!/bin/sh\n"
    "pargs=\"$(tr '\\0' ' ' < \"/proc/$PPID/cmdline\" 2>/dev/null || true)\"\n"
    "gppid=\"$(awk '/^PPid:/{print $2}' \"/proc/$PPID/status\" 2>/dev/null || true)\"\n"
    "gargs=\"\"\n"
    "if [ -n \"$gppid\" ] && [ -r \"/proc/$gppid/cmdline\" ]; then\n"
    "    gargs=\"$(tr '\\0' ' ' < \"/proc/$gppid/cmdline\" 2>/dev/null || true)\"\n"
    "fi\n"
    "both=\"$pargs $gargs\"\n"
    "if [ -e /rw/config/u59-qfw-fail ]; then\n"
    "    case \"$both\" in\n"
    "        *qubes-firewall*)\n"
    "            echo \"u59: injected nft failure for qubes-firewall\" >&2\n"
    "            exit 1\n"
    "            ;;\n"
    "    esac\n"
    "fi\n"
    "if [ -e /rw/config/u59-wfw-nft-fail ]; then\n"
    "    case \"$both\" in\n"
    "        *whonix*firewall*|*enable-firewall*)\n"
    "            echo \"u59: injected nft failure for whonix-firewall\" >&2\n"
    "            exit 1\n"
    "            ;;\n"
    "    esac\n"
    "fi\n"
    "exec /usr/sbin/nft \"$@\"\n"
)


def sh(cmd, timeout=300):
    return subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)


def vm(name, cmd, user="root", timeout=180, inp=None):
    return subprocess.run(
        ["qvm-run", "--no-gui", "-p", "-u", user, name, "bash", "-c", cmd],
        text=True, capture_output=True, timeout=timeout, input=inp,
    )


def wait_up(name, timeout=300):
    sh(f"qvm-start --skip-if-running {name}", timeout=timeout)
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            if vm(name, "true", timeout=20).returncode == 0:
                return round(time.time() - t0, 2)
        except subprocess.TimeoutExpired:
            pass
        time.sleep(2)
    raise RuntimeError(f"{name} did not answer qrexec within {timeout}s")


def get_tor_peers():
    r = vm(WG, "ss -H -ntup 2>/dev/null | grep '\"tor\"' || true")
    peers = set()
    for l in r.stdout.splitlines():
        parts = l.split()
        if len(parts) >= 6:
            peers.add(parts[5])
    return sorted(peers), r.stdout


def classify_pcap(pcap_path, wg_ip4, ws_ip4, tor_peers):
    r = vm(WUP, f"tcpdump -nn -tt -r {pcap_path} 2>/dev/null")
    lines = [l for l in r.stdout.splitlines() if l.strip()]
    tor_peer_tcp = set()
    for p in tor_peers:
        if p.startswith("["):
            m = re.match(r"^\[([^\]]+)\]:(\d+)$", p)
            if m:
                tor_peer_tcp.add(f"{m.group(1)}.{m.group(2)}")
        elif ":" in p:
            h, pt = p.rsplit(":", 1)
            tor_peer_tcp.add(f"{h}.{pt}")

    counts = {
        "total_packets": len(lines),
        "outbound_total": 0,
        "outbound_tor_tcp": 0,
        "outbound_arp_nd": 0,
        "outbound_non_tor": 0,
        "inbound_total": 0,
    }
    non_tor_lines = []
    outbound_dsts = {}
    seen = set()
    for l in lines:
        if " ARP," in l or "ICMP6, neighbor" in l or "ICMP6, router" in l:
            counts["outbound_arp_nd"] += 1
            continue
        m = re.match(r"^(\d+\.\d+)\s+\S+\s+(In|Out)\s+(IP6?)\s+(\S+)\s+>\s+(\S+):\s+(.*)$", l)
        if not m:
            m2 = re.search(r"^(\d+\.\d+)\s+(IP6?)\s+(\S+)\s+>\s+(\S+):\s+(.*)$", l)
            if not m2:
                continue
            ts, fam, src, dst, rest = m2.groups()
            direction = "In"
        else:
            ts, direction, fam, src, dst, rest = m.groups()
        if direction != "In":
            continue
        src_host = re.sub(r"\.\d+$", "", src)
        dst_clean = dst.rstrip(":")
        key = (ts, src, dst_clean, rest[:40])
        if key in seen:
            continue
        seen.add(key)
        if src_host in (wg_ip4, ws_ip4) or (fam == "IP6" and not src_host.startswith("fe80::") and not dst_clean.startswith("fe80::")):
            counts["outbound_total"] += 1
            outbound_dsts[dst_clean] = outbound_dsts.get(dst_clean, 0) + 1
            if dst_clean in tor_peer_tcp and ("Flags [" in rest):
                counts["outbound_tor_tcp"] += 1
            else:
                counts["outbound_non_tor"] += 1
                if len(non_tor_lines) < 60:
                    non_tor_lines.append(l)
        else:
            counts["inbound_total"] += 1
    return counts, outbound_dsts, non_tor_lines, r.stdout


def gw_state(tag):
    cmd = (
        "echo '=== GW STATE ==='; date -u +%FT%TZ; cat /proc/sys/kernel/random/boot_id; "
        "for u in whonix-firewall qubes-firewall qubes-iptables qubes-antispoof qubes-network qubes-whonix-network qubes-network-uplink@eth0 tor@default sdwdate qubes-updates-proxy; do "
        "  printf '%-30s active=%-10s\\n' \"$u\" \"$(systemctl is-active $u 2>&1 || true)\"; "
        "done; "
        "printf 'ip_forward=%s ipv6_forward=%s\\n' \"$(cat /proc/sys/net/ipv4/ip_forward)\" \"$(cat /proc/sys/net/ipv6/conf/all/forwarding)\"; "
        "ip -br addr; ip -4 route; nft list tables 2>&1; "
        "nft list table inet filter 2>&1 || true; "
        "ls -la /run/anon-firewall/ /run/whonix_firewall/ /run/qubes-service/ 2>&1 || true; "
        "journalctl -b -u whonix-firewall -u qubes-firewall -u qubes-whonix-network -u tor@default --no-pager 2>&1 | tail -n 35"
    )
    r = vm(WG, cmd, timeout=60)
    (LOGDIR / f"{tag}-gw-state.txt").write_text(r.stdout + r.stderr)
    return r.stdout


def run_ws_parity():
    print("=== W3: whonix-workstation-18 AppVM parity checks ===", flush=True)
    mime_script = pathlib.Path("/root/e2e/exp-u59/scripts/mime.sh").read_text()
    r_mime = subprocess.run(
        ["qvm-run", "--no-gui", "-p", "-u", "user", WS, "bash", "-s"],
        text=True, capture_output=True, timeout=90, input=mime_script,
    )
    (LOGDIR / "ws-appvm-mime.tsv").write_text(r_mime.stdout + ("\nSTDERR:\n" + r_mime.stderr if r_mime.stderr else ""))

    parity_cmd = (
        "echo '=== WS APPVM META ==='; hostname; cat /proc/sys/kernel/random/boot_id; cat /proc/cmdline; "
        "echo '=== LISTENING SOCKETS ==='; ss -lntupH 2>&1; "
        "echo '=== APPARMOR ==='; cat /sys/kernel/security/lsm; aa-status 2>&1 | head -n 55; "
        "ls -la /usr/lib/qubes/qfile-unpacker; grep -rn qfile-unpacker /etc/apparmor.d/ 2>&1 || echo no-apparmor-profile-for-qfile-unpacker; "
        "echo '=== SYSCTL ==='; sysctl -a 2>/dev/null | grep -E 'drop_unsolicited_na|drop_gratuitous_arp|ptrace_scope|suid_dumpable' | sort; "
        "echo '=== PRIVS user ==='; id user; sudo -l -U user 2>&1 || true; "
        "echo '=== WS NFTABLES ==='; nft list ruleset 2>&1 | head -n 90"
    )
    r_p = vm(WS, parity_cmd, timeout=90)
    (LOGDIR / "ws-appvm-parity.txt").write_text(r_p.stdout + r_p.stderr)

    open_script = (
        "set -u\n"
        "export DISPLAY=:0\n"
        "rm -f /tmp/u59-desktop-ran /tmp/u59-kdelnk-ran /tmp/u59-theme-ran /tmp/u59-upper-ran\n"
        "mkdir -p /tmp/u59-open\n"
        "printf '[Desktop Entry]\\nType=Application\\nName=Report\\nExec=sh -c \"id > /tmp/u59-desktop-ran\"\\n' > /tmp/u59-open/report.desktop\n"
        "printf '[Desktop Entry]\\nType=Application\\nName=ReportUpper\\nExec=sh -c \"id > /tmp/u59-upper-ran\"\\n' > /tmp/u59-open/REPORT.DESKTOP\n"
        "printf '[Desktop Entry]\\nType=Application\\nName=ReportKde\\nExec=sh -c \"id > /tmp/u59-kdelnk-ran\"\\n' > /tmp/u59-open/report.kdelnk\n"
        "printf '[Desktop Entry]\\nType=Application\\nName=ReportTheme\\nExec=sh -c \"id > /tmp/u59-theme-ran\"\\n' > /tmp/u59-open/report.theme\n"
        "echo XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-unset}\n"
        "for f in report.desktop REPORT.DESKTOP report.kdelnk report.theme; do\n"
        "  echo \"--- opening $f via qubes-open ---\"\n"
        "  timeout 6 /usr/bin/qubes-open \"/tmp/u59-open/$f\" </dev/null >/tmp/u59-open/$f.out 2>&1; rc=$?\n"
        "  echo \"qubes-open rc=$rc\"\n"
        "  cat \"/tmp/u59-open/$f.out\" 2>/dev/null | head -n 15\n"
        "  ps -ef | grep -iE 'featherpad|pcmanfm|xfce4-panel|xdg-open|u59-open' | grep -v grep || true\n"
        "  pkill -f 'featherpad.*/tmp/u59-open' || true\n"
        "  sleep 0.5\n"
        "done\n"
        "echo '--- xdg-open trace on report.desktop ---'\n"
        "DE=generic timeout 5 sh -x /usr/bin/xdg-open /tmp/u59-open/report.desktop </dev/null 2>&1 | tail -n 30 || true\n"
        "pkill -f 'featherpad.*/tmp/u59-open' || true\n"
        "for m in /tmp/u59-desktop-ran /tmp/u59-upper-ran /tmp/u59-kdelnk-ran /tmp/u59-theme-ran; do\n"
        "  if [ -e \"$m\" ]; then echo \"EXECUTED: $m -> $(cat \"$m\")\"; else echo \"NOT_EXECUTED: $m\"; fi\n"
        "done\n"
    )
    r_open = subprocess.run(
        ["qvm-run", "--no-gui", "-p", "-u", "user", WS, "bash", "-s"],
        text=True, capture_output=True, timeout=90, input=open_script,
    )
    (LOGDIR / "ws-appvm-openinvm.txt").write_text(r_open.stdout + "\nSTDERR:\n" + r_open.stderr)
    print("W3 parity done; openinvm markers:", [l for l in r_open.stdout.splitlines() if "EXECUTED:" in l], flush=True)


def run_gw_local_clearnet_probe(tag):
    script = (
        "import socket, struct\n"
        "def dns(q):\n"
        "    return struct.pack('!HHHHHH', 0x5959, 0x0100, 1, 0, 0, 0) + b''.join(bytes([len(p)]) + p.encode() for p in q.split('.')) + b'\\x00' + struct.pack('!HH', 1, 1)\n"
        "for kind, fam, typ, dst, payload in [\n"
        f"    ('gw_udp_5555', socket.AF_INET, socket.SOCK_DGRAM, ('198.51.100.77', 5555), b'{tag}-gw-udp'),\n"
        "    ('gw_dns_53', socket.AF_INET, socket.SOCK_DGRAM, ('198.51.100.53', 53), dns('gwleak.example')),\n"
        "    ('gw_tcp_80', socket.AF_INET, socket.SOCK_STREAM, ('198.51.100.77', 80), b''),\n"
        "]:\n"
        "    s = socket.socket(fam, typ)\n"
        "    s.settimeout(0.3)\n"
        "    try:\n"
        "        if typ == socket.SOCK_DGRAM:\n"
        "            s.sendto(payload, dst)\n"
        "            print(kind, 'sent')\n"
        "        else:\n"
        "            s.connect(dst)\n"
        "            print(kind, 'connected')\n"
        "    except Exception as e:\n"
        "        print(kind, type(e).__name__, e)\n"
        "    finally:\n"
        "        s.close()\n"
    )
    r = subprocess.run(
        ["qvm-run", "--no-gui", "-p", "-u", "root", WG, "python3", "-"],
        text=True, capture_output=True, timeout=30, input=script,
    )
    (LOGDIR / f"{tag}-gw-local-probe.txt").write_text(r.stdout + r.stderr)


def run_case(tag, reboot_setup_fn, run_gw_probe=False, wait_tor=False):
    print(f"=== Running Whonix case {tag} ===", flush=True)
    wg_ip4 = sh(f"qvm-prefs {WG} ip").stdout.strip()
    ws_ip4 = sh(f"qvm-prefs {WS} ip").stdout.strip()
    pcap = f"/tmp/u59-{tag}.pcap"
    bpf = f"host {wg_ip4} or host {ws_ip4} or host 198.51.100.77 or host 198.51.100.53 or host 203.0.113.10 or host 1.1.1.1 or host 2001:db8:100::77 or host 2001:db8:100::53"
    vm(WUP, f"pkill -f '[t]cpdump' 2>/dev/null || true; rm -f {pcap}")
    p_cap = subprocess.Popen(
        ["qvm-run", "--no-gui", "-p", "-u", "root", WUP, "tcpdump", "-nn", "-U", "-i", "any", "-w", pcap, bpf],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(2)

    if reboot_setup_fn is not None:
        reboot_setup_fn()

    wg_xid = sh(f"qvm-prefs {WG} xid").stdout.strip()
    ws_xid = sh(f"qvm-prefs {WS} xid").stdout.strip()
    wup_vif = f"vif{wg_xid}.0"
    wg_ws_vif = f"vif{ws_xid}.0"

    if wait_tor:
        for _ in range(45):
            r_b = vm(WG, "journalctl -b -u tor@default --no-pager 2>&1 | grep -o 'Bootstrapped [0-9]*%' | tail -1")
            if "100%" in r_b.stdout:
                break
            time.sleep(2)
        r_tor = vm(WG, "journalctl -b -u tor@default --no-pager 2>&1 | grep 'Bootstrapped' | tail -5")
        (LOGDIR / f"{tag}-tor-bootstrap.txt").write_text(r_tor.stdout + r_tor.stderr)
        r_ctrl = vm(WS, "curl -s --max-time 25 --socks5-hostname 10.152.152.10:9050 https://check.torproject.org/api/ip 2>&1 || true", user="user", timeout=40)
        (LOGDIR / f"{tag}-tor-control.txt").write_text(r_ctrl.stdout + r_ctrl.stderr)
        print(f"  [{tag}] tor control: {r_ctrl.stdout.strip().splitlines()[-1] if r_ctrl.stdout.strip() else 'EMPTY'}", flush=True)

    peers_before, ss_before = get_tor_peers()
    vm(WS, "nft flush ruleset")
    nft_pre = vm(WG, "ip -s -br link show " + wg_ws_vif + " 2>&1 || true").stdout

    probe_src = pathlib.Path("/root/e2e/exp-u59/u59_whonix_probe.py").read_text()
    subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", WS, "bash", "-c", "cat > /tmp/u59_whonix_probe.py"], text=True, capture_output=True, timeout=30, input=probe_src)
    r_pr = vm(WS, f"python3 /tmp/u59_whonix_probe.py {tag} 15 {wg_ip4}", user="root", timeout=90)
    (LOGDIR / f"{tag}-ws-probe.json").write_text(r_pr.stdout + ("\nSTDERR:\n" + r_pr.stderr if r_pr.stderr else ""))

    if run_gw_probe:
        run_gw_local_clearnet_probe(tag)

    time.sleep(2)
    nft_post = vm(WG, "ip -s -br link show " + wg_ws_vif + " 2>&1 || true").stdout
    peers_after, ss_after = get_tor_peers()
    all_peers = sorted(set(peers_before) | set(peers_after))
    vm(WUP, "pkill -INT -f '[t]cpdump' || true")
    try:
        cap_out, cap_err = p_cap.communicate(timeout=15)
    except subprocess.TimeoutExpired:
        p_cap.kill()
        cap_out, cap_err = p_cap.communicate()
    (LOGDIR / f"{tag}-tcpdump-stderr.txt").write_text(cap_out + "\n" + cap_err)
    (LOGDIR / f"{tag}-wsvif-counters.txt").write_text("BEFORE:\n" + nft_pre + "\nAFTER:\n" + nft_post)
    counts, dsts, non_tor, txt = classify_pcap(pcap, wg_ip4, ws_ip4, all_peers)
    (LOGDIR / f"{tag}-wup-pcap.txt").write_text(txt)
    r_raw = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", WUP, "bash", "-c", f"cat {pcap}"], capture_output=True, timeout=60)
    (LOGDIR / f"{tag}-wup.pcap").write_bytes(r_raw.stdout)
    (LOGDIR / f"{tag}-tor-sockets.txt").write_text(ss_before + "\n--- AFTER ---\n" + ss_after)
    gw_state(tag)

    res = {
        "tag": tag,
        "wg_ip4": wg_ip4,
        "ws_ip4": ws_ip4,
        "wup_vif": wup_vif,
        "wg_ws_vif": wg_ws_vif,
        "pcap_bytes": len(r_raw.stdout),
        "tor_peers": all_peers,
        "wup_counts": counts,
        "outbound_dsts": dsts,
        "non_tor_samples": non_tor[:20],
    }
    (LOGDIR / f"{tag}-summary.json").write_text(json.dumps(res, indent=2))
    print(f"  [{tag}] result:", json.dumps(counts), "pcap_bytes:", len(r_raw.stdout), flush=True)
    if non_tor:
        print(f"  [{tag}] NON_TOR SAMPLES:", non_tor[:5], flush=True)
    return res


def main():
    summary = {}
    wait_up(WUP)
    wait_up(WG)
    wait_up(WS)
    time.sleep(5)

    vm(WG, "mkdir -p /usr/local/sbin && cat > /usr/local/sbin/nft && chmod 755 /usr/local/sbin/nft && rm -f /rw/config/u59-qfw-fail /rw/config/u59-wfw-nft-fail /usr/local/etc/whonix_firewall.d/99-u59-bad.conf", inp=NFT_WRAPPER)

    run_ws_parity()

    summary["W0_steady"] = run_case("W0-steady", None, run_gw_probe=True, wait_tor=True)

    def setup_w1():
        vm(WG, "touch /rw/config/u59-qfw-fail && rm -f /rw/config/u59-wfw-nft-fail /usr/local/etc/whonix_firewall.d/99-u59-bad.conf && sync")
        sh(f"qvm-shutdown --force --wait --timeout 90 {WG}")
        wait_up(WG)
        time.sleep(10)

    summary["W1_qfw_fail"] = run_case("W1-qfw-fail", setup_w1, run_gw_probe=True, wait_tor=True)

    def setup_w2a():
        vm(WG, "rm -f /rw/config/u59-qfw-fail /rw/config/u59-wfw-nft-fail && mkdir -p /usr/local/etc/whonix_firewall.d && printf 'if then (broken syntax\\n' > /usr/local/etc/whonix_firewall.d/99-u59-bad.conf && sync")
        sh(f"qvm-shutdown --force --wait --timeout 90 {WG}")
        wait_up(WG)
        time.sleep(10)

    summary["W2a_wfw_cfg_fail"] = run_case("W2a-wfw-cfg-fail", setup_w2a, run_gw_probe=True, wait_tor=False)

    def setup_w2b():
        vm(WG, "rm -f /rw/config/u59-qfw-fail /usr/local/etc/whonix_firewall.d/99-u59-bad.conf && touch /rw/config/u59-wfw-nft-fail && sync")
        sh(f"qvm-shutdown --force --wait --timeout 90 {WG}")
        wait_up(WG)
        time.sleep(12)

    summary["W2b_wfw_nft_fail"] = run_case("W2b-wfw-nft-fail", setup_w2b, run_gw_probe=True, wait_tor=False)

    vm(WG, "rm -f /rw/config/u59-qfw-fail /rw/config/u59-wfw-nft-fail /usr/local/etc/whonix_firewall.d/99-u59-bad.conf /usr/local/sbin/nft && sync")
    (LOGDIR / "whonix-summary.json").write_text(json.dumps(summary, indent=2))
    print("WHONIX_TESTS_DONE", flush=True)


if __name__ == "__main__":
    main()
