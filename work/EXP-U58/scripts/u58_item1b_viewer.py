#!/usr/bin/python3
import json
import subprocess
import time
from pathlib import Path

LOG_DIR = Path("/root/exp-u58/logs")


def run(cmd, timeout=180):
    p = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=timeout)
    return p.returncode, p.stdout, p.stderr


def kill_viewer_disps():
    _, raw, _ = run(["qvm-ls", "--raw-data"], 30)
    for ln in raw.splitlines():
        parts = ln.split("|")
        if len(parts) >= 2 and parts[0].startswith("disp") and parts[1] in ("Running", "Paused", "Suspended", "Transient"):
            run(["qvm-kill", parts[0]], 30)


def main():
    kill_viewer_disps()
    run(["qvm-shutdown", "--force", "--wait", "sd-proxy"], 90)
    run(["qvm-shutdown", "--force", "--wait", "sd-gpg"], 90)
    run(["qvm-start", "--skip-if-running", "sd-app"], 300)

    setup_py = (
        "import json, os, tarfile; "
        "os.makedirs('/tmp/u58_vchk/srcA/itemA', exist_ok=True); "
        "os.makedirs('/tmp/u58_vchk/srcB/itemB', exist_ok=True); "
        "os.makedirs('/tmp/u58_vchk/tarbuild/export_data', exist_ok=True); "
        "open('/tmp/u58_vchk/srcA/itemA/safe_a.txt', 'w').write('U58_FILE_A_ONLY_CONTENT\\n'); "
        "open('/tmp/u58_vchk/srcB/itemB/secret_b.txt', 'w').write('U58_FILE_B_SECRET_DO_NOT_LEAK\\n'); "
        "open('/tmp/u58_vchk/tarbuild/metadata.json', 'w').write(json.dumps({'device': 'usb-test'})); "
        "open('/tmp/u58_vchk/tarbuild/export_data/p.txt', 'w').write('U58_SD_EXPORT_IN_VIEWER\\n'); "
        "tf = tarfile.open('/tmp/u58_vchk/srcA/itemA/submission.sd-export', 'w:gz'); "
        "tf.add('/tmp/u58_vchk/tarbuild/metadata.json', arcname='metadata.json'); "
        "tf.add('/tmp/u58_vchk/tarbuild/export_data', arcname='export_data'); "
        "tf.close()"
    )
    run(["qvm-run", "--pass-io", "sd-app", f"python3 -c {json.dumps(setup_py)}"], 60)

    _, bid, _ = run(["cat", "/proc/sys/kernel/random/boot_id"], 10)
    buf = [
        f"\n==================== ITEM 1B: SD-VIEWER FILE ISOLATION & .SD-EXPORT HANDLER CHECK ====================\n"
        f"timestamp={time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} host=dom0 boot_id={bid.strip()} dom0_ksm=0 l0_ksm=on\n"
    ]

    for label, fpath in [
        ("safe_a.txt", "/tmp/u58_vchk/srcA/itemA/safe_a.txt"),
        ("submission.sd-export", "/tmp/u58_vchk/srcA/itemA/submission.sd-export"),
    ]:
        kill_viewer_disps()
        p = subprocess.Popen(
            ["qvm-run", "--pass-io", "sd-app", f"timeout 180 qvm-open-in-vm --view-only @dispvm:sd-viewer {fpath}"],
            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        disp = None
        for _ in range(90):
            time.sleep(2)
            _, raw, _ = run(["qvm-ls", "--raw-data"], 30)
            for ln in raw.splitlines():
                parts = ln.split("|")
                if len(parts) >= 2 and parts[0].startswith("disp") and parts[1] == "Running":
                    disp = parts[0]
                    break
            if disp or p.poll() is not None:
                break
        buf.append(f"\n--- Opening {label} ({fpath}) -> disp={disp} opener_poll={p.poll()} ---\n")
        if disp:
            for _ in range(45):
                rc_q, out_q, _ = run(["qvm-run", "--pass-io", disp, "ls -la /tmp/dispvm-* 2>&1 || true"], 25)
                if rc_q == 0 and "/tmp/dispvm-" in out_q:
                    break
                time.sleep(2)
            time.sleep(4)
            rc_i, out_i, err_i = run([
                "qvm-run", "--pass-io", disp,
                "echo HOST=$(hostname); "
                "echo '=== /tmp/dispvm-* ==='; find /tmp/dispvm-* -maxdepth 4 -ls 2>&1 || true; "
                "echo '=== secret_b grep ==='; grep -rn 'U58_FILE_B_SECRET' /tmp /home/user 2>/dev/null || echo NO_LEAK_OF_B; "
                "echo '=== xdg-mime query ==='; xdg-mime query filetype /tmp/dispvm-*/* 2>&1 || true; "
                "xdg-mime query default application/x-sd-export 2>&1 || true; "
                "echo '=== securedrop_export logs ==='; ls -la /home/user/.securedrop_export/logs/ 2>&1 || true; "
                "cat /home/user/.securedrop_export/logs/export.log 2>&1 || true; "
                "echo '=== processes ==='; ps -ef | grep -E 'send-to-usb|securedrop|text|gedit|editor|xdg-open|qopen' | grep -v grep || true",
            ], 60)
            buf.append(f"disp={disp} inspect rc={rc_i}:\n{out_i}{err_i}\n")
            run(["qvm-kill", disp], 30)
        if p.poll() is None:
            p.kill()
        try:
            so, se = p.communicate(timeout=5)
        except Exception:
            so, se = "", ""
        buf.append(f"opener rc={p.returncode} stdout={so!r} stderr={se!r}\n")

    kill_viewer_disps()
    run(["qvm-run", "--pass-io", "sd-app", "rm -rf /tmp/u58_vchk"], 30)
    out_text = "".join(buf)
    (LOG_DIR / "01b-viewer-file-isolation.log").write_text(out_text)
    print(out_text)


if __name__ == "__main__":
    main()
