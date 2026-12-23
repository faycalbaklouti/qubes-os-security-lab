#!/usr/bin/env python3
import hashlib
import os
import select
import shutil
import signal
import socket
import subprocess
import sys

WAVE = "<lanes>/qubeswave"
WORK = "<lanes>/QUBES-HARNESS-BATCH4/work"
TMP_ROOT = "<lanes>/QUBES-HARNESS-BATCH4/tmp"

USB_EXPORT_R44 = f"{WAVE}/trees/r44/qubes-app-linux-usb-proxy/src/usb-export"
USB_EXPORT_R43 = f"{WAVE}/trees/r43/qubes-app-linux-usb-proxy/src/usb-export"
QDB_R44 = f"{WAVE}/trees/r44/qubes-core-qubesdb"
VCHAN_R44 = f"{WAVE}/trees/r44/qubes-core-vchan-xen/vchan"


def sha256(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def build_qubesdb_binaries(bin_dir: str) -> None:
    os.makedirs(bin_dir, exist_ok=True)
    stub_c = os.path.join(bin_dir, "vchan_stub.c")
    with open(stub_c, "w") as f:
        f.write(
            "#include <stdlib.h>\n"
            "#include <libvchan.h>\n"
            "libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w){(void)d;(void)p;(void)r;(void)w;return NULL;}\n"
            "libvchan_t *libvchan_client_init(int d, int p){(void)d;(void)p;return NULL;}\n"
            "int libvchan_write(libvchan_t *c, const void *d, size_t s){(void)c;(void)d;(void)s;return -1;}\n"
            "int libvchan_recv(libvchan_t *c, void *d, size_t s){(void)c;(void)d;(void)s;return -1;}\n"
            "int libvchan_wait(libvchan_t *c){(void)c;return -1;}\n"
            "void libvchan_close(libvchan_t *c){(void)c;}\n"
            "EVTCHN libvchan_fd_for_select(libvchan_t *c){(void)c;return -1;}\n"
            "int libvchan_is_open(libvchan_t *c){(void)c;return 0;}\n"
            "int libvchan_data_ready(libvchan_t *c){(void)c;return 0;}\n"
            "int libvchan_buffer_space(libvchan_t *c){(void)c;return 0;}\n"
        )

    subprocess.run(
        [
            "gcc",
            "-O1",
            "-g",
            "-Wall",
            "-Wextra",
            "-fsanitize=address,undefined",
            f"-I{QDB_R44}/include",
            f"-I{QDB_R44}/daemon",
            f"-I{VCHAN_R44}",
            f"{QDB_R44}/daemon/db-daemon.c",
            f"{QDB_R44}/daemon/db-cmds.c",
            f"{QDB_R44}/daemon/db-core.c",
            f"{QDB_R44}/daemon/buffer.c",
            stub_c,
            "-o",
            os.path.join(bin_dir, "qubesdb-daemon"),
        ],
        check=True,
    )

    qcmd = os.path.join(bin_dir, "qubesdb-cmd")
    subprocess.run(
        [
            "gcc",
            "-O1",
            "-g",
            "-Wall",
            "-Wextra",
            "-fsanitize=address,undefined",
            f"-I{QDB_R44}/include",
            f"{QDB_R44}/client/qdb-client.c",
            f"{QDB_R44}/client/qubesdb-cmd.c",
            "-o",
            qcmd,
        ],
        check=True,
    )
    for alias in ("qubesdb-read", "qubesdb-write", "qubesdb-rm", "qubesdb-watch"):
        dst = os.path.join(bin_dir, alias)
        if os.path.lexists(dst):
            os.unlink(dst)
        os.symlink("qubesdb-cmd", dst)


def run_inner_mount_ns(bin_dir: str) -> None:
    os.makedirs("/var/run/qubes", exist_ok=True)
    os.makedirs("/var/log/qubes", exist_ok=True)
    os.makedirs("/sys/bus/usb/devices", exist_ok=True)
    os.makedirs("/sys/bus/usb/drivers/usbip-host", exist_ok=True)

    for fn in ("match_busid", "bind"):
        with open(f"/sys/bus/usb/drivers/usbip-host/{fn}", "w") as f:
            f.write("")

    for idx, busid in enumerate(("1-1", "1-2"), start=1):
        ddir = f"/sys/bus/usb/devices/{busid}"
        os.makedirs(ddir, exist_ok=True)
        for attr, val in [
            ("busnum", "1\n"),
            ("devnum", f"{idx}\n"),
            ("speed", "480\n"),
            ("usbip_status", "1\n"),
            ("usbip_sockfd", "0\n"),
        ]:
            with open(f"{ddir}/{attr}", "w") as f:
                f.write(val)

    for stub, body in [
        ("modprobe", "exit 0"),
        ("udevadm", "exit 0"),
        ("usbguard", "exit 0"),
        ("sleep", "read -r _ < \"$STEP_FIFO\" || exit 0"),
    ]:
        sp = os.path.join(bin_dir, stub)
        with open(sp, "w") as f:
            f.write(f"#!/bin/sh\n{body}\n")
        os.chmod(sp, 0o755)

    env = os.environ.copy()
    env["PATH"] = f"{bin_dir}:/usr/bin:/bin"
    env["QREXEC_REMOTE_DOMAIN"] = "work"
    env["QREXEC_AGENT_PID"] = str(os.getpid())
    env["ASAN_OPTIONS"] = "detect_leaks=0"

    signal.signal(signal.SIGUSR1, lambda *_: None)

    subprocess.run([os.path.join(bin_dir, "qubesdb-daemon"), "0", "dom0"], env=env, check=True)
    if not os.path.lexists("/var/run/qubes/qubesdb.sock"):
        os.symlink("/var/run/qubes/qubesdb.dom0.sock", "/var/run/qubes/qubesdb.sock")

    watch_proc = subprocess.Popen(
        [os.path.join(bin_dir, "qubesdb-watch"), "/qubes-usb-devices"],
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    os.set_blocking(watch_proc.stdout.fileno(), False)

    def drain_watches(wait_sec: float = 0.15) -> list[str]:
        lines = []
        step = wait_sec
        while select.select([watch_proc.stdout], [], [], step)[0]:
            chunk = watch_proc.stdout.read()
            if not chunk:
                break
            lines.extend(chunk.decode().splitlines())
            step = 0.03
        return lines

    subprocess.run([os.path.join(bin_dir, "qubesdb-write"), "/probe-ready", "1"], env=env, check=True)
    drain_watches(0.05)

    def start_export(busid: str) -> tuple[subprocess.Popen, str]:
        fifo_path = f"/var/run/step_{busid}.fifo"
        os.mkfifo(fifo_path)
        sp_parent, sp_child = socket.socketpair()
        child_env = env.copy()
        child_env["STEP_FIFO"] = fifo_path

        p = subprocess.Popen(
            ["/bin/bash", "--", USB_EXPORT_R44, busid],
            env=child_env,
            stdin=sp_child,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        sp_child.close()
        hdr = sp_parent.recv(128)
        sp_parent.close()
        assert hdr.strip(), f"no header from usb-export {busid}: {p.stderr.read()}"
        with open(f"/sys/bus/usb/devices/{busid}/usbip_status", "w") as sf:
            sf.write("2\n")
        with open(fifo_path, "w") as ff:
            ff.write("go\n")
        return p, fifo_path

    p1, fifo1 = start_export("1-1")
    w_attach1 = drain_watches(0.2)
    p2, fifo2 = start_export("1-2")
    w_attach2 = drain_watches(0.2)

    r_exists_before = subprocess.run(
        [os.path.join(bin_dir, "qubesdb-read"), "/qubes-usb-devices"],
        env=env,
        capture_output=True,
        text=True,
    )
    print(
        f"[AFTER_2_ATTACHES] attach1_watches={w_attach1} attach2_watches={w_attach2} "
        f"root_key_read_rc={r_exists_before.returncode}"
    )
    assert r_exists_before.returncode == 0

    with open("/sys/bus/usb/devices/1-1/usbip_status", "w") as sf:
        sf.write("1\n")
    with open(fifo1, "w") as ff:
        ff.write("stop\n")
    _, err1 = p1.communicate(timeout=5)
    w_detach1 = drain_watches(0.2)
    r_after_d1 = subprocess.run(
        [os.path.join(bin_dir, "qubesdb-read"), "/qubes-usb-devices"],
        env=env,
        capture_output=True,
        text=True,
    )
    print(
        f"[DETACH_1_OF_2] usb_export_rc={p1.returncode} stderr={err1.decode().strip()!r} "
        f"watch_events={w_detach1} root_key_exists_after={r_after_d1.returncode == 0}"
    )
    assert "Failed to remove qubesdb-write" in err1.decode()
    assert r_after_d1.returncode != 0

    with open("/sys/bus/usb/devices/1-2/usbip_status", "w") as sf:
        sf.write("1\n")
    with open(fifo2, "w") as ff:
        ff.write("stop\n")
    _, err2 = p2.communicate(timeout=5)
    w_detach2 = drain_watches(0.2)
    r_after_d2 = subprocess.run(
        [os.path.join(bin_dir, "qubesdb-read"), "/qubes-usb-devices"],
        env=env,
        capture_output=True,
        text=True,
    )
    print(
        f"[DETACH_2_OF_2_SUPPRESSED] usb_export_rc={p2.returncode} stderr={err2.decode().strip()!r} "
        f"watch_events={w_detach2} watch_count={len(w_detach2)} root_key_exists_after={r_after_d2.returncode == 0}"
    )
    assert len(w_detach2) == 0

    watch_proc.terminate()
    watch_proc.wait(timeout=5)
    with open("/var/run/qubes/qubesdb.dom0.pid") as pf:
        os.kill(int(pf.read().strip()), signal.SIGTERM)


def main() -> None:
    bin_dir = os.path.join(TMP_ROOT, "lead07_qdb_bin")
    if len(sys.argv) == 2 and sys.argv[1] == "--inner":
        run_inner_mount_ns(bin_dir)
        return

    h44, h43 = sha256(USB_EXPORT_R44), sha256(USB_EXPORT_R43)
    print(f"Parity src/usb-export: r44={h44[:12]} r43={h43[:12]} identical={h44 == h43}")
    assert h44 == h43

    os.makedirs(TMP_ROOT, exist_ok=True)
    try:
        build_qubesdb_binaries(bin_dir)
        r = subprocess.run(
            [
                "unshare",
                "-m",
                "sh",
                "-c",
                f"mount -t tmpfs tmpfs /sys/bus && mount -t tmpfs tmpfs /var/run && mount -t tmpfs tmpfs /var/log && exec '{sys.executable}' '{os.path.abspath(__file__)}' --inner",
            ],
            capture_output=True,
            text=True,
            timeout=20,
        )
        sys.stdout.write(r.stdout)
        if r.stderr:
            sys.stderr.write(r.stderr)
        assert r.returncode == 0, f"inner failed rc={r.returncode}"
    finally:
        shutil.rmtree(bin_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
