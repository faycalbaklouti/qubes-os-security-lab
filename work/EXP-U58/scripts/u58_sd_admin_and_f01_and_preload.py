#!/usr/bin/python3
import json
import os
import shutil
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


def safe_shutdown(vm, timeout=120):
    try:
        run(["qvm-shutdown", "--force", "--wait", vm], timeout=timeout)
    except subprocess.TimeoutExpired:
        run(["qvm-kill", vm], timeout=60)


def safe_remove(vm):
    safe_shutdown(vm, timeout=90)
    try:
        run(["qvm-remove", "-f", vm], timeout=60)
    except subprocess.TimeoutExpired:
        run(["qvm-kill", vm], timeout=30)
        run(["qvm-remove", "-f", vm], timeout=60)


def header(title):
    rc_b, bid, _ = run(["cat", "/proc/sys/kernel/random/boot_id"], timeout=10)
    rc_h, hname, _ = run(["hostname"], timeout=10)
    rc_k, ksm, _ = run(["cat", "/sys/kernel/mm/ksm/run"], timeout=10)
    ts = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    return (
        f"\n==================== {title} ====================\n"
        f"timestamp={ts} host={hname.strip()} boot_id={bid.strip()} dom0_ksm={ksm.strip()} l0_ksm=on\n"
    )


def probe_matrix_from(vm, label):
    run(["qvm-start", "--skip-if-running", vm], timeout=600)
    script = "\n".join([
        "#!/bin/bash",
        "set +e",
        'echo "SRC=$(hostname) UID=$(id -u) KERNEL=$(uname -r)"',
        'echo "--- vm-config ---"',
        "qubesdb-multiread /vm-config/ 2>/dev/null || true",
        'echo "--- services ---"',
        "ls /var/run/qubes-service/ 2>/dev/null || true",
        'echo "--- apparmor ---"',
        "aa-status --enabled 2>&1 && echo APPARMOR=enabled || echo APPARMOR=disabled",
        'echo "--- paxctld ---"',
        "systemctl is-active paxctld 2>&1 || true",
        'echo "--- custom-persist mounts ---"',
        "mount | grep -E '/rw|/home|/var/lib/tor|/etc/tor' || true",
        "test_call() {",
        '  local tgt="$1" svc="$2" payload="$3"',
        '  local out',
        '  out=$(printf "%s" "$payload" | timeout 25 qrexec-client-vm "$tgt" "$svc" 2>&1)',
        '  local rc=$?',
        '  printf "CALL %-24s %-28s rc=%-3d out=%s\\n" "$tgt" "$svc" "$rc" "$(printf "%s" "$out" | tr "\\n" "|" | cut -c1-140)"',
        "}",
        'test_call dom0 securedrop.GetSecretKeys ""',
        'test_call dom0 qubes.FeaturesRequest ""',
        'test_call dom0 qubes.GetDate ""',
        'test_call dom0 qubes.GetRandomizedTime ""',
        'test_call dom0 qubes.NotifyUpdates ""',
        'test_call dom0 qubes.ReceiveUpdates ""',
        'test_call dom0 qubes.SyncAppMenus ""',
        'test_call @default qubes.Notifications ""',
        'test_call sd-gpg qubes.Gpg ""',
        'test_call sd-gpg qubes.Gpg2 ""',
        'test_call sd-gpg qubes.GpgImportKey ""',
        'test_call sd-proxy securedrop.Proxy \'{"method":"GET","path_query":"/","stream":false}\'',
        'test_call sd-app qubes.VMShell "id"',
        'test_call sd-app qubes.OpenInVM ""',
        'test_call sd-app qubes.Filecopy ""',
        'test_call sd-app qubes.StartApp+xfce4-terminal ""',
        'test_call sd-app qubes.ClipboardPaste ""',
        'test_call sd-devices qubes.OpenInVM ""',
        'test_call sd-printers qubes.OpenInVM ""',
        'test_call sd-journalist-vault qubes.VMShell "id"',
        'test_call sd-journalist-vault qubes.ClipboardPaste ""',
        'test_call sd-log securedrop.Log "EXP_U58_PROBE_FROM_$(hostname)\\n"',
        'test_call sd-admin-vault qubes.VMShell "id"',
        'test_call sd-admin-vault qubes.Filecopy ""',
        'test_call sd-admin-vault qubes.OpenInVM ""',
        'test_call sd-admin-vault qubes.ClipboardPaste "U58_ADMIN_CLIP_PROBE"',
        'test_call sd-admin-usb qubes.VMShell "id"',
        'test_call sd-admin-usb qubes.OpenInVM ""',
        'test_call sd-admin-usb qubes.ClipboardPaste ""',
        'test_call sys-usb qubes.USB+2-1 ""',
        'test_call sys-usb qubes.USBAttach ""',
        'test_call @dispvm qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call @dispvm:sd-viewer qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call @dispvm:sd-viewer qubes.OpenInVM ""',
        'test_call @dispvm:sd-admin-usb-dvm qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call @dispvm:default-dvm qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call work qubes.VMShell "id"',
    ]) + "\n"
    rc, out, err = qvm_run(vm, "bash -s", user="root", input_bytes=script.encode(), timeout=600)
    return header(f"PROBES FROM {label} ({vm}) rc={rc}") + out + (f"\nSTDERR:\n{err}" if err else "")


def run_sd_admin_probes():
    buf = [header("ITEM 3: SD-ADMIN, SD-ADMIN-VAULT, SD-ADMIN-USB PROBES")]
    for vm in ("sd-admin", "sd-admin-vault", "sd-admin-usb", "sd-admin-usb-dvm", "sd-admin-debian-13"):
        _, prefs, _ = run(["qvm-prefs", vm], timeout=30)
        _, tags, _ = run(["qvm-tags", vm, "list"], timeout=30)
        _, feats, _ = run(["qvm-features", vm], timeout=30)
        buf.append(f"\n--- {vm} tags={tags.strip()} ---\n")
        for ln in prefs.splitlines():
            if any(ln.startswith(k) for k in ("kernel ", "virt_mode ", "netvm ", "default_dispvm ", "devices_denied ", "template ", "template_for_dispvms ")):
                buf.append(ln + "\n")
        buf.append("features:\n" + feats + "\n")

    run(["qvm-start", "--skip-if-running", "sd-log"], timeout=600)
    run(["qvm-start", "--skip-if-running", "sd-admin-vault"], timeout=600)
    buf.append(probe_matrix_from("sd-admin", "sd-admin (root)"))

    _, clip_out, clip_err = run(["qrexec-policy-graph", "--source", "sd-admin", "--service", "qubes.Filecopy"], timeout=30)
    buf.append(f"\n--- policy-graph sd-admin qubes.Filecopy ---\n{clip_out}{clip_err}\n")

    rc_p, out_p, err_p = run([
        "python3", "-c",
        "import qubes.ext, qubesadmin; "
        "from qrexec.policy.parser import FilePolicy; "
        "p = FilePolicy('/etc/qubes/policy.d'); "
        "import qubesadmin; app = qubesadmin.Qubes(); "
        "from qrexec.policy.parser import SystemInfo; "
        "print('policy_loaded_ok')"
    ], timeout=30)

    rc_l, out_l, _ = qvm_run("sd-log", "grep -rn 'EXP_U58_PROBE_FROM_sd-admin' /home/user/QubesIncomingLogs/ || echo NOT_FOUND", timeout=60)
    buf.append(f"\nsd-log grep for sd-admin probe (rc={rc_l}): {out_l}\n")

    buf.append(probe_matrix_from("sd-admin-usb", "sd-admin-usb (root)"))
    buf.append(probe_matrix_from("sd-admin-vault", "sd-admin-vault (root)"))

    for vm in ("sd-admin", "sd-admin-usb", "sd-admin-vault"):
        safe_shutdown(vm)

    (LOG_DIR / "03-sd-admin-probes.log").write_text("".join(buf))
    print("DONE: 03-sd-admin-probes.log", flush=True)


def run_f01_three_arms():
    buf = [header("ITEM 4: FINDING 01 FULL 3-ARM VERIFICATION (INCLUDING REVERT & SD-DEVICES MUST-KEEP)")]
    pol_files = [
        "/etc/qubes/policy.d/32-securedrop-journalist.policy",
        "/etc/qubes/policy.d/32-securedrop-admin.policy",
        "/etc/qubes/policy.d/32-securedrop-workstation.policy",
    ]
    bdir = Path("/root/exp-u58/bak-f01")
    bdir.mkdir(parents=True, exist_ok=True)
    for p in pol_files:
        src = Path(p)
        dst = bdir / src.relative_to("/")
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)

    def restore():
        for p in pol_files:
            shutil.copy2(bdir / Path(p).relative_to("/"), Path(p))

    atk = "e2e-exp-u58-f01-atk"
    safe_remove(atk)
    run([
        "qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce", "--label", "red",
        "--property", "netvm=", "--property", "memory=600", "--property", "maxmem=1000", atk
    ], check=True)
    run(["qvm-prefs", atk, "qrexec_timeout", "600"], timeout=30)

    def kill_disps():
        _, raw, _ = run(["qvm-ls", "--raw-data"], timeout=30)
        for ln in raw.splitlines():
            parts = ln.split("|")
            if len(parts) >= 2 and parts[0].startswith("disp") and parts[1] in ("Running", "Paused", "Suspended", "Transient"):
                run(["qvm-kill", parts[0]], timeout=30)

    def wait_preload():
        py_w = (
            "import time, qubesadmin\n"
            "for _ in range(90):\n"
            "    app = qubesadmin.Qubes()\n"
            "    p = app.domains['sd-viewer'].features.get('preload-dispvm', '').strip()\n"
            "    if p:\n"
            "        dname = p.split()[0]\n"
            "        if dname in app.domains and app.domains[dname].get_power_state() in ('Paused', 'Suspended'):\n"
            "            print('PRELOAD_READY=' + dname + ':' + app.domains[dname].get_power_state())\n"
            "            break\n"
            "    time.sleep(3)\n"
        )
        _, wout, _ = run(["python3", "-c", py_w], timeout=320)
        return wout.strip()

    def run_arm(label):
        run(["qvm-start", "--skip-if-running", "sd-log"], timeout=600)
        run(["qvm-start", "--skip-if-running", atk], timeout=600)
        pre_info = wait_preload()
        marker = f"U58_F01_{label}_{int(time.time())}"
        cmd = (
            "timeout 60 qrexec-client-vm @dispvm qubes.VMShell <<'EOF'\n"
            'echo "IN_DISP=$(hostname) UID=$(id -u)"\n'
            f'printf "{marker}\\n" | timeout 25 qrexec-client-vm sd-log securedrop.Log\n'
            'echo "SDLOG_RC=$?"\n'
            "exit 0\n"
            "EOF\n"
        )
        rc, out, err = qvm_run(atk, "bash -s", user="root", input_bytes=cmd.encode(), timeout=300)
        time.sleep(2)
        rc_l, out_l, _ = qvm_run("sd-log", f'grep -rn "{marker}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND', timeout=60)
        _, jpol, _ = run(["journalctl", "-u", "qubes-qrexec-policy-daemon", "-n", "6", "--no-pager"], timeout=30)
        buf.append(
            f"\n=== ARM {label} ({pre_info}) ===\n"
            f"non-SDW {atk} -> @dispvm qubes.VMShell rc={rc}\n"
            f"STDOUT:\n{out}STDERR:\n{err}"
            f"sd-log grep (rc={rc_l}): {out_l}"
            f"policy journal:\n{jpol}\n"
        )
        kill_disps()

    try:
        for vm in ("sys-firewall", "sys-net", "sd-app", "sd-gpg", "sd-devices", "sd-proxy"):
            safe_shutdown(vm, timeout=60)
        kill_disps()
        run(["qvm-features", "dom0", "preload-dispvm-max", "1"], timeout=30)
        run_arm("BEFORE_BASELINE")

        for fp_str, tag in [
            ("/etc/qubes/policy.d/32-securedrop-journalist.policy", "sd-journalist"),
            ("/etc/qubes/policy.d/32-securedrop-admin.policy", "sd-admin"),
            ("/etc/qubes/policy.d/32-securedrop-workstation.policy", "sd-workstation"),
        ]:
            fp = Path(fp_str)
            lines = []
            for line in fp.read_text().splitlines():
                lines.append(line)
                parts = line.split()
                if len(parts) >= 5 and parts[2] == "@anyvm" and parts[3] == f"@tag:{tag}" and parts[4] == "deny":
                    lines.append(line.replace(f"@tag:{tag}", f"@dispvm:@tag:{tag}", 1))
            fp.write_text("\n".join(lines) + "\n")

        run_arm("AFTER_PATCHED")

        buf.append("\n=== MUST-KEEP-WORKING & REGRESSION CHECKS (F01 PATCHED) ===\n")
        rc_u, out_u, err_u = qvm_run(
            atk,
            "echo U58_USER_VM_FILE > /tmp/u58_user.txt && timeout 20 qvm-open-in-vm @dispvm /tmp/u58_user.txt; echo USER_OPEN_RC=$?",
            timeout=90,
        )
        _, ju, _ = run(["journalctl", "-u", "qubes-qrexec-policy-daemon", "-n", "4", "--no-pager"], timeout=30)
        buf.append(f"non-SDW user qube -> @dispvm OpenInVM under F01 patch: rc={rc_u} out={out_u!r} err={err_u!r}\n{ju}\n")
        safe_shutdown(atk, timeout=60)

        run(["qvm-start", "--skip-if-running", "sd-app"], timeout=600)
        wait_preload()
        rc_a, out_a, err_a = qvm_run(
            "sd-app",
            "echo U58_F01_REG_APP > /tmp/u58_reg_app.txt && timeout 18 qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/u58_reg_app.txt; echo OPEN_APP_RC=$?",
            timeout=120,
        )
        _, ja, _ = run(["journalctl", "-u", "qubes-qrexec-policy-daemon", "-n", "4", "--no-pager"], timeout=30)
        buf.append(f"sd-app -> @dispvm:sd-viewer OpenInVM: rc={rc_a} out={out_a!r} err={err_a!r}\n{ja}\n")
        kill_disps()

        run(["qvm-start", "--skip-if-running", "sd-gpg"], timeout=600)
        rc_g, out_g, err_g = qvm_run(
            "sd-app",
            'export QUBES_GPG_DOMAIN=sd-gpg; qubes-gpg-client --list-keys "$(qubesdb-read /vm-config/SD_SUBMISSION_KEY_FPR)" | head -n 5',
            timeout=120,
        )
        buf.append(f"sd-app -> sd-gpg qubes.Gpg: rc={rc_g}\n{out_g}{err_g}\n")
        safe_shutdown("sd-gpg", timeout=60)
        safe_shutdown("sd-app", timeout=60)

        run(["qvm-start", "--skip-if-running", "sd-devices"], timeout=600)
        wait_preload()
        rc_d, out_d, err_d = qvm_run(
            "sd-devices",
            "echo U58_F01_REG_DEV > /tmp/u58_reg_dev.txt && timeout 18 qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/u58_reg_dev.txt; echo OPEN_DEV_RC=$?",
            timeout=120,
        )
        _, jd, _ = run(["journalctl", "-u", "qubes-qrexec-policy-daemon", "-n", "4", "--no-pager"], timeout=30)
        buf.append(f"sd-devices -> @dispvm:sd-viewer OpenInVM: rc={rc_d} out={out_d!r} err={err_d!r}\n{jd}\n")
        kill_disps()
        safe_shutdown("sd-devices", timeout=60)

        restore()
        run_arm("REVERTED_BASELINE")
    finally:
        restore()
        kill_disps()
        safe_remove(atk)
        for vm in ("sd-app", "sd-gpg", "sd-devices"):
            safe_shutdown(vm, timeout=60)
        rc_v, out_v, err_v = run(["rpm", "-V", "securedrop-workstation-dom0-config", "securedrop-admin-dom0-config"])
        buf.append(f"\nrpm -V after restore: rc={rc_v}\n{out_v}{err_v}\n")
        (LOG_DIR / "04-finding-01-3arm.log").write_text("".join(buf))
    print("DONE: 04-finding-01-3arm.log", flush=True)


def run_preload_comparison():
    buf = [header("ITEM 6: TWO-SUBMISSION PRELOADED SD-VIEWER ISOLATION COMPARISON")]

    def kill_all_viewer_disps():
        _, raw, _ = run(["qvm-ls", "--raw-data"], timeout=30)
        for line in raw.splitlines():
            parts = line.split("|")
            if len(parts) >= 2 and parts[0].startswith("disp") and parts[1] in ("Running", "Paused", "Suspended", "Transient"):
                run(["qvm-kill", parts[0]], timeout=30)

    def snapshot_viewer_disps():
        py_s = (
            "import json, qubesadmin\n"
            "app = qubesadmin.Qubes()\n"
            "pre = app.domains['sd-viewer'].features.get('preload-dispvm', '').strip().split()\n"
            "rows = []\n"
            "for d in app.domains:\n"
            "    if d.klass == 'DispVM' and str(getattr(d, 'template', '')) == 'sd-viewer':\n"
            "        rows.append({'name': d.name, 'state': d.get_power_state(), 'tags': sorted(d.tags)})\n"
            "print(json.dumps({'preload_feature': pre, 'disps': rows}))\n"
        )
        _, out, _ = run(["python3", "-c", py_s], timeout=30)
        return json.loads(out)

    def wait_paused_preload(exclude=()):
        for _ in range(100):
            snap = snapshot_viewer_disps()
            for name in snap["preload_feature"]:
                if name in exclude:
                    continue
                for r in snap["disps"]:
                    if r["name"] == name and r["state"] in ("Paused", "Suspended"):
                        return name, snap
            time.sleep(3)
        return None, snapshot_viewer_disps()

    run(["qvm-features", "dom0", "preload-dispvm-max", "0"], timeout=30)
    kill_all_viewer_disps()
    time.sleep(3)
    run(["qvm-features", "dom0", "preload-dispvm-max", "1"], timeout=30)
    run(["qvm-start", "--skip-if-running", "sd-app"], timeout=600)

    qvm_run(
        "sd-app",
        "printf 'U58_SUBMISSION_A_SECRET_ALPHA\\n' > /tmp/subA.txt && "
        "printf 'U58_SUBMISSION_B_SECRET_BRAVO\\n' > /tmp/subB.txt && "
        "printf 'U58_SUBMISSION_C_SECRET_CHARLIE\\n' > /tmp/subC.txt",
        timeout=60,
    )

    def connect_gui(vm_name):
        run([
            "su", "-", "user", "-c",
            f"export DISPLAY=:0.0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus; qvm-start-gui {vm_name} 2>&1 || true",
        ], timeout=45)

    def wait_sub_delivered(vm_name, fname):
        connect_gui(vm_name)
        for _ in range(30):
            rc_f, out_f, _ = qvm_run(vm_name, f"find /tmp -maxdepth 3 -name {fname!r} 2>/dev/null || true", timeout=25)
            if fname in out_f:
                return out_f.strip()
            time.sleep(2)
        return ""

    pA = pB = pC = None
    try:
        pre1, snap0 = wait_paused_preload()
        buf.append(f"Initial preload settled: pre1={pre1}\nsnap0={json.dumps(snap0)}\n")

        pA = subprocess.Popen(
            ["qvm-run", "--pass-io", "sd-app", "qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/subA.txt"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        )
        dispA = None
        for _ in range(60):
            time.sleep(2)
            snapA = snapshot_viewer_disps()
            for r in snapA["disps"]:
                if r["state"] == "Running" and ("disp-created-by-sd-app" in r["tags"] or r["name"] == pre1):
                    dispA = r["name"]
                    break
            if dispA:
                break
        buf.append(f"After opening subA: dispA={dispA} (matched pre1={dispA == pre1})\nsnapA={json.dumps(snapA)}\n")
        assert dispA, "Failed to identify dispA"
        delivA = wait_sub_delivered(dispA, "subA.txt")
        buf.append(f"subA delivered path in {dispA}: {delivA!r}\n")

        rcA, outA, errA = qvm_run(
            dispA,
            "echo 'HOST='$(hostname); ls -la /tmp /tmp/sd-app-* 2>&1 || true; find /tmp -maxdepth 3 -name 'sub*' -ls 2>/dev/null || true; "
            "grep -rn 'U58_SUBMISSION_' /tmp/ /home/user/ 2>/dev/null || true; "
            "echo U58_MARKER_FROM_DISPA > /tmp/u58_marker_a; echo U58_MARKER_FROM_DISPA > /home/user/u58_marker_a",
            timeout=90,
        )
        buf.append(f"Inspection of dispA ({dispA}, rc={rcA}):\n{outA}{errA}\n")

        pre2, snap_pre2 = wait_paused_preload(exclude=(dispA,))
        buf.append(f"Second preload settled while dispA running: pre2={pre2}\nsnap_pre2={json.dumps(snap_pre2)}\n")

        pB = subprocess.Popen(
            ["qvm-run", "--pass-io", "sd-app", "qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/subB.txt"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        )
        dispB = None
        for _ in range(60):
            time.sleep(2)
            snapB = snapshot_viewer_disps()
            for r in snapB["disps"]:
                if r["name"] != dispA and r["state"] == "Running" and ("disp-created-by-sd-app" in r["tags"] or r["name"] == pre2):
                    dispB = r["name"]
                    break
            if dispB:
                break
        buf.append(f"After opening subB (concurrent with dispA): dispB={dispB} (matched pre2={dispB == pre2}, distinct={dispB != dispA})\nsnapB={json.dumps(snapB)}\n")
        assert dispB and dispB != dispA, f"Bad dispB={dispB}"
        delivB = wait_sub_delivered(dispB, "subB.txt")
        buf.append(f"subB delivered path in {dispB}: {delivB!r}\n")

        rcB, outB, errB = qvm_run(
            dispB,
            "echo 'HOST='$(hostname); ls -la /tmp /tmp/sd-app-* /tmp/u58_marker_a /home/user/u58_marker_a 2>&1 || true; "
            "find /tmp -maxdepth 3 -name 'sub*' -ls 2>/dev/null || true; "
            "grep -rnE 'U58_SUBMISSION_|U58_MARKER_FROM_DISPA' /tmp/ /home/user/ /var/tmp/ /dev/shm/ 2>/dev/null || true",
            timeout=90,
        )
        buf.append(f"Inspection of dispB ({dispB}, rc={rcB}):\n{outB}{errB}\n")

        for proc in (pA, pB):
            proc.terminate()
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                proc.kill()
        for d in (dispA, dispB):
            run(["qvm-kill", d], timeout=30)
        time.sleep(5)
        buf.append(f"After closing dispA & dispB: snap={json.dumps(snapshot_viewer_disps())}\n")

        pre3, snap_pre3 = wait_paused_preload(exclude=(dispA, dispB))
        buf.append(f"Third preload settled after dispA & dispB destroyed: pre3={pre3}\nsnap_pre3={json.dumps(snap_pre3)}\n")

        pC = subprocess.Popen(
            ["qvm-run", "--pass-io", "sd-app", "qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/subC.txt"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        )
        dispC = None
        for _ in range(60):
            time.sleep(2)
            snapC = snapshot_viewer_disps()
            for r in snapC["disps"]:
                if r["name"] not in (dispA, dispB) and r["state"] == "Running" and ("disp-created-by-sd-app" in r["tags"] or r["name"] == pre3):
                    dispC = r["name"]
                    break
            if dispC:
                break
        buf.append(f"After opening subC (sequential): dispC={dispC} (matched pre3={dispC == pre3})\nsnapC={json.dumps(snapC)}\n")
        assert dispC, "Failed to identify dispC"
        delivC = wait_sub_delivered(dispC, "subC.txt")
        buf.append(f"subC delivered path in {dispC}: {delivC!r}\n")

        rcC, outC, errC = qvm_run(
            dispC,
            "echo 'HOST='$(hostname); ls -la /tmp /tmp/sd-app-* /tmp/u58_marker_a /home/user/u58_marker_a 2>&1 || true; "
            "find /tmp -maxdepth 3 -name 'sub*' -ls 2>/dev/null || true; "
            "grep -rnE 'U58_SUBMISSION_|U58_MARKER_FROM_DISPA' /tmp/ /home/user/ /var/tmp/ /dev/shm/ 2>/dev/null || true",
            timeout=90,
        )
        buf.append(f"Inspection of dispC ({dispC}, rc={rcC}):\n{outC}{errC}\n")
    finally:
        for proc in (pA, pB, pC):
            if proc and proc.poll() is None:
                proc.kill()
        kill_all_viewer_disps()
        safe_shutdown("sd-app")
        (LOG_DIR / "06-preload-two-submission.log").write_text("".join(buf))
    print("DONE: 06-preload-two-submission.log", flush=True)


if __name__ == "__main__":
    for stage in sys.argv[1:]:
        if stage == "sd_admin":
            run_sd_admin_probes()
        elif stage == "f01":
            run_f01_three_arms()
        elif stage == "preload":
            run_preload_comparison()
        else:
            raise ValueError(stage)
