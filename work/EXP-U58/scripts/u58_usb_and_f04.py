#!/usr/bin/python3
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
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


def restart_usb_daemon():
    run([
        "su", "-", "user", "-c",
        "XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus systemctl --user restart securedrop-usb-attach",
    ], check=True, timeout=60)
    time.sleep(3)


def detach_all_sd_devices_usb():
    _, out, _ = run(["qvm-usb", "list"], timeout=30)
    for line in out.splitlines():
        if "sd-devices" in line:
            devid = line.split()[0]
            run(["qvm-usb", "detach", "sd-devices", devid], timeout=30)


def unplug_gadget():
    detach_all_sd_devices_usb()
    cleanup = r"""
set +e
for G in /sys/kernel/config/usb_gadget/u58_*; do
  [ -d "$G" ] || continue
  echo "" > "$G/UDC" 2>/dev/null
  sleep 1
  rm -f "$G"/configs/c.1/mass_storage.0 "$G"/configs/c.1/hid.0 2>/dev/null
  rmdir "$G"/configs/c.1/strings/0x409 "$G"/configs/c.1 2>/dev/null
  rmdir "$G"/functions/mass_storage.0 "$G"/functions/hid.0 2>/dev/null
  rmdir "$G"/strings/0x409 "$G" 2>/dev/null
done
sleep 1
"""
    qvm_run("sys-usb", cleanup, user="root", timeout=60)
    for _ in range(15):
        _, out, _ = run(["qvm-usb", "list"], timeout=20)
        if "sys-usb:2-" not in out:
            break
        time.sleep(1)


def plug_gadget(img_path: str, product: str, with_hid: bool = False, serial: str = "U58TEST001"):
    unplug_gadget()
    lines = [
        "#!/bin/bash",
        "set -euo pipefail",
        "modprobe dummy_hcd",
        "modprobe libcomposite",
        "mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config",
        "G=/sys/kernel/config/usb_gadget/u58_dev",
        "mkdir -p $G/strings/0x409 $G/configs/c.1/strings/0x409 $G/functions/mass_storage.0",
        "echo 0x1d6b > $G/idVendor",
        "echo 0x0104 > $G/idProduct",
        f"echo '{serial}' > $G/strings/0x409/serialnumber",
        "echo 'U58TestVendor' > $G/strings/0x409/manufacturer",
        f"echo '{product}' > $G/strings/0x409/product",
        "echo 'cfg1' > $G/configs/c.1/strings/0x409/configuration",
        "echo 1 > $G/functions/mass_storage.0/lun.0/removable",
        f"echo '{img_path}' > $G/functions/mass_storage.0/lun.0/file",
        "ln -s $G/functions/mass_storage.0 $G/configs/c.1/",
    ]
    if with_hid:
        lines += [
            "mkdir -p $G/functions/hid.0",
            "echo 1 > $G/functions/hid.0/protocol",
            "echo 1 > $G/functions/hid.0/subclass",
            "echo 8 > $G/functions/hid.0/report_length",
            "printf '\\x05\\x01\\x09\\x06\\xa1\\x01\\x05\\x07\\x19\\xe0\\x29\\xe7\\x15\\x00\\x25\\x01\\x75\\x01\\x95\\x08\\x81\\x02\\x95\\x01\\x75\\x08\\x81\\x03\\x95\\x06\\x75\\x08\\x15\\x00\\x25\\x65\\x05\\x07\\x19\\x00\\x29\\x65\\x81\\x00\\xc0' > $G/functions/hid.0/report_desc",
            "ln -s $G/functions/hid.0 $G/configs/c.1/",
        ]
    lines += [
        "UDC=$(ls /sys/class/udc | head -n 1)",
        'echo "$UDC" > $G/UDC',
        "sleep 2",
        "lsusb || true",
    ]
    rc, out, err = qvm_run("sys-usb", "bash -s", user="root", input_bytes=("\n".join(lines) + "\n").encode(), timeout=90)
    qusb = ""
    for _ in range(20):
        _, qusb, _ = run(["qvm-usb", "list"], timeout=20)
        if "sys-usb:2-" in qusb:
            break
        time.sleep(1)
    time.sleep(5)
    _, qusb2, _ = run(["qvm-usb", "list"], timeout=20)
    return rc, out + err, qusb2


def send_sd_export_from_sd_app(archive_name: str, metadata: dict, file_map: dict | None = None):
    py = "\n".join([
        "import json, os, shutil, subprocess, sys, tarfile, tempfile",
        "from pathlib import Path",
        "spec = json.loads(sys.stdin.read())",
        'td = tempfile.mkdtemp(prefix="u58exp_")',
        "try:",
        "    os.chmod(td, 0o700)",
        '    meta = os.path.join(td, "metadata.json")',
        '    Path(meta).write_text(json.dumps(spec["metadata"]))',
        '    arc = os.path.join(td, spec["archive_name"])',
        '    with tarfile.open(arc, "w:gz") as tf:',
        '        tf.add(meta, arcname="metadata.json")',
        '        if spec.get("files"):',
        '            ed = os.path.join(td, "export_data")',
        "            os.makedirs(ed, exist_ok=True)",
        '            for rel, content in spec["files"].items():',
        "                fp = Path(ed) / rel",
        "                fp.parent.mkdir(parents=True, exist_ok=True)",
        "                fp.write_text(content)",
        '                tf.add(str(fp), arcname="export_data/" + rel)',
        "    p = subprocess.run(",
        '        ["/usr/bin/qrexec-client-vm", "--", "sd-devices", "qubes.OpenInVM", "/usr/lib/qubes/qopen-in-vm", "--view-only", "--", arc],',
        "        capture_output=True, text=True, timeout=180",
        "    )",
        '    print("QREXEC_RC=" + str(p.returncode))',
        '    print("STDOUT=" + repr(p.stdout))',
        '    print("STDERR=" + repr(p.stderr))',
        "finally:",
        "    shutil.rmtree(td, ignore_errors=True)",
    ]) + "\n"
    qvm_run("sd-app", "cat > /tmp/u58_send_export.py", input_bytes=py.encode(), timeout=30)
    spec = {"archive_name": archive_name, "metadata": metadata, "files": file_map or {}}
    return qvm_run("sd-app", "python3 /tmp/u58_send_export.py", input_bytes=json.dumps(spec).encode(), timeout=240)


def wait_sd_devices_block(dev="/dev/sda1", max_sec=20):
    for _ in range(max_sec):
        rc, out, _ = qvm_run("sd-devices", f"[ -b {dev} ] && echo READY || echo WAIT", timeout=20)
        if "READY" in out:
            time.sleep(1)
            return True
        time.sleep(1)
    return False


def create_disk_images_in_sys_usb():
    dom0_script = r"""
set -euo pipefail
IMGDIR=/root/exp-u58/u58_imgs
rm -rf "$IMGDIR"
mkdir -p "$IMGDIR" /tmp/u58mnt

make_part_disk() {
  local img="$1" size_mb="$2"
  dd if=/dev/zero of="$img" bs=1M count="$size_mb" status=none
  sfdisk "$img" >/dev/null <<'SFEOF'
label: dos
start=2048, type=83
SFEOF
}

make_part_disk "$IMGDIR/plain_ext4.img" 24
LOOP=$(losetup --find --show --partscan "$IMGDIR/plain_ext4.img")
mkfs.ext4 -q -L PLAINUSB "${LOOP}p1"
losetup -d "$LOOP"

make_part_disk "$IMGDIR/luks_ext4.img" 32
LOOP=$(losetup --find --show --partscan "$IMGDIR/luks_ext4.img")
printf '%s' 'u58-luks-passphrase' | cryptsetup luksFormat --type luks2 --batch-mode --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "${LOOP}p1" -
printf '%s' 'u58-luks-passphrase' | cryptsetup open "${LOOP}p1" u58_luks_ext4 -
mkfs.ext4 -q -L SDEXPORT /dev/mapper/u58_luks_ext4
mount /dev/mapper/u58_luks_ext4 /tmp/u58mnt
chmod 777 /tmp/u58mnt
umount /tmp/u58mnt
cryptsetup close u58_luks_ext4
losetup -d "$LOOP"

if [ -f /root/exp-u58/luks_vfat.img ]; then
  cp /root/exp-u58/luks_vfat.img "$IMGDIR/luks_vfat.img"
elif command -v mkfs.vfat >/dev/null 2>&1; then
  make_part_disk "$IMGDIR/luks_vfat.img" 32
  LOOP=$(losetup --find --show --partscan "$IMGDIR/luks_vfat.img")
  printf '%s' 'u58-vfat-passphrase' | cryptsetup luksFormat --type luks2 --batch-mode --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "${LOOP}p1" -
  printf '%s' 'u58-vfat-passphrase' | cryptsetup open "${LOOP}p1" u58_luks_vfat -
  mkfs.vfat -n SDVFAT /dev/mapper/u58_luks_vfat >/dev/null
  cryptsetup close u58_luks_vfat
  losetup -d "$LOOP"
fi

make_part_disk "$IMGDIR/luks_label_dot.img" 32
LOOP=$(losetup --find --show --partscan "$IMGDIR/luks_label_dot.img")
printf '%s' 'u58-dot-passphrase' | cryptsetup luksFormat --type luks2 --batch-mode --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "${LOOP}p1" -
printf '%s' 'u58-dot-passphrase' | cryptsetup open "${LOOP}p1" u58_luks_dot -
mkfs.ext4 -q -L "USB at ." /dev/mapper/u58_luks_dot
mount /dev/mapper/u58_luks_dot /tmp/u58mnt
chmod 777 /tmp/u58mnt
umount /tmp/u58mnt
cryptsetup close u58_luks_dot
losetup -d "$LOOP"

make_part_disk "$IMGDIR/luks_label_home.img" 32
LOOP=$(losetup --find --show --partscan "$IMGDIR/luks_label_home.img")
printf '%s' 'u58-home-passphrase' | cryptsetup luksFormat --type luks2 --batch-mode --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "${LOOP}p1" -
printf '%s' 'u58-home-passphrase' | cryptsetup open "${LOOP}p1" u58_luks_home -
mkfs.ext4 -q -L "Work at Home" /dev/mapper/u58_luks_home
mount /dev/mapper/u58_luks_home /tmp/u58mnt
chmod 777 /tmp/u58mnt
umount /tmp/u58mnt
cryptsetup close u58_luks_home
losetup -d "$LOOP"

dd if=/dev/zero of="$IMGDIR/f04_backing.img" bs=1M count=16 status=none
[ -f /root/exp-u58/tcrypt.img ] && cp /root/exp-u58/tcrypt.img "$IMGDIR/tcrypt.img"
rmdir /tmp/u58mnt 2>/dev/null || true

tar -C "$IMGDIR" -cf - . | qvm-run --pass-io -u root sys-usb "rm -rf /tmp/u58_imgs && mkdir -p /tmp/u58_imgs && tar -xf - -C /tmp/u58_imgs && ls -lh /tmp/u58_imgs/"
"""
    return run(["bash", "-s"], input_bytes=dom0_script.encode(), timeout=300)


def inspect_encrypted_contents(img_path: str, passphrase: str, tcrypt: bool = False):
    open_flag = "--type tcrypt" if tcrypt else ""
    dom0_script = f"""
set -euo pipefail
TMPIMG=/tmp/u58_chk.img
rm -f "$TMPIMG"
qvm-run --pass-io -u root sys-usb "cat {img_path}" > "$TMPIMG"
LOOP=$(losetup --find --show --partscan "$TMPIMG")
trap 'umount /mnt/u58chk 2>/dev/null || true; cryptsetup close u58_chk 2>/dev/null || true; losetup -d "$LOOP" 2>/dev/null || true; rm -f "$TMPIMG"' EXIT
printf '%s' '{passphrase}' | cryptsetup open {open_flag} "${{LOOP}}p1" u58_chk -
mkdir -p /mnt/u58chk
mount -o ro /dev/mapper/u58_chk /mnt/u58chk
find /mnt/u58chk -maxdepth 5 -ls
find /mnt/u58chk -type f -exec sha256sum {{}} + 2>/dev/null || true
"""
    return run(["bash", "-s"], input_bytes=dom0_script.encode(), timeout=180)


def inspect_luks_contents(img_path: str, passphrase: str):
    return inspect_encrypted_contents(img_path, passphrase, tcrypt=False)


def run_item2_usb_export():
    buf = [header("ITEM 2: REAL FILE EXPORT TO EMULATED USB THROUGH SD-DEVICES (SECUREDOP-EXPORT)")]
    for vm in ("sys-usb", "sd-log", "sd-app", "sd-devices"):
        run(["qvm-start", "--skip-if-running", vm], timeout=600)
    restart_usb_daemon()

    _, vpkg, _ = qvm_run(
        "sd-devices",
        "uname -r; dpkg-query -W -f='${Package}=${Version}\\n' 'securedrop*' 'linux-image-*' 'udisks2' 'cryptsetup*' 'qubes-core-agent*' 2>/dev/null | sort",
        timeout=60,
    )
    with open(LOG_DIR / "00-versions.log", "a") as vf:
        vf.write("\n--- sd-viewer-debian-13 packages (from running sd-devices) ---\n" + vpkg + "\n")

    rc_i, out_i, err_i = create_disk_images_in_sys_usb()
    buf.append(f"\n--- Disk image creation in sys-usb (rc={rc_i}) ---\n{out_i}{err_i}\n")
    assert rc_i == 0, f"Image creation failed: {err_i}"

    payload_text = "U58_REAL_SUBMISSION_EXPORT_PAYLOAD_VERIFIED_20261215\n"
    expected_sha = hashlib.sha256(payload_text.encode()).hexdigest()
    buf.append(f"Expected payload SHA-256: {expected_sha}\n")

    try:
        buf.append("\n=== 2a. Unencrypted ext4 USB (must be rejected) ===\n")
        rc_p, out_p, qusb = plug_gadget("/tmp/u58_imgs/plain_ext4.img", "U58-Plain-Ext4", with_hid=False)
        wait_sd_devices_block("/dev/sda1")
        buf.append(f"plug rc={rc_p}\n{out_p}qvm-usb list:\n{qusb}\n")
        _, sd_ls, _ = qvm_run("sd-devices", "udisksctl status; lsblk -o NAME,RO,TYPE,MOUNTPOINT,FSTYPE", timeout=60)
        buf.append(f"sd-devices view:\n{sd_ls}\n")
        _, exp_out, exp_err = send_sd_export_from_sd_app("usb-test.sd-export", {"device": "usb-test"})
        buf.append(f"sd-app -> sd-devices usb-test:\n{exp_out}{exp_err}\n")
        unplug_gadget()

        buf.append("\n=== 2b. LUKS2 + ext4 USB (normal label SDEXPORT) ===\n")
        rc_p, out_p, qusb = plug_gadget("/tmp/u58_imgs/luks_ext4.img", "U58-LUKS2-Ext4", with_hid=False)
        wait_sd_devices_block("/dev/sda1")
        buf.append(f"plug rc={rc_p}\nqvm-usb list:\n{qusb}\n")
        _, sd_ls, _ = qvm_run("sd-devices", "udisksctl status; lsblk -o NAME,RO,TYPE,MOUNTPOINT,FSTYPE", timeout=60)
        buf.append(f"sd-devices view:\n{sd_ls}\n")
        _, out_t, err_t = send_sd_export_from_sd_app("usb-test.sd-export", {"device": "usb-test"})
        buf.append(f"1) usb-test:\n{out_t}{err_t}\n")
        _, out_bad, err_bad = send_sd_export_from_sd_app(
            "archive.sd-export",
            {"device": "disk", "encryption_key": "wrong-passphrase"},
            {"incapable elimination/item1-report.txt": payload_text},
        )
        buf.append(f"2) export wrong passphrase:<redacted>")
        _, out_ok, err_ok = send_sd_export_from_sd_app(
            "archive.sd-export",
            {"device": "disk", "encryption_key": "u58-luks-passphrase"},
            {"incapable elimination/item1-report.txt": payload_text},
        )
        buf.append(f"3) export correct passphrase:<redacted>")
        _, sd_after, _ = qvm_run("sd-devices", "lsblk -o NAME,RO,TYPE,MOUNTPOINT,FSTYPE; ls -la /home/user/", timeout=60)
        buf.append(f"sd-devices after export (must be unmounted & locked):\n{sd_after}\n")
        unplug_gadget()
        _, chk_out, chk_err = inspect_luks_contents("/tmp/u58_imgs/luks_ext4.img", "u58-luks-passphrase")
        buf.append(f"LUKS2 ext4 disk contents verified in dom0:\n{chk_out}{chk_err}\n")

        buf.append("\n=== 2c. LUKS2 + FAT32 (vfat) USB (normal label SDVFAT) ===\n")
        rc_p, out_p, qusb = plug_gadget("/tmp/u58_imgs/luks_vfat.img", "U58-LUKS2-VFAT", with_hid=False)
        wait_sd_devices_block("/dev/sda1")
        buf.append(f"plug rc={rc_p}\nqvm-usb list:\n{qusb}\n")
        _, out_vf, err_vf = send_sd_export_from_sd_app(
            "archive.sd-export",
            {"device": "disk", "encryption_key": "u58-vfat-passphrase"},
            {"incapable elimination/item2-vfat.txt": payload_text},
        )
        buf.append(f"export to LUKS2+vfat:\n{out_vf}{err_vf}\n")
        _, explog_vf, _ = qvm_run("sd-devices", "tail -n 30 /home/user/.securedrop_export/logs/export.log 2>&1 || true", timeout=60)
        buf.append(f"sd-devices export.log tail:\n{explog_vf}\n")
        unplug_gadget()
        _, chk_vf, chk_vfe = inspect_luks_contents("/tmp/u58_imgs/luks_vfat.img", "u58-vfat-passphrase")
        buf.append(f"LUKS2 vfat disk contents verified in dom0:\n{chk_vf}{chk_vfe}\n")

        tc_local = Path("/root/exp-u58/tcrypt.img")
        if tc_local.exists():
            buf.append("\n=== 2d. TCRYPT / VeraCrypt USB (locked then unlocked) ===\n")
            rc_p, out_p, qusb = plug_gadget("/tmp/u58_imgs/tcrypt.img", "U58-TCRYPT", with_hid=False)
            wait_sd_devices_block("/dev/sda1")
            buf.append(f"plug rc={rc_p}\nqvm-usb list:\n{qusb}\n")
            _, out_tl, err_tl = send_sd_export_from_sd_app("usb-test.sd-export", {"device": "usb-test"})
            buf.append(f"1) locked TCRYPT usb-test (expected INVALID_DEVICE_DETECTED):\n{out_tl}{err_tl}\n")
            unlock_tc_py = "\n".join([
                "import pexpect, subprocess",
                'c = pexpect.spawn("udisksctl", ["unlock", "--block-device", "/dev/sda1"], timeout=30)',
                'idx = c.expect(["Passphrase:", pexpect.EOF, pexpect.TIMEOUT])',
                'print("EXPECT_PASS_IDX=", idx)',
                "if idx == 0:",
                '    c.sendline("u58-tcrypt-passphrase")',
                '    c.expect([pexpect.EOF, pexpect.TIMEOUT])',
                'print("OUT=", c.before.decode("utf-8", "replace"))',
            ]) + "\n"
            qvm_run("sd-devices", "cat > /tmp/u58_unlock_tc.py", input_bytes=unlock_tc_py.encode(), timeout=30)
            rc_u, out_u, err_u = qvm_run(
                "sd-devices",
                "/opt/venvs/securedrop-export/bin/python3 /tmp/u58_unlock_tc.py; "
                "udisksctl info --block-device /dev/sda1 | grep -E 'IdType|IdUsage|PreferredDevice' || true; "
                "lsblk -o NAME,RO,TYPE,MOUNTPOINT,FSTYPE",
                timeout=90,
            )
            buf.append(f"2) unlock TCRYPT in sd-devices via udisksctl (rc={rc_u}):\n{out_u}{err_u}\n")
            _, out_tu, err_tu = send_sd_export_from_sd_app("usb-test.sd-export", {"device": "usb-test"})
            buf.append(f"3) unlocked TCRYPT usb-test:\n{out_tu}{err_tu}\n")
            _, out_te, err_te = send_sd_export_from_sd_app(
                "archive.sd-export",
                {"device": "disk"},
                {"incapable elimination/item3-tcrypt.txt": payload_text},
            )
            buf.append(f"4) export to unlocked TCRYPT:\n{out_te}{err_te}\n")
            _, sd_ta, _ = qvm_run("sd-devices", "lsblk -o NAME,RO,TYPE,MOUNTPOINT,FSTYPE; tail -n 25 /home/user/.securedrop_export/logs/export.log", timeout=60)
            buf.append(f"sd-devices after TCRYPT export:\n{sd_ta}\n")
            unplug_gadget()
            rc_tc, out_tc, err_tc = inspect_encrypted_contents("/tmp/u58_imgs/tcrypt.img", "u58-tcrypt-passphrase", tcrypt=True)
            buf.append(f"TCRYPT disk contents verified in dom0 (rc={rc_tc}):\n{out_tc}{err_tc}\n")

        buf.append("\n=== 2e. Hostile USB filesystem label 'USB at .' (LUKS2 + ext4) - 3-ARM LIVE TEST ===\n")
        _, cli_path_out, _ = qvm_run(
            "sd-devices",
            "python3 -c 'import glob; print(glob.glob(\"/opt/venvs/securedrop-export/lib/python*/site-packages/securedrop_export/disk/cli.py\")[0])'",
            user="root",
            timeout=30,
        )
        cli_path = cli_path_out.strip()
        buf.append(f"sd-devices installed cli.py: {cli_path}\n")

        def run_dot_arm(arm_name: str):
            qvm_run("sd-devices", "rm -rf /home/user/sd-export-*", timeout=30)
            rc_p, _, qusb = plug_gadget("/tmp/u58_imgs/luks_label_dot.img", f"U58-Dot-{arm_name}", with_hid=False)
            wait_sd_devices_block("/dev/sda1")
            _, out_dot, err_dot = send_sd_export_from_sd_app(
                "archive.sd-export",
                {"device": "disk", "encryption_key": "u58-dot-passphrase"},
                {"incapable elimination/secret-dot-export.txt": payload_text},
            )
            _, sd_leak, _ = qvm_run(
                "sd-devices",
                "echo '--- /home/user/sd-export-* ---'; find /home/user -maxdepth 4 \\( -name '*sd-export*' -o -name '*secret-dot*' \\) 2>/dev/null | xargs -r ls -la; "
                "echo '--- export.log tail ---'; tail -n 20 /home/user/.securedrop_export/logs/export.log 2>&1 || true",
                timeout=60,
            )
            unplug_gadget()
            _, chk_dot, chk_dote = inspect_luks_contents("/tmp/u58_imgs/luks_label_dot.img", "u58-dot-passphrase")
            buf.append(
                f"\n--- 2e ARM {arm_name} (plug rc={rc_p}) ---\nqvm-usb:\n{qusb}"
                f"export result:\n{out_dot}{err_dot}"
                f"sd-devices local disk:\n{sd_leak}"
                f"LUKS disk contents:\n{chk_dot}{chk_dote}\n"
            )

        run_dot_arm("STOCK_BEFORE")
        if cli_path:
            qvm_run("sd-devices", f"cp -a {cli_path} /tmp/cli.py.bak", user="root", timeout=30)
            try:
                patch_py = (
                    f"p = open({cli_path!r}).read(); "
                    'assert \'"Mounted .* at (.*)"\' in p; '
                    'p = p.replace(\'"Mounted .* at (.*)"\', \'"Mounted /dev/\\\\S+ at (/[^\\\\r\\\\n]+)[\\\\r\\\\n]"\', 1); '
                    f"open({cli_path!r}, 'w').write(p); print('PATCHED_CLI_OK')"
                )
                _, po, pe = qvm_run("sd-devices", f"python3 -c {json.dumps(patch_py)}", user="root", timeout=30)
                buf.append(f"Applied mount-regex fix in sd-devices: {po}{pe}\n")
                run_dot_arm("PATCHED")
            finally:
                qvm_run("sd-devices", f"cp -a /tmp/cli.py.bak {cli_path} && rm -f /tmp/cli.py.bak", user="root", timeout=30)
            run_dot_arm("REVERTED")

        buf.append("\n=== 2f. Benign USB filesystem label 'Work at Home' (LUKS2 + ext4) ===\n")
        rc_p, out_p, qusb = plug_gadget("/tmp/u58_imgs/luks_label_home.img", "U58-LUKS2-WorkAtHome", with_hid=False)
        wait_sd_devices_block("/dev/sda1")
        buf.append(f"plug rc={rc_p}\nqvm-usb list:\n{qusb}\n")
        _, out_hm, err_hm = send_sd_export_from_sd_app(
            "archive.sd-export",
            {"device": "disk", "encryption_key": "u58-home-passphrase"},
            {"incapable elimination/secret-home-export.txt": payload_text},
        )
        buf.append(f"export to 'Work at Home' USB:\n{out_hm}{err_hm}\n")
        _, explog_hm, _ = qvm_run("sd-devices", "tail -n 25 /home/user/.securedrop_export/logs/export.log 2>&1 || true", timeout=60)
        buf.append(f"sd-devices export.log tail:\n{explog_hm}\n")
        unplug_gadget()
    finally:
        unplug_gadget()
        qvm_run("sd-devices", "rm -rf /home/user/sd-export-*", timeout=30)
        (LOG_DIR / "02-usb-export.log").write_text("".join(buf))
    print("DONE: 02-usb-export.log", flush=True)


def run_item5_f04_three_arms():
    buf = [header("ITEM 5: FINDING 04 COMPOSITE USB (MASS STORAGE + HID) FULL 3-ARM VERIFICATION")]
    for vm in ("sys-usb", "sd-devices"):
        run(["qvm-start", "--skip-if-running", vm], timeout=600)

    qvm_run("sys-usb", "mkdir -p /tmp/u58_imgs && [ -f /tmp/u58_imgs/f04_backing.img ] || dd if=/dev/zero of=/tmp/u58_imgs/f04_backing.img bs=1M count=16 status=none", user="root", timeout=60)

    target_bin = Path("/usr/bin/securedrop-usb-attach")
    bdir = Path("/root/exp-u58/bak-f04")
    bdir.mkdir(parents=True, exist_ok=True)
    bak_bin = bdir / "securedrop-usb-attach"
    shutil.copy2(target_bin, bak_bin)

    def run_usb_probe(arm_label: str, with_hid: bool, test_hid_event: bool = False):
        prod = "U58-Composite-Storage-HID" if with_hid else "U58-Plain-Storage-Only"
        rc_p, out_p, qusb = plug_gadget("/tmp/u58_imgs/f04_backing.img", prod, with_hid=with_hid, serial=f"U58F04{arm_label[:4]}")
        _, j_out, _ = run(["journalctl", "-t", "securedrop-usb-attach", "-n", "12", "--no-pager"], timeout=30)
        _, sd_out, sd_err = qvm_run(
            "sd-devices",
            "uname -r; passwd -S user 2>&1 || true; systemctl is-active getty@tty1 2>&1 || true; "
            "lsmod | grep -E 'hid|vhci|usb_storage' || true; "
            "lsusb 2>&1 || true; echo '--- devs ---'; ls -la /dev/sd* /dev/hidraw* /dev/input/by-id/* /dev/input/event* 2>&1 || true",
            user="root",
            timeout=60,
        )
        hid_test_out = ""
        if test_hid_event and with_hid and "sd-devices" in qusb:
            ev_py = "\n".join([
                "import glob, select, struct, time",
                "devs = sorted(glob.glob('/dev/input/event*'))",
                "print('EVENT_DEVS=', devs, flush=True)",
                "fds = [open(d, 'rb', buffering=0) for d in devs]",
                "end = time.time() + 10",
                "evs = []",
                "while time.time() < end:",
                "    r, _, _ = select.select(fds, [], [], 0.5)",
                "    for f in r:",
                "        data = f.read(24)",
                "        if data and len(data) == 24:",
                "            sec, usec, etype, code, val = struct.unpack('llHHi', data)",
                "            if etype == 1:",
                "                evs.append((f.name, code, val))",
                "print('KEY_EVENTS=', evs)",
            ]) + "\n"
            qvm_run("sd-devices", "cat > /tmp/u58_evread.py", user="root", input_bytes=ev_py.encode(), timeout=30)
            p_listen = subprocess.Popen(
                ["qvm-run", "--pass-io", "-u", "root", "sd-devices", "python3 /tmp/u58_evread.py"],
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            )
            time.sleep(2)
            qvm_run(
                "sys-usb",
                "python3 -c \"import time; "
                "f = open('/dev/hidg0', 'wb', buffering=0); "
                "f.write(b'\\x00\\x00\\x04\\x00\\x00\\x00\\x00\\x00'); time.sleep(0.08); "
                "f.write(b'\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00'); f.close(); print('HID_REPORT_SENT')\"",
                user="root",
                timeout=30,
            )
            ho, he = p_listen.communicate(timeout=30)
            _, tty_chk, _ = qvm_run(
                "sd-devices",
                "journalctl -u getty@tty1 -n 10 --no-pager 2>&1 || true; "
                "cat /proc/bus/input/devices | grep -A4 -E 'Name=|Handlers=' || true",
                user="root",
                timeout=30,
            )
            hid_test_out = f"HID keystroke probe ('a' keycode 30) on real grsec sd-devices:\n{ho}{he}\nInput devices & getty@tty1:\n{tty_chk}\n"
        unplug_gadget()
        buf.append(
            f"\n=== ARM {arm_label} (with_hid={with_hid}) ===\n"
            f"sys-usb plug rc={rc_p}\n{out_p}"
            f"dom0 qvm-usb list:\n{qusb}"
            f"sd-devices view:\n{sd_out}{sd_err}"
            f"{hid_test_out}"
            f"securedrop-usb-attach journal:\n{j_out}\n"
        )

    try:
        restart_usb_daemon()
        run_usb_probe("BEFORE_BASELINE", with_hid=True, test_hid_event=True)

        txt = target_bin.read_text()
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
        assert old in txt, "F04 patch anchor not found"
        target_bin.write_text(txt.replace(old, new, 1))
        restart_usb_daemon()

        run_usb_probe("AFTER_PATCHED_COMPOSITE", with_hid=True, test_hid_event=False)
        run_usb_probe("AFTER_PATCHED_MUST_KEEP_PLAIN_STORAGE", with_hid=False, test_hid_event=False)

        shutil.copy2(bak_bin, target_bin)
        restart_usb_daemon()
        run_usb_probe("REVERTED_BASELINE", with_hid=True, test_hid_event=False)
    finally:
        unplug_gadget()
        shutil.copy2(bak_bin, target_bin)
        restart_usb_daemon()
        rc_v, out_v, err_v = run(["rpm", "-V", "securedrop-workstation-dom0-config"])
        buf.append(f"\nrpm -V after restore: rc={rc_v}\n{out_v}{err_v}\n")
        (LOG_DIR / "05-finding-04-3arm.log").write_text("".join(buf))
    print("DONE: 05-finding-04-3arm.log", flush=True)


if __name__ == "__main__":
    for stage in sys.argv[1:]:
        if stage == "export":
            run_item2_usb_export()
        elif stage == "f04":
            run_item5_f04_three_arms()
        else:
            raise ValueError(stage)
