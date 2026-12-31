#!/usr/bin/env python3
"""Mock QMP server for add-fd and a driver that checks what add-fd does.

usage: add_fd_server.py ADD_FD_BINARY READ_UNTIL EXPECT_EARLY_EXIT
Runs add-fd against a UNIX socket for three scripted conversations and
prints one line per case. EXPECT_EARLY_EXIT is "yes" for the base binary,
whose defects the cases show, and "no" for the patched one.
"""
import os
import select
import socket
import subprocess
import sys
import tempfile

binary, token, base_mode = sys.argv[1], sys.argv[2], sys.argv[3] == "yes"
CRLF = b"\r\n"
GREETING = (b'{"QMP": {"version": {"qemu": {"micro": 0, "minor": 2, "major": 4}, '
            b'"package": "Debian 1:4.2.0-42"}, "capabilities": ["oob"]}}' + CRLF)
HELLO_REPLY = b'{"return": {}, "id": 1}' + CRLF
ADDFD_REPLY = b'{"return": {"fdset-id": 1, "fd": 3}, "id": 42}' + CRLF
MESSAGE = (b'{"execute":"qmp_capabilities","id":1}' + CRLF +
           b'{"execute":"add-fd", "arguments": { "fdset-id": 1 }, "id":42 }' + CRLF)
failures = []


def check(name, ok, detail):
    print(("ok   " if ok else "FAIL ") + name + ": " + detail)
    if not ok:
        failures.append(name)


def read_until(fd, needle, timeout=10):
    """Read from an fd until needle shows up in the bytes read."""
    data = b""
    while needle not in data:
        if not select.select([fd], [], [], timeout)[0]:
            raise SystemExit("timeout waiting for %r, got %r" % (needle, data))
        chunk = os.read(fd, 4096)
        if not chunk:
            break
        data += chunk
    return data


def start(td, name):
    path = os.path.join(td, name + ".sock")
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(path)
    srv.listen(1)
    proc = subprocess.Popen([binary, path, os.path.join(td, "payload"), MESSAGE, token],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    conn, _ = srv.accept()
    return srv, conn, proc


def finish(conn, proc, wait=10):
    """Close the server side and return (exit code, stdout)."""
    conn.close()
    try:
        out, err = proc.communicate(timeout=wait)
    except subprocess.TimeoutExpired:
        proc.kill()
        out, err = proc.communicate()
        return None, out
    return proc.returncode, out


with tempfile.TemporaryDirectory(dir="/tmp") as td:
    with open(os.path.join(td, "payload"), "w") as f:
        f.write("x")

    # 1. the greeting contains the token; the replies come afterwards
    srv, conn, proc = start(td, "greeting")
    conn.sendall(GREETING)
    read_until(proc.stdout.fileno(), b"4.2.0-42")      # add-fd printed it
    got = conn.recv(4096)                               # the message add-fd sent
    check("greeting: add-fd sent both commands", b'"id":42' in got, "%d bytes" % len(got))
    conn.sendall(HELLO_REPLY + ADDFD_REPLY)
    try:
        rc = proc.wait(timeout=2)
        out = proc.stdout.read()
    except subprocess.TimeoutExpired:
        rc, out = None, b""
    if base_mode:
        # the base binary stops at the greeting, before it printed the replies
        check("greeting: base add-fd stops at the greeting", rc == 0 and b'"id": 42' not in out,
              "exit %s, replies printed: %s" % (rc, b'"id": 42' in out))
    else:
        check("greeting: add-fd waits for the add-fd reply and exits 0",
              rc == 0 and b'"id": 42' in out, "exit %s, reply printed: %s" % (rc, b'"id": 42' in out))
    if rc is None:
        proc.kill()
        proc.communicate()
    srv.close()

    # 2. the reply arrives in two pieces, and the token is cut in the middle
    srv, conn, proc = start(td, "split")
    conn.sendall(GREETING.replace(b"-42", b"-41"))
    read_until(proc.stdout.fileno(), b"4.2.0-41")
    conn.recv(4096)
    conn.sendall(HELLO_REPLY + b'{"return": {"fdset-id": 1, "fd": 3}, "id": 4')
    read_until(proc.stdout.fileno(), b'"id": 4')       # add-fd read the first piece
    conn.sendall(b"2}" + CRLF)
    try:
        rc = proc.wait(timeout=2)
    except subprocess.TimeoutExpired:
        rc = None
    if base_mode:
        check("split: base add-fd keeps waiting after the full reply", rc is None,
              "still running after 2 s" if rc is None else "exit %s" % rc)
        proc.kill()
        proc.communicate()
    else:
        check("split: add-fd exits 0 once the line is complete", rc == 0, "exit %s" % rc)
        proc.communicate()
    conn.close()
    srv.close()

    # 3. a reply without the id does not end the wait; EOF does, with exit 0
    srv, conn, proc = start(td, "eof")
    conn.sendall(GREETING.replace(b"-42", b"-41") + b'{"return": {}, "id": 1}' + CRLF)
    read_until(proc.stdout.fileno(), b'"id": 1}')
    conn.recv(4096)                                     # unread data would reset the connection
    rc, out = finish(conn, proc)
    check("eof: add-fd ends at EOF without the id", rc == 0, "exit %s" % rc)
    srv.close()

    # 4. a socket path of 108 bytes or more is refused (the patched binary only)
    if not base_mode:
        long_path = os.path.join(td, "x" * 120)
        r = subprocess.run([binary, long_path, os.path.join(td, "payload"), MESSAGE],
                           capture_output=True, text=True)
        check("path: a socket path that does not fit is refused",
              r.returncode == 1 and "too long" in r.stderr, "exit %d" % r.returncode)

sys.exit(1 if failures else 0)
