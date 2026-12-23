#!/usr/bin/env python3
import hashlib
import os
import shutil
import struct
import subprocess
import tempfile

SCRIPT_R44 = "<lanes>/qubeswave/trees/r44/qubes-linux-utils/udev/udev-block-add-change"
SCRIPT_R43 = "<lanes>/qubeswave/trees/r43/qubes-linux-utils/udev/udev-block-add-change"
LOCAL_TMP_ROOT = "<lanes>/QUBES-HARNESS-BATCH4/tmp"


def sha256(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def build_partitioned_isw_image(path: str, version_bytes: bytes) -> None:
    assert len(version_bytes) <= 48
    size = 2 * 1024 * 1024
    buf = bytearray(size)
    struct.pack_into(
        "<BBBBBBBBII", buf, 446, 0x00, 0, 2, 0, 0x83, 0, 2, 0, 2048, 1024
    )
    buf[510] = 0x55
    buf[511] = 0xAA
    off = size - 1024
    magic = b"Intel Raid ISM Cfg Sig. "
    buf[off : off + len(magic)] = magic
    buf[off + 0x18 : off + 0x18 + len(version_bytes)] = version_bytes
    with open(path, "wb") as f:
        f.write(buf)


def run_live_loop_case(
    label: str,
    tmp: str,
    shim_bin: str,
    marker_cmd_file: str,
    qdb_log_file: str,
    version_bytes: bytes,
) -> None:
    for fp in (marker_cmd_file, qdb_log_file):
        if os.path.exists(fp):
            os.unlink(fp)

    img = os.path.join(tmp, f"{label}.img")
    build_partitioned_isw_image(img, version_bytes)

    r_lo = subprocess.run(
        ["losetup", "--find", "--show", "--read-only", "--partscan", img],
        capture_output=True,
        text=True,
        check=True,
    )
    ldev = r_lo.stdout.strip()
    part_dev = f"{ldev}p1"
    try:
        subprocess.run(["udevadm", "settle", "--timeout=5"], check=True)
        parent_devpath = subprocess.check_output(
            ["udevadm", "info", "-q", "path", "-n", ldev], text=True
        ).strip()
        part_devpath = subprocess.check_output(
            ["udevadm", "info", "-q", "path", "-n", part_dev], text=True
        ).strip()
        raw_udev = subprocess.check_output(
            ["udevadm", "info", "-q", "all", "-x", "-p", parent_devpath]
        )
        id_fs_ver_lines = [
            ln for ln in raw_udev.splitlines() if ln.startswith(b"E: ID_FS_VERSION=")
        ]
        env = {
            "PATH": f"{shim_bin}:/usr/sbin:/usr/bin:/sbin:/bin",
            "DEVPATH": part_devpath,
            "DEVNAME": part_dev,
            "ACTION": "add",
            "ID_MODEL": "TestDisk",
            "ID_FS_LABEL": "TestPart",
        }
        r_run = subprocess.run(
            ["/bin/bash", SCRIPT_R44],
            env=env,
            capture_output=True,
            text=True,
            timeout=10,
        )
        cmd_hit = (
            open(marker_cmd_file).read().strip()
            if os.path.exists(marker_cmd_file)
            else None
        )
        qdb_lines = (
            open(qdb_log_file).read().strip().splitlines()
            if os.path.exists(qdb_log_file)
            else []
        )
        injected_seen = [ln for ln in qdb_lines if "INJECTED_VAR=tab_ok" in ln]
        print(
            f"[{label}] udev_E_line={id_fs_ver_lines[0]!r} rc={r_run.returncode} "
            f"cmd_hit={cmd_hit!r} injected_env_in_child={bool(injected_seen)} qdb_writes={len(qdb_lines)}"
        )
    finally:
        subprocess.run(["losetup", "-d", ldev], check=False)
        subprocess.run(["udevadm", "settle", "--timeout=5"], check=False)


def main() -> None:
    h44, h43 = sha256(SCRIPT_R44), sha256(SCRIPT_R43)
    print(
        f"Parity: r44_sha256={h44[:16]} r43_sha256={h43[:16]} identical={h44 == h43}"
    )
    assert h44 == h43

    os.makedirs(LOCAL_TMP_ROOT, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix="lead01_", dir=LOCAL_TMP_ROOT)
    try:
        shim_bin = os.path.join(tmp, "bin")
        os.makedirs(shim_bin, exist_ok=True)
        marker_cmd_file = os.path.join(tmp, "cmd.out")
        qdb_log_file = os.path.join(tmp, "qdb.out")

        markcmd = os.path.join(shim_bin, "markcmd")
        with open(markcmd, "w") as f:
            f.write(
                f"#!/bin/sh\nprintf 'MARKER_CMD_RAN uid=%s argc=%s first_arg=%s\\n' \"$(id -u)\" \"$#\" \"$1\" > '{marker_cmd_file}'\n"
            )
        os.chmod(markcmd, 0o755)

        for name, script in [
            ("qubesdb-read", "exit 1"),
            (
                "qubesdb-write",
                f"printf 'WRITE INJECTED_VAR=%s args=%s\\n' \"$INJECTED_VAR\" \"$*\" >> '{qdb_log_file}'\nexit 0",
            ),
            (
                "qubesdb-rm",
                f"printf 'RM %s\\n' \"$*\" >> '{qdb_log_file}'\nexit 0",
            ),
        ]:
            sp = os.path.join(shim_bin, name)
            with open(sp, "w") as f:
                f.write(f"#!/bin/sh\n{script}\n")
            os.chmod(sp, 0o755)

        run_live_loop_case(
            "CONTROL_NO_TAB",
            tmp,
            shim_bin,
            marker_cmd_file,
            qdb_log_file,
            b"1.0.00\x00",
        )
        run_live_loop_case(
            "CASE_A_TAB_COMMAND_EXEC",
            tmp,
            shim_bin,
            marker_cmd_file,
            qdb_log_file,
            b"1.0\tmarkcmd\tFROM_ISW\x00",
        )
        run_live_loop_case(
            "CASE_B_TAB_ENV_INJECT",
            tmp,
            shim_bin,
            marker_cmd_file,
            qdb_log_file,
            b"1.0\tINJECTED_VAR=tab_ok\x00",
        )
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
