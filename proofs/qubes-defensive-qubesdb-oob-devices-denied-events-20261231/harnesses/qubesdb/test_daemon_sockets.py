#!/usr/bin/env python3
"""Local socket tests for qubesdb-daemon.

Builds the daemon from REPO (default: the work tree) with a stub vchan and a
path shim that moves /var/run/qubes into a temporary directory, starts it as
the dom0 daemon of a "dom0" peer and exercises the local read-write and
read-only sockets.

Every check bounds its waiting with a socket timeout. A daemon that blocks on
one client makes the other client time out, which is the failure these tests
look for.

Usage: test_daemon_sockets.py [--sanitize]
"""
import os
import shutil
import signal
import socket
import struct
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.environ.get("QDB_REPO", os.path.abspath(os.path.join(HERE, "../../../work/qubes-core-qubesdb")))

HDR_FMT = "<B64s3sI"
HDR_SIZE = struct.calcsize(HDR_FMT)
assert HDR_SIZE == 72
QDB_CMD_READ, QDB_CMD_WRITE, QDB_CMD_RM, QDB_CMD_WATCH = 0, 1, 4, 5
QDB_RESP_OK, QDB_RESP_ERROR_NOENT, QDB_RESP_READ, QDB_RESP_WATCH = 7, 8, 10, 13
TIMEOUT = 1.0


def pack_hdr(cmd, path, data_len=0):
    return struct.pack(HDR_FMT, cmd, path.ljust(64, b"\0")[:64], b"\0\0\0", data_len)


def recv_exact(sock, size):
    data = b""
    while len(data) < size:
        chunk = sock.recv(size - len(data))
        if not chunk:
            raise EOFError("connection closed")
        data += chunk
    return data


def read_response(sock):
    hdr = struct.unpack(HDR_FMT, recv_exact(sock, HDR_SIZE))
    return hdr[0], recv_exact(sock, hdr[3])


def connect(path):
    sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    sock.settimeout(TIMEOUT)
    sock.connect(path)
    return sock


class Build:
    def __init__(self, sanitize):
        self.tmp = tempfile.mkdtemp(prefix="qdb_build_")
        inc = os.path.join(self.tmp, "inc")
        os.makedirs(inc)
        shutil.copy(f"{REPO}/fuzz/libvchan.h", inc)
        self.binary = os.path.join(self.tmp, "qubesdb-daemon")
        flags = ["-O1", "-g", "-Wall", "-Wextra", "-Wno-sign-compare",
                 "-Wno-unused-parameter", "-Werror"]
        if sanitize:
            flags += ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]
        subprocess.check_call(
            ["gcc", *flags, f"-I{REPO}/include", f"-I{REPO}/daemon", f"-I{inc}",
             f"{REPO}/daemon/db-daemon.c", f"{REPO}/daemon/db-cmds.c",
             f"{REPO}/daemon/db-core.c", f"{REPO}/daemon/buffer.c",
             f"{HERE}/libvchan_stub.c", "-o", self.binary])
        self.shim = os.path.join(self.tmp, "path_shim.so")
        subprocess.check_call(["gcc", "-shared", "-fPIC", f"{HERE}/path_shim.c",
                               "-ldl", "-o", self.shim])
        self.tools = os.path.join(self.tmp, "tools")
        os.makedirs(self.tools)
        cmd = os.path.join(self.tools, "qubesdb-cmd")
        subprocess.check_call(
            ["gcc", "-O1", "-g", "-Wall", "-Wextra", "-Werror", f"-I{REPO}/include",
             f"{REPO}/client/qubesdb-cmd.c", f"{REPO}/client/qdb-client.c", "-o", cmd])
        for name in ("read", "write", "rm", "list", "multiread", "watch"):
            os.symlink(cmd, os.path.join(self.tools, f"qubesdb-{name}"))


class Daemon:
    def __init__(self, build):
        self.tmp = tempfile.mkdtemp(prefix="qdb_sock_")
        os.makedirs(os.path.join(self.tmp, "run"))
        os.makedirs(os.path.join(self.tmp, "log"))
        env = dict(os.environ, LD_PRELOAD=build.shim, QDB_TMP_ROOT=self.tmp,
                   ASAN_OPTIONS="verify_asan_link_order=0:detect_leaks=0")
        self.env = env
        self.tools = build.tools
        subprocess.check_call([build.binary, "0", "dom0"], env=env)
        with open(os.path.join(self.tmp, "run", "qubesdb.dom0.pid")) as pidfile:
            self.pid = int(pidfile.read())
        self.rw = os.path.join(self.tmp, "run", "qubesdb.dom0.sock")
        self.ro = os.path.join(self.tmp, "run", "qubesdb.dom0.ro.sock")

    def alive(self):
        try:
            os.kill(self.pid, 0)
            return True
        except ProcessLookupError:
            return False

    def stop(self):
        try:
            os.kill(self.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        shutil.rmtree(self.tmp, ignore_errors=True)


def write_key(sock, path, value):
    sock.sendall(pack_hdr(QDB_CMD_WRITE, path, len(value)) + value)
    assert read_response(sock)[0] == QDB_RESP_OK


def read_key(sock, path):
    sock.sendall(pack_hdr(QDB_CMD_READ, path))
    kind, data = read_response(sock)
    assert kind == QDB_RESP_READ, kind
    return data


def test_baseline(d):
    rw = connect(d.rw)
    write_key(rw, b"/test", b"hello")
    assert read_key(rw, b"/test") == b"hello"
    rw.close()


def test_stalled_ro_client_does_not_block(d):
    """One byte on the world-accessible socket must not freeze the daemon."""
    assert oct(os.stat(d.ro).st_mode & 0o777) == "0o666"
    rw = connect(d.rw)
    write_key(rw, b"/test", b"hello")
    stalled = connect(d.ro)
    stalled.sendall(b"\0")
    # the daemon accepts the connection after one loop and reads from it in the next
    for _ in range(3):
        assert read_key(rw, b"/test") == b"hello", "daemon blocked by the ro client"
    stalled.close()
    rw.close()


def test_header_in_pieces(d):
    rw, other = connect(d.rw), connect(d.rw)
    write_key(rw, b"/pieces", b"value")
    msg = pack_hdr(QDB_CMD_READ, b"/pieces")
    for start in range(0, HDR_SIZE - 1, 9):
        rw.sendall(msg[start:start + 9][: HDR_SIZE - 1 - start])
        assert read_key(other, b"/pieces") == b"value"
    rw.sendall(msg[HDR_SIZE - 1:])
    kind, data = read_response(rw)
    assert (kind, data) == (QDB_RESP_READ, b"value")
    rw.close()
    other.close()


def test_data_in_pieces(d):
    rw, other = connect(d.rw), connect(d.rw)
    value = bytes(range(33, 126)) * 20
    msg = pack_hdr(QDB_CMD_WRITE, b"/big", len(value)) + value
    cut = HDR_SIZE + len(value) // 2
    rw.sendall(msg[:cut])
    other.sendall(pack_hdr(QDB_CMD_READ, b"/big"))
    assert read_response(other)[0] == QDB_RESP_ERROR_NOENT, "partial write applied"
    rw.sendall(msg[cut:])
    assert read_response(rw)[0] == QDB_RESP_OK
    assert read_key(other, b"/big") == value
    rw.close()
    other.close()


def test_pipelined_messages(d):
    rw = connect(d.rw)
    batch = b"".join(pack_hdr(QDB_CMD_WRITE, b"/p%d" % i, 1) + b"x" for i in range(5))
    batch += pack_hdr(QDB_CMD_READ, b"/p3")
    rw.sendall(batch)
    for _ in range(5):
        assert read_response(rw)[0] == QDB_RESP_OK
    assert read_response(rw) == (QDB_RESP_READ, b"x")
    rw.close()


def test_oversize_message_drops_client(d):
    rw, other = connect(d.rw), connect(d.rw)
    rw.sendall(pack_hdr(QDB_CMD_WRITE, b"/huge", 0x7fffffff))
    try:
        assert rw.recv(1) == b"", "client was answered instead of dropped"
    except ConnectionResetError:
        pass
    assert d.alive()
    write_key(other, b"/after", b"ok")
    rw.close()
    other.close()


def test_client_that_never_reads_does_not_block(d):
    """Responses queue up for a client that does not read them."""
    rw, other = connect(d.rw), connect(d.rw)
    value = b"v" * 3000
    write_key(other, b"/blob", value)
    greedy = connect(d.rw)
    request = pack_hdr(QDB_CMD_READ, b"/blob")
    greedy.setblocking(False)
    sent = 0
    try:
        while sent < 3000:
            greedy.send(request)
            sent += 1
    except BlockingIOError:
        pass
    assert sent > 100
    assert read_key(rw, b"/blob") == value, "daemon blocked by a client that never reads"
    greedy.close()
    rw.close()
    other.close()


def run_tool(d, name, *args):
    proc = subprocess.run([os.path.join(d.tools, f"qubesdb-{name}"), *args], env=d.env,
                          text=True, capture_output=True, timeout=5)
    assert proc.returncode == 0, (name, proc.stderr)
    return proc.stdout


def test_client_tools(d):
    run_tool(d, "write", "/tools/a", "one")
    run_tool(d, "write", "/tools/b", "two")
    assert run_tool(d, "read", "/tools/a").strip() == "one"
    assert run_tool(d, "list", "/tools/").split() == ["a", "b"]
    assert run_tool(d, "multiread", "/tools/").split("\n")[1] == "b = two"
    run_tool(d, "rm", "/tools/a")
    assert run_tool(d, "list", "/tools/").split() == ["b"]


def test_watch_notification(d):
    watcher, writer = connect(d.rw), connect(d.rw)
    watcher.sendall(pack_hdr(QDB_CMD_WATCH, b"/watched"))
    assert read_response(watcher)[0] == QDB_RESP_OK
    write_key(writer, b"/watched", b"x")
    hdr = struct.unpack(HDR_FMT, recv_exact(watcher, HDR_SIZE))
    assert hdr[0] == QDB_RESP_WATCH and hdr[1].rstrip(b"\0") == b"/watched"
    watcher.close()
    writer.close()


def test_client_reset_mid_message(d):
    rw, other = connect(d.rw), connect(d.rw)
    rw.sendall(pack_hdr(QDB_CMD_WRITE, b"/cut", 10)[:40])
    rw.close()
    write_key(other, b"/alive", b"yes")
    other.close()
    assert d.alive()


TESTS = [v for k, v in sorted(globals().items()) if k.startswith("test_")]


def main():
    build = Build("--sanitize" in sys.argv[1:])
    failed = 0
    try:
        for test in TESTS:
            d = Daemon(build)
            try:
                test(d)
                if not d.alive():
                    raise AssertionError("daemon exited")
                print(f"PASS {test.__name__}")
            except (AssertionError, EOFError, socket.timeout, OSError) as exc:
                failed += 1
                print(f"FAIL {test.__name__}: {type(exc).__name__}: {exc}")
            finally:
                d.stop()
    finally:
        shutil.rmtree(build.tmp, ignore_errors=True)
    print(f"{len(TESTS) - failed} passed, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
