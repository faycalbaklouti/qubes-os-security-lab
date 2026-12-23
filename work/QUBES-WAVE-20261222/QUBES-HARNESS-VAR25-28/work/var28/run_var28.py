import json
import os
import pathlib
import socket
import subprocess
import sys
import tempfile
import threading
import time

SYSTEM_INFO = {
    "domains": {
        "dom0": {
            "tags": [],
            "type": "AdminVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "guivm": None,
            "icon": "adminvm-black",
            "uuid": "00000000-0000-0000-0000-000000000000",
        },
        "work": {
            "tags": ["guivm-dom0"],
            "type": "AppVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "guivm": "dom0",
            "icon": "appvm-blue",
            "uuid": "11111111-1111-1111-1111-111111111111",
        },
        "vault": {
            "tags": ["guivm-dom0"],
            "type": "AppVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "guivm": "dom0",
            "icon": "appvm-black",
            "uuid": "22222222-2222-2222-2222-222222222222",
        },
    }
}


def start_minimal_qubesd(sock_path: str, stop_ev: threading.Event) -> threading.Thread:
    if os.path.exists(sock_path):
        os.unlink(sock_path)
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(sock_path)
    os.chmod(sock_path, 0o666)
    srv.listen(16)
    srv.settimeout(0.1)

    payload = b"0\x00" + json.dumps(SYSTEM_INFO).encode("utf-8")

    def loop() -> None:
        try:
            while not stop_ev.is_set():
                try:
                    conn, _ = srv.accept()
                except socket.timeout:
                    continue
                with conn:
                    conn.settimeout(1.0)
                    try:
                        while conn.recv(4096):
                            pass
                    except OSError:
                        pass
                    conn.sendall(payload)
        finally:
            srv.close()
            if os.path.exists(sock_path):
                os.unlink(sock_path)

    t = threading.Thread(target=loop, daemon=True)
    t.start()
    return t


def exchange(sock_path: str, data: bytes, timeout: float = 3.0) -> bytes:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(timeout)
    s.connect(sock_path)
    try:
        try:
            s.sendall(data)
            s.shutdown(socket.SHUT_WR)
        except BrokenPipeError:
            pass
        chunks = []
        while True:
            try:
                chunk = s.recv(4096)
            except ConnectionResetError:
                break
            if not chunk:
                break
            chunks.append(chunk)
        return b"".join(chunks)
    finally:
        s.close()


def wait_for_sockets(paths, proc, timeout: float = 5.0) -> None:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            raise RuntimeError(f"daemon exited early rc={proc.returncode}")
        if all(os.path.exists(p) for p in paths):
            return
        time.sleep(0.05)
    raise RuntimeError("timed out waiting for daemon sockets")


def run_for_tree(rel: str, tree_path: str) -> None:
    sha = subprocess.check_output(
        ["git", "-C", tree_path, "rev-parse", "--short", "HEAD"], text=True
    ).strip()
    print(f"\n================ VAR-28 ({rel}, git {sha}) ================")

    stop_ev = threading.Event()
    qubesd_thread = start_minimal_qubesd("/var/run/qubesd.internal.sock", stop_ev)

    tmpdir = pathlib.Path(tempfile.mkdtemp(prefix=f"var28-{rel}-", dir="/run"))
    os.chmod(tmpdir, 0o777)
    policy_dir = tmpdir / "policy.d"
    policy_dir.mkdir()
    os.chmod(policy_dir, 0o755)
    (policy_dir / "50-test.policy").write_text(
        "qubes.TestAllow * work vault allow\n"
        "qubes.TestDeny * work vault deny\n",
        encoding="utf-8",
    )
    os.chmod(policy_dir / "50-test.policy", 0o644)

    policy_sock = str(tmpdir / "policy.sock")
    eval_sock = str(tmpdir / "policy.EvalSimple")
    gui_sock = str(tmpdir / "policy.EvalGUI")

    env = os.environ.copy()
    env["PYTHONPATH"] = tree_path
    env["PYTHONUNBUFFERED"] = "1"

    cmd = [
        "setpriv",
        "--reuid=65534",
        "--regid=65534",
        "--clear-groups",
        sys.executable,
        "-m",
        "qrexec.tools.qrexec_policy_daemon",
        "--policy-path",
        str(policy_dir),
        "--socket-path",
        policy_sock,
        "--eval-socket-path",
        eval_sock,
        "--gui-socket-path",
        gui_sock,
    ]
    daemon_log_path = tmpdir / "daemon.stderr"
    daemon_log = open(daemon_log_path, "wb")
    proc = subprocess.Popen(cmd, env=env, stdout=daemon_log, stderr=daemon_log)

    try:
        wait_for_sockets([policy_sock, eval_sock, gui_sock], proc)
        print(f"Daemon started: pid={proc.pid}, alive={proc.poll() is None}")

        policy_cases = [
            (
                "baseline_allow",
                b"source=work\nintended_target=vault\nservice_and_arg=qubes.TestAllow+\njust_evaluate=yes\n\n",
            ),
            (
                "baseline_deny",
                b"source=work\nintended_target=vault\nservice_and_arg=qubes.TestDeny+\njust_evaluate=yes\n\n",
            ),
            (
                "invalid_utf8_non_ascii",
                b"source=work\nintended_target=\xff\xfe\nservice_and_arg=qubes.TestDeny+\n\n",
            ),
            (
                "oversized_line_70k_with_nl",
                b"source=" + b"A" * 70000 + b"\nintended_target=vault\nservice_and_arg=qubes.TestDeny+\n\n",
            ),
            (
                "oversized_line_70k_no_nl",
                b"source=" + b"B" * 70000,
            ),
            (
                "missing_required_service_and_arg",
                b"source=work\nintended_target=vault\n\n",
            ),
            (
                "missing_equals_delimiter",
                b"malformed_line_no_equals\n\n",
            ),
            (
                "unknown_argument",
                b"bogus=1\n\n",
            ),
            (
                "duplicate_argument",
                b"source=work\nsource=vault\n\n",
            ),
            (
                "invalid_bool_value",
                b"source=work\njust_evaluate=maybe\n\n",
            ),
            (
                "post_malformed_allow_liveness",
                b"source=work\nintended_target=vault\nservice_and_arg=qubes.TestAllow+\njust_evaluate=yes\n\n",
            ),
            (
                "post_malformed_deny_liveness",
                b"source=work\nintended_target=vault\nservice_and_arg=qubes.TestDeny+\njust_evaluate=yes\n\n",
            ),
        ]

        print("\n--- policy.sock (handle_client_connection, line 84) ---")
        for name, payload in policy_cases:
            resp = exchange(policy_sock, payload)
            alive = proc.poll() is None
            print(f"  case={name:34s} bytes_len={len(resp):2d} raw={resp!r} daemon_alive={alive}")

        eval_cases = [
            (
                "eval_baseline_allow",
                b"policy.EvalSimple+qubes.TestAllow work\x00work\x00vault",
            ),
            (
                "eval_baseline_deny",
                b"policy.EvalSimple+qubes.TestDeny work\x00work\x00vault",
            ),
            (
                "eval_invalid_utf8_remote_domain",
                b"policy.EvalSimple+qubes.TestAllow \xff\xfe\x00work\x00vault",
            ),
            (
                "eval_oversized_prelude_70k",
                b"A" * 70000 + b" work\x00work\x00vault",
            ),
            (
                "eval_missing_nul_payload",
                b"policy.EvalSimple+qubes.TestAllow work\x00no_nul_separator",
            ),
            (
                "eval_wrong_service_name",
                b"policy.Wrong+qubes.TestAllow work\x00work\x00vault",
            ),
            (
                "eval_post_malformed_allow_liveness",
                b"policy.EvalSimple+qubes.TestAllow work\x00work\x00vault",
            ),
        ]

        print("\n--- policy.EvalSimple (handle_qrexec_connection/qrexec_policy_eval, lines 181 & 277) ---")
        for name, payload in eval_cases:
            resp = exchange(eval_sock, payload)
            alive = proc.poll() is None
            print(f"  case={name:34s} bytes_len={len(resp):2d} raw={resp!r} daemon_alive={alive}")

        time.sleep(0.1)
        print(f"\nDaemon final state before teardown: pid={proc.pid}, alive={proc.poll() is None}")
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        daemon_log.close()
        stop_ev.set()
        qubesd_thread.join(timeout=2)

    print("\n--- Daemon stderr log ---")
    print(daemon_log_path.read_text(encoding="utf-8", errors="replace"))


if __name__ == "__main__":
    rel = sys.argv[1]
    tree = sys.argv[2]
    run_for_tree(rel, tree)
