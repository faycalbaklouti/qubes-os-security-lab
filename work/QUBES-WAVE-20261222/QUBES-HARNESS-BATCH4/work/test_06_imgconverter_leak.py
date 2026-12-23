#!/usr/bin/env python3
import fcntl
import hashlib
import os
import subprocess
import sys
import threading

R44_DIR = "<lanes>/qubeswave/trees/r44/qubes-linux-utils/imgconverter"
R44_INIT = f"{R44_DIR}/qubesimgconverter/__init__.py"
R43_INIT = "<lanes>/qubeswave/trees/r43/qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py"

sys.path.insert(0, R44_DIR)
import qubesimgconverter

F_SETPIPE_SZ = 1031


def sha256(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


class MockVM:
    def __init__(self, child_code: str, pass_fds: tuple[int, ...] = (), small_stderr_pipe: bool = False):
        self.child_code = child_code
        self.pass_fds = pass_fds
        self.small_stderr_pipe = small_stderr_pipe
        self.procs: list[subprocess.Popen] = []

    def run_service(self, service: str) -> subprocess.Popen:
        assert service == "qubes.GetImageRGBA"
        p = subprocess.Popen(
            [sys.executable, "-u", "-c", self.child_code],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            pass_fds=self.pass_fds,
        )
        if self.small_stderr_pipe and p.stderr is not None:
            fcntl.fcntl(p.stderr.fileno(), F_SETPIPE_SZ, 4096)
        self.procs.append(p)
        return p


def main() -> None:
    h44, h43 = sha256(R44_INIT), sha256(R43_INIT)
    print(f"Parity qubesimgconverter/__init__.py: r44={h44[:12]} r43={h43[:12]} identical={h44 == h43}")
    assert h44 == h43

    ctrl_vm = MockVM(
        "import sys; sys.stdin.readline(); sys.stdout.buffer.write(b'1 1\\n\\x11\\x22\\x33\\x44'); sys.stdout.flush()"
    )
    img = qubesimgconverter.Image.get_xdg_icon_from_vm(ctrl_vm, "app")
    p_ctrl = ctrl_vm.procs[0]
    print(
        f"[CONTROL_VALID_ICON] size={(img.width, img.height)} child_poll={p_ctrl.poll()} "
        f"stdout_closed={p_ctrl.stdout.closed} stderr_closed={p_ctrl.stderr.closed}"
    )
    p_ctrl.stderr.close()
    assert (img.width, img.height) == (1, 1) and p_ctrl.poll() == 0

    hold_r, hold_w = os.pipe()
    ready_r, ready_w = os.pipe()
    os.set_inheritable(hold_r, True)
    os.set_inheritable(ready_w, True)
    leak_vm = MockVM(
        f"import os, sys; sys.stdin.readline(); sys.stdout.buffer.write(b'X\\n'); sys.stdout.flush(); "
        f"os.write({ready_w}, b'R'); os.read({hold_r}, 1)",
        pass_fds=(hold_r, ready_w),
    )
    caught = 0
    for i in range(8):
        try:
            qubesimgconverter.Image.get_xdg_icon_from_vm(leak_vm, f"icon{i}")
        except ValueError as exc:
            assert "Image format violation" in str(exc)
            caught += 1
        assert os.read(ready_r, 1) == b"R"

    alive_leaked = sum(1 for p in leak_vm.procs if p.poll() is None)
    stderr_open = sum(1 for p in leak_vm.procs if not p.stderr.closed)
    print(
        f"[DEFECT1_MALFORMED_HEADER_LEAK] iterations=8 caught_ValueError={caught} "
        f"leaked_live_qrexec_procs={alive_leaked} leaked_open_stderr_fds={stderr_open}"
    )
    os.close(hold_w)
    os.close(hold_r)
    os.close(ready_r)
    os.close(ready_w)
    for p in leak_vm.procs:
        p.stderr.close()
        p.wait(timeout=5)
    assert caught == 8 and alive_leaked == 8 and stderr_open == 8

    closed_r, closed_w = os.pipe()
    os.set_inheritable(closed_w, True)
    bpipe_vm = MockVM(
        f"import os; os.close(0); os.close(1); os.close(2); os.write({closed_w}, b'X'); os._exit(0)",
        pass_fds=(closed_w,),
    )
    orig_run = bpipe_vm.run_service

    def synced_run_service(svc: str) -> subprocess.Popen:
        p = orig_run(svc)
        assert os.read(closed_r, 1) == b"X"
        p.wait(timeout=5)
        return p

    bpipe_vm.run_service = synced_run_service
    bpipe_raised = False
    try:
        qubesimgconverter.Image.get_from_vm(bpipe_vm, "A" * 131072)
    except BrokenPipeError:
        bpipe_raised = True
    os.close(closed_r)
    os.close(closed_w)
    p_bp = bpipe_vm.procs[0]
    stdout_left_open = not p_bp.stdout.closed
    stderr_left_open = not p_bp.stderr.closed
    print(
        f"[DEFECT2_STDIN_BROKEN_PIPE] raised_BrokenPipeError={bpipe_raised} "
        f"stdin_closed={p_bp.stdin.closed} stdout_closed={p_bp.stdout.closed} stderr_closed={p_bp.stderr.closed}"
    )
    for stream in (p_bp.stdin, p_bp.stdout, p_bp.stderr):
        try:
            stream.close()
        except BrokenPipeError:
            pass
    assert bpipe_raised and stdout_left_open and stderr_left_open

    stderr_ready_r, stderr_ready_w = os.pipe()
    os.set_inheritable(stderr_ready_w, True)
    deadlock_vm = MockVM(
        f"import os, sys; sys.stdin.readline(); "
        f"sys.stdout.buffer.write(b'1 1\\n\\xaa\\xbb\\xcc\\xdd'); sys.stdout.buffer.close(); "
        f"os.write({stderr_ready_w}, b'S'); "
        f"os.write(2, b'E' * 65536)",
        pass_fds=(stderr_ready_w,),
        small_stderr_pipe=True,
    )
    done_evt = threading.Event()
    result_holder = []

    def caller_worker() -> None:
        res = qubesimgconverter.Image.get_xdg_icon_from_vm(deadlock_vm, "hang")
        result_holder.append(res)
        done_evt.set()

    t = threading.Thread(target=caller_worker)
    t.start()
    assert os.read(stderr_ready_r, 1) == b"S"
    os.close(stderr_ready_r)
    os.close(stderr_ready_w)

    p_dl = deadlock_vm.procs[0]
    wchan = ""
    with open(f"/proc/{p_dl.pid}/wchan") as wf:
        wchan = wf.read().strip()
    while "pipe" not in wchan and p_dl.poll() is None:
        with open(f"/proc/{p_dl.pid}/wchan") as wf:
            wchan = wf.read().strip()

    deadlocked_before_drain = not done_evt.is_set() and p_dl.poll() is None
    drained_bytes = len(p_dl.stderr.read())
    p_dl.stderr.close()
    assert done_evt.wait(timeout=5.0)
    t.join(timeout=5.0)
    print(
        f"[DEFECT3_UNREAD_STDERR_DEADLOCK] deadlocked_in_wait={deadlocked_before_drain} "
        f"child_wchan={wchan!r} drained_stderr_bytes={drained_bytes} unblocked_after_drain={done_evt.is_set()}"
    )
    assert deadlocked_before_drain and drained_bytes == 65536


if __name__ == "__main__":
    main()
