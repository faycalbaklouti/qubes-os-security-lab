#!/usr/bin/python3
import json
import os
import subprocess
import sys
import time
from pathlib import Path

LOG_DIR = Path("/root/exp-u58/logs")
LOG_DIR.mkdir(parents=True, exist_ok=True)


def run(cmd, *, input_bytes=None, timeout=180, check=False):
    p = subprocess.run(
        cmd,
        input=input_bytes,
        stdin=(subprocess.DEVNULL if input_bytes is None else None),
        capture_output=True,
        timeout=timeout,
    )
    out = p.stdout.decode("utf-8", "replace")
    err = p.stderr.decode("utf-8", "replace")
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd={cmd} rc={p.returncode}\nSTDOUT:{out}\nSTDERR:{err}")
    return p.returncode, out, err


def qvm_run(vm, sh_cmd, *, user=None, timeout=600, input_bytes=None):
    cmd = ["qvm-run", "--pass-io", "--no-color-output", "--no-color-stderr"]
    if user:
        cmd += ["-u", user]
    cmd += [vm, sh_cmd]
    return run(cmd, input_bytes=input_bytes, timeout=timeout)


def header(title):
    _, bid, _ = run(["cat", "/proc/sys/kernel/random/boot_id"], timeout=10)
    _, hname, _ = run(["hostname"], timeout=10)
    _, ksm, _ = run(["cat", "/sys/kernel/mm/ksm/run"], timeout=10)
    ts = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    return (
        f"\n==================== {title} ====================\n"
        f"timestamp={ts} host={hname.strip()} boot_id={bid.strip()} dom0_ksm={ksm.strip()} l0_ksm=on\n"
    )


def snapshot_viewer_disps():
    py_s = (
        "import json, qubesadmin\n"
        "app = qubesadmin.Qubes()\n"
        "rows = []\n"
        "for d in app.domains:\n"
        "    if d.klass == 'DispVM' and str(getattr(d, 'template', '')) == 'sd-viewer' and d.is_running():\n"
        "        rows.append({'name': d.name, 'state': d.get_power_state(), 'tags': sorted(d.tags)})\n"
        "print(json.dumps(rows))\n"
    )
    _, out, _ = run(["python3", "-c", py_s], timeout=30)
    return json.loads(out)


def open_and_inspect_in_viewer(file_path_in_sd_app: str, label: str):
    before = {r["name"] for r in snapshot_viewer_disps() if r["state"] == "Running"}
    p = subprocess.Popen(
        [
            "qvm-run", "--pass-io", "sd-app",
            f"qvm-open-in-vm --view-only @dispvm:sd-viewer {json.dumps(file_path_in_sd_app)}",
        ],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    disp = None
    for _ in range(45):
        time.sleep(2)
        if p.poll() is not None:
            break
        for r in snapshot_viewer_disps():
            if r["state"] == "Running" and r["name"] not in before and "disp-created-by-sd-app" in r["tags"]:
                disp = r["name"]
                break
        if disp:
            break
    info = [f"\n--- Open in sd-viewer [{label}]: {file_path_in_sd_app} ---\n"]
    info.append(f"disp={disp} opener_poll={p.poll()}\n")
    if disp:
        time.sleep(3)
        rc_v, out_v, err_v = qvm_run(
            disp,
            "echo 'HOST='$(hostname); find /tmp/dispvm-* -maxdepth 3 -ls 2>&1 || true; "
            "ps -ef | grep -E 'gnome|evince|libreoffice|send-to-usb|securedrop-export|xdg-open|qopen' | grep -v grep || true; "
            "ls -la /home/user/.securedrop_export/logs/ 2>&1 || true; "
            "tail -n 15 /home/user/.securedrop_export/logs/export.log 2>&1 || true",
            timeout=60,
        )
        info.append(f"sd-viewer ({disp}) inspection rc={rc_v}:\n{out_v}{err_v}\n")
        run(["qvm-kill", disp], timeout=30)
    if p.poll() is None:
        p.terminate()
    try:
        so, se = p.communicate(timeout=10)
    except subprocess.TimeoutExpired:
        p.kill()
        so, se = p.communicate(timeout=5)
    info.append(f"opener rc={p.returncode} stdout={so!r} stderr={se!r}\n")
    return "".join(info)


def main():
    buf = [header("ITEM 1: CLIENT SYNC AGAINST STAND-IN JOURNALIST API (SD-APP -> SD-PROXY -> MOCK API -> SD-GPG -> SD-VIEWER)")]

    for vm in ("sd-log", "sd-gpg", "sd-proxy", "sd-app"):
        run(["qvm-start", "--skip-if-running", vm], timeout=600)

    rc_pub, pub_out, err_pub = qvm_run(
        "sd-app",
        'export QUBES_GPG_DOMAIN=sd-gpg; FPR=$(qubesdb-read /vm-config/SD_SUBMISSION_KEY_FPR); echo "FPR=$FPR" >&2; qubes-gpg-client --export --armor "$FPR"',
        timeout=120,
    )
    buf.append(f"Export submission pubkey from sd-gpg via sd-app: rc={rc_pub} bytes={len(pub_out)} stderr={err_pub.strip()}\n")
    assert rc_pub == 0 and "BEGIN PGP PUBLIC KEY BLOCK" in pub_out, f"Failed to export pubkey: {err_pub}"

    mock_src = Path("/root/exp-u58/kit/u58_mock_api.py").read_bytes()
    driver_gz = Path("/root/exp-u58/u58_sync_driver.gz").read_bytes()
    qvm_run("sd-proxy", "cat > /tmp/u58_mock_api.py", input_bytes=mock_src, timeout=60)
    qvm_run("sd-proxy", "cat > /tmp/u58_sub_pub.asc", input_bytes=pub_out.encode(), timeout=60)
    qvm_run("sd-app", "gzip -dc > /tmp/u58_sync_driver && chmod +x /tmp/u58_sync_driver", input_bytes=driver_gz, timeout=180)
    qvm_run("sd-app", "setfattr -n user.pax.flags -v m /tmp/u58_sync_driver 2>&1 || paxctl -cm /tmp/u58_sync_driver 2>&1 || true", user="root", timeout=30)

    proxy_srv_sh = "\n".join([
        "#!/bin/bash",
        "set -euo pipefail",
        "ORIG_ORIGIN=$(qubesdb-read /vm-config/SD_PROXY_ORIGIN)",
        "cleanup() {",
        '  qubesdb-write /vm-config/SD_PROXY_ORIGIN "$ORIG_ORIGIN" || true',
        "  qubesdb-rm /vm-config/DISABLE_TOR 2>/dev/null || true",
        '  [ -n "${MPID:-}" ] && kill "$MPID" 2>/dev/null || true',
        "}",
        "trap cleanup EXIT",
        "python3 /tmp/u58_mock_api.py 18080 /tmp/u58_sub_pub.asc >/tmp/u58_mock.out 2>/tmp/u58_mock.err &",
        "MPID=$!",
        "for i in $(seq 1 40); do grep -q U58_MOCK_API_READY /tmp/u58_mock.out 2>/dev/null && break; sleep 0.5; done",
        "cat /tmp/u58_mock.out",
        "qubesdb-write /vm-config/SD_PROXY_ORIGIN http://127.0.0.1:18080",
        "qubesdb-write /vm-config/DISABLE_TOR yes",
        "while kill -0 $MPID 2>/dev/null && [ ! -f /tmp/u58_stop_mock ]; do sleep 1; done",
    ]) + "\n"
    qvm_run("sd-proxy", "rm -f /tmp/u58_stop_mock", user="root", timeout=30)

    p_srv = subprocess.Popen(
        ["qvm-run", "--pass-io", "-u", "root", "sd-proxy", "bash -s"],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    assert p_srv.stdin is not None
    p_srv.stdin.write(proxy_srv_sh.encode())
    p_srv.stdin.close()
    p_srv.stdin = None

    for _ in range(30):
        time.sleep(1)
        rc_r, out_r, _ = qvm_run("sd-proxy", "cat /tmp/u58_mock.out 2>/dev/null || true", user="root", timeout=30)
        if "U58_MOCK_API_READY" in out_r:
            buf.append(f"Stand-in API ready in sd-proxy:\n{out_r}\n")
            break
    else:
        _, merr, _ = qvm_run("sd-proxy", "cat /tmp/u58_mock.err 2>/dev/null || true", user="root", timeout=30)
        raise RuntimeError(f"Mock server failed to start: {merr}")

    try:
        setup_sd_app = r"""
set -euo pipefail
rm -rf /tmp/u58_work /tmp/u58_home
mkdir -p /tmp/u58_work/node_modules/.bin /tmp/u58_work/src/main/database /tmp/u58_home
ln -sf /usr/lib/securedrop-app/resources/bin/dbmate /tmp/u58_work/node_modules/.bin/dbmate
ln -sf /usr/lib/securedrop-app/resources/migrations /tmp/u58_work/src/main/database/migrations
ls -la /usr/lib/securedrop-app/resources/
"""
        rc_s, out_s, err_s = qvm_run("sd-app", setup_sd_app, timeout=60)
        buf.append(f"sd-app driver prep (rc={rc_s}):\n{out_s}{err_s}\n")

        run_driver_cmd = (
            "cd /tmp/u58_work && "
            "HOME=/tmp/u58_home "
            "/tmp/u58_sync_driver all"
        )
        rc_d, out_d, err_d = qvm_run("sd-app", run_driver_cmd, timeout=900)
        buf.append(f"\n=== DRIVER OUTPUT (rc={rc_d}) ===\n{out_d}\n--- DRIVER STDERR ---\n{err_d}\n")

        buf.append("\n=== VIEWER FILE ISOLATION & .SD-EXPORT / BIDI OPENING CHECKS ===\n")
        rc_f, files_raw, _ = qvm_run("sd-app", "find /tmp/u58_home/.config/SecureDrop/files -type f | sort", timeout=60)
        buf.append(f"Decrypted files on sd-app:\n{files_raw}\n")
        for fpath in files_raw.splitlines():
            base = os.path.basename(fpath)
            if base in ("lorem_ipsum.txt", "safe_normal.txt", "submission.sd-export", "-dash-leading.txt") or "\u202e" in base:
                buf.append(open_and_inspect_in_viewer(fpath, base))

        buf.append("\n=== UNMODIFIED SHIPPED /usr/bin/securedrop-app GUI LAUNCH CHECK ===\n")
        qvm_run("sd-proxy", "curl -sS -X POST http://127.0.0.1:18080/__control__/scenario -H 'Content-Type: application/json' -d '{\"scenario\":\"baseline\"}'", user="root", timeout=30)
        rc_v, out_v, err_v = qvm_run("sd-app", "/usr/bin/securedrop-app --version", timeout=30)
        buf.append(f"securedrop-app --version (rc={rc_v}): {out_v.strip()} {err_v.strip()}\n")
        rc_gui, out_gui, err_gui = qvm_run(
            "sd-app",
            "rm -rf /tmp/u58_gui_home && mkdir -p /tmp/u58_gui_home && "
            "HOME=/tmp/u58_gui_home DISPLAY=:0 timeout 18 /usr/lib/securedrop-app/securedrop-app --no-first-run 2>&1 || true; "
            "echo '--- GUI DB CHECK ---'; ls -la /tmp/u58_gui_home/.config/SecureDrop/ 2>&1 || true; "
            "rm -rf /tmp/u58_gui_home",
            timeout=60,
        )
        buf.append(f"Unmodified securedrop-app GUI launch on DISPLAY=:0 (rc={rc_gui}):\n{out_gui}{err_gui}\n")

        _, mlog, _ = qvm_run("sd-proxy", "tail -n 60 /tmp/u58_mock.err 2>/dev/null || true", user="root", timeout=30)
        buf.append(f"\n=== STAND-IN MOCK API REQUEST LOG TAIL ===\n{mlog}\n")
    finally:
        (LOG_DIR / "01-client-sync-hostile-api.log").write_text("".join(buf))
        qvm_run("sd-proxy", "touch /tmp/u58_stop_mock", user="root", timeout=30)
        try:
            so, se = p_srv.communicate(timeout=20)
        except Exception:
            p_srv.kill()
            p_srv.wait(timeout=5)
        qvm_run("sd-app", "rm -rf /tmp/u58_work /tmp/u58_home /tmp/u58_sync_driver", timeout=30)
        qvm_run("sd-proxy", "rm -f /tmp/u58_mock_api.py /tmp/u58_sub_pub.asc /tmp/u58_mock.out /tmp/u58_mock.err /tmp/u58_stop_mock", user="root", timeout=30)
        (LOG_DIR / "01-client-sync-hostile-api.log").write_text("".join(buf))
    print("DONE: 01-client-sync-hostile-api.log", flush=True)


if __name__ == "__main__":
    main()
