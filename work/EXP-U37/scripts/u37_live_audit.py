#!/usr/bin/python3
import json
import os
import shlex
import subprocess
import sys
import tempfile
import time
from pathlib import Path

LOG_DIR = Path("/root/exp-u37/logs")
LOG_DIR.mkdir(parents=True, exist_ok=True)


def safe_shutdown(vm, timeout=180):
    try:
        run(["qvm-shutdown", "--force", "--wait", vm], timeout=timeout)
    except subprocess.TimeoutExpired:
        run(["qvm-kill", vm], timeout=60)


def safe_remove(vm):
    safe_shutdown(vm, timeout=120)
    try:
        run(["qvm-remove", "-f", vm], timeout=60)
    except subprocess.TimeoutExpired:
        run(["qvm-kill", vm], timeout=30)
        run(["qvm-remove", "-f", vm], timeout=60)


def run(cmd, *, input_bytes=None, timeout=120, check=False):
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


def qvm_run(vm, sh_cmd, *, user=None, timeout=1200, input_bytes=None):
    timeout = max(timeout, 900)
    cmd = ["qvm-run", "--pass-io", "--no-color-output", "--no-color-stderr"]
    if user:
        cmd += ["-u", user]
    cmd += [vm, sh_cmd]
    return run(cmd, input_bytes=input_bytes, timeout=timeout)


def write_log(name, text):
    p = LOG_DIR / name
    p.write_text(text)
    print(f"[wrote {p} ({len(text)} B)]", flush=True)


def section(title):
    return f"\n==================== {title} ====================\n"


def stage_versions():
    buf = []
    buf.append(section("HOST / KERNEL / BOOT_ID / KSM"))
    for cmd in (
        ["hostname"],
        ["cat", "/proc/sys/kernel/random/boot_id"],
        ["uname", "-a"],
        ["cat", "/sys/kernel/mm/ksm/run"],
        ["xl", "info"],
        [
            "rpm",
            "-q",
            "qubes-core-dom0",
            "qubes-core-qrexec-dom0",
            "qubes-mgmt-salt-dom0",
            "qubes-gpg-split-dom0",
            "qubes-usb-proxy-dom0",
            "grub2-xen-pvh",
            "securedrop-workstation-keyring",
            "securedrop-workstation-keyring-dev",
            "securedrop-dom0-manager",
            "securedrop-workstation-dom0-config",
            "securedrop-admin-dom0-config",
        ],
        ["qubes-prefs"],
        ["qvm-features", "dom0"],
        ["qvm-ls", "--fields", "NAME,STATE,CLASS,TEMPLATE,NETVM,VIRT_MODE,DEFAULT_DISPVM"],
    ):
        rc, out, err = run(cmd, timeout=60)
        buf.append(f"$ {' '.join(cmd)} (rc={rc})\n{out}{err}\n")

    buf.append(section("INSTALLED POLICY FILES"))
    rc, out, err = run(["ls", "-la", "/etc/qubes/policy.d/", "/etc/qubes-rpc/policy/"])
    buf.append(out + err)
    for pf in sorted(Path("/etc/qubes/policy.d").glob("*securedrop*.policy")):
        buf.append(f"\n--- {pf} ---\n{pf.read_text()}\n")

    buf.append(section("TEMPLATE DEBIAN PACKAGE VERSIONS"))
    for tpl in ("sd-inbox-debian-13", "sd-viewer-debian-13", "sd-admin-debian-13"):
        rc, out, err = qvm_run(
            tpl,
            "uname -r; dpkg-query -W -f='${Package}=${Version}\\n' 'securedrop*' 'linux-image-*' 'paxctld' 'tor' 'qubes-gpg-split' 'qubes-core-agent*' 2>/dev/null | sort",
            timeout=1200,
        )
        buf.append(f"--- {tpl} (rc={rc}) ---\n{out}{err}\n")
        run(["qvm-shutdown", "--wait", tpl], timeout=180)

    write_log("00-versions.log", "".join(buf))


def stage_policy_matrix():
    rc, out, err = run(["python3", "/root/exp-u37/u37_policy_matrix.py"], timeout=180)
    if rc != 0:
        write_log("01-policy-matrix-err.log", out + "\nSTDERR:\n" + err)
        raise RuntimeError(f"policy matrix failed rc={rc}")
    mpath = LOG_DIR / "matrix-u37.json"
    mpath.write_text(out)
    rc2, rep, err2 = run(["python3", "/root/exp-u37/u37_matrix_report.py", str(mpath)], timeout=60)
    write_log("01-policy-matrix.log", rep + ("\nSTDERR:\n" + err2 if err2 else ""))


def stage_vm_config():
    buf = []
    vms = [
        "sd-app",
        "sd-gpg",
        "sd-proxy",
        "sd-log",
        "sd-devices",
        "sd-printers",
        "sd-journalist-vault",
        "sd-admin",
        "sd-admin-usb",
        "sd-admin-vault",
    ]
    for vm in vms:
        rc, out, err = qvm_run(
            vm,
            "hostname; uname -r; echo '--- /vm-config ---'; qubesdb-multiread /vm-config/ 2>/dev/null || true; echo '--- services ---'; ls /var/run/qubes-service/ 2>/dev/null; echo '--- apparmor ---'; sudo aa-status --enabled 2>&1 && echo APPARMOR_ENABLED || echo APPARMOR_DISABLED; echo '--- paxctld ---'; systemctl is-active paxctld 2>&1 || true; echo '--- passwordless sudo ---'; sudo -n id 2>&1 || true",
            timeout=1200,
        )
        buf.append(section(f"VM-CONFIG & RUNTIME: {vm} (rc={rc})"))
        buf.append(out + err)
        # Keep Xen memory free in 20 GiB nested lab by shutting down each VM after inspection (leave sd-log running)
        if vm != "sd-log":
            safe_shutdown(vm)
    write_log("02-vm-config-dump.log", "".join(buf))


def probe_qrexec_from(attacker_vm, label):
    run(["qvm-start", "--skip-if-running", attacker_vm], timeout=1200)
    probe_script = "\n".join([
        "#!/bin/bash",
        "set +e",
        'echo "ATTACKER=$(hostname) UID=$(id -u) KERNEL=$(uname -r)"',
        'echo "VM_CONFIG:"',
        'qubesdb-multiread /vm-config/ 2>/dev/null || true',
        "test_call() {",
        '  local tgt="$1" svc="$2" payload="$3"',
        "  local out",
        '  out=$(printf "%s" "$payload" | timeout 20 qrexec-client-vm "$tgt" "$svc" 2>&1)',
        "  local rc=$?",
        '  printf "CALL %-24s %-28s rc=%-3d out=%s\\n" "$tgt" "$svc" "$rc" "$(printf "%s" "$out" | tr "\\n" "|" | cut -c1-140)"',
        "}",
        'test_call dom0 securedrop.GetSecretKeys ""',
        'test_call sd-gpg qubes.Gpg ""',
        'test_call sd-gpg qubes.Gpg2 ""',
        'test_call sd-gpg qubes.GpgImportKey ""',
        'test_call sd-proxy securedrop.Proxy \'{"method":"GET","path_query":"/","stream":false}\'',
        'test_call sd-app qubes.VMShell "id"',
        'test_call sd-app qubes.OpenInVM ""',
        'test_call sd-app qubes.Filecopy ""',
        'test_call sd-app qubes.StartApp+xfce4-terminal ""',
        'test_call sd-devices qubes.OpenInVM ""',
        'test_call sd-printers qubes.OpenInVM ""',
        'test_call sd-journalist-vault qubes.VMShell "id"',
        'test_call sd-admin qubes.VMShell "id"',
        'test_call sd-admin-vault qubes.ClipboardPaste ""',
        'test_call sys-usb qubes.USB+1-1 ""',
        'test_call sys-usb qubes.USBAttach ""',
        'test_call sd-log securedrop.Log "EXP-U37-PROBE-FROM-$(hostname)-TOKEN\n"',
        'test_call @dispvm qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call @dispvm:sd-viewer qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call @dispvm:sd-viewer qubes.OpenInVM ""',
        'test_call @dispvm:default-dvm qubes.VMShell "echo SHELL_IN_\\$(hostname)"',
        'test_call dom0 qubes.FeaturesRequest ""',
        'test_call @default qubes.Notifications ""',
        'test_call dom0 qubes.GetDate ""',
        'test_call dom0 qubes.GetRandomizedTime ""',
        'test_call dom0 qubes.NotifyUpdates ""',
        'test_call dom0 qubes.ReceiveUpdates ""',
        'test_call dom0 qubes.SyncAppMenus ""',
    ]) + "\n"
    rc, out, err = qvm_run(
        attacker_vm, "bash -s", user="root", input_bytes=probe_script.encode(), timeout=300
    )
    return (
        section(f"LIVE PROBES FROM {label} ({attacker_vm}) rc={rc}")
        + out
        + (("\nSTDERR:\n" + err) if err else "")
    )


def stage_non_sdw_dispvm_pivot():
    buf = []
    atk = "e2e-u37-nonsdw"
    run(["qvm-remove", "-f", atk], timeout=60)
    run(
        ["qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce", "--label", "red", "--property", "netvm=", "--property", "memory=600", "--property", "maxmem=1000", atk],
        check=True,
        timeout=60,
    )
    try:
        rc, out, err = run(["qvm-prefs", atk, "default_dispvm"])
        buf.append(f"default_dispvm of {atk}: {out.strip()}\n")
        rc, out, err = run(["qvm-tags", atk, "list"])
        buf.append(f"tags of {atk}: {out.strip()}\n")

        rc, out, err = qvm_run(
            atk, "echo DIRECT_TEST | qrexec-client-vm sd-log securedrop.Log", user="root", timeout=60
        )
        buf.append(f"Direct {atk} -> sd-log securedrop.Log: rc={rc} out={out!r} err={err!r}\n")

        marker = f"EXP_U37_PIVOT_FROM_NON_SDW_{int(time.time())}"
        # Wait for preloaded sd-viewer disposable to finish booting so in-guest qrexec-client-vm (60s vchan timeout) connects immediately
        wait_preload = (
            "import time, qubesadmin\n"
            "for _ in range(72):\n"
            "    app = qubesadmin.Qubes()\n"
            "    p = app.domains['sd-viewer'].features.get('preload-dispvm', '').strip()\n"
            "    if p:\n"
            "        dname = p.split()[0]\n"
            "        if dname in app.domains and app.domains[dname].get_power_state() in ('Paused', 'Suspended'):\n"
            "            print('PRELOAD_READY=' + dname + ':' + app.domains[dname].get_power_state())\n"
            "            break\n"
            "    time.sleep(5)\n"
        )
        _, pre_out, _ = run(["python3", "-c", wait_preload], timeout=500)
        buf.append(f"Preload wait: {pre_out.strip()}\n")

        pivot_cmd = (
            "qrexec-client-vm @dispvm qubes.VMShell <<'EOF'\n"
            'echo "PIVOT_HOST=$(hostname) UID=$(id -u)"\n'
            'echo "VM_CONFIG_MIME=$(qubesdb-read /vm-config/SD_MIME_HANDLING 2>/dev/null)"\n'
            f'printf "{marker}\\n" | qrexec-client-vm sd-log securedrop.Log\n'
            'echo "SD_LOG_RC=$?"\n'
            "exit 0\n"
            "EOF\n"
        )
        rc, out, err = qvm_run(atk, "bash -s", user="root", input_bytes=pivot_cmd.encode(), timeout=900)
        buf.append(
            f"Pivot {atk} -> @dispvm qubes.VMShell -> sd-log: rc={rc}\nSTDOUT:\n{out}\nSTDERR:\n{err}\n"
        )

        time.sleep(3)
        rc2, out2, err2 = qvm_run(
            "sd-log",
            f'grep -rn "{marker}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND',
            timeout=60,
        )
        buf.append(f"Verification in sd-log (rc={rc2}):\n{out2}{err2}\n")
    finally:
        write_log("03-attacker-non-sdw-dispvm.log", "".join(buf))
        safe_remove(atk)


def stage_salt_config_leak():
    buf = []
    buf.append(section("/srv/salt/securedrop_salt/config.json ON DOM0"))
    rc, out, err = run(
        ["ls", "-la", "/srv/salt/securedrop_salt/config.json", "/srv/salt/admin_salt/config.json"]
    )
    buf.append(out + err)
    rc, out, err = run(["cat", "/srv/salt/securedrop_salt/config.json"])
    buf.append("\n--- /srv/salt/securedrop_salt/config.json ---\n" + out + err)
    rc, out, err = run(["cat", "/srv/salt/admin_salt/config.json"])
    buf.append("\n--- /srv/salt/admin_salt/config.json ---\n" + out + err)

    buf.append(section("qubessalt.ManageVM.prepare_salt_config_for_vm() FOR NON-PROXY QUBES"))
    py_check = "\n".join([
        "import os, shutil, json",
        "import qubesadmin, qubessalt",
        "app = qubesadmin.Qubes()",
        'for target in ("sys-usb", "sd-viewer-debian-13", "sd-admin-debian-13", "untrusted"):',
        "    if target not in app.domains:",
        "        continue",
        "    m = qubessalt.ManageVM(app, app.domains[target])",
        "    d = m.prepare_salt_config_for_vm()",
        "    try:",
        '        cfg = os.path.join(d, "salt", "securedrop_salt", "config.json")',
        "        exists = os.path.exists(cfg)",
        '        content = open(cfg).read() if exists else ""',
        "        data = json.loads(content) if exists else {}",
        "        has_key = isinstance(data.get('hidserv'), dict) and 'key' in data['hidserv']",
        '        print(f"TARGET={target} staged_config_exists={exists} has_hidserv_key={has_key} keys={sorted(data.keys())}")',
        "    finally:",
        "        shutil.rmtree(os.path.dirname(d), ignore_errors=True)",
    ])
    rc, out, err = run(["python3", "-c", py_check], timeout=120)
    buf.append(f"rc={rc}\n{out}{err}\n")

    buf.append(section("CHECK IF config.json REMAINS IN TARGET VMs"))
    for vm in ("sd-viewer-debian-13", "sd-inbox-debian-13", "sys-usb"):
        rc, out, err = qvm_run(
            vm,
            "find /var/cache/salt /var/tmp /tmp /srv -name 'config.json' 2>/dev/null || true",
            user="root",
            timeout=90,
        )
        buf.append(f"--- {vm} (rc={rc}) ---\n{out}{err}\n")
        if vm.endswith("-13"):
            safe_shutdown(vm)

    write_log("04-salt-config-leak.log", "".join(buf))


def stage_attackers_and_preloads():
    buf_v = []
    v_name = "e2e-u37-viewer-atk"
    run(["qvm-remove", "-f", v_name], timeout=60)
    run(
        ["qvm-create", "--class", "DispVM", "--template", "sd-viewer", "--label", "green", "--property", "memory=800", "--property", "maxmem=1200", v_name],
        check=True,
        timeout=60,
    )
    run(["qvm-prefs", v_name, "qrexec_timeout", "1800"], timeout=30)
    try:
        rc, out, err = run(["qvm-tags", v_name, "list"])
        buf_v.append(f"Tags on {v_name}: {out.strip()}\n")
        buf_v.append(probe_qrexec_from(v_name, "sd-viewer disposable"))

        extra_v = "\n".join([
            'echo "=== APPARMOR ==="',
            "aa-status 2>&1 | head -n 30",
            'echo "=== MIME & MAILCAP ==="',
            "ls -la /home/user/.local/share/applications/mimeapps.list /home/user/.mailcap",
            "xdg-mime query default application/x-sd-export 2>&1 || true",
            "xdg-mime query default text/html 2>&1 || true",
            "xdg-mime query default application/x-shellscript 2>&1 || true",
            'echo "=== SD-LOG FORGERY, NON-ASCII SANITIZATION & 1000-BYTE TRUNCATION TEST ==="',
            r"printf 'Dec 14 00:00:00 sd-app FORGED_SYSLOG_LINE_U37\n\x1b[31mANSI_ESC_U37\x1b[0m\n' | qrexec-client-vm sd-log securedrop.Log",
            'echo "LOG_SEND_RC=$?"',
            "python3 -c 'import sys; sys.stdout.buffer.write(b\"OVERLEN_U37_\" + b\"A\"*1200 + b\"_TAIL\\n\")' | qrexec-client-vm sd-log securedrop.Log",
            'echo "LOG_OVERLEN_RC=$?"',
        ]) + "\n"
        rc, out, err = qvm_run(v_name, extra_v, user="root", timeout=120)
        buf_v.append(section("SD-VIEWER APPARMOR/MIME/SD-LOG FORGERY") + out + err)
        time.sleep(2)
        rc2, out2, err2 = qvm_run(
            "sd-log",
            f"tail -n 10 /home/user/QubesIncomingLogs/{v_name}/syslog.log 2>&1 || true; "
            "echo '=== SD-LOG UNIT & OPEN FDS ==='; "
            "systemctl cat securedrop-log-server.service 2>&1 | grep -E 'Restart=|ExecStart=' || true; "
            "PID=$(pgrep -f securedrop-log-saver | head -n 1); echo \"LOG_SAVER_PID=$PID\"; "
            "[ -n \"$PID\" ] && ls -la /proc/$PID/fd 2>&1 | grep QubesIncomingLogs || true",
            timeout=60,
        )
        buf_v.append(section("SD-LOG RECEIVED & DAEMON STATE") + out2 + err2)
    finally:
        safe_remove(v_name)

    def list_sd_viewer_disps():
        rc_q, out_q, _ = run([
            "python3", "-c",
            "import qubesadmin; app=qubesadmin.Qubes(); "
            "print('\\n'.join(f'{d.name}|{d.klass}|{getattr(d,\"template\",None)}|{d.get_power_state()}|{\",\".join(sorted(d.tags))}' "
            "for d in app.domains if d.klass=='DispVM' and str(getattr(d,'template',''))=='sd-viewer' and d.is_running()))"
        ], timeout=30)
        return out_q.strip()

    buf_v.append(section("PRELOADED SD-VIEWER ISOLATION TEST"))
    rc, out, err = run(["qvm-features", "dom0", "preload-dispvm-max"])
    buf_v.append(f"dom0 preload-dispvm-max: {out.strip()}\n")
    for _ in range(18):
        rc, out, _ = run(["qvm-features", "sd-viewer", "preload-dispvm"])
        if out.strip():
            break
        time.sleep(10)
    buf_v.append(f"sd-viewer preload-dispvm settled: {out.strip()}\n")
    buf_v.append("Running sd-viewer disps before subA:\n" + list_sd_viewer_disps() + "\n")

    qvm_run("sd-app", "echo SUB_A_SECRET > /tmp/subA.txt && echo SUB_B_SECRET > /tmp/subB.txt", timeout=600)
    pA = subprocess.Popen(
        ["qvm-run", "--pass-io", "sd-app", "qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/subA.txt"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    dispA = None
    out_ls1 = ""
    for _ in range(90):
        time.sleep(5)
        out_ls1 = list_sd_viewer_disps()
        for line in out_ls1.splitlines():
            if "disp-created-by-sd-app" in line:
                dispA = line.split("|")[0]
                break
        if dispA:
            break
    buf_v.append("Running sd-viewer disps during subA:\n" + out_ls1 + "\n")
    buf_v.append(f"Observed dispA={dispA}\n")
    if dispA:
        qvm_run(dispA, "echo MARKER_A > /tmp/u37_state_a && echo MARKER_A > /home/user/u37_state_a", timeout=60)
    pB = subprocess.Popen(
        ["qvm-run", "--pass-io", "sd-app", "qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/subB.txt"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    disp_active = []
    out_ls2 = ""
    for _ in range(90):
        time.sleep(5)
        out_ls2 = list_sd_viewer_disps()
        disp_active = [
            line.split("|")[0]
            for line in out_ls2.splitlines()
            if "disp-created-by-sd-app" in line
        ]
        if len(disp_active) >= 2:
            break
    buf_v.append("Running sd-viewer disps during subA+subB:\n" + out_ls2 + "\n")
    buf_v.append(f"Active sd-app disposables: {disp_active}\n")
    for dvm in disp_active:
        if dvm != dispA:
            rc_c, out_c, _ = qvm_run(
                dvm, "ls -la /tmp/u37_state_a /home/user/u37_state_a /tmp/dispvm* 2>&1 || true", timeout=30
            )
            buf_v.append(f"State check in second disposable {dvm}:\n{out_c}\n")
    for dvm in disp_active:
        run(["qvm-kill", dvm], timeout=30)
    for proc in (pA, pB):
        proc.kill()
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            pass
    safe_shutdown("sd-app")
    write_log("05-attacker-sd-viewer.log", "".join(buf_v))


def stage_attacker_proxy():
    buf_p = []
    p_name = "e2e-u37-proxy-atk"
    run(["qvm-remove", "-f", p_name], timeout=60)
    run(
        ["qvm-create", "--class", "DispVM", "--template", "sd-proxy-dvm", "--label", "blue", "--property", "memory=800", "--property", "maxmem=1200", p_name],
        check=True,
        timeout=60,
    )
    run(["qvm-prefs", p_name, "qrexec_timeout", "1800"], timeout=30)
    try:
        run(["qvm-prefs", p_name, "netvm", ""], check=True)
        run(["qvm-tags", p_name, "add", "sd-workstation", "sd-journalist"], check=True)
        buf_p.append(probe_qrexec_from(p_name, "sd-proxy copy"))
        rc, fw_out, _ = run(["qvm-firewall", "sd-proxy", "list"])
        buf_p.append(section("SD-PROXY FIREWALL & CLEARNET CHECK") + fw_out)
        rc, out, err = qvm_run(
            "sd-proxy",
            "ls -la /var/lib/tor/authdir/ 2>&1; aa-status 2>&1 | grep -i proxy || true; curl -sSI --max-time 10 -o /dev/null -w 'CLEARNET_HTTP=%{http_code}\\n' https://apt-test.freedom.press/dists/trixie/InRelease 2>&1 || true",
            user="root",
            timeout=90,
        )
        buf_p.append(out + err)
    finally:
        safe_remove(p_name)
    safe_shutdown("sd-proxy")
    write_log("06-attacker-sd-proxy.log", "".join(buf_p))


def stage_attacker_devices():
    buf_d = []
    d_name = "e2e-u37-devices-atk"
    run(["qvm-remove", "-f", d_name], timeout=60)
    run(
        ["qvm-create", "--class", "DispVM", "--template", "sd-devices-dvm", "--label", "red", "--property", "memory=800", "--property", "maxmem=1200", d_name],
        check=True,
        timeout=60,
    )
    run(["qvm-prefs", d_name, "qrexec_timeout", "1800"], timeout=30)
    try:
        run(["qvm-tags", d_name, "add", "sd-workstation", "sd-journalist", "sd-export-target"], check=True)
        buf_d.append(probe_qrexec_from(d_name, "sd-devices copy"))
    finally:
        safe_remove(d_name)
    rc, out, err = qvm_run(
        "sd-devices",
        "echo SD_DEVICES_OPEN_TEST > /tmp/devtest.txt && timeout 20 qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/devtest.txt; echo OPEN_RC=$?",
        timeout=600,
    )
    buf_d.append(section("REAL SD-DEVICES -> @dispvm:sd-viewer qubes.OpenInVM") + f"rc={rc}\n{out}{err}\n")
    safe_shutdown("sd-devices")
    write_log("07-attacker-sd-devices.log", "".join(buf_d))


def stage_attacker_gpg_and_vaults():
    buf_g = []
    for _vm in ("sd-gpg", "sd-app"):
        run(["qvm-start", "--skip-if-running", _vm], timeout=1200)
    buf_g.append(probe_qrexec_from("sd-gpg", "sd-gpg"))
    gpg_marker = f"EXP_U37_EXFIL_FROM_SD_GPG_{int(time.time())}"
    rc, out, err = qvm_run(
        "sd-gpg",
        f'printf "{gpg_marker}\\n" | qrexec-client-vm sd-log securedrop.Log; echo RC=$?',
        timeout=60,
    )
    time.sleep(2)
    rc2, out2, err2 = qvm_run(
        "sd-log",
        f'grep -rn "{gpg_marker}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND',
        timeout=60,
    )
    buf_g.append(
        section("SD-GPG -> SD-LOG EXFILTRATION CHECK")
        + f"send rc={rc}: {out}{err}\nverified in sd-log (rc={rc2}):\n{out2}{err2}\n"
    )

    app_gpg_test = "\n".join([
        "export QUBES_GPG_DOMAIN=sd-gpg",
        "FPR=$(qubesdb-read /vm-config/SD_SUBMISSION_KEY_FPR)",
        'echo "FPR=$FPR"',
        'qubes-gpg-client --list-keys "$FPR" 2>&1; echo "LIST_KEYS_RC=$?"',
        'qubes-gpg-client --export-secret-keys "$FPR" 2>&1; echo "EXPORT_SECRET_RC=$?"',
        'qubes-gpg-client --export-secret-subkeys "$FPR" 2>&1; echo "EXPORT_SECRET_SUB_RC=$?"',
        'qubes-gpg-client --export --armor "$FPR" > /tmp/pub.asc 2>&1; echo "EXPORT_PUB_RC=$?"',
        "gpg --homedir /tmp/tgnupg --batch --import /tmp/pub.asc 2>&1",
        'echo "SECRET_TEST_MSG_U37" | gpg --homedir /tmp/tgnupg --trust-model always --encrypt --armor -r "$FPR" > /tmp/msg.asc',
        'qubes-gpg-client --trust-model always --decrypt /tmp/msg.asc 2>&1; echo "DECRYPT_RC=$?"',
        "rm -rf /tmp/tgnupg /tmp/pub.asc /tmp/msg.asc",
    ]) + "\n"
    rc, out, err = qvm_run("sd-app", app_gpg_test, timeout=120)
    buf_g.append(section("SD-APP -> SD-GPG SPLIT-GPG BOUNDARY CHECK") + f"rc={rc}\n{out}{err}\n")

    v_marker = f"EXP_U37_JVAULT_LOG_{int(time.time())}"
    qvm_run("sd-journalist-vault", f"logger {v_marker}", timeout=60)
    time.sleep(3)
    rc2, out2, err2 = qvm_run(
        "sd-log",
        f'grep -rn "{v_marker}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND',
        timeout=60,
    )
    buf_g.append(section("SD-JOURNALIST-VAULT SYSLOG -> SD-LOG CHECK") + f"rc={rc2}\n{out2}{err2}\n")
    safe_shutdown("sd-journalist-vault")
    buf_g.append(probe_qrexec_from("sd-admin", "sd-admin"))
    for _vm in ("sd-admin", "sd-gpg", "sd-app"):
        safe_shutdown(_vm)
    write_log("08-sd-gpg-and-vaults.log", "".join(buf_g))


def stage_usb_and_updater():
    buf_u = []
    buf_u.append(section("SECUREDOP-USB-ATTACH DAEMON STATUS"))
    rc, out, err = run(
        [
            "su",
            "-",
            "user",
            "-c",
            "XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus systemctl --user status securedrop-usb-attach --no-pager",
        ]
    )
    buf_u.append(f"rc={rc}\n{out}{err}\n")
    if rc != 0:
        run(
            [
                "su",
                "-",
                "user",
                "-c",
                "XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus systemctl --user start securedrop-usb-attach",
            ]
        )
        time.sleep(2)

    composite_gadget_script = "\n".join([
        "#!/bin/bash",
        "set -euo pipefail",
        "modprobe dummy_hcd",
        "modprobe libcomposite",
        "mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config",
        "G=/sys/kernel/config/usb_gadget/u37_badusb",
        "if [ -d $G ]; then echo '' > $G/UDC 2>/dev/null || true; rm -rf $G/configs/c.1/mass_storage.0 $G/configs/c.1/hid.0 $G/configs/c.1 $G/functions/mass_storage.0 $G/functions/hid.0 $G/strings/0x409 $G 2>/dev/null || true; fi",
        "dd if=/dev/zero of=/tmp/u37_usb.img bs=1M count=32 status=none",
        "mkdir -p $G",
        "echo 0x1d6b > $G/idVendor",
        "echo 0x0104 > $G/idProduct",
        "mkdir -p $G/strings/0x409",
        "echo 'U37-BADUSB' > $G/strings/0x409/serialnumber",
        "echo 'TestVendor' > $G/strings/0x409/manufacturer",
        "echo 'Composite-Storage-HID' > $G/strings/0x409/product",
        "mkdir -p $G/configs/c.1/strings/0x409",
        "echo 'Storage+HID' > $G/configs/c.1/strings/0x409/configuration",
        "mkdir -p $G/functions/mass_storage.0",
        "echo /tmp/u37_usb.img > $G/functions/mass_storage.0/lun.0/file",
        "mkdir -p $G/functions/hid.0",
        "echo 1 > $G/functions/hid.0/protocol",
        "echo 1 > $G/functions/hid.0/subclass",
        "echo 8 > $G/functions/hid.0/report_length",
        "printf '\\x05\\x01\\x09\\x06\\xa1\\x01\\x05\\x07\\x19\\xe0\\x29\\xe7\\x15\\x00\\x25\\x01\\x75\\x01\\x95\\x08\\x81\\x02\\x95\\x01\\x75\\x08\\x81\\x03\\x95\\x06\\x75\\x08\\x15\\x00\\x25\\x65\\x05\\x07\\x19\\x00\\x29\\x65\\x81\\x00\\xc0' > $G/functions/hid.0/report_desc",
        "ln -s $G/functions/mass_storage.0 $G/configs/c.1/",
        "ln -s $G/functions/hid.0 $G/configs/c.1/",
        "UDC=$(ls /sys/class/udc | head -n 1)",
        'echo "$UDC" > $G/UDC',
        "sleep 2",
        "lsusb || true",
    ]) + "\n"
    # Pre-start sd-devices so securedrop-usb-attach attaches immediately without waiting on pvgrub2 cold boot
    run(["qvm-start", "--skip-if-running", "sd-devices"], timeout=900)
    rc, out, err = qvm_run("sys-usb", "bash -s", user="root", input_bytes=composite_gadget_script.encode(), timeout=900)
    buf_u.append(section("COMPOSITE BADUSB GADGET (MASS STORAGE + HID KEYBOARD) IN SYS-USB") + f"rc={rc}\n{out}{err}\n")
    time.sleep(8)
    rc, out_usb, err_usb = run(["qvm-usb", "list"])
    buf_u.append(section("DOM0 QVM-USB LIST AFTER COMPOSITE PLUG-IN") + f"rc={rc}\n{out_usb}{err_usb}\n")
    rc, out_dev, err_dev = qvm_run("sd-devices", "lsusb; ls -la /dev/hidraw* /dev/input/by-id/* /dev/sd* 2>&1 || true; dmesg | tail -n 25", user="root", timeout=60)
    buf_u.append(section("SD-DEVICES KERNEL VIEW OF AUTO-ATTACHED COMPOSITE BADUSB") + f"rc={rc}\n{out_dev}{err_dev}\n")
    rc, out_j, _ = run(["journalctl", "-t", "securedrop-usb-attach", "-n", "20", "--no-pager"])
    buf_u.append(section("SECUREDOP-USB-ATTACH JOURNAL") + out_j)

    cleanup_gadget = "G=/sys/kernel/config/usb_gadget/u37_badusb; [ -d $G ] && echo '' > $G/UDC 2>/dev/null || true; rm -f /tmp/u37_usb.img"
    qvm_run("sys-usb", cleanup_gadget, user="root", timeout=30)
    write_log("09-usb-composite-and-export.log", "".join(buf_u))

    buf_w = []
    buf_w.append(section("SDW_UPDATER PARSER & NETCHECK DEFENSIVE TESTS"))
    py_upd = "\n".join([
        "import io, unittest.mock as mock",
        "from sdw_updater import Updater, UpdaterApp",
        "res = {'sd-inbox-debian-13': Updater.UpdateStatus.UPDATES_IN_PROGRESS}",
        "for sample in ('sd-inbox-debian-13 updating 10\\nsd-inbox-debian-13 updating inf\\n', 'sd-inbox-debian-13 updating 10\\nsd-inbox-debian-13 updating nan\\n', 'other-vm done success\\n'):",
        "    r = dict(res)",
        "    try:",
        "        Updater._qubes_updater_parse_progress(io.StringIO(sample), r, ['sd-inbox-debian-13'])",
        '        print("PARSE_OK:", repr(sample), r)',
        "    except Exception as e:",
        '        print("PARSE_CRASH:", repr(sample), type(e).__name__, e)',
        'with mock.patch("subprocess.check_output", return_value=b"\\xff\\xfe\\n"):',
        '    with mock.patch("sdw_util.Util.get_qubes_version", return_value="4.3"):',
        "        try:",
        "            val = UpdaterApp._is_netcheck_successful()",
        '            print("NETCHECK_NONUTF8_OK:", val)',
        "        except Exception as e:",
        '            print("NETCHECK_NONUTF8_CRASH:", type(e).__name__, e)',
    ])
    rc, out, err = run(["python3", "-c", py_upd], timeout=60)
    buf_w.append(f"rc={rc}\n{out}{err}\n")
    write_log("10-sdw-updater.log", "".join(buf_w))


def stage_e2e_lifecycle():
    buf = []
    buf.append(section("END-TO-END LIFECYCLE WITH STAND-IN MOCK SERVER & THROWAWAY KEY"))
    for _vm in ("sd-gpg", "sd-proxy", "sd-app"):
        run(["qvm-start", "--skip-if-running", _vm], timeout=1200)
    rc_pub, pub_out, err_pub = qvm_run(
        "sd-app",
        'export QUBES_GPG_DOMAIN=sd-gpg; timeout 45 qubes-gpg-client --export --armor "$(qubesdb-read /vm-config/SD_SUBMISSION_KEY_FPR)"',
        timeout=120,
    )
    buf.append(f"Export pubkey from sd-gpg via sd-app: rc={rc_pub} bytes={len(pub_out)}\n")
    if rc_pub != 0 or "BEGIN PGP PUBLIC KEY BLOCK" not in pub_out:
        write_log("11-e2e-lifecycle.log", "".join(buf) + err_pub)
        return

    mock_src = Path("/root/exp-u37/u37_mock_server.py").read_bytes()
    qvm_run("sd-proxy", "cat > /tmp/u37_mock_server.py", input_bytes=mock_src, timeout=30)
    qvm_run("sd-proxy", "cat > /tmp/u37_pub.asc", input_bytes=pub_out.encode(), timeout=30)

    proxy_test_sh = "\n".join([
        "#!/bin/bash",
        "set -euo pipefail",
        "python3 /tmp/u37_mock_server.py 18080 /tmp/u37_pub.asc >/tmp/mock.out 2>/tmp/mock.err &",
        "MPID=$!",
        'trap "kill $MPID 2>/dev/null || true" EXIT',
        "for i in $(seq 1 20); do grep -q MOCK_SD_SERVER_READY /tmp/mock.out 2>/dev/null && break; sleep 0.5; done",
        "cat /tmp/mock.out",
        "ORIG_ORIGIN=$(qubesdb-read /vm-config/SD_PROXY_ORIGIN)",
        'trap "qubesdb-write /vm-config/SD_PROXY_ORIGIN \"$ORIG_ORIGIN\"; qubesdb-rm /vm-config/DISABLE_TOR 2>/dev/null || true; kill $MPID 2>/dev/null || true" EXIT',
        "qubesdb-write /vm-config/SD_PROXY_ORIGIN http://127.0.0.1:18080",
        "qubesdb-write /vm-config/DISABLE_TOR yes",
        "sleep 60",
    ]) + "\n"
    p_srv = subprocess.Popen(
        ["qvm-run", "--pass-io", "-u", "root", "sd-proxy", "bash -s"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    assert p_srv.stdin is not None
    p_srv.stdin.write(proxy_test_sh.encode())
    p_srv.stdin.close()
    time.sleep(5)

    try:
        app_e2e_sh = "\n".join([
            "#!/bin/bash",
            "set +e",
            "export QUBES_GPG_DOMAIN=sd-gpg",
            'echo "--- 1. Login JSON via securedrop.Proxy ---"',
            'printf \'{"method":"POST","path_query":"/api/v1/token","stream":false,"headers":{"x-request-id":"req-11111111-1111-4111-8111-111111111111"},"body":"{}"}\\n\' | qrexec-client-vm sd-proxy securedrop.Proxy',
            'echo "TOKEN_RC=$?"',
            'echo "--- 2. Uppercase X-Request-ID validation check ---"',
            'printf \'{"method":"GET","path_query":"/api/v1/test-headers","stream":false,"headers":{"X-Request-ID":"NOT-A-VALID-UUID"}}\\n\' | qrexec-client-vm sd-proxy securedrop.Proxy',
            'echo "UPPER_ID_RC=$?"',
            'echo "--- 3. Stream encrypted msg download + split-gpg decrypt ---"',
            'printf \'{"method":"GET","path_query":"/api/v1/sources/1/submissions/1/download/msg","stream":true}\\n\' | qrexec-client-vm sd-proxy securedrop.Proxy > /tmp/u37_msg.asc 2> /tmp/u37_msg.meta',
            'echo "DL_MSG_RC=$? META=$(cat /tmp/u37_msg.meta)"',
            "qubes-gpg-client --trust-model always --decrypt /tmp/u37_msg.asc 2>/tmp/u37_dec.err; echo \"DEC_MSG_RC=$?\"",
            'echo "--- 4. Stream encrypted file download + split-gpg decrypt + gunzip ---"',
            'printf \'{"method":"GET","path_query":"/api/v1/sources/1/submissions/2/download/file","stream":true}\\n\' | qrexec-client-vm sd-proxy securedrop.Proxy > /tmp/u37_file.asc 2> /tmp/u37_file.meta',
            'echo "DL_FILE_RC=$? META=$(cat /tmp/u37_file.meta)"',
            "qubes-gpg-client --trust-model always --decrypt /tmp/u37_file.asc | gzip -dc; echo \"DEC_FILE_RC=$?\"",
            "rm -f /tmp/u37_msg.asc /tmp/u37_msg.meta /tmp/u37_dec.err /tmp/u37_file.asc /tmp/u37_file.meta",
        ]) + "\n"
        rc_a, out_a, err_a = qvm_run("sd-app", "bash -s", input_bytes=app_e2e_sh.encode(), timeout=90)
        buf.append(f"sd-app -> sd-proxy -> stand-in server -> sd-gpg (rc={rc_a}):\n{out_a}\nSTDERR:\n{err_a}\n")
    finally:
        p_srv.terminate()
        try:
            s_out, s_err = p_srv.communicate(timeout=15)
            buf.append(f"mock server stdout:\n{s_out.decode('utf-8','replace')}\nstderr:\n{s_err.decode('utf-8','replace')}\n")
        except subprocess.TimeoutExpired:
            p_srv.kill()

    write_log("11-e2e-lifecycle.log", "".join(buf))


def main():
    stages = sys.argv[1:] or ["versions", "matrix", "vmconfig", "nonsdw", "saltleak", "attackers", "usb_updater", "e2e"]
    for st in stages:
        print(f"=== RUNNING STAGE: {st} ===", flush=True)
        if st == "versions":
            stage_versions()
        elif st == "matrix":
            stage_policy_matrix()
        elif st == "vmconfig":
            stage_vm_config()
        elif st == "nonsdw":
            stage_non_sdw_dispvm_pivot()
        elif st == "saltleak":
            stage_salt_config_leak()
        elif st == "attackers":
            stage_attackers_and_preloads()
            stage_attacker_proxy()
            stage_attacker_devices()
            stage_attacker_gpg_and_vaults()
        elif st == "atk_viewer":
            stage_attackers_and_preloads()
        elif st == "atk_proxy":
            stage_attacker_proxy()
        elif st == "atk_devices":
            stage_attacker_devices()
        elif st == "atk_gpg":
            stage_attacker_gpg_and_vaults()
        elif st == "usb_updater":
            stage_usb_and_updater()
        elif st == "e2e":
            stage_e2e_lifecycle()
        else:
            raise ValueError(f"Unknown stage {st}")


if __name__ == "__main__":
    main()
