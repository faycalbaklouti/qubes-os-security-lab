#!/usr/bin/python3
import os
import shlex
import shutil
import subprocess
import sys
import time
from pathlib import Path

LOG_DIR = Path("/root/exp-u37/logs")
LOG_DIR.mkdir(parents=True, exist_ok=True)
PATCH_DIR = Path("/root/exp-u37/patches")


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
        raise RuntimeError(f"cmd={cmd} rc={p.returncode}\nOUT:{out}\nERR:{err}")
    return p.returncode, out, err


def qvm_run(vm, sh_cmd, *, user=None, timeout=1200, input_bytes=None):
    timeout = max(timeout, 900)
    cmd = ["qvm-run", "--pass-io", "--no-color-output", "--no-color-stderr"]
    if user:
        cmd += ["-u", user]
    cmd += [vm, sh_cmd]
    return run(cmd, input_bytes=input_bytes, timeout=timeout)


def backup_files(paths, bdir):
    bdir.mkdir(parents=True, exist_ok=True)
    for p in paths:
        src = Path(p)
        dst = bdir / src.relative_to("/")
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)


def restore_files(paths, bdir):
    for p in paths:
        src = bdir / Path(p).relative_to("/")
        shutil.copy2(src, Path(p))


def verify_finding_01_dispvm_policy():
    log = []
    pol_files = [
        "/etc/qubes/policy.d/32-securedrop-journalist.policy",
        "/etc/qubes/policy.d/32-securedrop-admin.policy",
        "/etc/qubes/policy.d/32-securedrop-workstation.policy",
    ]
    bdir = Path("/root/exp-u37/bak-f01")
    backup_files(pol_files, bdir)

    atk = "e2e-u37-f01-atk"
    run(["qvm-remove", "-f", atk], timeout=60)
    run(["qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce", "--label", "red", "--property", "netvm=", "--property", "memory=600", "--property", "maxmem=1000", atk], check=True)

    def wait_for_settled_preload():
        py_w = (
            "import time, qubesadmin\n"
            "for _ in range(120):\n"
            "    app = qubesadmin.Qubes()\n"
            "    p = app.domains['sd-viewer'].features.get('preload-dispvm', '').strip()\n"
            "    if p:\n"
            "        dname = p.split()[0]\n"
            "        if dname in app.domains and app.domains[dname].get_power_state() in ('Paused', 'Suspended'):\n"
            "            print('PRELOAD_READY=' + dname + ':' + app.domains[dname].get_power_state())\n"
            "            break\n"
            "    time.sleep(5)\n"
        )
        _, wout, _ = run(["python3", "-c", py_w], timeout=660)
        return wout.strip()

    def run_arm(label):
        run(["qvm-start", "--skip-if-running", atk], timeout=1800)
        pre_info = wait_for_settled_preload()
        marker = f"F01_{label}_{int(time.time())}"
        cmd = (
            "timeout 60 qrexec-client-vm @dispvm qubes.VMShell <<'EOF'\n"
            'echo "IN_DISP=$(hostname)"\n'
            f'printf "{marker}\\n" | timeout 30 qrexec-client-vm sd-log securedrop.Log\n'
            'echo "SDLOG_RC=$?"\n'
            "exit 0\n"
            "EOF\n"
        )
        rc, out, err = qvm_run(atk, "bash -s", user="root", input_bytes=cmd.encode(), timeout=900)
        time.sleep(2)
        rc_l, out_l, _ = qvm_run(
            "sd-log", f'grep -rn "{marker}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND', timeout=120
        )
        rc_m, out_m, _ = run(["python3", "/root/exp-u37/u37_policy_matrix.py"], timeout=180)
        if label == "AFTER_PATCHED":
            (LOG_DIR / "matrix-u37-after-p01.json").write_text(out_m)
        import json
        m = json.loads(out_m)
        non_sdw_vmshell = [
            (s, t, k)
            for k, pairs in m["non_deny"].get("qubes.VMShell", {}).items()
            for s, t in pairs
            if "sd-viewer" in k
        ]
        log.append(
            f"\n=== ARM {label} ({pre_info}) ===\n"
            f"non-SDW @dispvm VMShell rc={rc}\nSTDOUT:\n{out}STDERR:\n{err}"
            f"sd-log grep (rc={rc_l}): {out_l}"
            f"matrix non-SDW VMShell->sd-viewer count={len(non_sdw_vmshell)}\n"
        )
        return rc, out_l, len(non_sdw_vmshell)

    try:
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

        log.append("\n=== MUST KEEP WORKING CHECKS (F01 PATCHED) ===\n")
        rc_app, out_app, err_app = qvm_run(
            "sd-app",
            "echo REG_OK > /tmp/reg.txt && timeout 20 qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/reg.txt; echo OPEN_RC=$?",
            timeout=60,
        )
        log.append(f"sd-app -> @dispvm:sd-viewer OpenInVM: rc={rc_app} out={out_app!r} err={err_app!r}\n")
        rc_dev, out_dev, err_dev = qvm_run(
            "sd-devices",
            "echo REG_DEV > /tmp/regdev.txt && timeout 20 qvm-open-in-vm --view-only @dispvm:sd-viewer /tmp/regdev.txt; echo OPEN_RC=$?",
            timeout=60,
        )
        log.append(f"sd-devices -> @dispvm:sd-viewer OpenInVM: rc={rc_dev} out={out_dev!r} err={err_dev!r}\n")
        rc_gpg, out_gpg, err_gpg = qvm_run(
            "sd-app",
            'export QUBES_GPG_DOMAIN=sd-gpg; qubes-gpg-client --list-keys "$(qubesdb-read /vm-config/SD_SUBMISSION_KEY_FPR)" | head -n 4',
            timeout=60,
        )
        log.append(f"sd-app -> sd-gpg qubes.Gpg: rc={rc_gpg} out={out_gpg!r} err={err_gpg!r}\n")
        rc_pre, out_pre, _ = run(["qvm-features", "sd-viewer", "preload-dispvm"])
        log.append(f"sd-viewer preload-dispvm: {out_pre.strip()}\n")

        restore_files(pol_files, bdir)
        run_arm("REVERTED_BASELINE")
    finally:
        restore_files(pol_files, bdir)
        safe_remove(atk)
        rc_v, out_v, _ = run(["rpm", "-V", "securedrop-workstation-dom0-config", "securedrop-admin-dom0-config"])
        log.append(f"\nrpm -V after restore (rc={rc_v}):\n{out_v}\n")
        (LOG_DIR / "verify-finding-01.log").write_text("".join(log))


def verify_finding_02_salt_secrets():
    log = []
    targets = [
        "/usr/lib/python3.13/site-packages/securedrop_manage/main.py",
        "/srv/salt/securedrop_salt/sd-proxy.sls",
        "/srv/salt/securedrop_salt/sd-app.sls",
        "/srv/salt/securedrop_salt/sd-log.sls",
        "/srv/salt/securedrop_salt/sd-gpg.sls",
        "/srv/salt/securedrop_salt/config.json",
    ]
    bdir = Path("/root/exp-u37/bak-f02")
    backup_files(targets, bdir)

    def check_arm(label):
        rc_c, out_c, err_c = run(
            ["su", "-", "user", "-c", 'python3 -c "from securedrop_manage.main import copy_config; copy_config()"'],
            timeout=30,
        )
        staged = Path("/srv/salt/securedrop_salt/config.json").read_text()
        py = "\n".join([
            "import os, shutil, json, qubesadmin, qubessalt",
            "app = qubesadmin.Qubes()",
            'for t in ("sys-usb", "sd-viewer-debian-13", "sd-admin-debian-13"):',
            "    m = qubessalt.ManageVM(app, app.domains[t])",
            "    d = m.prepare_salt_config_for_vm()",
            "    try:",
            '        data = json.loads(open(os.path.join(d, "salt", "securedrop_salt", "config.json")).read())',
            '        print(f"{t}: keys={sorted(data.keys())} has_hidserv_key={\'hidserv\' in data}")',
            "    finally:",
            "        shutil.rmtree(os.path.dirname(d), ignore_errors=True)",
        ])
        rc_p, out_p, err_p = run(["python3", "-c", py], timeout=120)
        log.append(
            f"\n=== ARM {label} ===\ncopy_config rc={rc_c} {err_c}\n"
            f"staged /srv/salt/securedrop_salt/config.json:\n{staged}\n"
            f"prepare_salt_config_for_vm (rc={rc_p}):\n{out_p}{err_p}\n"
        )

    try:
        check_arm("BEFORE_BASELINE")

        mp = Path("/usr/lib/python3.13/site-packages/securedrop_manage/main.py")
        old_c = '''def copy_config() -> None:
    """
    Copies config.json to /srv/salt/securedrop_salt
    """
    try:
        subprocess.check_call(["sudo", "cp", CONFIG_PATH / CONFIG_FILENAME, SALT_PATH])
    except subprocess.CalledProcessError:
        raise ManageException("Error copying configuration")'''
        new_c = '''def copy_config() -> None:
    """
    Copies only the non-secret environment setting to /srv/salt/securedrop_salt/config.json.
    """
    config = AdminConfigValidator(CONFIG_PATH).config
    try:
        subprocess.run(
            ["sudo", "tee", SALT_PATH / CONFIG_FILENAME],
            input=json.dumps(dataclasses.asdict(config)),
            text=True,
            stdout=subprocess.DEVNULL,
            check=True,
        )
    except subprocess.CalledProcessError:
        raise ManageException("Error copying configuration")'''
        assert old_c in mp.read_text()
        mp.write_text(mp.read_text().replace(old_c, new_c, 1))

        dom0_read = (
            "{% set gui_user = salt['cmd.shell']('groupmems -l -g qubes').strip() %}\n"
            "{% set d = salt['file.read']('/home/' ~ gui_user ~ '/.config/securedrop-manage/config.json') | load_json %}"
        )
        for sls in (
            "/srv/salt/securedrop_salt/sd-proxy.sls",
            "/srv/salt/securedrop_salt/sd-app.sls",
            "/srv/salt/securedrop_salt/sd-log.sls",
        ):
            p = Path(sls)
            p.write_text(p.read_text().replace('{% import_json "securedrop_salt/config.json" as d %}', dom0_read, 1))
        gp = Path("/srv/salt/securedrop_salt/sd-gpg.sls")
        gp.write_text(gp.read_text().replace('{% import_json "securedrop_salt/config.json" as d %}\n', ""))

        check_arm("AFTER_PATCHED")

        log.append("\n=== MUST KEEP WORKING CHECKS (F02 PATCHED) ===\n")
        for st in ("securedrop_salt.sd-proxy", "securedrop_salt.sd-app", "securedrop_salt.sd-log", "securedrop_salt.sd-dom0-files"):
            rc_s, out_s, err_s = run(["qubesctl", "--dom0-only", "state.sls", st, 'pillar={"qvm":{"dom0":{"preload":false}}}'], timeout=180)
            tail = "\n".join((out_s + err_s).splitlines()[-12:])
            log.append(f"qubesctl state.sls {st} (rc={rc_s}):\n{tail}\n")
        rc_f1, out_f1, _ = run(["qvm-features", "sd-proxy", "vm-config.SD_PROXY_ORIGIN_KEY"])
        rc_f2, out_f2, _ = run(["qvm-features", "sd-app", "vm-config.SD_SUBMISSION_KEY_FPR"])
        log.append(f"sd-proxy SD_PROXY_ORIGIN_KEY set (rc={rc_f1}): len={len(out_f1.strip())}\n")
        log.append(f"sd-app SD_SUBMISSION_KEY_FPR set (rc={rc_f2}): {out_f2.strip()}\n")

        restore_files(targets, bdir)
        check_arm("REVERTED_BASELINE")
    finally:
        restore_files(targets, bdir)
        (LOG_DIR / "verify-finding-02.log").write_text("".join(log))


def verify_finding_03_sdgpg_log():
    log = []
    pol = ["/etc/qubes/policy.d/31-securedrop-journalist.policy"]
    bdir = Path("/root/exp-u37/bak-f03")
    backup_files(pol, bdir)

    for _vm in ("sd-log", "sd-gpg", "sd-app"):
        run(["qvm-start", "--skip-if-running", _vm], timeout=1800)

    def check_arm(label):
        marker = f"F03_{label}_{int(time.time())}"
        rc, out, err = qvm_run("sd-gpg", f'printf "{marker}\\n" | qrexec-client-vm sd-log securedrop.Log', timeout=60)
        time.sleep(2)
        rc2, out2, _ = qvm_run("sd-log", f'grep -rn "{marker}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND', timeout=60)
        log.append(f"\n=== ARM {label} ===\nsd-gpg -> sd-log rc={rc} out={out!r} err={err!r}\nsd-log grep (rc={rc2}): {out2}\n")

    try:
        check_arm("BEFORE_BASELINE")

        p31 = Path(pol[0])
        old = "securedrop.Log          *           sd-log sd-log deny notify=no\n"
        new = old + "securedrop.Log          *           sd-gpg sd-log deny notify=no\n"
        assert old in p31.read_text()
        p31.write_text(p31.read_text().replace(old, new, 1))

        check_arm("AFTER_PATCHED")

        log.append("\n=== MUST KEEP WORKING CHECKS (F03 PATCHED) ===\n")
        m_app = f"F03_REG_APP_{int(time.time())}"
        rc_a, _, _ = qvm_run("sd-app", f'printf "{m_app}\\n" | qrexec-client-vm sd-log securedrop.Log', timeout=60)
        time.sleep(2)
        rc_ag, out_ag, _ = qvm_run("sd-log", f'grep -rn "{m_app}" /home/user/QubesIncomingLogs/ || echo NOT_FOUND', timeout=60)
        rc_k, out_k, _ = qvm_run("sd-gpg", "qrexec-client-vm dom0 securedrop.GetSecretKeys | head -n 2", timeout=60)
        log.append(f"sd-app -> sd-log rc={rc_a} grep={out_ag.strip()}\nsd-gpg -> dom0 GetSecretKeys rc={rc_k} head={out_k.strip()!r}\n")

        restore_files(pol, bdir)
        check_arm("REVERTED_BASELINE")
    finally:
        restore_files(pol, bdir)
        (LOG_DIR / "verify-finding-03.log").write_text("".join(log))


def verify_finding_04_usb_composite():
    log = []
    targets = ["/usr/bin/securedrop-usb-attach"]
    bdir = Path("/root/exp-u37/bak-f04")
    backup_files(targets, bdir)

    def restart_daemon():
        run([
            "su", "-", "user", "-c",
            "XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus systemctl --user restart securedrop-usb-attach",
        ], check=True)
        time.sleep(3)

    def plug_gadget(with_hid):
        script = [
            "#!/bin/bash",
            "set -euo pipefail",
            "modprobe dummy_hcd",
            "modprobe libcomposite",
            "mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config",
            "G=/sys/kernel/config/usb_gadget/u37_v04",
            "if [ -d $G ]; then echo '' > $G/UDC 2>/dev/null || true; rm -rf $G/configs/c.1/* $G/configs/c.1 $G/functions/* $G/strings/0x409 $G 2>/dev/null || true; fi",
            "dd if=/dev/zero of=/tmp/u37_v04.img bs=1M count=16 status=none",
            "mkdir -p $G/strings/0x409 $G/configs/c.1/strings/0x409 $G/functions/mass_storage.0",
            "echo 0x1d6b > $G/idVendor; echo 0x0104 > $G/idProduct",
            "echo 'U37V04' > $G/strings/0x409/serialnumber",
            "echo 'TestVendor' > $G/strings/0x409/manufacturer",
            f"echo '{'Composite-HID-Storage' if with_hid else 'Plain-Storage'}' > $G/strings/0x409/product",
            "echo 'cfg1' > $G/configs/c.1/strings/0x409/configuration",
            "echo /tmp/u37_v04.img > $G/functions/mass_storage.0/lun.0/file",
            "ln -s $G/functions/mass_storage.0 $G/configs/c.1/",
        ]
        if with_hid:
            script += [
                "mkdir -p $G/functions/hid.0",
                "echo 1 > $G/functions/hid.0/protocol",
                "echo 1 > $G/functions/hid.0/subclass",
                "echo 8 > $G/functions/hid.0/report_length",
                "printf '\\x05\\x01\\x09\\x06\\xa1\\x01\\x05\\x07\\x19\\xe0\\x29\\xe7\\x15\\x00\\x25\\x01\\x75\\x01\\x95\\x08\\x81\\x02\\x95\\x01\\x75\\x08\\x81\\x03\\x95\\x06\\x75\\x08\\x15\\x00\\x25\\x65\\x05\\x07\\x19\\x00\\x29\\x65\\x81\\x00\\xc0' > $G/functions/hid.0/report_desc",
                "ln -s $G/functions/hid.0 $G/configs/c.1/",
            ]
        script += [
            "UDC=$(ls /sys/class/udc | head -n 1)",
            'echo "$UDC" > $G/UDC',
        ]
        qvm_run("sys-usb", "bash -s", user="root", input_bytes=("\n".join(script) + "\n").encode(), timeout=60)
        time.sleep(8)
        rc_u, out_u, _ = run(["qvm-usb", "list"])
        rc_j, out_j, _ = run(["journalctl", "-t", "securedrop-usb-attach", "-n", "6", "--no-pager"])
        qvm_run("sys-usb", "G=/sys/kernel/config/usb_gadget/u37_v04; [ -d $G ] && echo '' > $G/UDC 2>/dev/null || true; rm -f /tmp/u37_v04.img", user="root", timeout=30)
        time.sleep(3)
        return out_u, out_j

    try:
        # Pre-start sd-devices so securedrop-usb-attach attaches within seconds without pvgrub2 boot delay
        run(["qvm-start", "--skip-if-running", "sd-devices"], timeout=900)
        restart_daemon()
        u1, j1 = plug_gadget(with_hid=True)
        log.append(f"\n=== ARM BEFORE_BASELINE (composite Storage+HID) ===\nqvm-usb list:\n{u1}journal:\n{j1}\n")

        p_usb = Path(targets[0])
        txt = p_usb.read_text()
        old = '''    frontend_domain.devices["usb"].attach(DeviceAssignment(device))
    log.info(f"Attached '{device.description[:30] + "..."}' to '{frontend_domain.name}'")


async def main(app: qubesadmin.Qubes) -> None:
    loop = asyncio.get_running_loop()

    def on_usb_added(backend: QubesVM, event: str, device: DeviceInfo) -> None:
        device_categories = {interface.category for interface in device.interfaces}

        # Filter out non-relevant devices
        for category, qube in device_attach_map.items():
            if category in device_categories:
                usb_attach(device, qube)
                return

        log.info("New USB device did not match criteria for auto-attachment")'''
        new = '''    try:
        frontend_domain.devices["usb"].attach(DeviceAssignment(device))
    except qubesadmin.exc.QubesException as e:
        log.error(f"Failed to attach USB device to '{frontend_domain.name}': {e}")
        return
    log.info(f"Attached '{device.description[:30] + "..."}' to '{frontend_domain.name}'")


ALLOWED_PRINTER_CATEGORIES = {
    DeviceCategory.Printer,
    DeviceCategory.Camera,
    DeviceCategory.Other,
}


def select_target_qube(
    device_categories: set[DeviceCategory],
    attach_map: dict[DeviceCategory, QubesVM],
) -> QubesVM | None:
    if device_categories == {DeviceCategory.USB_Storage}:
        return attach_map.get(DeviceCategory.USB_Storage)
    if (
        DeviceCategory.Printer in device_categories
        and device_categories <= ALLOWED_PRINTER_CATEGORIES
    ):
        return attach_map.get(DeviceCategory.Printer)
    return None


async def main(app: qubesadmin.Qubes) -> None:
    loop = asyncio.get_running_loop()

    def on_usb_added(backend: QubesVM, event: str, device: DeviceInfo) -> None:
        device_categories = {interface.category for interface in device.interfaces}
        target_qube = select_target_qube(device_categories, device_attach_map)
        if target_qube is not None:
            usb_attach(device, target_qube)
            return

        log.info(
            "New USB device did not match strict auto-attachment criteria (categories=%s)",
            sorted(c.name for c in device_categories),
        )'''
        assert old in txt
        p_usb.write_text(txt.replace(old, new, 1))
        restart_daemon()

        u2, j2 = plug_gadget(with_hid=True)
        log.append(f"\n=== ARM AFTER_PATCHED (composite Storage+HID) ===\nqvm-usb list:\n{u2}journal:\n{j2}\n")

        u2_reg, j2_reg = plug_gadget(with_hid=False)
        log.append(f"\n=== MUST KEEP WORKING (plain USB_Storage only) ===\nqvm-usb list:\n{u2_reg}journal:\n{j2_reg}\n")

        restore_files(targets, bdir)
        restart_daemon()
        u3, j3 = plug_gadget(with_hid=True)
        log.append(f"\n=== ARM REVERTED_BASELINE (composite Storage+HID) ===\nqvm-usb list:\n{u3}journal:\n{j3}\n")
    finally:
        restore_files(targets, bdir)
        restart_daemon()
        (LOG_DIR / "verify-finding-04.log").write_text("".join(log))


def verify_finding_05_sdw_updater():
    log = []
    targets = [
        "/usr/lib/python3.13/site-packages/sdw_updater/Updater.py",
        "/usr/lib/python3.13/site-packages/sdw_updater/UpdaterApp.py",
    ]
    bdir = Path("/root/exp-u37/bak-f05")
    backup_files(targets, bdir)

    py_probe = "\n".join([
        "import io, unittest.mock as mock",
        "from sdw_updater import Updater, UpdaterApp",
        "base = {'sd-inbox-debian-13': Updater.UpdateStatus.UPDATES_IN_PROGRESS}",
        "for name, sample in (",
        "    ('inf', 'sd-inbox-debian-13 updating 10\\nsd-inbox-debian-13 updating inf\\n'),",
        "    ('nan', 'sd-inbox-debian-13 updating 10\\nsd-inbox-debian-13 updating nan\\n'),",
        "    ('unknown_vm', 'other-vm done success\\n'),",
        "    ('normal', 'sd-inbox-debian-13 updating 0\\nsd-inbox-debian-13 updating 50\\nsd-inbox-debian-13 done success\\n'),",
        "):",
        "    r = dict(base)",
        "    try:",
        "        Updater._qubes_updater_parse_progress(io.StringIO(sample), r, ['sd-inbox-debian-13'])",
        "        print(f'PARSE_{name}=OK result={r}')",
        "    except Exception as e:",
        "        print(f'PARSE_{name}=CRASH {type(e).__name__}: {e}')",
        "for name, ret in (('nonutf8', b'\\xff\\xfe\\n'), ('full', b'full\\n')):",
        "    with mock.patch('subprocess.check_output', return_value=ret):",
        "        with mock.patch('sdw_util.Util.get_qubes_version', return_value='4.3'):",
        "            try:",
        "                v = UpdaterApp._is_netcheck_successful()",
        "                print(f'NETCHECK_{name}=OK val={v}')",
        "            except Exception as e:",
        "                print(f'NETCHECK_{name}=CRASH {type(e).__name__}: {e}')",
    ])

    def run_arm(label):
        rc, out, err = run(["python3", "-c", py_probe], timeout=60)
        log.append(f"\n=== ARM {label} (rc={rc}) ===\n{out}{err}\n")

    try:
        run_arm("BEFORE_BASELINE")

        pu = Path(targets[0])
        ut = pu.read_text()
        ut = ut.replace("import json\nimport os\n", "import json\nimport math\nimport os\n", 1)
        old_u = '''        if status == "updating":
            if update_progress.get(vm) is None:
                sdlog.info(f"Starting update on template: '{vm}'")
                update_progress[vm] = 0
            else:
                vm_progress = int(float(info))'''
        new_u = '''        if vm not in result:
            sdlog.warning("Ignoring progress line for unexpected VM")
            continue

        if status == "updating":
            if update_progress.get(vm) is None:
                sdlog.info(f"Starting update on template: '{vm}'")
                update_progress[vm] = 0
            else:
                try:
                    raw_progress = float(info)
                except ValueError:
                    sdlog.warning("Invalid progress value in Qubes updater output")
                    continue
                if not math.isfinite(raw_progress):
                    sdlog.warning("Non-finite progress value in Qubes updater output")
                    continue
                vm_progress = max(0, min(100, int(raw_progress)))'''
        assert old_u in ut
        pu.write_text(ut.replace(old_u, new_u, 1))

        pa = Path(targets[1])
        at = pa.read_text()
        old_a = '''        result = subprocess.check_output(["qvm-run", "-p", "sys-net", command])
        return result.decode("utf-8").strip() == "full"
    except subprocess.CalledProcessError as e:
        logger.error(
            "{} (connectivity check) failed; state reported as {}".format(
                command.decode("utf-8"), e.output
            )
        )'''
        new_a = '''        result = subprocess.check_output(["qvm-run", "-p", "sys-net", command], timeout=30)
        return result[:64].decode("utf-8", errors="replace").strip() == "full"
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
        logger.error(
            "{} (connectivity check) failed; state reported as {}".format(
                command.decode("utf-8"), getattr(e, "output", b"")
            )
        )'''
        assert old_a in at
        pa.write_text(at.replace(old_a, new_a, 1))

        run_arm("AFTER_PATCHED")

        restore_files(targets, bdir)
        run_arm("REVERTED_BASELINE")
    finally:
        restore_files(targets, bdir)
        (LOG_DIR / "verify-finding-05.log").write_text("".join(log))


def verify_finding_06_client_key_pins():
    log = []
    # Extract the migration SQL from patches/06-securedrop-client-pin-source-keys-and-items.patch
    p06 = PATCH_DIR / "06-securedrop-client-pin-source-keys-and-items.patch"
    mig_lines = []
    in_mig = False
    for line in p06.read_text().splitlines():
        if line.startswith("+++ b/app/src/main/database/migrations/20261214000000_pin_source_keys_and_items.sql"):
            in_mig = True
            continue
        if in_mig and line.startswith("diff --git "):
            break
        if in_mig and line.startswith("+") and not line.startswith("+++"):
            mig_lines.append(line[1:])
    mig_sql = "\n".join(mig_lines) + "\n"
    assert "CREATE TABLE source_key_pins" in mig_sql

    probe_py = r'''
import json, os, shutil, sqlite3, subprocess, sys, tempfile
from pathlib import Path

mig_sql = sys.stdin.read()
# Locate shipped securedrop-client migrations & dbmate inside sd-app
res_candidates = [
    Path("/usr/lib/securedrop-app/resources"),
    Path("/usr/lib/securedrop-client/resources"),
    Path("/opt/SecureDrop/resources"),
]
res_dir = None
for c in res_candidates:
    if (c / "migrations").is_dir() and (c / "bin" / "dbmate").is_file():
        res_dir = c
        break
if res_dir is None:
    # Fallback search
    for p in Path("/").glob("**/securedrop*/resources/bin/dbmate"):
        res_dir = p.parent.parent
        break
print("SHIPPED_RESOURCES_DIR=", res_dir)
assert res_dir is not None, "Could not locate shipped securedrop-client resources"
dbmate = str(res_dir / "bin" / "dbmate")
shipped_migs = res_dir / "migrations"
print("SHIPPED_MIGRATIONS=", sorted(p.name for p in shipped_migs.glob("*.sql")))

def make_src(uid, pub, fpr, desig="alpha bravo"):
    return json.dumps({
        "uuid": uid, "journalist_designation": desig, "is_starred": False,
        "is_seen": False, "has_attachment": False, "last_updated": "2026-12-14T00:00:00Z",
        "public_key": pub, "fingerprint": fpr,
    })

def make_item(uid, src, kind="message"):
    return json.dumps({
        "uuid": uid, "source": src, "kind": kind, "size": 42,
        "is_read": False, "interaction_count": 1, "seen_by": [],
    })

def run_arm(label, with_patch):
    with tempfile.TemporaryDirectory(prefix="u37f06_") as td:
        td = Path(td)
        migs = td / "migrations"
        shutil.copytree(shipped_migs, migs)
        if with_patch:
            (migs / "20261214000000_pin_source_keys_and_items.sql").write_text(mig_sql)
        db_path = td / "test.sqlite"
        r = subprocess.run(
            [dbmate, "--url", f"sqlite:{db_path}", "--migrations-dir", str(migs), "--schema-file", "/dev/null", "up"],
            capture_output=True, text=True, check=True,
        )
        conn = sqlite3.connect(str(db_path))
        s1 = "11111111-1111-4111-8111-111111111111"
        s2 = "33333333-3333-4333-8333-333333333333"
        i1 = "22222222-2222-4222-8222-222222222222"
        upsert_s = "INSERT INTO sources (uuid, data, version) VALUES (?, ?, ?) ON CONFLICT(uuid) DO UPDATE SET data=excluded.data, version=excluded.version"
        upsert_i = "INSERT INTO items (uuid, data, version) VALUES (?, ?, ?) ON CONFLICT(uuid) DO UPDATE SET data=excluded.data, version=excluded.version"
        conn.execute(upsert_s, (s1, make_src(s1, "GENUINE_PUBKEY_A", "FPR_A"), "v1"))
        conn.execute(upsert_i, (i1, make_item(i1, s1, "message"), "iv1"))
        conn.commit()

        # 1. Direct update
        try:
            conn.execute(upsert_s, (s1, make_src(s1, "ATTACKER_PUBKEY_B", "FPR_B"), "v2"))
            direct = "ALLOWED"
        except sqlite3.IntegrityError as e:
            direct = f"BLOCKED: {e}"

        # 2. Delete-then-reinsert source key swap (reconcileIndex / null batch)
        conn.execute("DELETE FROM sources WHERE uuid = ?", (s1,))
        try:
            conn.execute(upsert_s, (s1, make_src(s1, "ATTACKER_PUBKEY_B", "FPR_B"), "v3"))
            stored = json.loads(conn.execute("SELECT data FROM sources WHERE uuid = ?", (s1,)).fetchone()[0])
            reinsert = f"BYPASSED: public_key={stored['public_key']} fingerprint={stored['fingerprint']}"
        except sqlite3.IntegrityError as e:
            reinsert = f"BLOCKED: {e}"

        # 3. Delete-then-reinsert item source/kind swap
        conn.execute("DELETE FROM items WHERE uuid = ?", (i1,))
        try:
            conn.execute(upsert_i, (i1, make_item(i1, s2, "file"), "iv2"))
            ir = conn.execute("SELECT source_uuid, kind FROM items WHERE uuid = ?", (i1,)).fetchone()
            item_swap = f"BYPASSED: source={ir[0]} kind={ir[1]}"
        except sqlite3.IntegrityError as e:
            item_swap = f"BLOCKED: {e}"

        # 4. Must-keep-working checks
        conn.execute("DELETE FROM sources WHERE uuid = ?", (s1,))
        conn.execute(upsert_s, (s1, make_src(s1, "GENUINE_PUBKEY_A", "FPR_A", "updated desig"), "v4"))
        conn.execute(upsert_s, (s1, make_src(s1, "GENUINE_PUBKEY_A", "FPR_A", "meta update 2"), "v5"))
        conn.execute("DELETE FROM sources WHERE uuid = ?", (s1,))
        deleted_ok = conn.execute("SELECT COUNT(*) FROM sources WHERE uuid = ?", (s1,)).fetchone()[0] == 0
        conn.execute(upsert_s, (s2, make_src(s2, "GENUINE_PUBKEY_C", "FPR_C"), "v1"))
        conn.commit()
        conn.close()
        print(f"=== ARM {label} ===")
        print(f"  direct_update={direct}")
        print(f"  delete_reinsert_source_key={reinsert}")
        print(f"  delete_reinsert_item_identity={item_swap}")
        print(f"  must_keep_working: reinsert_same_key=OK meta_update=OK delete={deleted_ok} new_source=OK")

run_arm("BEFORE_BASELINE", False)
run_arm("AFTER_PATCHED", True)
run_arm("REVERTED_BASELINE", False)
'''
    run(["qvm-start", "--skip-if-running", "sd-app"], timeout=1800)
    rc, out, err = qvm_run(
        "sd-app",
        f"python3 -c {shlex.quote(probe_py)}",
        input_bytes=mig_sql.encode(),
        timeout=600,
    )
    log.append(f"sd-app shipped securedrop-client dbmate verification (rc={rc}):\n{out}\nSTDERR:\n{err}\n")
    (LOG_DIR / "verify-finding-06.log").write_text("".join(log))


def main():
    which = sys.argv[1:] or ["f01", "f02", "f03", "f04", "f05", "f06"]
    for w in which:
        print(f"=== VERIFY {w} ===", flush=True)
        if w == "f01":
            verify_finding_01_dispvm_policy()
        elif w == "f02":
            verify_finding_02_salt_secrets()
        elif w == "f03":
            verify_finding_03_sdgpg_log()
        elif w == "f04":
            verify_finding_04_usb_composite()
        elif w == "f05":
            verify_finding_05_sdw_updater()
        elif w == "f06":
            verify_finding_06_client_key_pins()


if __name__ == "__main__":
    main()
