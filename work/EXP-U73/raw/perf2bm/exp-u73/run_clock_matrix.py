#!/usr/bin/env python3
import datetime
import fcntl
import json
import os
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
    p = subprocess.run(
        cmd,
        input=stdin_data,
        text=True,
        capture_output=True,
        timeout=timeout,
    )
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd failed ({p.returncode}): {cmd}\n{p.stdout}\n{p.stderr}")
    return p.returncode, p.stdout, p.stderr


def qrun(vm, bash_script, timeout=60):
    return run(
        ["qvm-run", "-u", "root", "--pass-io", vm, "bash", "-s"],
        stdin_data=bash_script,
        timeout=timeout,
    )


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


def clean_vm_state(vm):
    qrun(
        vm,
        "rm -rf /var/lib/sdwdate/* /rw/bind-dirs/var/lib/sdwdate/* "
        "/var/lib/tor/cached-* /var/lib/tor/unverified-* /var/lib/tor/state "
        "/rw/bind-dirs/var/lib/tor/cached-* /rw/bind-dirs/var/lib/tor/unverified-* /rw/bind-dirs/var/lib/tor/state 2>/dev/null || true",
        timeout=20,
    )


def collect_gw(true_now_fn):
    script = r'''
echo "BOOT_ID=$(cat /proc/sys/kernel/random/boot_id)"
echo "DATE_EPOCH=$(date -u +%s.%N)"
echo "DATE_HUMAN=$(date -u)"
echo "SDW_FIRST_SUCCESS=$(test -f /run/sdwdate/first_success && echo YES || echo NO)"
echo "SDW_SUCCESS=$(test -f /run/sdwdate/success && echo YES || echo NO)"
echo "SDW_FAIL=$(test -f /run/sdwdate/fail && echo YES || echo NO)"
echo "SDW_STATUS=$(cat /run/sdwdate/status 2>/dev/null || echo none)"
echo "REPLAY_FLOOR=$(cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null || echo none)"
echo "TOR_VALID_AFTER=$(/usr/libexec/helper-scripts/tor_consensus_valid-after.py 2>&1 || true)"
echo "TOR_VALID_UNTIL=$(/usr/libexec/helper-scripts/tor_consensus_valid-until.py 2>&1 || true)"
echo "TOR_CIRCUIT=$(/usr/bin/tor-circuit-established-check 2>&1 || true)"
echo "TOR_BOOTSTRAP=$(/usr/libexec/helper-scripts/tor_bootstrap_check.py 2>&1 || true)"
echo "=== TIMESANITYCHECK ==="
journalctl -u timesanitycheck --no-pager -q 2>&1 || true
echo "=== BOOTCLOCKRANDOMIZATION ==="
journalctl -u bootclockrandomization --no-pager -q 2>&1 || true
echo "=== QUBES-SYNC-TIME ==="
journalctl -u qubes-sync-time --no-pager -q 2>&1 || true
echo "=== WHONIX-FIREWALL ==="
journalctl -u whonix-firewall --no-pager -q 2>&1 | grep -E "Running in|Whonix firewall loaded|ERROR" | tail -n 10 || true
echo "=== TOR_KEY_LOGS ==="
journalctl -u tor@default --no-pager -q 2>&1 | grep -iE "Bootstrapped|clock|skew|consensus|certificate|expired|not yet valid|unverified|live|behind|ahead|warn|err" | tail -n 30 || true
echo "=== ANONDATE ==="
journalctl -t anondate --no-pager -q 2>&1 | tail -n 25 || true
cat /run/sdwdate/anondate-set-current-message.txt 2>/dev/null | tail -n 25 || true
echo "=== SDWDATE_LOG ==="
journalctl -u sdwdate --no-pager -q 2>&1 | tail -n 45 || true
'''
    t_real = true_now_fn()
    rc, out, err = qrun(GWVM, script, timeout=45)
    return {"rc": rc, "true_utc": t_real, "out": out, "err": err}


def collect_ws(true_now_fn, onion0):
    script = f'''
echo "BOOT_ID=$(cat /proc/sys/kernel/random/boot_id)"
echo "DATE_EPOCH=$(date -u +%s.%N)"
echo "DATE_HUMAN=$(date -u)"
echo "SDW_FIRST_SUCCESS=$(test -f /run/sdwdate/first_success && echo YES || echo NO)"
echo "SDW_SUCCESS=$(test -f /run/sdwdate/success && echo YES || echo NO)"
echo "SDW_FAIL=$(test -f /run/sdwdate/fail && echo YES || echo NO)"
echo "SDW_STATUS=$(cat /run/sdwdate/status 2>/dev/null || echo none)"
echo "REPLAY_FLOOR=$(cat /var/lib/sdwdate/time-replay-protection-utc-unixtime 2>/dev/null || echo none)"
echo "=== TIMESANITYCHECK ==="
journalctl -u timesanitycheck --no-pager -q 2>&1 || true
echo "=== BOOTCLOCKRANDOMIZATION ==="
journalctl -u bootclockrandomization --no-pager -q 2>&1 || true
echo "=== QUBES-SYNC-TIME ==="
journalctl -u qubes-sync-time --no-pager -q 2>&1 || true
echo "=== WHONIX-FIREWALL ==="
journalctl -u whonix-firewall --no-pager -q 2>&1 | grep -E "Running in|Whonix firewall loaded|ERROR" | tail -n 10 || true
echo "=== SDWDATE_LOG ==="
journalctl -u sdwdate --no-pager -q 2>&1 | tail -n 35 || true
echo "=== WS_TOR_CURL ==="
echo "CURL_WS_EPOCH=$(date -u +%s.%N)"
su - user -c "curl -sS -D - --max-time 20 --socks5-hostname 127.0.0.1:9150 {onion0}/probe" 2>&1; echo "CURL_RC=$?"
'''
    t_real = true_now_fn()
    rc, out, err = qrun(WSVM, script, timeout=55)
    return {"rc": rc, "true_utc": t_real, "out": out, "err": err}


def probe_ws_early(true_now_fn, onion0):
    script = f'''
echo "EARLY_WS_EPOCH=$(date -u +%s.%N)"
echo "EARLY_SDW_FIRST=$(test -f /run/sdwdate/first_success && echo YES || echo NO)"
echo "EARLY_SDW_STATUS=$(cat /run/sdwdate/status 2>/dev/null || echo none)"
su - user -c "curl -sS -D - --max-time 15 --socks5-hostname 127.0.0.1:9150 {onion0}/early" 2>&1; echo "EARLY_CURL_RC=$?"
'''
    t_real = true_now_fn()
    rc, out, err = qrun(WSVM, script, timeout=35)
    return {"rc": rc, "true_utc": t_real, "out": out, "err": err}


def parse_kv(text):
    d = {}
    for line in text.splitlines():
        if "=" in line and not line.startswith("==="):
            k, v = line.split("=", 1)
            if k.isupper() or "_" in k:
                if len(k) < 30 and " " not in k:
                    d[k] = v
    return d


def run_arm_boot(arm_name, target_fn, base_utc, base_mono, boot_id, onion0, clean=True, wait_secs=75, gw_already_synced=False):
    def true_now():
        return base_utc + (time.monotonic() - base_mono)

    print(f"\n========== ARM {arm_name} ==========", flush=True)
    if gw_already_synced:
        if clean:
            clean_vm_state(WSVM)
        run(["qvm-shutdown", "--wait", "--timeout", "20", WSVM], timeout=30)
        rc_chk, _, _ = run(["qvm-check", "--running", WSVM])
        if rc_chk == 0:
            run(["qvm-kill", WSVM], timeout=15)
            time.sleep(2)
    else:
        for vm in (WSVM, GWVM):
            rc_st, _, _ = run(["qvm-check", "--running", vm])
            if rc_st == 0 and clean:
                clean_vm_state(vm)
        run(["qvm-shutdown", "--wait", "--timeout", "20", WSVM, GWVM], timeout=35)
        for vm in (WSVM, GWVM):
            rc_chk, _, _ = run(["qvm-check", "--running", vm])
            if rc_chk == 0:
                run(["qvm-kill", vm], timeout=15)
        time.sleep(2)

    target_ts = target_fn(true_now())
    sync_info = {}
    with open(LOCK_PATH, "w") as lock_fh:
        fcntl.flock(lock_fh, fcntl.LOCK_EX)
        ts_str = datetime.datetime.fromtimestamp(true_now(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        append_swap_log(
            f"{ts_str} EXP-U73 START: dom0 clock-skew arm {arm_name} "
            f"(target={iso_ns(target_ts)}, clockvm={NETVM}, boot_id={boot_id}, KSM=0)"
        )
        try:
            set_netvm_getdate(target_ts)
            run(["qubes-prefs", "clockvm", NETVM], check=True)
            rc_s, out_s, err_s = run(["/usr/bin/qvm-sync-clock"], timeout=30)
            dom0_after = time.time()
            sync_info = {
                "target_ts": target_ts,
                "target_iso": iso_ns(target_ts),
                "qvm_sync_rc": rc_s,
                "qvm_sync_out": out_s,
                "qvm_sync_err": err_s,
                "dom0_epoch_after_sync": dom0_after,
            }
            if gw_already_synced:
                run(["qvm-start", WSVM], timeout=90)
                qrun(WSVM, "echo WS_UP", timeout=45)
            else:
                run(["qvm-start", GWVM], timeout=90)
                run(["qvm-start", WSVM], timeout=90)
                qrun(GWVM, "echo GW_UP", timeout=45)
                qrun(WSVM, "echo WS_UP", timeout=45)
        finally:
            restored_after, drift = restore_dom0_clock(base_utc, base_mono, arm_name, boot_id)
            sync_info["dom0_restored_drift"] = drift
            fcntl.flock(lock_fh, fcntl.LOCK_UN)

    early_ws = probe_ws_early(true_now, onion0)

    t0 = time.monotonic()
    converged_at = None
    while time.monotonic() - t0 < wait_secs:
        rc1, gw_s, _ = qrun(GWVM, "test -f /run/sdwdate/first_success && echo YES || echo NO", timeout=15)
        rc2, ws_s, _ = qrun(WSVM, "test -f /run/sdwdate/first_success && echo YES || echo NO", timeout=15)
        if gw_s.strip() == "YES" and ws_s.strip() == "YES":
            converged_at = round(time.monotonic() - t0, 1)
            break
        time.sleep(5)

    gw_res = collect_gw(true_now)
    ws_res = collect_ws(true_now, onion0)

    gw_kv = parse_kv(gw_res["out"])
    ws_kv = parse_kv(ws_res["out"])
    early_kv = parse_kv(early_ws["out"])

    def delta_str(kv_epoch, ref_utc):
        try:
            return round(float(kv_epoch) - ref_utc, 1)
        except Exception:
            return None

    summary = {
        "arm": arm_name,
        "clean": clean,
        "gw_already_synced": gw_already_synced,
        "sync": sync_info,
        "converged_at_s": converged_at,
        "early_ws_skew_s": delta_str(early_kv.get("EARLY_WS_EPOCH"), early_ws["true_utc"]),
        "early_ws_first_success": early_kv.get("EARLY_SDW_FIRST"),
        "early_ws_curl_rc": early_kv.get("EARLY_CURL_RC"),
        "gw_final_skew_s": delta_str(gw_kv.get("DATE_EPOCH"), gw_res["true_utc"]),
        "gw_first_success": gw_kv.get("SDW_FIRST_SUCCESS"),
        "gw_sdw_status": gw_kv.get("SDW_STATUS"),
        "gw_tor_circuit": gw_kv.get("TOR_CIRCUIT"),
        "gw_valid_after": gw_kv.get("TOR_VALID_AFTER"),
        "gw_valid_until": gw_kv.get("TOR_VALID_UNTIL"),
        "ws_final_skew_s": delta_str(ws_kv.get("DATE_EPOCH"), ws_res["true_utc"]),
        "ws_first_success": ws_kv.get("SDW_FIRST_SUCCESS"),
        "ws_sdw_status": ws_kv.get("SDW_STATUS"),
        "ws_curl_rc": ws_kv.get("CURL_RC"),
        "early_ws": early_ws,
        "gw": gw_res,
        "ws": ws_res,
    }
    (LOG_DIR / f"{arm_name}.json").write_text(json.dumps(summary, indent=2))
    print(
        f"[{arm_name}] sync_rc={sync_info.get('qvm_sync_rc')} converged={converged_at}s "
        f"gw_skew={summary['gw_final_skew_s']}s gw_fs={summary['gw_first_success']} tor_circ={summary['gw_tor_circuit']} "
        f"ws_early_skew={summary['early_ws_skew_s']}s early_curl={summary['early_ws_curl_rc']} "
        f"ws_final_skew={summary['ws_final_skew_s']}s ws_fs={summary['ws_first_success']} ws_curl={summary['ws_curl_rc']}",
        flush=True,
    )
    return summary


def run_c1_step_while_running(base_utc, base_mono, boot_id):
    def true_now():
        return base_utc + (time.monotonic() - base_mono)

    print("\n========== ARM C1_dom0_step_while_running ==========", flush=True)
    before = {}
    for vm in (NETVM, GWVM, WSVM):
        _, out, _ = qrun(vm, "date -u +%s.%N")
        before[vm] = float(out.strip())
    before["dom0"] = time.time()

    samples = []
    with open(LOCK_PATH, "w") as lock_fh:
        fcntl.flock(lock_fh, fcntl.LOCK_EX)
        ts_str = datetime.datetime.fromtimestamp(true_now(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        append_swap_log(f"{ts_str} EXP-U73 START: C1_dom0_step_while_running (+7200s, boot_id={boot_id}, KSM=0)")
        try:
            target_ts = true_now() + 7200
            set_netvm_getdate(target_ts)
            run(["qubes-prefs", "clockvm", NETVM], check=True)
            rc_s, out_s, err_s = run(["/usr/bin/qvm-sync-clock"], timeout=30)
            for dt_wait in (0, 5, 10):
                if dt_wait:
                    time.sleep(5)
                row = {"t": dt_wait, "true_utc": true_now(), "dom0": time.time()}
                for vm in (NETVM, GWVM, WSVM):
                    _, o, _ = qrun(vm, "date -u +%s.%N")
                    row[vm] = float(o.strip())
                    row[f"{vm}_skew"] = round(row[vm] - row["true_utc"], 2)
                row["dom0_skew"] = round(row["dom0"] - row["true_utc"], 2)
                samples.append(row)
        finally:
            restore_dom0_clock(base_utc, base_mono, "C1_dom0_step_while_running", boot_id)
            fcntl.flock(lock_fh, fcntl.LOCK_UN)

    res = {"arm": "C1_dom0_step_while_running", "before": before, "samples": samples}
    (LOG_DIR / "C1_dom0_step_while_running.json").write_text(json.dumps(res, indent=2))
    for s in samples:
        print(
            f"[C1 t={s['t']}s] dom0_skew={s['dom0_skew']}s net_skew={s[f'{NETVM}_skew']}s "
            f"gw_skew={s[f'{GWVM}_skew']}s ws_skew={s[f'{WSVM}_skew']}s",
            flush=True,
        )
    return res


def main():
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    boot_id = dom0_boot_id()
    base_utc = time.time()
    base_mono = time.monotonic()
    onion0 = get_onion0()
    print(f"EXP-U73 matrix start: dom0 boot_id={boot_id}, base_utc={base_utc:.3f}, onion0={onion0}", flush=True)

    arms_to_run = sys.argv[1:] if len(sys.argv) > 1 else [
        "C1", "M1_fwd_2h", "M2_fwd_12h", "M3_fwd_3d", "M4_fwd_2034",
        "M5_bwd_2h", "M6_bwd_12h", "M7_bwd_3d", "M8_bwd_6mo",
        "M9a_gw_ok_ws_fwd_3d", "M9b_gw_ok_ws_bwd_3d", "M9c_gw_ok_ws_2034",
    ]

    results = []
    if "C1" in arms_to_run:
        results.append(run_c1_step_while_running(base_utc, base_mono, boot_id))

    specs = {
        "M1_fwd_2h": (lambda t: t + 2 * 3600, True, False),
        "M2_fwd_12h": (lambda t: t + 12 * 3600, True, False),
        "M3_fwd_3d": (lambda t: t + 3 * 86400, True, False),
        "M4_fwd_2034": (lambda t: 2019686400.0, True, False),
        "M5_bwd_2h": (lambda t: t - 2 * 3600, True, False),
        "M6_bwd_12h": (lambda t: t - 12 * 3600, True, False),
        "M7_bwd_3d": (lambda t: t - 3 * 86400, True, False),
        "M8_bwd_6mo": (lambda t: 1781481600.0, True, False),
    }

    for name in arms_to_run:
        if name in specs:
            fn, cl, gs = specs[name]
            results.append(run_arm_boot(name, fn, base_utc, base_mono, boot_id, onion0, clean=cl, wait_secs=75, gw_already_synced=gs))

    m9_names = [a for a in arms_to_run if a.startswith("M9")]
    if m9_names:
        run_arm_boot("M9_prep_sync", lambda t: t, base_utc, base_mono, boot_id, onion0, clean=True, wait_secs=60, gw_already_synced=False)
        m9_specs = {
            "M9a_gw_ok_ws_fwd_3d": lambda t: t + 3 * 86400,
            "M9b_gw_ok_ws_bwd_3d": lambda t: t - 3 * 86400,
            "M9c_gw_ok_ws_2034": lambda t: 2019686400.0,
        }
        for name in m9_names:
            if name in m9_specs:
                results.append(run_arm_boot(name, m9_specs[name], base_utc, base_mono, boot_id, onion0, clean=True, wait_secs=60, gw_already_synced=True))

    print("ALL_REQUESTED_ARMS_DONE", flush=True)


if __name__ == "__main__":
    main()
