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
    qrun(NETVM, script, timeout=20)


def append_swap_log(line):
    with open(SWAP_LOG, "a") as fh:
        fh.write(line.rstrip("\n") + "\n")


def get_onion0():
    txt = Path("/root/e2e/exp-u73/sdwdate_50_user.conf").read_text()
    m = re.search(r"http://[a-z2-7]{56}\.onion", txt)
    return m.group(0) if m else ""


def test_bwd_offset(label, offset_s, base_utc, base_mono, boot_id, onion0):
    def true_now():
        return base_utc + (time.monotonic() - base_mono)

    print(f"\n========== PROBE {label} (offset={offset_s}s) ==========", flush=True)
    for vm in (WSVM, GWVM):
        rc_st, _, _ = run(["qvm-check", "--running", vm])
        if rc_st == 0:
            qrun(vm, "rm -rf /var/lib/sdwdate/* /rw/bind-dirs/var/lib/sdwdate/* /var/lib/tor/cached-* /var/lib/tor/unverified-* /var/lib/tor/state /rw/bind-dirs/var/lib/tor/cached-* /rw/bind-dirs/var/lib/tor/unverified-* /rw/bind-dirs/var/lib/tor/state 2>/dev/null || true")
    run(["qvm-shutdown", "--wait", "--timeout", "20", WSVM, GWVM], timeout=35)
    for vm in (WSVM, GWVM):
        rc_c, _, _ = run(["qvm-check", "--running", vm])
        if rc_c == 0:
            run(["qvm-kill", vm], timeout=15)
    time.sleep(2)

    with open(LOCK_PATH, "w") as lock_fh:
        fcntl.flock(lock_fh, fcntl.LOCK_EX)
        target_ts = true_now() + offset_s
        ts_str = datetime.datetime.fromtimestamp(true_now(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        append_swap_log(f"{ts_str} EXP-U73 START: probe {label} (target={iso_ns(target_ts)}, boot_id={boot_id}, KSM=0)")
        try:
            set_netvm_getdate(target_ts)
            run(["qubes-prefs", "clockvm", NETVM], check=True)
            run(["/usr/bin/qvm-sync-clock"], timeout=30)
            run(["qvm-start", GWVM], timeout=90)
            qrun(GWVM, "echo GW_UP", timeout=45)
        finally:
            t_r = true_now()
            run(["date", "-u", "-Ins", "-s", f"@{t_r:.9f}"], check=True)
            run(["/sbin/hwclock", "--systohc"], check=False)
            run(["qubes-prefs", "clockvm", "--default"], check=False)
            set_netvm_getdate(None)
            ts_e = datetime.datetime.fromtimestamp(time.time(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
            append_swap_log(f"{ts_e} EXP-U73 END: dom0 restored after probe {label} (boot_id={boot_id}, KSM=0)")
            fcntl.flock(lock_fh, fcntl.LOCK_UN)

    t0 = time.monotonic()
    gw_synced_at = None
    while time.monotonic() - t0 < 45:
        _, g, _ = qrun(GWVM, "test -f /run/sdwdate/first_success && echo YES || echo NO")
        if g.strip() == "YES":
            gw_synced_at = round(time.monotonic() - t0, 1)
            break
        time.sleep(2)

    time.sleep(5)
    _, gw_post_sync, _ = qrun(
        GWVM,
        "echo GW_UTC=$(date -u +%s.%N); "
        "echo GW_CIRC=$(/usr/bin/tor-circuit-established-check 2>&1 || true); "
        "echo GW_DORMANT=$(/usr/bin/tor-dormant-check 2>&1 || true); "
        "echo '---TOR_LOG_AFTER_SYNC---'; "
        "grep -iE 'jumped|dormant|circuit|bootstrap|clock|skew|idle|warn|notice' /run/tor/log 2>/dev/null | grep -v 'New control connection' | tail -n 35 || true",
    )

    with open(LOCK_PATH, "w") as lock_fh:
        fcntl.flock(lock_fh, fcntl.LOCK_EX)
        target_ts2 = true_now() + offset_s
        ts_str = datetime.datetime.fromtimestamp(true_now(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        append_swap_log(f"{ts_str} EXP-U73 START: probe {label} late-ws boot (target={iso_ns(target_ts2)}, boot_id={boot_id}, KSM=0)")
        try:
            set_netvm_getdate(target_ts2)
            run(["qubes-prefs", "clockvm", NETVM], check=True)
            run(["/usr/bin/qvm-sync-clock"], timeout=30)
            run(["qvm-start", WSVM], timeout=90)
            qrun(WSVM, "echo WS_UP", timeout=45)
        finally:
            t_r = true_now()
            run(["date", "-u", "-Ins", "-s", f"@{t_r:.9f}"], check=True)
            run(["/sbin/hwclock", "--systohc"], check=False)
            run(["qubes-prefs", "clockvm", "--default"], check=False)
            set_netvm_getdate(None)
            ts_e = datetime.datetime.fromtimestamp(time.time(), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
            append_swap_log(f"{ts_e} EXP-U73 END: dom0 restored after probe {label} late-ws (boot_id={boot_id}, KSM=0)")
            fcntl.flock(lock_fh, fcntl.LOCK_UN)

    time.sleep(25)
    t_before_curl = true_now()
    _, ws_before_curl, _ = qrun(
        WSVM,
        f"echo WS_EPOCH_BEFORE_CURL=$(date -u +%s.%N); "
        f"echo WS_FS_BEFORE_CURL=$(test -f /run/sdwdate/first_success && echo YES || echo NO); "
        f"echo WS_STATUS_BEFORE_CURL=$(cat /run/sdwdate/status 2>/dev/null || echo none); "
        f"su - user -c 'curl -sS -D - --max-time 20 --socks5-hostname 127.0.0.1:9150 {onion0}/p1' 2>&1; echo CURL1_RC=$?",
        timeout=40,
    )

    time.sleep(25)
    t_after_curl = true_now()
    _, gw_after_curl, _ = qrun(
        GWVM,
        "echo GW_CIRC_AFTER_CURL=$(/usr/bin/tor-circuit-established-check 2>&1 || true); "
        "echo GW_DORMANT_AFTER_CURL=$(/usr/bin/tor-dormant-check 2>&1 || true); "
        "grep -iE 'jumped|dormant|circuit|bootstrap|clock|skew|idle|active|warn' /run/tor/log 2>/dev/null | grep -v 'New control connection' | tail -n 20 || true",
    )
    _, ws_after_curl, _ = qrun(
        WSVM,
        "echo WS_EPOCH_AFTER_CURL=$(date -u +%s.%N); "
        "echo WS_FS_AFTER_CURL=$(test -f /run/sdwdate/first_success && echo YES || echo NO); "
        "echo WS_STATUS_AFTER_CURL=$(cat /run/sdwdate/status 2>/dev/null || echo none)",
    )

    out = {
        "label": label,
        "offset_s": offset_s,
        "gw_synced_at_s": gw_synced_at,
        "gw_post_sync": gw_post_sync,
        "t_before_curl": t_before_curl,
        "ws_before_curl": ws_before_curl,
        "t_after_curl": t_after_curl,
        "gw_after_curl": gw_after_curl,
        "ws_after_curl": ws_after_curl,
    }
    (LOG_DIR / f"probe_{label}.json").write_text(json.dumps(out, indent=2))
    print(f"[{label}] gw_synced={gw_synced_at}s", flush=True)
    for l in gw_post_sync.splitlines()[:5]:
        print("  ", l, flush=True)
    for l in ws_before_curl.splitlines()[:4]:
        print("  ", l, flush=True)
    for l in ws_before_curl.splitlines()[-2:]:
        print("  ", l, flush=True)
    for l in gw_after_curl.splitlines()[:2]:
        print("  ", l, flush=True)
    for l in ws_after_curl.splitlines()[:3]:
        print("  ", l, flush=True)
    return out


def main():
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    boot_id = Path("/proc/sys/kernel/random/boot_id").read_text().strip()
    base_utc = time.time()
    base_mono = time.monotonic()
    onion0 = get_onion0()
    for label, off in [("bwd_160s", -160), ("bwd_600s", -600), ("bwd_7200s", -7200)]:
        test_bwd_offset(label, off, base_utc, base_mono, boot_id, onion0)
    print("PROBE_M5_DONE", flush=True)


if __name__ == "__main__":
    main()
