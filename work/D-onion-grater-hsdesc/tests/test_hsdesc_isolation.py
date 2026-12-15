#!/usr/bin/python3
"""Cross-client HS_DESC isolation harness for onion-grater.

Runs the real onion-grater code (its socket server, session handling,
profile matching and stem controller) against a mock Tor control port.
Two "qubes" connect from different source addresses (10.137.0.11 and
10.137.0.12), the way Qubes-Whonix workstations reach sys-whonix.

The mock Tor emits HS_DESC events with the format strings of tor
0.4.9.15 and, like real Tor, sends every HS_DESC event to every control
connection that subscribed to HS_DESC.

Run inside a throwaway container (it writes /etc/onion-grater.d and adds
addresses to lo):

    python3 test_hsdesc_isolation.py --og /path/usr/lib/onion-grater \
        --profiles /path/usr/share/doc/onion-grater-merger/examples

Exit status 0 if every check passed, 1 otherwise.
"""

import argparse
import importlib.machinery
import importlib.util
import os
import random
import shutil
import socket
import subprocess
import sys
import threading
import time
import types

import stem.control
import stem.socket

MOCK_TOR_PORT = 9052
GRATER_ADDR = "10.137.0.1"
QUBE_A = "10.137.0.11"  # the curious / compromised workstation
QUBE_B = "10.137.0.12"  # the victim workstation
WAIT = 1.5

FP = "$3655BA69BDB86299057FDE2FF1A788003BE1043D~whitehouse"
DESC = "reuFJS+ry/nUxDUEXZMoi8jD++LgI8umwdjz4g884vw"
IDX = "BF61420E1273BC56D38560BE45A2B0DF7E5D6A7B4B2139083EE09DB88ED0DB06"

B32 = "abcdefghijklmnopqrstuvwxyz234567"


def onion(tag):
    # tag must only use base32 characters
    rnd = random.Random(tag)
    body = tag + "".join(rnd.choice(B32) for _ in range(56))
    return body[:55] + "d"


RESULTS = []


def record(name, ok, detail=""):
    RESULTS.append((name, ok))
    print(f"{'PASS' if ok else 'FAIL'} {name}" + (f": {detail}" if detail else ""))
    sys.stdout.flush()


class MockTor:
    """Just enough of the Tor control protocol for stem and onion-grater."""

    def __init__(self):
        self.conns = []
        self.lock = threading.Lock()
        self.offline = set()
        self.srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.srv.bind(("127.0.0.1", MOCK_TOR_PORT))
        self.srv.listen(64)
        threading.Thread(target=self.accept_loop, daemon=True).start()

    def accept_loop(self):
        while True:
            s, _ = self.srv.accept()
            conn = types.SimpleNamespace(sock=s, events=set(), wlock=threading.Lock())
            with self.lock:
                self.conns.append(conn)
            threading.Thread(target=self.serve, args=(conn,), daemon=True).start()

    def send(self, conn, data):
        with conn.wlock:
            try:
                conn.sock.sendall(data.encode())
            except OSError:
                pass

    def broadcast_hs_desc(self, line):
        with self.lock:
            targets = [c for c in self.conns if "HS_DESC" in c.events]
        for c in targets:
            self.send(c, line + "\r\n")

    def later(self, delay, fn, *a):
        t = threading.Timer(delay, fn, a)
        t.daemon = True
        t.start()

    def publish_events(self, sid):
        # hs_service builds and uploads descriptors in its scheduled
        # events, after the ADD_ONION reply.
        self.broadcast_hs_desc(f"650 HS_DESC CREATED {sid} UNKNOWN UNKNOWN {DESC}")
        self.broadcast_hs_desc(
            f"650 HS_DESC UPLOAD {sid} UNKNOWN {FP} {DESC} HSDIR_INDEX={IDX}"
        )
        self.broadcast_hs_desc(f"650 HS_DESC UPLOADED {sid} UNKNOWN {FP}")

    def fetch_result(self, addr):
        if addr in self.offline:
            self.broadcast_hs_desc(
                f"650 HS_DESC FAILED {addr} NO_AUTH {FP} {DESC} REASON=NOT_FOUND"
            )
        else:
            self.broadcast_hs_desc(f"650 HS_DESC RECEIVED {addr} NO_AUTH {FP} {DESC}")

    def socks_visit(self, addr):
        """A client opened a SOCKS stream to addr; Tor fetches its descriptor."""
        self.broadcast_hs_desc(
            f"650 HS_DESC REQUESTED {addr} NO_AUTH {FP} {DESC} HSDIR_INDEX={IDX}"
        )
        self.later(0.1, self.fetch_result, addr)

    def serve(self, conn):
        buf = b""
        while True:
            try:
                d = conn.sock.recv(65536)
            except OSError:
                break
            if not d:
                break
            buf += d
            while b"\n" in buf:
                raw, buf = buf.split(b"\n", 1)
                self.handle(conn, raw.decode().rstrip("\r"))
        with self.lock:
            if conn in self.conns:
                self.conns.remove(conn)

    def handle(self, conn, line):
        parts = line.split()
        if not parts:
            return
        cmd = parts[0].upper()
        args = parts[1:]
        if cmd == "PROTOCOLINFO":
            self.send(
                conn,
                '250-PROTOCOLINFO 1\r\n250-AUTH METHODS=NULL\r\n'
                '250-VERSION Tor="0.4.9.15"\r\n250 OK\r\n',
            )
        elif cmd == "GETINFO":
            if args == ["version"]:
                self.send(conn, "250-version=0.4.9.15\r\n250 OK\r\n")
            elif args == ["onions/current"]:
                self.send(conn, "250-onions/current=\r\n250 OK\r\n")
            else:
                self.send(conn, '552 Unrecognized key "%s"\r\n' % " ".join(args))
        elif cmd == "GETCONF":
            self.send(conn, "".join(f"250 {a}\r\n" for a in args) or "250 OK\r\n")
        elif cmd == "SETEVENTS":
            conn.events = {a.upper() for a in args if a.upper() != "EXTENDED"}
            self.send(conn, "250 OK\r\n")
        elif cmd == "ADD_ONION":
            sid = onion("srv" + "".join(random.choice(B32) for _ in range(8)))
            self.send(
                conn,
                f"250-ServiceID={sid}\r\n250-PrivateKey=ED25519-V3:secret\r\n250 OK\r\n",
            )
            self.later(0.3, self.publish_events, sid)
        elif cmd == "HSFETCH":
            addr = args[0] if args else ""
            # Tor replies 250 OK and launches the fetch in the same main
            # loop run, so REQUESTED follows the reply immediately.
            self.send(conn, "250 OK\r\n")
            self.broadcast_hs_desc(
                f"650 HS_DESC REQUESTED {addr} NO_AUTH {FP} {DESC} HSDIR_INDEX={IDX}"
            )
            self.later(0.2, self.fetch_result, addr)
        else:
            self.send(conn, "250 OK\r\n")


class RawClient:
    """A control port client with a fixed source address."""

    def __init__(self, src, port):
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.sock.bind((src, 0))
        self.sock.connect((GRATER_ADDR, port))
        self.lines = []
        self.lock = threading.Lock()
        threading.Thread(target=self.reader, daemon=True).start()

    def reader(self):
        buf = b""
        while True:
            try:
                d = self.sock.recv(65536)
            except OSError:
                return
            if not d:
                return
            buf += d
            while b"\n" in buf:
                raw, buf = buf.split(b"\n", 1)
                with self.lock:
                    self.lines.append(raw.decode().rstrip("\r"))

    def cmd(self, line, wait=0.3):
        self.sock.sendall((line + "\r\n").encode())
        time.sleep(wait)

    def text(self):
        with self.lock:
            return "\n".join(self.lines)

    def hs_desc(self):
        with self.lock:
            return [line for line in self.lines if line.startswith("650 HS_DESC")]

    def service_ids(self):
        with self.lock:
            return [
                line.split("=", 1)[1]
                for line in self.lines
                if line.startswith("250-ServiceID=")
            ]

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass


class BoundControlPort(stem.socket.ControlPort):
    def __init__(self, src, address, port):
        self._src = src
        super().__init__(address, port)

    def _make_socket(self):
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.bind((self._src, 0))
        s.connect((self.address, self.port))
        return s


# Valid ADD_ONION and HSFETCH requests per profile (as the app sends them).
ADD_ONION = {
    "40_bisq": "ADD_ONION NEW:ED25519-V3 Port=9999,10000",
    "40_haveno": "ADD_ONION NEW:ED25519-V3 Port=9999,10001",
    "40_cwtch": "ADD_ONION ED25519-V3:a2V5a2V5 Flags=DiscardPK,Detach Port=9878,[::]:15001",
    "40_onionshare": "ADD_ONION NEW:ED25519-V3 Port=80,17600",
}
HAS_HSFETCH = {"40_bisq", "40_haveno", "40_cwtch"}


def install_profile(profiles_dir, name):
    os.makedirs("/etc/onion-grater.d", exist_ok=True)
    for f in os.listdir("/etc/onion-grater.d"):
        os.unlink(os.path.join("/etc/onion-grater.d", f))
    shutil.copy(
        os.path.join(profiles_dir, name + ".yml"), "/etc/onion-grater.d/" + name + ".yml"
    )


def leaked(lines, addr):
    return [line for line in lines if addr in line]


def run(og_path, profiles_dir, label):
    loader = importlib.machinery.SourceFileLoader("onion_grater_" + label, og_path)
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    cookie = "/tmp/og-cookie"
    with open(cookie, "wb") as fh:
        fh.write(os.urandom(32))
    mod.GLOBAL_ARGS = types.SimpleNamespace(
        disable_filtering=False,
        debug=False,
        print_requests=False,
        print_responses=False,
        complain=False,
        control_cookie_path=cookie,
    )
    tor = MockTor()
    server = mod.FilteredControlPortProxy((GRATER_ADDR, 0), mod.FilteredControlPortProxyHandler)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()

    print(f"# target: {label} ({og_path})")

    for profile in ["40_bisq", "40_cwtch", "40_haveno", "40_onionshare"]:
        install_profile(profiles_dir, profile)
        fetched = onion("fetch" + profile[3:].replace("_", ""))
        visited = onion("visit" + profile[3:].replace("_", ""))

        a = RawClient(QUBE_A, port)
        a.cmd("AUTHENTICATE")
        a.cmd("SETEVENTS HS_DESC")
        b = RawClient(QUBE_B, port)
        b.cmd("AUTHENTICATE")
        b.cmd("SETEVENTS HS_DESC")
        if profile in HAS_HSFETCH:
            b.cmd("HSFETCH " + fetched)
        b.cmd(ADD_ONION[profile])
        tor.socks_visit(visited)
        time.sleep(WAIT)
        sids = b.service_ids()
        hosted = sids[0] if sids else None

        a_lines = a.hs_desc()
        if profile in HAS_HSFETCH:
            got = leaked(a_lines, fetched)
            record(f"{profile} leak: qube A does not see qube B's HSFETCH target", not got,
                   "; ".join(got) or "nothing")
        got = leaked(a_lines, hosted) if hosted else ["no ServiceID: " + b.text()]
        record(f"{profile} leak: qube A does not see qube B's own onion service", not got,
               "; ".join(got) or "nothing")
        got = leaked(a_lines, visited)
        record(f"{profile} leak: qube A does not see an onion qube B visits over SOCKS",
               not got, "; ".join(got) or "nothing")
        record(f"{profile} leak: qube A receives no HS_DESC events at all", not a_lines,
               "; ".join(a_lines) or "nothing")

        # Regression: qube B still gets what the real apps wait for.
        b_lines = b.hs_desc()
        if hosted and profile in ("40_bisq", "40_haveno", "40_onionshare", "40_cwtch"):
            own_up = [line for line in b_lines if line.startswith(f"650 HS_DESC UPLOADED {hosted} ")]
            record(f"{profile} own: qube B gets HS_DESC UPLOADED for its own service",
                   bool(own_up), "; ".join(own_up) or b.text())
        if profile in HAS_HSFETCH:
            own_rx = [line for line in b_lines if line.startswith(f"650 HS_DESC RECEIVED {fetched} ")]
            record(f"{profile} own: qube B gets HS_DESC RECEIVED for its own HSFETCH",
                   bool(own_rx), "; ".join(own_rx) or b.text())
        a.close()
        b.close()

    # Bisq 2 also needs FAILED (with REASON) for its own HSFETCH of an
    # offline peer (OnionServiceOnlineStateService).
    install_profile(profiles_dir, "40_bisq")
    offline = onion("offline")
    tor.offline.add(offline)
    a = RawClient(QUBE_A, port)
    a.cmd("SETEVENTS HS_DESC")
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    b.cmd("HSFETCH " + offline)
    time.sleep(WAIT)
    own_fail = [line for line in b.hs_desc() if line.startswith(f"650 HS_DESC FAILED {offline} ")
                and "REASON=NOT_FOUND" in line]
    record("40_bisq own: qube B gets HS_DESC FAILED REASON=NOT_FOUND for its own HSFETCH",
           bool(own_fail), "; ".join(own_fail) or b.text())
    got = leaked(a.hs_desc(), offline)
    record("40_bisq leak: qube A does not see qube B's failed HSFETCH", not got,
           "; ".join(got) or "nothing")
    a.close()
    b.close()

    # Same qube, second control connection: Bisq-like apps may watch
    # events on one connection and send commands on another.
    b_events = RawClient(QUBE_B, port)
    b_events.cmd("SETEVENTS HS_DESC")
    b_cmds = RawClient(QUBE_B, port)
    b_cmds.cmd(ADD_ONION["40_bisq"])
    second = onion("second")
    b_cmds.cmd("HSFETCH " + second)
    time.sleep(WAIT)
    sids = b_cmds.service_ids()
    ev = b_events.hs_desc()
    ok = bool(sids) and any(line.startswith(f"650 HS_DESC UPLOADED {sids[0]} ") for line in ev) \
        and any(line.startswith(f"650 HS_DESC RECEIVED {second} ") for line in ev)
    record("40_bisq own: a second connection from the same qube sees that qube's events", ok,
           "; ".join(ev) or "nothing")
    b_events.close()
    b_cmds.close()

    # OnionShare through stem's own publication wait, as OnionShare
    # calls it (create_ephemeral_hidden_service(await_publication=True)).
    install_profile(profiles_dir, "40_onionshare")
    a = RawClient(QUBE_A, port)
    a.cmd("SETEVENTS HS_DESC")
    ctl = stem.control.Controller(BoundControlPort(QUBE_B, GRATER_ADDR, port))
    try:
        ctl.authenticate()
        start = time.time()
        res = ctl.create_ephemeral_hidden_service(
            {80: 17600}, await_publication=True, timeout=10,
            key_type="NEW", key_content="ED25519-V3",
        )
        record("40_onionshare own: stem await_publication=True completes",
               bool(res.service_id), f"{res.service_id} in {time.time() - start:.1f}s")
        time.sleep(0.5)
        got = leaked(a.hs_desc(), res.service_id)
        record("40_onionshare leak: qube A does not see the OnionShare address", not got,
               "; ".join(got) or "nothing")
    except Exception as err:  # noqa: BLE001
        record("40_onionshare own: stem await_publication=True completes", False, repr(err))
    finally:
        ctl.close()
        a.close()

    # --complain disables all filtering; it must keep doing so.
    mod.GLOBAL_ARGS.disable_filtering = True
    install_profile(profiles_dir, "40_bisq")
    a = RawClient(QUBE_A, port)
    a.cmd("SETEVENTS HS_DESC")
    b = RawClient(QUBE_B, port)
    complain = onion("complain")
    b.cmd("HSFETCH " + complain)
    time.sleep(WAIT)
    record("complain mode: filtering stays off (qube A sees qube B's fetch)",
           bool(leaked(a.hs_desc(), complain)), "; ".join(a.hs_desc()) or "nothing")
    mod.GLOBAL_ARGS.disable_filtering = False
    a.close()
    b.close()

    server.shutdown()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--og", required=True)
    ap.add_argument("--profiles", required=True)
    ap.add_argument("--label", default="target")
    a = ap.parse_args()
    for addr in (GRATER_ADDR, QUBE_A, QUBE_B):
        subprocess.run(["ip", "addr", "add", addr + "/32", "dev", "lo"], check=False,
                       stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)
    run(a.og, a.profiles, a.label)
    failed = [n for n, ok in RESULTS if not ok]
    print(f"# {len(RESULTS) - len(failed)}/{len(RESULTS)} passed")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
