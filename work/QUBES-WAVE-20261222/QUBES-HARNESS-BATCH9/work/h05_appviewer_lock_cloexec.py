import errno
import fcntl
import json
import os
import select
import shutil
import signal
import subprocess
import sys
import tempfile

WORK_DIR = os.path.dirname(os.path.abspath(__file__))


def pkg_flags(pkgs: list[str], mode: str) -> list[str]:
    r = subprocess.run(["pkg-config", mode, *pkgs], capture_output=True, text=True, check=True)
    return r.stdout.split()


def compile_c_harness(tree: str, inc_tmp: str) -> str:
    base = f"<lanes>/qubeswave/trees/{tree}"
    gd = f"{base}/qubes-gui-daemon"
    pkgs = ["x11", "x11-xcb", "xcb", "xcb-shm", "xcb-aux", "glib-2.0", "libpng", "libnotify", "libconfig"]
    cflags = pkg_flags(pkgs, "--cflags")
    libs = pkg_flags(pkgs, "--libs")

    qubes_inc_dir = os.path.join(inc_tmp, f"inc_{tree}", "qubes")
    os.makedirs(qubes_inc_dir, exist_ok=True)
    pure_dst = os.path.join(qubes_inc_dir, "pure.h")
    if os.path.lexists(pure_dst):
        os.unlink(pure_dst)
    os.symlink(f"{base}/qubes-linux-utils/qrexec-lib/pure.h", pure_dst)

    out_bin = os.path.join(WORK_DIR, f"bin_h05_{tree}")
    cmd = [
        "gcc",
        "-std=gnu11",
        "-U_FORTIFY_SOURCE",
        "-D_GNU_SOURCE=1",
        "-Wall",
        "-Wextra",
        "-fsanitize=address,undefined",
        "-g",
        "-O1",
        *cflags,
        f"-I{gd}/include",
        f"-I{base}/qubes-gui-common/include",
        f"-I{base}/qubes-core-vchan-xen/vchan",
        f"-I{os.path.join(inc_tmp, f'inc_{tree}')}",
        "-iquote",
        f"{gd}/gui-daemon",
        os.path.join(WORK_DIR, "h05_appviewer_lock_cloexec.c"),
        f"{gd}/gui-daemon/png.c",
        f"{gd}/gui-daemon/trayicon.c",
        f"{gd}/common/list.c",
        f"{gd}/gui-common/double-buffer.c",
        f"{gd}/gui-common/txrx-vchan.c",
        f"{gd}/gui-common/error.c",
        f"{base}/qubes-linux-utils/qrexec-lib/qube-name.c",
        "-Wl,--wrap=open",
        "-Wl,--wrap=openat",
        "-Wl,--wrap=execl",
        *libs,
        "-lm",
        "-o",
        out_bin,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    print(f"[{tree}] gcc ASan/UBSan compile rc={res.returncode} stderr_lines={len(res.stderr.splitlines())}")
    if res.returncode != 0:
        print(res.stderr)
        sys.exit(1)
    return out_bin


def try_nonblocking_flock(lock_path: str) -> tuple[bool, int]:
    fd = os.open(lock_path, os.O_RDWR)
    try:
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            fcntl.flock(fd, fcntl.LOCK_UN)
            return True, 0
        except OSError as exc:
            return False, exc.errno or -1
    finally:
        os.close(fd)


def run_case(tree: str, c_bin: str, display: str, tmp_root: str, set_cloexec: bool) -> None:
    tag = "CONTROL_WITH_O_CLOEXEC" if set_cloexec else "STOCK_NO_O_CLOEXEC"
    case_dir = os.path.join(tmp_root, tag.lower())
    os.makedirs(case_dir, exist_ok=True)
    fake_xen = os.path.join(case_dir, "dev_xen")
    os.makedirs(fake_xen, exist_ok=True)
    with open(os.path.join(fake_xen, "gntdev"), "wb") as f:
        f.write(b"")

    lock_path = os.path.join(case_dir, "appviewer.lock")
    clip_path = os.path.join(case_dir, "qubes-clipboard.bin")
    ready_fifo = os.path.join(case_dir, "ready.fifo")
    release_fifo = os.path.join(case_dir, "release.fifo")
    done_fifo = os.path.join(case_dir, "done.fifo")
    os.mkfifo(ready_fifo, 0o600)
    os.mkfifo(release_fifo, 0o600)
    os.mkfifo(done_fifo, 0o600)

    fake_client = os.path.join(case_dir, "fake_qrexec_client")
    shebang = "#!" + "/usr/bin/env python3\n"
    with open(fake_client, "w", encoding="utf-8") as f:
        f.write(
            shebang
            + "import json, os, sys\n"
            + "lock_target = os.environ['H05_LOCK_PATH']\n"
            + "done_w = os.open(os.environ['H05_DONE_FIFO'], os.O_WRONLY)\n"
            + "inherited = []\n"
            + "for name in os.listdir('/proc/self/fd'):\n"
            + "    try:\n"
            + "        link = os.readlink(f'/proc/self/fd/{name}')\n"
            + "        if link == lock_target:\n"
            + "            inherited.append(int(name))\n"
            + "    except OSError:\n"
            + "        pass\n"
            + "with open(os.environ['H05_READY_FIFO'], 'w', encoding='utf-8') as rf:\n"
            + "    rf.write(json.dumps({'pid': os.getpid(), 'argv': sys.argv, 'inherited_lock_fds': sorted(inherited)}) + '\\n')\n"
            + "with open(os.environ['H05_RELEASE_FIFO'], 'r', encoding='utf-8') as rel:\n"
            + "    rel.read(1)\n"
            + "os.close(done_w)\n"
        )
    os.chmod(fake_client, 0o755)

    ready_fd = os.open(ready_fifo, os.O_RDWR)
    release_fd = os.open(release_fifo, os.O_RDWR)
    done_r_fd = os.open(done_fifo, os.O_RDONLY | os.O_NONBLOCK)

    env = os.environ.copy()
    env["DISPLAY"] = display
    env["H05_LOCK_PATH"] = lock_path
    env["H05_DEV_XEN"] = fake_xen
    env["H05_CLIP_PATH"] = clip_path
    env["H05_QREXEC_CLIENT"] = fake_client
    env["H05_READY_FIFO"] = ready_fifo
    env["H05_RELEASE_FIFO"] = release_fifo
    env["H05_DONE_FIFO"] = done_fifo
    env["ASAN_OPTIONS"] = "detect_leaks=0"

    args = [c_bin] + (["--set-cloexec"] if set_cloexec else [])
    guid_proc = subprocess.Popen(args, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    client_pid = None
    try:
        rlist, _, _ = select.select([ready_fd], [], [], 10.0)
        assert rlist, f"Timed out waiting for fake_qrexec_client ({tag})"
        raw_line = b""
        while not raw_line.endswith(b"\n"):
            chunk = os.read(ready_fd, 4096)
            if not chunk:
                break
            raw_line += chunk
        info = json.loads(raw_line.decode("utf-8").strip())
        client_pid = info["pid"]

        guid_line = guid_proc.stdout.readline().strip()

        ok_before, err_before = try_nonblocking_flock(lock_path)

        guid_proc.kill()
        guid_rc = guid_proc.wait(timeout=5.0)

        ok_after_sigkill, err_after_sigkill = try_nonblocking_flock(lock_path)
        client_still_alive = False
        try:
            os.kill(client_pid, 0)
            client_still_alive = True
        except OSError:
            client_still_alive = False

        os.write(release_fd, b"G")
        select.select([done_r_fd], [], [], 5.0)
        os.read(done_r_fd, 16)
        pidfd = os.pidfd_open(client_pid)
        try:
            select.select([pidfd], [], [], 5.0)
        finally:
            os.close(pidfd)

        ok_after_client_exit, err_after_client_exit = try_nonblocking_flock(lock_path)

        print(f"[{tree}] {tag}: {guid_line}")
        print(
            f"    qrexec_client_pid={client_pid} argv={info['argv'][1:]} inherited_lock_fds={info['inherited_lock_fds']} "
            f"flock_before_sigkill=(ok={ok_before},errno={errno.errorcode.get(err_before, err_before)}) "
            f"guid_sigkill_rc={guid_rc} client_alive_after_guid_sigkill={client_still_alive} "
            f"flock_after_guid_SIGKILL=(ok={ok_after_sigkill},errno={errno.errorcode.get(err_after_sigkill, err_after_sigkill)}) "
            f"flock_after_client_exit=(ok={ok_after_client_exit},errno={err_after_client_exit})"
        )

        if not set_cloexec:
            assert "OPEN_HAS_O_CLOEXEC=0 F_GETFD_HAS_FD_CLOEXEC=0" in guid_line
            assert len(info["inherited_lock_fds"]) == 1
            assert ok_before is False and err_before == errno.EWOULDBLOCK
            assert guid_rc == -signal.SIGKILL
            assert client_still_alive is True
            assert ok_after_sigkill is False and err_after_sigkill == errno.EWOULDBLOCK
            assert ok_after_client_exit is True
        else:
            assert info["inherited_lock_fds"] == []
            assert ok_before is False and err_before == errno.EWOULDBLOCK
            assert client_still_alive is True
            assert ok_after_sigkill is True
    finally:
        if guid_proc.poll() is None:
            guid_proc.kill()
            guid_proc.wait(timeout=5.0)
        if client_pid is not None:
            try:
                os.kill(client_pid, signal.SIGKILL)
            except OSError:
                pass
        os.close(ready_fd)
        os.close(release_fd)
        os.close(done_r_fd)


def main() -> None:
    tmp_root = tempfile.mkdtemp(prefix="h05_xvfb_", dir="/tmp")
    r_fd, w_fd = os.pipe()
    os.set_inheritable(w_fd, True)
    xvfb = subprocess.Popen(
        ["Xvfb", "-displayfd", str(w_fd), "-screen", "0", "800x600x24", "-nolisten", "tcp"],
        pass_fds=(w_fd,),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    os.close(w_fd)
    try:
        rlist, _, _ = select.select([r_fd], [], [], 10.0)
        assert rlist, "Xvfb did not become ready"
        disp_num = os.read(r_fd, 64).decode("ascii").strip()
        os.close(r_fd)
        display = f":{disp_num}"
        print(f"Started headless Xvfb on DISPLAY={display}")

        for tree in ("r44", "r43"):
            print("=" * 72)
            print(f"Q43-D-0003-01 HARNESS — TREE={tree}")
            print("=" * 72)
            c_bin = compile_c_harness(tree, tmp_root)
            run_case(tree, c_bin, display, os.path.join(tmp_root, tree), set_cloexec=False)
            run_case(tree, c_bin, display, os.path.join(tmp_root, tree), set_cloexec=True)
            print(f"[{tree}] PASS: Q43-D-0003-01 reproduced on real xside.c + Xvfb + kernel flock/execve/SIGKILL!")
    finally:
        xvfb.terminate()
        try:
            xvfb.wait(timeout=5.0)
        except subprocess.TimeoutExpired:
            xvfb.kill()
            xvfb.wait(timeout=5.0)
        shutil.rmtree(tmp_root, ignore_errors=True)


if __name__ == "__main__":
    main()
