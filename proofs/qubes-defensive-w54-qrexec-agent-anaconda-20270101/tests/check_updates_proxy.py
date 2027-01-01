#!/usr/bin/env python3
"""Run the shipped tinyproxy-updates.conf + updates-blacklist in a private
network namespace and probe which Host values the filter stops.

usage: unshare -mn python3 check_updates_proxy.py <agent-linux tree>

The mount namespace keeps the /etc/hosts override below private.

Everything listens inside the namespace; nothing leaves the machine.
"""
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time

TREE = os.path.abspath(sys.argv[1])
TINYPROXY = os.environ.get("TINYPROXY", "tinyproxy")
SECRET = b"LOOPBACK-ONLY-SERVICE"
PROXY = ("127.0.0.1", 8082)
EXTERNAL = "192.0.2.10"     # stands in for a repository mirror
DOWNSTREAM = "10.137.0.5"   # an address of a downstream qube

BLOCKED = [
    "127.0.0.1", "127.0.0.2", "127.1", "127.255.255.254",
    "localhost", "LOCALHOST", "localhost.", "localhost.localdomain",
    "foo.localhost", "ip6-localhost", "ip6-loopback", "localhost6",
    "0.0.0.0", "0", "0x7f.1", "0x7f000001", "0177.0.0.1", "2130706433",
    "[::1]", "[0:0:0:0:0:0:0:1]", "[::]", "[::ffff:127.0.0.1]",
    "[::ffff:7f00:1]", "[::127.0.0.1]", "[::ffff:0.0.0.0]",
    "10.137.255.254", "127.0.0.1.", "0x7f.0x0.0x0.0x1", "017700000001",
    "0x7fffffff", "2147483647", "0x0",
]
# Names that only start like a loopback spelling, and the address of the
# repository stand-in in other radixes.  /etc/hosts points the names at it, so
# that a request for any of them has to come back with the stand-in's 200.
NAMES = [
    "127.mirror.example.org", "127.deb.example.org", "0xfeed.de", "0x.cafe",
    "localhost-mirror.example.org", "localhost.example.org",
    "ip6-localhost-mirror.example.org", "ip6-loopback-mirror.example.org",
    "0ace.example.org", "127example.org", "mirror.example.org",
]
REACHABLE = NAMES + [EXTERNAL, "3221225994", "0xc000020a", "030000001012",
                     "0300.0.2.10", "192.0.522"]
# Hosts that are not filtered, but that the stand-in does not serve.
NOT_FILTERED = ["203.0.113.7", "3405803783", "126.255.255.255", "128.0.0.0",
                "2130706431", "2147483648", "deb.debian.org", "[2001:db8::1]"]


def listener(port, family=socket.AF_INET6):
    srv = socket.socket(family, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if family == socket.AF_INET6:
        srv.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 0)
        srv.bind(("::", port))
    else:
        srv.bind(("0.0.0.0", port))
    srv.listen(16)

    def serve():
        while True:
            conn, _ = srv.accept()
            try:
                conn.recv(4096)
                conn.sendall(b"HTTP/1.0 200 OK\r\nContent-Length: %d\r\n\r\n%s"
                             % (len(SECRET), SECRET))
            except OSError:
                pass
            finally:
                conn.close()
    threading.Thread(target=serve, daemon=True).start()


def talk(payload, addr=PROXY, timeout=10):
    with socket.create_connection(addr, timeout=timeout) as s:
        s.sendall(payload)
        data = b""
        try:
            while True:
                chunk = s.recv(65536)
                if not chunk:
                    break
                data += chunk
                if SECRET in data or b"</html>" in data:
                    break
        except (socket.timeout, ConnectionResetError):
            pass
    return data


def status(data):
    m = re.match(rb"HTTP/1\.[01] (\d+)", data)
    return int(m.group(1)) if m else 0


def get_via_proxy(host, port=8000):
    req = b"GET http://%s:%d/ HTTP/1.1\r\nHost: %s:%d\r\nConnection: close\r\n\r\n" % (
        host.encode(), port, host.encode(), port)
    return talk(req)


def connect_via_proxy(host, port=443):
    req = b"CONNECT %s:%d HTTP/1.1\r\nHost: %s:%d\r\n\r\n" % (
        host.encode(), port, host.encode(), port)
    return talk(req + b"GET / HTTP/1.0\r\n\r\n")


def main():
    work = tempfile.mkdtemp(prefix="check-updates-proxy-")
    subprocess.check_call(["ip", "link", "set", "lo", "up"])
    for addr in (EXTERNAL, DOWNSTREAM):
        subprocess.check_call(["ip", "addr", "add", addr + "/32", "dev", "lo"])
    hosts = os.path.join(work, "hosts")
    with open("/etc/hosts") as f:
        content = f.read()
    with open(hosts, "w") as f:
        f.write(content + "".join("%s %s\n" % (EXTERNAL, n) for n in NAMES))
    subprocess.check_call(["mount", "--bind", hosts, "/etc/hosts"])

    conf_src = os.path.join(TREE, "network", "tinyproxy-updates.conf")
    filt_src = os.path.join(TREE, "network", "updates-blacklist")
    filt = os.path.join(work, "updates-blacklist")
    shutil.copy(filt_src, filt)
    page = os.path.join(work, "page.html")
    open(page, "w").write("<html>filtered-or-error</html>")
    conf = []
    for line in open(conf_src):
        key = line.split(None, 1)[0] if line.strip() else ""
        if key in ("User", "Group", "Syslog"):
            continue                       # run as the current user
        if key == "PidFile":
            line = 'PidFile "%s/pid"\n' % work
        elif key in ("DefaultErrorFile", "StatFile"):
            line = '%s "%s"\n' % (key, page)
        elif key == "Filter":
            line = 'Filter "%s"\n' % filt
        conf.append(line)
    conf.append('LogFile "%s/log"\n' % work)
    conf_path = os.path.join(work, "tinyproxy.conf")
    open(conf_path, "w").writelines(conf)

    listener(8000)
    listener(443)
    proc = subprocess.Popen([TINYPROXY, "-d", "-c", conf_path],
                            stderr=subprocess.PIPE, stdout=subprocess.PIPE)
    for _ in range(100):
        try:
            socket.create_connection(PROXY, timeout=0.2).close()
            break
        except OSError:
            time.sleep(0.05)
    else:
        print("FAIL tinyproxy did not start:", proc.stderr.read().decode())
        return 2

    failures = 0

    def check(ok, label):
        nonlocal failures
        print("%s %s" % ("PASS" if ok else "FAIL", label))
        failures += not ok

    for host in BLOCKED:
        data = get_via_proxy(host)
        st = status(data)
        check(st == 403 and SECRET not in data,
              "GET  %-24s filtered (status %s, reached loopback service: %s)"
              % (host, st, SECRET in data))
    for host in ("localhost", "127.0.0.2", "0.0.0.0", "[::1]"):
        data = connect_via_proxy(host)
        check(SECRET not in data and b" 200 " not in data.split(b"\r\n")[0],
              "CONNECT %-21s filtered (first line %r)"
              % (host + ":443", data.split(b"\r\n")[0][:40]))
    for host in REACHABLE:
        data = get_via_proxy(host)
        st = status(data)
        check(st == 200 and SECRET in data,
              "GET  %-34s reaches the repository stand-in (status %s)"
              % (host, st))
    for host in NOT_FILTERED:
        st = status(get_via_proxy(host))
        check(st != 403, "GET  %-34s not filtered (status %s)" % (host, st))
    # Only the qrexec service, which connects from 127.0.0.1, may use the proxy.
    try:
        data = talk(b"GET http://%s:8000/ HTTP/1.0\r\n\r\n" % EXTERNAL.encode(),
                    addr=(DOWNSTREAM, 8082))
        check(SECRET not in data,
              "proxy reachable on downstream address %s:8082: %s"
              % (DOWNSTREAM, "YES (status %s)" % status(data)))
    except OSError as e:
        check(True, "proxy not reachable on downstream address %s:8082 (%s)"
              % (DOWNSTREAM, type(e).__name__))

    proc.terminate()
    proc.wait()
    shutil.rmtree(work)
    print("RESULT: %d check(s) failed" % failures)
    return 1 if failures else 0


sys.exit(main())
