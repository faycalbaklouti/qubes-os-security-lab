#!/usr/bin/env python3
import os, sys, time, struct, signal, socket, tempfile, subprocess

MSG_HELLO = 0x300

def check_qrexec_msg_id(qroot):
    txt = open(os.path.join(qroot, "libqrexec/qrexec.h")).read()
    val = 0x200
    for line in txt.splitlines():
        s = line.strip().split("/*")[0].split("//")[0].strip().rstrip(",")
        if "=" in s and "0x" in s:
            k, v = [x.strip() for x in s.split("=", 1)]
            if v.startswith("0x"):
                try: val = int(v, 16)
                except ValueError: pass
            if k == "MSG_TRIGGER_SERVICE3":
                return val
        elif s.startswith("MSG_"):
            val += 1
            if s == "MSG_TRIGGER_SERVICE3":
                return val
    return 0x212

def recv_exact(conn, n):
    buf = b""
    while len(buf) < n:
        chunk = conn.recv(n - len(buf))
        if not chunk:
            raise EOFError("short recv")
        buf += chunk
    return buf

def test_ver(ver, bin_path, qroot):
    msg_trig3 = check_qrexec_msg_id(qroot)
    print(f"[{ver}] MSG_TRIGGER_SERVICE3=0x{msg_trig3:x}")

    with tempfile.TemporaryDirectory() as td:
        sock_dir = os.path.join(td, "qsock")
        os.makedirs(sock_dir)

        env_ctrl = dict(os.environ)
        env_ctrl["QREXEC_STARTUP_TIMEOUT"] = "1"
        env_ctrl["MOCK_VCHAN_CONNECT_MODE"] = "never"
        env_ctrl["ASAN_OPTIONS"] = "detect_leaks=0"
        t0 = time.monotonic()
        p_ctrl = subprocess.run(
            [bin_path, "-D", "--socket-dir", sock_dir, "-u", "11111111-1111-1111-1111-111111111111", "42", "untrusted"],
            env=env_ctrl, capture_output=True, text=True, timeout=6
        )
        dt_ctrl = time.monotonic() - t0
        print(f"[{ver}] 10a control (no vchan connect, QREXEC_STARTUP_TIMEOUT=1): rc={p_ctrl.returncode}, elapsed={dt_ctrl:.2f}s")
        assert p_ctrl.returncode == 3 and 0.8 <= dt_ctrl <= 3.5

        vchan_sock = os.path.join(td, "vchan10a.sock")
        srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv.bind(vchan_sock)
        srv.listen(4)
        srv.settimeout(5.0)

        env_hang = dict(os.environ)
        env_hang["QREXEC_STARTUP_TIMEOUT"] = "1"
        env_hang["MOCK_VCHAN_SOCK"] = vchan_sock
        env_hang["ASAN_OPTIONS"] = "detect_leaks=0"
        env_hang.pop("MOCK_VCHAN_CONNECT_MODE", None)

        t1 = time.monotonic()
        proc = subprocess.Popen(
            [bin_path, "-D", "--socket-dir", sock_dir, "-u", "11111111-1111-1111-1111-111111111111", "42", "untrusted"],
            env=env_hang, stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True
        )
        conn, _ = srv.accept()
        time.sleep(2.5)
        still_running = (proc.poll() is None)
        dt_hang = time.monotonic() - t1
        os.killpg(os.getpgid(proc.pid), signal.SIGKILL)
        _, stderr_hang = proc.communicate(timeout=3)
        conn.close()
        srv.close()
        print(f"[{ver}] 10a repro (vchan connected, MSG_HELLO withheld, QREXEC_STARTUP_TIMEOUT=1): wedged_after={dt_hang:.2f}s, still_running={still_running}")
        assert still_running is True and dt_hang >= 2.4

        pids_dir = os.path.join(td, "pids")
        os.makedirs(pids_dir)
        slow_pol = os.path.join(td, "slow_policy.py")
        with open(slow_pol, "w") as f:
            f.write(f"#!/usr/bin/env python3\nimport os, time\nopen(os.path.join({pids_dir!r}, str(os.getpid())), 'w').write('alive')\ntime.sleep(20)\n")
        os.chmod(slow_pol, 0o755)

        vchan2 = os.path.join(td, "vchan10b.sock")
        srv2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv2.bind(vchan2)
        srv2.listen(4)
        srv2.settimeout(5.0)

        env_b = dict(os.environ)
        env_b["QREXEC_STARTUP_TIMEOUT"] = "3"
        env_b["MOCK_VCHAN_SOCK"] = vchan2
        env_b["ASAN_OPTIONS"] = "detect_leaks=0"
        env_b.pop("MOCK_VCHAN_CONNECT_MODE", None)

        sock_dir2 = os.path.join(td, "qsock2")
        os.makedirs(sock_dir2)
        proc2 = subprocess.Popen(
            [bin_path, "-D", "-q", "--socket-dir", sock_dir2, "-p", slow_pol, "-u", "22222222-2222-2222-2222-222222222222", "43", "untrusted2"],
            env=env_b, stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True
        )
        try:
            c1, _ = srv2.accept()
            c1.sendall(struct.pack("<III", MSG_HELLO, 4, 4))
            hdr_r = recv_exact(c1, 8)
            htype, hlen = struct.unpack("<II", hdr_r)
            assert htype == MSG_HELLO and hlen == 4
            _ = recv_exact(c1, 4)

            def send_trig(conn_sock, ident_str, svc_str):
                tgt = b"dom0".ljust(64, b"\x00")
                ident = ident_str.encode("ascii").ljust(32, b"\x00")
                svc = svc_str.encode("ascii") + b"\x00"
                body = tgt + ident + svc
                conn_sock.sendall(struct.pack("<II", msg_trig3, len(body)) + body)

            for i in range(4):
                send_trig(c1, f"SOCKET{i}", "test.Slow")

            deadline = time.monotonic() + 4.0
            while len(os.listdir(pids_dir)) < 4 and time.monotonic() < deadline:
                time.sleep(0.05)
            wave1_pids = sorted(int(x) for x in os.listdir(pids_dir))
            print(f"[{ver}] 10b wave1 (before handle_agent_restart): spawned_policy_children={len(wave1_pids)} pids={wave1_pids}")
            assert len(wave1_pids) == 4

            c1.close()
            c2, _ = srv2.accept()
            c2.sendall(struct.pack("<III", MSG_HELLO, 4, 4))
            htype2, hlen2 = struct.unpack("<II", recv_exact(c2, 8))
            assert htype2 == MSG_HELLO and hlen2 == 4
            _ = recv_exact(c2, 4)

            alive_wave1 = []
            for pid in wave1_pids:
                try:
                    os.kill(pid, 0)
                    alive_wave1.append(pid)
                except ProcessLookupError:
                    pass

            for i in range(4, 8):
                send_trig(c2, f"SOCKET{i}", "test.Slow")
            deadline = time.monotonic() + 4.0
            while len(os.listdir(pids_dir)) < 8 and time.monotonic() < deadline:
                time.sleep(0.05)
            all_pids = sorted(int(x) for x in os.listdir(pids_dir))
            alive_total = []
            for pid in all_pids:
                try:
                    os.kill(pid, 0)
                    alive_total.append(pid)
                except ProcessLookupError:
                    pass
            c2.close()
            print(f"[{ver}] 10b after handle_agent_restart: wave1_still_alive={len(alive_wave1)}/4, total_concurrent_alive_children={len(alive_total)}/8")
            assert len(alive_wave1) == 4
            assert len(alive_total) == 8
        finally:
            try:
                os.killpg(os.getpgid(proc2.pid), signal.SIGKILL)
            except ProcessLookupError:
                pass
            _, err2 = proc2.communicate(timeout=3)
            srv2.close()
            err2_txt = err2.decode(errors="replace")
            assert "AddressSanitizer" not in err2_txt and "UndefinedBehaviorSanitizer" not in err2_txt
        print(f"[{ver}] PASS: reproduced 10a (handle_agent_hello bypasses QREXEC_STARTUP_TIMEOUT) and 10b (handle_agent_restart leaks policy children) with ASan/UBSan clean")

if __name__ == "__main__":
    test_ver(sys.argv[1], sys.argv[2], sys.argv[3])
