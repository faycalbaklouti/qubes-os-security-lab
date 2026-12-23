import asyncio
import glob
import json
import logging
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import threading

WORK_DIR = os.path.dirname(os.path.abspath(__file__))


def compile_c_harness(tree: str) -> str:
    base = f"<lanes>/qubeswave/trees/{tree}"
    qrexec_dir = f"{base}/qubes-core-qrexec"
    vchan_inc = f"{base}/qubes-core-vchan-xen/vchan"
    libqrexec_srcs = sorted(glob.glob(f"{qrexec_dir}/libqrexec/*.c"))
    out_bin = os.path.join(WORK_DIR, f"bin_h02_{tree}")
    cmd = [
        "gcc",
        "-std=gnu11",
        "-D_GNU_SOURCE=1",
        "-Wall",
        "-Wextra",
        "-fsanitize=address,undefined",
        "-g",
        "-O1",
        f"-I{qrexec_dir}/daemon",
        f"-I{qrexec_dir}/libqrexec",
        f"-I{vchan_inc}",
        *(["-DH02_R43"] if tree == "r43" else []),
        os.path.join(WORK_DIR, "h02_connect_daemon_socket.c"),
        f"{qrexec_dir}/daemon/qrexec-daemon-common.c",
        *libqrexec_srcs,
        "-Wl,--wrap=connect",
        "-Wl,--wrap=qrexec_execute_vm",
        "-Wl,--wrap=run_qrexec_to_dom0",
        "-o",
        out_bin,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    print(f"[{tree}] gcc ASan/UBSan compile rc={res.returncode} stderr_lines={len(res.stderr.splitlines())}")
    if res.returncode != 0:
        print(res.stderr)
        sys.exit(1)
    return out_bin


def build_system_info() -> dict:
    return {
        "domains": {
            "dom0": {
                "tags": [],
                "type": "AdminVM",
                "default_dispvm": None,
                "template_for_dispvms": False,
                "guivm": None,
                "relayvm": None,
                "transport_rpc": None,
                "icon": "adminvm-black",
                "uuid": "00000000-0000-0000-0000-000000000000",
            },
            "sys-relay": {
                "tags": [],
                "type": "AppVM",
                "default_dispvm": None,
                "template_for_dispvms": False,
                "guivm": "dom0",
                "relayvm": None,
                "transport_rpc": None,
                "icon": "appvm-blue",
                "uuid": "11111111-1111-1111-1111-111111111111",
            },
            "relay-b": {
                "tags": [],
                "type": "AppVM",
                "default_dispvm": None,
                "template_for_dispvms": False,
                "guivm": "dom0",
                "relayvm": None,
                "transport_rpc": None,
                "icon": "appvm-green",
                "uuid": "22222222-2222-2222-2222-222222222222",
            },
            "remote-src": {
                "tags": [],
                "type": "RemoteVM",
                "default_dispvm": None,
                "template_for_dispvms": False,
                "guivm": None,
                "relayvm": "sys-relay",
                "transport_rpc": "qubesair.Relay",
                "icon": "remotevm-orange",
                "uuid": "33333333-3333-3333-3333-333333333333",
            },
            "remote-dst": {
                "tags": [],
                "type": "RemoteVM",
                "default_dispvm": None,
                "template_for_dispvms": False,
                "guivm": None,
                "relayvm": "relay-b",
                "transport_rpc": "qubesair.Relay",
                "icon": "remotevm-red",
                "uuid": "44444444-4444-4444-4444-444444444444",
            },
            "victim": {
                "tags": [],
                "type": "AppVM",
                "default_dispvm": None,
                "template_for_dispvms": False,
                "guivm": "dom0",
                "relayvm": None,
                "transport_rpc": None,
                "icon": "appvm-black",
                "uuid": "55555555-5555-5555-5555-555555555555",
            },
        }
    }


def run_policy_exec_shim(tree: str, policy_dir: str, sysinfo_path: str, log_path: str, args: list[str]) -> int:
    qrexec_dir = f"<lanes>/qubeswave/trees/{tree}/qubes-core-qrexec"
    sys.path.insert(0, qrexec_dir)
    import qrexec
    import qrexec.utils
    import qrexec.tools.qrexec_policy_exec as qpe

    with open(sysinfo_path, "r", encoding="utf-8") as f:
        sinfo = json.load(f)
    qrexec.utils.get_system_info = lambda: sinfo
    qpe.POLICYPATH = pathlib.Path(policy_dir)
    qpe.RUNTIME_POLICY_PATH = pathlib.Path(policy_dir)
    qpe.argparser.set_defaults(path=[pathlib.Path(policy_dir)])
    qpe.logging.handlers.SysLogHandler = lambda *a, **kw: logging.NullHandler()

    with open(log_path, "a", encoding="utf-8") as lf:
        lf.write(json.dumps(args) + "\n")

    return qpe.main(args)


def run_child(tree: str, c_bin: str) -> None:
    qrexec_dir = f"<lanes>/qubeswave/trees/{tree}/qubes-core-qrexec"
    sys.path.insert(0, qrexec_dir)

    import qrexec.utils
    import qrexec.policy.utils as qputils
    import qrexec.tools.qrexec_policy_daemon as qpd

    print(f"[{tree}] qpd={qpd.__file__}")

    tmp_root = tempfile.mkdtemp(prefix=f"h02_{tree}_", dir="/tmp")
    try:
        policy_dir = os.path.join(tmp_root, "policy.d")
        os.makedirs(policy_dir, exist_ok=True)
        with open(os.path.join(policy_dir, "50-test.policy"), "w", encoding="utf-8") as f:
            f.write(
                "test.Svc * remote-src remote-dst allow\n"
                "test.Svc * sys-relay remote-dst allow\n"
                "test.Secret * remote-src victim deny\n"
                "test.Secret * sys-relay victim allow\n"
                "test.Dom0Svc * remote-src dom0 allow\n"
            )

        sinfo = build_system_info()
        sysinfo_path = os.path.join(tmp_root, "sysinfo.json")
        with open(sysinfo_path, "w", encoding="utf-8") as f:
            json.dump(sinfo, f)

        fallback_log = os.path.join(tmp_root, "fallback_invocations.jsonl")
        policy_prog = os.path.join(tmp_root, "qrexec-policy-exec-shim")
        shebang = "#!" + "/bin/sh\n"
        with open(policy_prog, "w", encoding="utf-8") as f:
            f.write(
                shebang
                + f'exec "{sys.executable}" "{os.path.abspath(__file__)}" --policy-exec "{tree}" "{policy_dir}" "{sysinfo_path}" "{fallback_log}" "$@"\n'
            )
        os.chmod(policy_prog, 0o755)

        qrexec.utils.get_system_info = lambda: sinfo
        sock_path = os.path.join(tmp_root, "policy.sock")
        daemon_log = logging.getLogger(f"h02_{tree}_daemon")
        daemon_log.addHandler(logging.NullHandler())
        daemon_responses = []

        ready_evt = threading.Event()
        stop_loop_holder = {}

        def server_thread() -> None:
            loop = asyncio.new_event_loop()
            asyncio.set_event_loop(loop)
            policy_cache = qputils.PolicyCache([pathlib.Path(policy_dir)])
            policy_cache.initialize_watcher()

            async def on_conn(reader, writer):
                orig_write = writer.write
                captured = bytearray()

                def tap_write(data):
                    captured.extend(data)
                    return orig_write(data)

                writer.write = tap_write
                await qpd.handle_client_connection(daemon_log, policy_cache, reader, writer)
                daemon_responses.append(bytes(captured))

            async def main_srv():
                srv = await asyncio.start_unix_server(on_conn, path=sock_path)
                stop_evt = asyncio.Event()
                stop_loop_holder["loop"] = loop
                stop_loop_holder["stop"] = stop_evt
                ready_evt.set()
                await stop_evt.wait()
                srv.close()
                await srv.wait_closed()
                policy_cache.cleanup()

            loop.run_until_complete(main_srv())
            loop.close()

        t = threading.Thread(target=server_thread, daemon=True)
        t.start()
        assert ready_evt.wait(timeout=5.0)

        def invoke_c(sock_override: str, req_src: str, target: str, svc: str):
            env = os.environ.copy()
            env["H02_POLICY_SOCK"] = sock_override
            return subprocess.run(
                [c_bin, "sys-relay", req_src, target, svc, policy_prog],
                env=env,
                capture_output=True,
                text=True,
            )

        def read_fallback_lines():
            if not os.path.exists(fallback_log):
                return []
            with open(fallback_log, "r", encoding="utf-8") as f:
                return [json.loads(line) for line in f if line.strip()]

        r_ctrl = invoke_c(sock_path, "remote-src", "remote-dst", "test.Svc+aaaaa")
        ctrl_resp_len = len(daemon_responses[-1])
        print(f"[{tree}] Case 0 (Control short arg): rc={r_ctrl.returncode} daemon_resp_bytes={ctrl_resp_len} fallbacks={len(read_fallback_lines())}")
        for line in r_ctrl.stdout.splitlines():
            print(f"    {line}")
        assert r_ctrl.returncode == 0
        assert "source_tail=remote-src" in r_ctrl.stdout
        assert len(read_fallback_lines()) == 0

        overhead_without_arg = ctrl_resp_len - 5
        target_arg_len = 4096 - overhead_without_arg
        long_svc = "test.Svc+" + ("A" * target_arg_len)
        r_t1 = invoke_c(sock_path, "remote-src", "remote-dst", long_svc)
        t1_resp = daemon_responses[-1]
        t1_fallbacks = read_fallback_lines()
        print(f"[{tree}] Case 1 (Trigger 1 healthy daemon 4096B cap): arg_len={target_arg_len} daemon_resp_bytes={len(t1_resp)} has_policy_source_in_daemon={b'policy_source=remote-src' in t1_resp} rc={r_t1.returncode} fallbacks={len(t1_fallbacks)}")
        if t1_fallbacks:
            fb_argv = t1_fallbacks[-1]
            print(f"    fallback_argv_head={fb_argv[:3]} service_arg_len={len(fb_argv[3])}")
        for line in r_t1.stdout.splitlines():
            print(f"    {line}")
        for line in r_t1.stderr.splitlines():
            if "Too many bytes" in line or "didn't return any data" in line:
                print(f"    [stderr] {line}")
        assert r_t1.returncode == 0
        assert len(t1_resp) == 4096
        assert "source_tail=sys-relay" in r_t1.stdout
        assert len(t1_fallbacks) == 1

        r_deny = invoke_c(sock_path, "remote-src", "victim", "test.Secret")
        print(f"[{tree}] Case 2a (Control healthy daemon deny remote-src->victim): rc={r_deny.returncode} (126=REQUEST_REFUSED) stdout={r_deny.stdout.strip()!r}")
        assert r_deny.returncode == 126

        missing_sock = os.path.join(tmp_root, "no-such-policy.sock")
        r_t2 = invoke_c(missing_sock, "remote-src", "victim", "test.Secret")
        t2_fallbacks = read_fallback_lines()
        print(f"[{tree}] Case 2b (Trigger 2 policy.sock unavailable): rc={r_t2.returncode} fallbacks={len(t2_fallbacks)} last_fallback_argv={t2_fallbacks[-1]}")
        for line in r_t2.stdout.splitlines():
            print(f"    {line}")
        assert r_t2.returncode == 0
        assert "source_tail=sys-relay" in r_t2.stdout

        r_t3 = invoke_c(sock_path, "remote-src", "dom0", "test.Dom0Svc")
        t3_resp = daemon_responses[-1]
        print(f"[{tree}] Case 3 (Trigger 3 healthy daemon dom0 fail-open): rc={r_t3.returncode} daemon_has_policy_source={b'policy_source=' in t3_resp}")
        for line in r_t3.stdout.splitlines():
            print(f"    {line}")
        assert r_t3.returncode == 0
        assert b"policy_source=" not in t3_resp
        assert "src_domain_name=sys-relay" in r_t3.stdout

        stop_loop_holder["loop"].call_soon_threadsafe(stop_loop_holder["stop"].set)
        t.join(timeout=5.0)
        print(f"[{tree}] PASS: Q43-D-0018-03 all 3 triggers reproduced end-to-end!")
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)


def main() -> None:
    if len(sys.argv) >= 6 and sys.argv[1] == "--policy-exec":
        rc = run_policy_exec_shim(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5], sys.argv[6:])
        sys.exit(rc)

    if len(sys.argv) >= 4 and sys.argv[1] == "--child":
        run_child(sys.argv[2], sys.argv[3])
        return

    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q43-D-0018-03 HARNESS — TREE={tree}")
        print("=" * 72)
        c_bin = compile_c_harness(tree)
        res = subprocess.run(
            [sys.executable, os.path.abspath(__file__), "--child", tree, c_bin],
            capture_output=True,
            text=True,
        )
        print(res.stdout, end="")
        if res.returncode != 0:
            print("STDERR:\n" + res.stderr)
            sys.exit(res.returncode)


if __name__ == "__main__":
    main()
