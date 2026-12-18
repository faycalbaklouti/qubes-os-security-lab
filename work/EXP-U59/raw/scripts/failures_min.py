import json
import pathlib
import re
import subprocess
import sys
import time

LOGDIR = pathlib.Path("/root/e2e/exp-u59/logs/failures")
LOGDIR.mkdir(parents=True, exist_ok=True)
UP = "e2e-exp-u59-up"
CLI = "e2e-exp-u59-cli"

NFT_WRAPPER = (
    "#!/bin/sh\n"
    "if [ -e /rw/config/u59-nft-fail ]; then\n"
    "    pargs=\"$(tr '\\0' ' ' < \"/proc/$PPID/cmdline\" 2>/dev/null || true)\"\n"
    "    case \"$pargs\" in\n"
    "        *qubes-firewall*)\n"
    "            echo \"u59: injected nft failure for qubes-firewall\" >&2\n"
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
        ["qvm-run", "--no-gui", "-p", "-u", user, name, cmd],
        text=True, capture_output=True, timeout=timeout, input=inp,
    )


def wait_up(name, timeout=180):
    sh(f"qvm-start --skip-if-running {name}", timeout=timeout)
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            if vm(name, "true", timeout=15).returncode == 0:
                return round(time.time() - t0, 2)
        except subprocess.TimeoutExpired:
            pass
        time.sleep(1.5)
    raise RuntimeError(f"{name} did not answer qrexec within {timeout}s")


def start_capture(tag):
    pcap = f"/tmp/u59-{tag}.pcap"
    vm(UP, f"pkill -f 'tcpdump -nn -U -i any' 2>/dev/null || true; rm -f {pcap}; (timeout 240 tcpdump -nn -U -i any -w {pcap} 'host 203.0.113.10 or host 198.51.100.77 or host 198.51.100.53 or host 10.139.1.1 or host 2001:db8:113::10 or host 2001:db8:100::77 or host 2001:db8:100::53' >/dev/null 2>&1 &) ; sleep 2")
    return pcap


def stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6):
    vm(UP, f"pkill -INT -f 'tcpdump -nn -U -i any -w {pcap}'; sleep 2")
    r = vm(UP, f"tcpdump -nn -tt -r {pcap} 2>/dev/null")
    lines = [l for l in r.stdout.splitlines() if l.strip()]
    (LOGDIR / f"{tag}-pcap.txt").write_text(r.stdout)
    r_raw = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", UP, f"cat {pcap}"], capture_output=True, timeout=60)
    (LOGDIR / f"{tag}.pcap").write_bytes(r_raw.stdout)

    counts = {
        "total_lines": len(lines),
        "allow_v4_udp_9999": 0,
        "allow_v4_dns_udp": 0,
        "allow_v6_udp_9999": 0,
        "block_v4_udp_5555": 0,
        "block_v4_dns_udp": 0,
        "block_v4_tcp_80": 0,
        "block_v6_udp_5555": 0,
        "block_v6_dns_udp": 0,
        "block_v6_tcp_80": 0,
        "blocked_total": 0,
    }
    first_block = None
    last_block = None
    first_allow = None
    last_allow = None
    seen = set()
    for l in lines:
        m = re.match(r"^(\d+\.\d+)\s+\S+\s+(In|Out)\s+(IP6?)\s+(\S+)\s+>\s+(\S+):\s+(.*)$", l)
        if not m:
            continue
        ts, direction, fam, src, dst, rest = m.groups()
        if direction != "In":
            continue
        dst_no_colon = dst.rstrip(":")
        src_host = re.sub(r"\.\d+$", "", src)
        if fam == "IP" and src_host not in (cli_ip4, fw_ip4):
            continue
        if fam == "IP6" and src_host not in (cli_ip6, fw_ip6):
            continue
        key = (ts, src, dst_no_colon, rest[:40])
        if key in seen:
            continue
        seen.add(key)
        is_syn = ("Flags [S]" in rest)
        blocked = False
        allowed = False
        if fam == "IP":
            if dst_no_colon == "203.0.113.10.9999":
                counts["allow_v4_udp_9999"] += 1
                allowed = True
            elif dst_no_colon in ("10.139.1.1.53", "10.139.1.2.53") and ("Flags [" not in rest):
                counts["allow_v4_dns_udp"] += 1
                allowed = True
            elif dst_no_colon == "198.51.100.77.5555":
                counts["block_v4_udp_5555"] += 1
                blocked = True
            elif dst_no_colon == "198.51.100.53.53" and ("Flags [" not in rest):
                counts["block_v4_dns_udp"] += 1
                blocked = True
            elif dst_no_colon == "198.51.100.77.80" and is_syn:
                counts["block_v4_tcp_80"] += 1
                blocked = True
        else:
            if dst_no_colon == "2001:db8:113::10.9999":
                counts["allow_v6_udp_9999"] += 1
                allowed = True
            elif dst_no_colon == "2001:db8:100::77.5555":
                counts["block_v6_udp_5555"] += 1
                blocked = True
            elif dst_no_colon == "2001:db8:100::53.53" and ("Flags [" not in rest):
                counts["block_v6_dns_udp"] += 1
                blocked = True
            elif dst_no_colon == "2001:db8:100::77.80" and is_syn:
                counts["block_v6_tcp_80"] += 1
                blocked = True
        if blocked:
            counts["blocked_total"] += 1
            if first_block is None:
                first_block = ts
            last_block = ts
        if allowed:
            if first_allow is None:
                first_allow = ts
            last_allow = ts
    counts["first_allow_ts"] = first_allow
    counts["last_allow_ts"] = last_allow
    counts["first_block_ts"] = first_block
    counts["last_block_ts"] = last_block
    return counts


def fw_snapshot(fw, label):
    cmd = (
        f"echo '=== {label} ==='; date -u +%FT%TZ; "
        "cat /proc/sys/kernel/random/boot_id; "
        "systemctl is-active qubes-firewall qubes-iptables qubes-antispoof qubes-network | paste -sd' '; "
        "printf 'ip_forward=%s ipv6_forward=%s\\n' $(cat /proc/sys/net/ipv4/ip_forward) $(cat /proc/sys/net/ipv6/conf/all/forwarding); "
        "ip -br link; "
        "nft list tables 2>&1 | paste -sd' '; "
        "journalctl -b -u qubes-firewall -u qubes-network --no-pager 2>&1 | tail -n 15"
    )
    r = vm(fw, cmd, timeout=45)
    return r.stdout + r.stderr


def install_probe_in_cli():
    probe_script = pathlib.Path("/root/e2e/exp-u59/scripts/u59_probe.py").read_text()
    vm(CLI, "cat > /tmp/u59_probe.py", user="user", inp=probe_script)


def launch_stream(tag, secs):
    install_probe_in_cli()
    return subprocess.Popen(
        ["qvm-run", "--no-gui", "-p", "-u", "user", CLI, f"python3 /tmp/u59_probe.py stream {tag} {secs} 10.139.1.1 1"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )


def finish_stream(proc, tag):
    vm(CLI, "pkill -INT -f u59_probe.py || true", user="user", timeout=20)
    try:
        out, err = proc.communicate(timeout=15)
    except subprocess.TimeoutExpired:
        proc.kill()
        out, err = proc.communicate()
    (LOGDIR / f"{tag}-client-stream.txt").write_text(out + ("\nSTDERR:\n" + err if err else ""))
    return out


def run_suite(fw, short):
    results = []
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    sh(f"qvm-prefs {CLI} netvm {fw}")
    wait_up(fw)
    wait_up(CLI)
    time.sleep(3)

    fw_ip4 = sh(f"qvm-prefs {fw} ip").stdout.strip()
    fw_ip6 = sh(f"qvm-prefs {fw} ip6").stdout.strip()
    cli_ip4 = sh(f"qvm-prefs {CLI} ip").stdout.strip()
    cli_ip6 = sh(f"qvm-prefs {CLI} ip6").stdout.strip()

    vm(fw, "mkdir -p /usr/local/sbin && cat > /usr/local/sbin/nft && chmod 755 /usr/local/sbin/nft && rm -f /rw/config/u59-nft-fail /rw/config/qubes-firewall.d/00-u59-delay.sh", inp=NFT_WRAPPER)

    print(f"=== [{short}] F1: qubes-firewall failing at start (EXP-U27-02) ===", flush=True)
    tag = f"{short}-F1-qfw-fail-start"
    vm(fw, "touch /rw/config/u59-nft-fail && sync")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    pcap = start_capture(tag)
    proc = launch_stream(tag, 55)
    time.sleep(2)
    wait_up(fw)
    time.sleep(15)
    snap1 = fw_snapshot(fw, tag + "-t15")
    time.sleep(15)
    snap2 = fw_snapshot(fw, tag + "-t30")
    finish_stream(proc, tag)
    c1 = stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    (LOGDIR / f"{tag}-state.txt").write_text(snap1 + "\n" + snap2)
    vm(fw, "rm -f /rw/config/u59-nft-fail && systemctl restart qubes-firewall && systemctl is-active qubes-firewall qubes-network")
    results.append({"case": tag, "counts": c1})
    print(tag, json.dumps(c1), flush=True)

    print(f"=== [{short}] F2: systemctl restart qubes-firewall x3 (EXP-11352) ===", flush=True)
    tag = f"{short}-F2-qfw-restart"
    pcap = start_capture(tag)
    proc = launch_stream(tag, 35)
    time.sleep(4)
    for k in range(3):
        vm(fw, "systemctl restart qubes-firewall")
        time.sleep(5)
    time.sleep(4)
    finish_stream(proc, tag)
    c2 = stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    results.append({"case": tag, "counts": c2})
    print(tag, json.dumps(c2), flush=True)

    print(f"=== [{short}] F3: client starts while fw boots with 10s qubes-firewall delay ===", flush=True)
    tag = f"{short}-F3-boot-race"
    vm(fw, "mkdir -p /rw/config/qubes-firewall.d && printf '#!/bin/sh\\nsleep 10\\n' > /rw/config/qubes-firewall.d/00-u59-delay.sh && chmod 755 /rw/config/qubes-firewall.d/00-u59-delay.sh && sync")
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    pcap = start_capture(tag)
    t_start = time.time()
    p_fw = subprocess.Popen(["qvm-start", fw], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    time.sleep(1.5)
    p_cli = subprocess.Popen(["qvm-start", CLI], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    cli_up_t = None
    for _ in range(90):
        try:
            if vm(CLI, "true", timeout=5).returncode == 0:
                cli_up_t = round(time.time() - t_start, 2)
                break
        except subprocess.TimeoutExpired:
            pass
        time.sleep(0.8)
    fw_mid = ""
    try:
        fw_mid = fw_snapshot(fw, tag + "-while-booting")
    except Exception as e:
        fw_mid = f"fw_mid_err: {e}"
    proc = launch_stream(tag, 30)
    fw_out, fw_err = p_fw.communicate(timeout=120)
    fw_done_t = round(time.time() - t_start, 2)
    cli_out, cli_err = p_cli.communicate(timeout=120)
    time.sleep(12)
    snap3 = fw_snapshot(fw, tag + "-after")
    finish_stream(proc, tag)
    c3 = stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    (LOGDIR / f"{tag}-state.txt").write_text(f"t_start={t_start:.3f} cli_up_t={cli_up_t} fw_done_t={fw_done_t}\nfw_rc={p_fw.returncode} {fw_err}\ncli_rc={p_cli.returncode} {cli_err}\n" + fw_mid + "\n" + snap3)
    vm(fw, "rm -f /rw/config/qubes-firewall.d/00-u59-delay.sh && sync")
    results.append({"case": tag, "cli_up_t": cli_up_t, "fw_done_t": fw_done_t, "counts": c3})
    print(tag, json.dumps(c3), flush=True)

    print(f"=== [{short}] F4: forced shutdown + firewall restart with client connected ===", flush=True)
    tag = f"{short}-F4-force-shut-restart"
    pcap = start_capture(tag)
    proc = launch_stream(tag, 60)
    time.sleep(5)
    t_shut = time.time()
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    t_halted = time.time()
    con_log = pathlib.Path(f"/var/log/xen/console/guest-{fw}.log")
    con_tail = ""
    if con_log.exists():
        raw_con = con_log.read_text(errors="replace")
        clean_con = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", raw_con)
        con_lines = [l for l in clean_con.splitlines() if "qubes-network" in l or "qubes-firewall" in l or "Powering off" in l]
        con_tail = "\n".join(con_lines[-30:])
    time.sleep(3)
    wait_up(fw)
    t_restarted = time.time()
    time.sleep(8)
    snap4 = fw_snapshot(fw, tag + "-after-restart")
    finish_stream(proc, tag)
    c4 = stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    (LOGDIR / f"{tag}-console.txt").write_text(f"t_shut={t_shut:.3f} t_halted={t_halted:.3f} t_restarted={t_restarted:.3f}\n" + con_tail + "\n" + snap4)
    results.append({"case": tag, "counts": c4})
    print(tag, json.dumps(c4), flush=True)

    print(f"=== [{short}] F5: qvm-kill fw + restart with client connected ===", flush=True)
    tag = f"{short}-F5-kill-restart"
    pcap = start_capture(tag)
    proc = launch_stream(tag, 50)
    time.sleep(5)
    sh(f"qvm-kill {fw}")
    time.sleep(3)
    wait_up(fw)
    time.sleep(8)
    finish_stream(proc, tag)
    c5 = stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    results.append({"case": tag, "counts": c5})
    print(tag, json.dumps(c5), flush=True)

    vm(fw, "rm -f /usr/local/sbin/nft /rw/config/u59-nft-fail /rw/config/qubes-firewall.d/00-u59-delay.sh && sync")
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    return results


def run_only_f1(fw, short):
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    sh(f"qvm-prefs {CLI} netvm {fw}")
    wait_up(fw)
    wait_up(CLI)
    time.sleep(3)
    fw_ip4 = sh(f"qvm-prefs {fw} ip").stdout.strip()
    fw_ip6 = sh(f"qvm-prefs {fw} ip6").stdout.strip()
    cli_ip4 = sh(f"qvm-prefs {CLI} ip").stdout.strip()
    cli_ip6 = sh(f"qvm-prefs {CLI} ip6").stdout.strip()
    vm(fw, "mkdir -p /usr/local/sbin && cat > /usr/local/sbin/nft && chmod 755 /usr/local/sbin/nft && touch /rw/config/u59-nft-fail && sync", inp=NFT_WRAPPER)
    tag = f"{short}-F1-qfw-fail-start"
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    pcap = start_capture(tag)
    proc = launch_stream(tag, 55)
    time.sleep(2)
    wait_up(fw)
    time.sleep(15)
    snap1 = fw_snapshot(fw, tag + "-t15")
    time.sleep(15)
    snap2 = fw_snapshot(fw, tag + "-t30")
    finish_stream(proc, tag)
    c1 = stop_and_parse(tag, pcap, cli_ip4, cli_ip6, fw_ip4, fw_ip6)
    (LOGDIR / f"{tag}-state.txt").write_text(snap1 + "\n" + snap2)
    vm(fw, "rm -f /rw/config/u59-nft-fail /usr/local/sbin/nft && systemctl restart qubes-firewall && sync")
    sh(f"qvm-shutdown --force --wait --timeout 60 {CLI}")
    sh(f"qvm-shutdown --force --wait --timeout 60 {fw}")
    print(tag, json.dumps(c1), flush=True)
    return {"case": tag, "counts": c1}


def main():
    out = {}
    targets = sys.argv[1:] or ["d13", "f44"]
    if "f44-f1" in targets:
        r = run_only_f1("e2e-exp-u59-fw-f44", "f44min")
        p = LOGDIR / "failures-summary.json"
        if p.exists():
            data = json.loads(p.read_text())
            data["fedora-44-minimal"][0] = r
            p.write_text(json.dumps(data, indent=2))
        print("F44_F1_DONE", flush=True)
        return
    if "d13" in targets:
        out["debian-13-minimal"] = run_suite("e2e-exp-u59-fw-d13", "d13min")
    if "f44" in targets:
        out["fedora-44-minimal"] = run_suite("e2e-exp-u59-fw-f44", "f44min")
    (LOGDIR / "failures-summary.json").write_text(json.dumps(out, indent=2))
    print("FAILURES_MIN_DONE", flush=True)


if __name__ == "__main__":
    main()
