#!/usr/bin/env python3
"""
dom0 QubesDB live test driver for Trace 44:
  - Manages per-VM qubesdb-daemon for throwaway t44-qdb-vm ONLY (never touches /usr!)
  - Verifies /proc/<pid>/exe SHA-256 for every tested daemon and SHA-256 of client/library binaries
  - Drives guest t44_guest_qdb_vchan.py over qvm-run for #11322 and Pass-2 Q1/Q2
  - Exercises Pass-2 local socket Q1 (CMD_RM "") and WATCH/UNWATCH carrying data
  - Exercises s6 fixes (qubesdb-cmd -r -e argv NUL corruption, python3-qubesdb
    stale ENOENT -> EINVAL, and libqubesdb.so wire protocol EPROTO checks)
"""
import hashlib
import os
import signal
import socket
import struct
import subprocess
import sys
import time

TYPE_NAMES = {
    0: "QDB_CMD_READ",
    1: "QDB_CMD_WRITE",
    2: "QDB_CMD_MULTIREAD",
    3: "QDB_CMD_LIST",
    4: "QDB_CMD_RM",
    5: "QDB_CMD_WATCH",
    6: "QDB_CMD_UNWATCH",
    7: "QDB_RESP_OK",
    8: "QDB_RESP_ERROR_NOENT",
    9: "QDB_RESP_ERROR",
    10: "QDB_RESP_READ",
    11: "QDB_RESP_MULTIREAD",
    12: "QDB_RESP_LIST",
    13: "QDB_RESP_WATCH",
}


def make_hdr(msg_type: int, path: bytes, data_len: int = 0) -> bytes:
    b = bytearray(72)
    b[0] = msg_type
    b[1 : 1 + len(path)] = path
    struct.pack_into("<I", b, 68, data_len)
    return bytes(b)


def stop_vm_qdb(vmname: str):
    pidfile = f"/var/run/qubes/qubesdb.{vmname}.pid"
    if os.path.exists(pidfile):
        try:
            pid = int(open(pidfile, "r", encoding="utf-8").read().strip())
            os.kill(pid, signal.SIGTERM)
            for _ in range(30):
                if not os.path.exists(f"/proc/{pid}"):
                    break
                time.sleep(0.05)
        except Exception:
            pass
    subprocess.run(["pkill", "-9", "-f", rf"qubesdb-daemon.*[[:space:]]{vmname}$"], check=False)
    for ext in ("pid", "sock"):
        try:
            os.unlink(f"/var/run/qubes/qubesdb.{vmname}.{ext}")
        except FileNotFoundError:
            pass


def start_vm_qdb(vmname: str, domid: int, daemon_bin: str, lib_dir: str, tag: str) -> int:
    stop_vm_qdb(vmname)
    log_path = f"/var/log/qubes/qubesdb.{vmname}.log"
    try:
        os.unlink(log_path)
    except FileNotFoundError:
        pass
    cmd = ["runuser", "-u", "user", "-g", "qubes", "--", "env"]
    if lib_dir != "-":
        cmd.append(f"LD_LIBRARY_PATH={lib_dir}")
    cmd.extend([daemon_bin, str(domid), vmname])
    subprocess.run(cmd, check=True)

    pidfile = f"/var/run/qubes/qubesdb.{vmname}.pid"
    pid = int(open(pidfile, "r", encoding="utf-8").read().strip())
    exe = os.readlink(f"/proc/{pid}/exe")
    sha = hashlib.sha256(open(f"/proc/{pid}/exe", "rb").read()).hexdigest()
    print(f"[{tag}] active_qdb_pid={pid} exe={exe} sha256={sha}", flush=True)
    return pid


def sock_query_read(vmname: str, key: bytes):
    sock_path = f"/var/run/qubes/qubesdb.{vmname}.sock"
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(3.0)
    s.connect(sock_path)
    try:
        s.sendall(make_hdr(0, key, 0))
        rh = s.recv(72)
        rtype = rh[0]
        dlen = struct.unpack_from("<I", rh, 68)[0]
        val = s.recv(dlen) if dlen else b""
        return rtype, val
    finally:
        s.close()


def run_11322(vmname: str, domid: int, daemon_bin: str, daemon_lib: str, write_bin: str, write_lib: str, key_val: str, tag: str):
    start_vm_qdb(vmname, domid, daemon_bin, daemon_lib, tag)
    guest = subprocess.Popen(
        ["qvm-run", "-p", "-u", "root", "--no-gui", vmname, "python3 /tmp/t44_guest_qdb_vchan.py tap_11322"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )
    try:
        while True:
            line = guest.stdout.readline()
            if not line:
                raise RuntimeError("guest EOF before SYNC_READY")
            line = line.rstrip("\r\n")
            print(f"[{tag}] {line}", flush=True)
            if "SYNC_READY" in line:
                break

        wenv = dict(os.environ)
        if write_lib != "-":
            wenv["LD_LIBRARY_PATH"] = write_lib
        w_sha = hashlib.sha256(open(write_bin, "rb").read()).hexdigest()
        lib_file = "/usr/lib64/libqubesdb.so" if write_lib == "-" else os.path.join(write_lib, "libqubesdb.so")
        l_sha = hashlib.sha256(open(lib_file, "rb").read()).hexdigest()
        print(f"[{tag}] dom0 client write: bin={write_bin}({w_sha[:16]}) lib={lib_file}({l_sha[:16]})", flush=True)
        subprocess.run([write_bin, "-d", vmname, "/live-audit/test-key", key_val], env=wenv, check=True)

        while True:
            line = guest.stdout.readline()
            if not line:
                break
            line = line.rstrip("\r\n")
            print(f"[{tag}] {line}", flush=True)
            if "GOT_REPLICATION_FRAME" in line:
                break
        guest.wait(timeout=5)
    finally:
        if guest.poll() is None:
            guest.kill()


def run_pass2(vmname: str, domid: int, daemon_bin: str, daemon_lib: str, tag: str):
    start_vm_qdb(vmname, domid, daemon_bin, daemon_lib, tag)
    guest = subprocess.Popen(
        ["qvm-run", "-p", "-u", "root", "--no-gui", vmname, "python3 /tmp/t44_guest_qdb_vchan.py pass2_q1_q2"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )
    try:
        while True:
            line = guest.stdout.readline()
            if not line:
                raise RuntimeError("guest EOF before Q2_DONE")
            line = line.rstrip("\r\n")
            print(f"[{tag}] {line}", flush=True)
            if "Q2_DONE" in line:
                break

        rt, val = sock_query_read(vmname, b"/pass2/q2-smuggled")
        print(
            f"[{tag}] dom0 DB check /pass2/q2-smuggled => resp={TYPE_NAMES.get(rt, '?')}({rt}) val={val!r}",
            flush=True,
        )
        guest.stdin.write("QUIT\n")
        guest.stdin.flush()
        guest.wait(timeout=5)
    finally:
        if guest.poll() is None:
            guest.kill()

    # Local client UNIX socket Pass-2 tests: Q1 (CMD_RM "") and WATCH / UNWATCH carrying data
    sock_path = f"/var/run/qubes/qubesdb.{vmname}.sock"

    # Socket Test 1: CMD_RM with empty path ""
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(3.0)
    s.connect(sock_path)
    s.sendall(make_hdr(1, b"/pass2/keep", 6) + b"intact")
    assert s.recv(72)[0] == 7
    s.sendall(make_hdr(4, b"", 0))
    rm_empty_resp = s.recv(72)[0]
    s.close()
    rt_keep, val_keep = sock_query_read(vmname, b"/pass2/keep")
    print(
        f"[{tag}] [SOCKET-Q1] CMD_RM path='' => resp={TYPE_NAMES.get(rm_empty_resp, '?')}({rm_empty_resp}) "
        f"/pass2/keep={val_keep!r}",
        flush=True,
    )

    # Socket Test 2: CMD_WATCH carrying data_len=78 (smuggled CMD_WRITE /pass2/watch-smuggled = DESYNC)
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(3.0)
    s.connect(sock_path)
    smug_w = make_hdr(1, b"/pass2/watch-smuggled", 6) + b"DESYNC"
    assert len(smug_w) == 78
    s.sendall(make_hdr(5, b"/pass2/w", len(smug_w)) + smug_w)
    w_resp = s.recv(72)[0]
    time.sleep(0.15)
    s.close()
    rt_ws, val_ws = sock_query_read(vmname, b"/pass2/watch-smuggled")
    print(
        f"[{tag}] [SOCKET-WATCH-DATA] CMD_WATCH data_len=78 => resp={TYPE_NAMES.get(w_resp, '?')}({w_resp}) "
        f"/pass2/watch-smuggled={TYPE_NAMES.get(rt_ws, '?')}:{val_ws!r}",
        flush=True,
    )

    # Socket Test 3: CMD_UNWATCH carrying data_len=4 + valid WATCH/UNWATCH with data_len=0
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(3.0)
    s.connect(sock_path)
    s.sendall(make_hdr(5, b"/pass2/wvalid", 0))
    wv_ok = s.recv(72)[0]
    s.sendall(make_hdr(6, b"/pass2/wvalid", 4) + b"ABCD")
    uw_bad = s.recv(72)[0]
    s.sendall(make_hdr(6, b"/pass2/wvalid", 0))
    uw_ok = s.recv(72)[0]
    s.close()
    print(
        f"[{tag}] [SOCKET-UNWATCH-DATA] valid_WATCH={TYPE_NAMES.get(wv_ok, '?')}({wv_ok}) "
        f"UNWATCH(data_len=4)={TYPE_NAMES.get(uw_bad, '?')}({uw_bad}) "
        f"valid_UNWATCH(data_len=0)={TYPE_NAMES.get(uw_ok, '?')}({uw_ok})",
        flush=True,
    )

    log_path = f"/var/log/qubes/qubesdb.{vmname}.log"
    if os.path.exists(log_path):
        lines = [ln.strip() for ln in open(log_path, "r", encoding="utf-8", errors="replace").read().splitlines() if ln.strip()]
        print(f"[{tag}] daemon_log ({log_path}): {lines}", flush=True)


def run_s6(vmname: str, bin_dir: str, lib_dir: str, py_dir: str, spy_so: str, wire_probe: str, tag: str):
    qread = os.path.join(bin_dir, "qubesdb-read")
    qcmd = os.path.join(bin_dir, "qubesdb-cmd")
    libso = os.path.join(lib_dir, "libqubesdb.so")
    pyso_list = [f for f in os.listdir(py_dir) if f.startswith("qubesdb") and f.endswith(".so")]
    pyso = os.path.join(py_dir, pyso_list[0])
    print(
        f"[{tag}] binaries: qubesdb-cmd={hashlib.sha256(open(qcmd,'rb').read()).hexdigest()[:16]} "
        f"libqubesdb.so={hashlib.sha256(open(libso,'rb').read()).hexdigest()[:16]} "
        f"python_ext={hashlib.sha256(open(pyso,'rb').read()).hexdigest()[:16]}",
        flush=True,
    )

    # s6-1: qubesdb-read -d <vmname> -r -e DEFVAL /s6/missing (argv NUL-terminator check via LD_PRELOAD)
    env1 = dict(os.environ, LD_LIBRARY_PATH=lib_dir, LD_PRELOAD=spy_so)
    p1 = subprocess.run(
        [qread, "-d", vmname, "-r", "-e", "DEFVAL", "/s6/missing"],
        env=env1,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    print(
        f"[{tag}] [S6-1-ARGV] rc={p1.returncode} stdout={p1.stdout!r} spy={p1.stderr.strip()}",
        flush=True,
    )

    # s6-2: python3-qubesdb stale errno == ENOENT -> None vs qubesdb.Error(22, 'Invalid argument')
    env2 = dict(os.environ, LD_LIBRARY_PATH=lib_dir, PYTHONPATH=py_dir)
    py_script = (
        "import qubesdb, sys\n"
        f"db = qubesdb.QubesDB({vmname!r})\n"
        "r_missing = db.read('/s6/nonexistent_key')\n"
        "try:\n"
        "    r_invalid = db.read('invalid_relative_path')\n"
        "    print(f'missing={r_missing!r} invalid_path_returned={r_invalid!r} (NO_EXCEPTION — bug: stale ENOENT masked EINVAL)')\n"
        "except qubesdb.Error as exc:\n"
        "    print(f'missing={r_missing!r} invalid_path_raised=qubesdb.Error{exc.args}')\n"
    )
    p2 = subprocess.run(["python3", "-c", py_script], env=env2, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=True)
    print(f"[{tag}] [S6-2-PYTHON-ERRNO] {p2.stdout.strip()}", flush=True)

    # s6-3: libqubesdb.so defensive wire protocol bounds & bad response type checks (no security impact: daemon enforces QDB_MAX_DATA=3072)
    env3 = dict(os.environ, LD_LIBRARY_PATH=lib_dir)
    p3 = subprocess.run([wire_probe], env=env3, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=True)
    for ln in p3.stdout.strip().splitlines():
        print(f"[{tag}] {ln}", flush=True)


if __name__ == "__main__":
    sub = sys.argv[1]
    if sub == "run_11322":
        run_11322(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5], sys.argv[6], sys.argv[7], sys.argv[8], sys.argv[9])
    elif sub == "run_pass2":
        run_pass2(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5], sys.argv[6])
    elif sub == "run_s6":
        run_s6(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5], sys.argv[6], sys.argv[7], sys.argv[8])
    elif sub == "start_qdb":
        start_vm_qdb(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5], sys.argv[6])
    elif sub == "stop_qdb":
        stop_vm_qdb(sys.argv[2])
    else:
        raise SystemExit(f"Unknown subcommand: {sub}")
