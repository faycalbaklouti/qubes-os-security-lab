#!/usr/bin/env python3
import datetime
import fcntl
import json
import re
import subprocess
import sys
import time
from pathlib import Path

LOG_DIR = Path("/root/e2e/exp-u73/matrix-logs")
LOCK_PATH = Path("/root/e2e/LOCK")
SWAP_LOG = Path("/root/e2e/SWAP.log")

NETVM = "e2e-exp-u73-net"
GWVM = "e2e-exp-u73-gw"
WSVM = "e2e-exp-u73-ws"


def run(cmd, stdin_data=None, timeout=90, check=False):
    p = subprocess.run(cmd, input=stdin_data, text=True, capture_output=True, timeout=timeout)
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd failed ({p.returncode}): {cmd}\n{p.stdout}\n{p.stderr}")
    return p.returncode, p.stdout, p.stderr


def qrun(vm, bash_script, timeout=60):
    return run(["qvm-run", "-u", "root", "--pass-io", vm, "bash", "-s"], stdin_data=bash_script, timeout=timeout)


def dom0_boot_id():
    return Path("/proc/sys/kernel/random/boot_id").read_text().strip()


def append_swap_log(line):
    with open(SWAP_LOG, "a") as fh:
        fh.write(line.rstrip("\n") + "\n")


def iso_ns(ts_float):
    sec = int(ts_float)
    nsec = int((ts_float - sec) * 1_000_000_000)
    dt = datetime.datetime.fromtimestamp(sec, datetime.timezone.utc)
    return dt.strftime("%Y-%m-%dT%H:%M:%S") + f",{nsec:09d}+00:00"


def set_netvm_getdate(target_ts_or_none):
    if target_ts_or_none is None:
        script = (
            "cat > /etc/qubes-rpc/qubes.GetDate <<'EOF'\n"
            "#!/bin/sh --\n"
            "export LC_ALL=C\n"
            "case ${1-} in\n"
            "'') exec date -u -Iseconds;;\n"
            "nanosecond|nanoseconds|ns|*) exec date -u -Ins;;\n"
            "esac\n"
            "EOF\n"
            "chmod 755 /etc/qubes-rpc/qubes.GetDate\n"
        )
    else:
        val = iso_ns(target_ts_or_none)
        script = (
            "cat > /etc/qubes-rpc/qubes.GetDate <<'EOF'\n"
            "#!/bin/sh --\n"
            f"printf '%s\\n' '{val}'\n"
            "EOF\n"
            "chmod 755 /etc/qubes-rpc/qubes.GetDate\n"
        )
    rc, out, err = qrun(NETVM, script, timeout=20)
    if rc != 0:
        raise RuntimeError(f"failed setting qubes.GetDate: {out} {err}")


def restore_dom0_clock(base_utc, base_mono, arm_name, boot_id):
    true_now = base_utc + (time.monotonic() - base_mono)
    run(["date", "-u", "-Ins", "-s", f"@{true_now:.9f}"], check=True)
    run(["/sbin/hwclock", "--systohc"], check=False)
    run(["qubes-prefs", "clockvm", "--default"], check=False)
    try:
        set_netvm_getdate(None)
    except Exception:
        pass
    after = time.time()
    drift = after - true_now
    ts_str = datetime.datetime.fromtimestamp(after, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    append_swap_log(
        f"{ts_str} EXP-U73 END: dom0 clock restored after {arm_name} "
        f"(drift={drift:+.3f}s, clockvm=default, boot_id={boot_id}, KSM=0)"
    )
    return after, drift


def get_onion0():
    txt = Path("/root/e2e/exp-u73/sdwdate_50_user.conf").read_text()
    m = re.search(r"http://[a-z2-7]{56}\.onion", txt)
    return m.group(0) if m else ""


def ensure_synced(true_now_fn, wait_secs=75):
    for vm in (GWVM, WSVM):
        rc_st, _, _ = run(["qvm-check", "--running", vm])
        if rc_st != 0:
            run(["qvm-start", vm], check=True, timeout=90)
    t_now = true_now_fn()
    qrun(
        GWVM,
        f"date -u -s '@{t_now:.6f}' >/dev/null; "
        "systemctl stop sdwdate tor@default || true; "
        "rm -rf /var/lib/tor/cached-* /var/lib/tor/unverified-* /var/lib/tor/state /var/lib/sdwdate/* /run/sdwdate/*; "
        "systemctl start tor@default; systemctl start sdwdate",
    )
    qrun(
        WSVM,
        f"date -u -s '@{t_now:.6f}' >/dev/null; "
        "systemctl stop sdwdate || true; "
        "rm -rf /var/lib/sdwdate/* /run/sdwdate/*; "
        "systemctl start sdwdate",
    )
    t0 = time.monotonic()
    while time.monotonic() - t0 < wait_secs:
        _, g, _ = qrun(GWVM, "test -f /run/sdwdate/first_success && echo YES || echo NO")
        _, w, _ = qrun(WSVM, "test -f /run/sdwdate/first_success && echo YES || echo NO")
        if g.strip() == "YES" and w.strip() == "YES":
            return True
        time.sleep(3)
    return False


def run_m11_suspend_arm(arm_name, offset_s, base_utc, base_mono, boot_id, onion0, use_pmsuspend=True):
    def true_now():
        return base_utc + (time.monotonic() - base_mono)

    print(f"\n========== ARM {arm_name} (offset={offset_s}s pmsuspend={use_pmsuspend}) ==========", flush=True)
    ok_sync = ensure_synced(true_now)
    print(f"[{arm_name}] pre-suspend synced={ok_sync}", flush=True)

    _, gw_pre_t, _ = qrun(GWVM, "date -u +%s.%N")
    _, ws_pre_t, _ = qrun(WSVM, "date -u +%s.%N")

    rc_sp_gw, out_sp_gw, err_sp_gw = run(["qvm-run", "-u", "root", "--pass-io", "--service", GWVM, "qubes.SuspendPreAll"], timeout=60)
    rc_sp_ws, out_sp_ws, err_sp_ws = run(["qvm-run", "-u", "root", "--pass-io", "--service", WSVM, "qubes.SuspendPreAll"], timeout=60)

    _, gw_fw_after_pre, _ = qrun(
        GWVM,
        "echo '---GW_SUSPEND_PRE_JOURNAL---'; journalctl -t suspend-pre --no-pager -n 25; "
        "echo '---GW_SDW_FILES---'; ls -la /run/sdwdate/; "
        "echo '---GW_NFT_CHECK_9150---'; nft list table inet filter | grep -E '9150|9108|9040|5300|timesync' | head -n 25",
    )
    _, ws_fw_after_pre, _ = qrun(
        WSVM,
        "echo '---WS_SUSPEND_PRE_JOURNAL---'; journalctl -t suspend-pre --no-pager -n 25; "
        "echo '---WS_SDW_FILES---'; ls -la /run/sdwdate/; "
        "echo '---WS_NFT_CHECK_9150---'; nft list table inet filter | grep -E '9150|9108|9040|5300|timesync' | head -n 25",
    )

    suspend_method_used = []
    wake_info = {}
    with open(LOCK_PATH, "w") as lock_fh:
        fcntl.flock(lock_fh, fcntl.LOCK_EX)
        target_ts = true_now() + offset_s
        ts_str = datetime.datetime.fromtimestamp(true_now(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        append_swap_log(
            f"{ts_str} EXP-U73 START: {arm_name} (target={iso_ns(target_ts)}, boot_id={boot_id}, KSM=0)"
        )
        try:
            for vm in (WSVM, GWVM):
                if use_pmsuspend:
                    rc_p, out_p, err_p = run(["virsh", "-c", "xen:///", "dompmsuspend", vm, "mem"], timeout=30)
                    suspend_method_used.append((vm, "dompmsuspend", rc_p, out_p.strip(), err_p.strip()))
                    if rc_p != 0:
                        rc_p2, out_p2, err_p2 = run(["qvm-pause", vm], timeout=30)
                        suspend_method_used.append((vm, "qvm-pause-fallback", rc_p2, out_p2.strip(), err_p2.strip()))
                else:
                    rc_p2, out_p2, err_p2 = run(["qvm-pause", vm], timeout=30)
                    suspend_method_used.append((vm, "qvm-pause", rc_p2, out_p2.strip(), err_p2.strip()))
            time.sleep(3)
            set_netvm_getdate(target_ts)
            run(["qubes-prefs", "clockvm", NETVM], check=True)
            rc_sync, out_sync, err_sync = run(["/usr/bin/qvm-sync-clock"], timeout=30)
            dom0_steered = time.time()
            time.sleep(2)
            for vm in (GWVM, WSVM):
                rc_w, out_w, err_w = run(["virsh", "-c", "xen:///", "dompmwakeup", vm], timeout=30)
                if rc_w != 0:
                    rc_w2, out_w2, err_w2 = run(["qvm-unpause", vm], timeout=30)
                    wake_info[vm] = ("qvm-unpause", rc_w2, out_w2.strip(), err_w2.strip())
                else:
                    wake_info[vm] = ("dompmwakeup", rc_w, out_w.strip(), err_w.strip())
            time.sleep(3)
            _, gw_wake_t, _ = qrun(GWVM, "date -u +%s.%N")
            _, ws_wake_t, _ = qrun(WSVM, "date -u +%s.%N")
            wake_info["dom0_steered"] = dom0_steered
            wake_info["true_utc_at_wake"] = true_now()
            wake_info["gw_wake_epoch"] = gw_wake_t.strip()
            wake_info["ws_wake_epoch"] = ws_wake_t.strip()
            wake_info["sync_rc"] = rc_sync
        finally:
            restore_dom0_clock(base_utc, base_mono, arm_name, boot_id)
            fcntl.flock(lock_fh, fcntl.LOCK_UN)

    rc_post_gw, out_post_gw, err_post_gw = run(["qvm-run", "-u", "root", "--pass-io", "--service", GWVM, "qubes.SuspendPostAll"], timeout=90)
    rc_post_ws, out_post_ws, err_post_ws = run(["qvm-run", "-u", "root", "--pass-io", "--service", WSVM, "qubes.SuspendPostAll"], timeout=90)

    time.sleep(5)
    early_t = true_now()
    _, ws_early_curl, _ = qrun(
        WSVM,
        f"echo EARLY_WS_EPOCH=$(date -u +%s.%N); "
        f"echo EARLY_WS_FS=$(test -f /run/sdwdate/first_success && echo YES || echo NO); "
        f"su - user -c 'curl -sS -D - --max-time 15 --socks5-hostname 127.0.0.1:9150 {onion0}/postresume' 2>&1; echo EARLY_CURL_RC=$?",
        timeout=35,
    )

    t0 = time.monotonic()
    converged = None
    while time.monotonic() - t0 < 60:
        _, g, _ = qrun(GWVM, "test -f /run/sdwdate/first_success && echo YES || echo NO")
        _, w, _ = qrun(WSVM, "test -f /run/sdwdate/first_success && echo YES || echo NO")
        if g.strip() == "YES" and w.strip() == "YES":
            converged = round(time.monotonic() - t0, 1)
            break
        time.sleep(5)

    t_end = true_now()
    _, gw_end, _ = qrun(
        GWVM,
        "echo GW_END_EPOCH=$(date -u +%s.%N); echo GW_END_FS=$(test -f /run/sdwdate/first_success && echo YES || echo NO); "
        "cat /run/sdwdate/status 2>/dev/null; echo; "
        "echo '---GW_SUSPEND_POST---'; journalctl -t suspend-post --no-pager -n 30; "
        "echo '---GW_SDWDATE---'; journalctl -u sdwdate --no-pager -n 30; "
        "echo '---GW_TOR---'; journalctl -u tor@default --no-pager -n 20 | grep -iE 'Bootstrapped|clock|skew|consensus|warn|err' || true",
    )
    _, ws_end, _ = qrun(
        WSVM,
        f"echo WS_END_EPOCH=$(date -u +%s.%N); echo WS_END_FS=$(test -f /run/sdwdate/first_success && echo YES || echo NO); "
        f"cat /run/sdwdate/status 2>/dev/null; echo; "
        f"echo '---WS_SUSPEND_POST---'; journalctl -t suspend-post --no-pager -n 30; "
        f"echo '---WS_SDWDATE---'; journalctl -u sdwdate --no-pager -n 30; "
        f"su - user -c 'curl -sS -D - --max-time 15 --socks5-hostname 127.0.0.1:9150 {onion0}/end' 2>&1; echo END_CURL_RC=$?",
    )

    data = {
        "arm": arm_name,
        "offset_s": offset_s,
        "use_pmsuspend": use_pmsuspend,
        "gw_pre_epoch": gw_pre_t.strip(),
        "ws_pre_epoch": ws_pre_t.strip(),
        "suspend_pre_rc": {"gw": rc_sp_gw, "ws": rc_sp_ws},
        "suspend_pre_out": {"gw": out_sp_gw + err_sp_gw, "ws": out_sp_ws + err_sp_ws},
        "gw_fw_after_pre": gw_fw_after_pre,
        "ws_fw_after_pre": ws_fw_after_pre,
        "suspend_method": suspend_method_used,
        "wake_info": wake_info,
        "suspend_post_rc": {"gw": rc_post_gw, "ws": rc_post_ws},
        "suspend_post_out": {"gw": out_post_gw + err_post_gw, "ws": out_post_ws + err_post_ws},
        "early_true_utc": early_t,
        "ws_early_curl": ws_early_curl,
        "converged_s": converged,
        "end_true_utc": t_end,
        "gw_end": gw_end,
        "ws_end": ws_end,
    }
    (LOG_DIR / f"{arm_name}.json").write_text(json.dumps(data, indent=2))
    print(f"[{arm_name}] suspend_method={suspend_method_used}", flush=True)
    print(f"[{arm_name}] wake_info={wake_info}", flush=True)
    print(f"[{arm_name}] suspend_post_rc={data['suspend_post_rc']} converged={converged}s", flush=True)
    return data


def run_m10_sysnet_restart(base_utc, base_mono, boot_id, onion0):
    def true_now():
        return base_utc + (time.monotonic() - base_mono)

    print("\n========== ARM M10_sysnet_restart ==========", flush=True)
    ensure_synced(true_now)
    _, gw_before, _ = qrun(GWVM, "date -u +%s.%N")
    _, ws_before, _ = qrun(WSVM, "date -u +%s.%N")

    qrun(NETVM, "rm -rf /rw/exp-u73-tornet-snap && cp -a /run/exp-u73-tornet /rw/exp-u73-tornet-snap && rm -f /rw/exp-u73-tornet-snap/*/lock")

    run(["qvm-shutdown", "--force", "--wait", NETVM], check=True, timeout=90)
    time.sleep(3)
    run(["qvm-start", NETVM], check=True, timeout=90)

    t_restore = true_now()
    qrun(
        NETVM,
        f"ip link add dummy0 type dummy 2>/dev/null || true; ip link set dummy0 up; "
        f"ip addr add 198.51.100.10/24 dev dummy0 2>/dev/null || true; "
        f"nft insert rule ip qubes input iifname 'vif*' ip daddr 198.51.100.10 tcp dport {{ 5001-5003, 5011-5013, 7001-7003, 7011-7013 }} accept; "
        f"rm -rf /run/exp-u73-tornet && cp -a /rw/exp-u73-tornet-snap /run/exp-u73-tornet; "
        f"date -u -s '@{t_restore:.6f}'; "
        f"python3 - <<'PY'\n"
        f"import subprocess, time, http.server, socketserver, threading\n"
        f"from email.utils import formatdate\n"
        f"from pathlib import Path\n"
        f"base = Path('/run/exp-u73-tornet')\n"
        f"for d in sorted(base.iterdir()):\n"
        f"    rc = d / 'torrc'\n"
        f"    if rc.exists():\n"
        f"        subprocess.Popen(['/usr/sbin/tor', '-f', str(rc)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)\n"
        f"PY\n"
        f"systemd-run --unit=exp-u73-http /usr/bin/python3 -c \""
        f"import http.server, socketserver, threading, time; from email.utils import formatdate\n"
        f"class H(http.server.BaseHTTPRequestHandler):\n"
        f"  def log_message(self,*a): pass\n"
        f"  def do_GET(self):\n"
        f"    self.send_response_only(200,'OK'); self.send_header('Date',formatdate(time.time(),usegmt=True)); self.send_header('Content-Length','3'); self.end_headers(); self.wfile.write(b'OK\\n')\n"
        f"for p in (18080,18081,18082): threading.Thread(target=socketserver.ThreadingTCPServer(('127.0.0.1',p),H).serve_forever, daemon=True).start()\n"
        f"time.sleep(3600)\"",
        timeout=60,
    )
    time.sleep(15)
    t_after = true_now()
    _, gw_after, _ = qrun(GWVM, "echo GW_EPOCH=$(date -u +%s.%N); echo GW_CIRC=$(/usr/bin/tor-circuit-established-check 2>&1 || true); cat /run/sdwdate/status")
    _, ws_after, _ = qrun(
        WSVM,
        f"echo WS_EPOCH=$(date -u +%s.%N); cat /run/sdwdate/status; echo; "
        f"su - user -c 'curl -sS -D - --max-time 20 --socks5-hostname 127.0.0.1:9150 {onion0}/after-net-restart' 2>&1; echo CURL_RC=$?",
        timeout=40,
    )
    data = {
        "arm": "M10_sysnet_restart",
        "gw_before": gw_before.strip(),
        "ws_before": ws_before.strip(),
        "true_utc_after": t_after,
        "gw_after": gw_after,
        "ws_after": ws_after,
    }
    (LOG_DIR / "M10_sysnet_restart.json").write_text(json.dumps(data, indent=2))
    print(f"[M10] gw_after={gw_after.splitlines()[:3]} ws_curl_tail={ws_after.splitlines()[-3:]}", flush=True)
    return data


def main():
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    boot_id = dom0_boot_id()
    base_utc = time.time()
    base_mono = time.monotonic()
    onion0 = get_onion0()
    which = sys.argv[1:] if len(sys.argv) > 1 else ["M11a_suspend_fwd_2h", "M11b_suspend_fwd_3d", "M11c_suspend_bwd_3d", "M11d_suspend_bwd_2h", "M10_sysnet_restart"]
    if "M11a_suspend_fwd_2h" in which:
        run_m11_suspend_arm("M11a_suspend_fwd_2h", 2 * 3600, base_utc, base_mono, boot_id, onion0, use_pmsuspend=True)
    if "M11b_suspend_fwd_3d" in which:
        run_m11_suspend_arm("M11b_suspend_fwd_3d", 3 * 86400, base_utc, base_mono, boot_id, onion0, use_pmsuspend=True)
    if "M11c_suspend_bwd_3d" in which:
        run_m11_suspend_arm("M11c_suspend_bwd_3d", -3 * 86400, base_utc, base_mono, boot_id, onion0, use_pmsuspend=True)
    if "M11d_suspend_bwd_2h" in which:
        run_m11_suspend_arm("M11d_suspend_bwd_2h", -2 * 3600, base_utc, base_mono, boot_id, onion0, use_pmsuspend=True)
    if "M10_sysnet_restart" in which:
        run_m10_sysnet_restart(base_utc, base_mono, boot_id, onion0)
    print("M10_M11_DONE", flush=True)


if __name__ == "__main__":
    main()
