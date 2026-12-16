#!/usr/bin/python3
"""Cross-client HS_DESC isolation harness for onion-grater (per-session ownership).

Extends an earlier version of this harness for the revision of Whonix/onion-grater#16:
ownership per control connection, upload events only for the owner, lookup events only
for the asker, FAILED by reason, DEL_ONION, refused HSFETCH, the 1000-lookup bound, the
profile's own response rewriting, loopback clients, and an artificial 0 ms race count.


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
        # immediate=True: tor-impossible ordering, the event goes in the same write as the reply.
        self.immediate = False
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

    def send_with_events(self, conn, reply, events):
        """The reply and the events in one write to the asking connection, then to the others."""
        data = reply + "".join(e + "\r\n" for e in events)
        if "HS_DESC" in conn.events:
            self.send(conn, data)
        else:
            self.send(conn, reply)
        with self.lock:
            targets = [c for c in self.conns if "HS_DESC" in c.events and c is not conn]
        for c in targets:
            for e in events:
                self.send(c, e + "\r\n")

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
            reply = f"250-ServiceID={sid}\r\n250-PrivateKey=ED25519-V3:secret\r\n250 OK\r\n"
            if self.immediate:
                self.send_with_events(conn, reply, [f"650 HS_DESC UPLOADED {sid} UNKNOWN {FP}"])
            else:
                self.send(conn, reply)
                self.later(0.3, self.publish_events, sid)
        elif cmd == "DEL_ONION":
            self.send(conn, "250 OK\r\n")
        elif cmd == "HSFETCH":
            addr = args[0] if args else ""
            if any(a.startswith("SERVER=0000") for a in args[1:]):
                # tor checks SERVER= before it launches anything
                self.send(conn, "552 Server 0000 not found\r\n")
                return
            if self.immediate:
                result = (f"650 HS_DESC FAILED {addr} NO_AUTH {FP} {DESC} REASON=NOT_FOUND"
                          if addr in self.offline else
                          f"650 HS_DESC RECEIVED {addr} NO_AUTH {FP} {DESC}")
                self.send_with_events(conn, "250 OK\r\n", [result])
                return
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

    # Same qube, second control connection: ownership is per connection now,
    # so the event connection does not get the command connection's events.
    b_events = RawClient(QUBE_B, port)
    b_events.cmd("SETEVENTS HS_DESC")
    b_cmds = RawClient(QUBE_B, port)
    b_cmds.cmd("SETEVENTS HS_DESC")
    b_cmds.cmd(ADD_ONION["40_bisq"])
    second = onion("second")
    b_cmds.cmd("HSFETCH " + second)
    time.sleep(WAIT)
    sids = b_cmds.service_ids()
    ev = b_events.hs_desc()
    own = b_cmds.hs_desc()
    record("40_bisq per-connection: the commanding connection gets its own UPLOADED and RECEIVED",
           bool(sids) and any(line.startswith(f"650 HS_DESC UPLOADED {sids[0]} ") for line in own)
           and any(line.startswith(f"650 HS_DESC RECEIVED {second} ") for line in own),
           "; ".join(own) or "nothing")
    record("40_bisq per-connection: a second connection from the same qube gets none of them",
           not ev, "; ".join(ev) or "nothing")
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

    # A lookup of another qube's service: lookup events yes, upload events no.
    install_profile(profiles_dir, "40_bisq")
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    a = RawClient(QUBE_A, port)
    a.cmd("SETEVENTS HS_DESC")
    b.cmd(ADD_ONION["40_bisq"], wait=0.05)
    sids = b.service_ids()
    svc = sids[0] if sids else "none"
    a.cmd("HSFETCH " + svc)
    time.sleep(WAIT)
    a_lines = a.hs_desc()
    record("40_bisq split: qube A gets RECEIVED for its HSFETCH of qube B's service",
           any(line.startswith(f"650 HS_DESC RECEIVED {svc} ") for line in a_lines), "; ".join(a_lines) or "nothing")
    record("40_bisq split: qube A gets no UPLOAD/UPLOADED/CREATED of qube B's service",
           not [x for x in a_lines if x.split()[2] in ("UPLOAD", "UPLOADED", "CREATED")], "; ".join(a_lines) or "nothing")
    record("40_bisq split: qube B (owner) does not get qube A's lookup of its service",
           not [x for x in b.hs_desc() if x.startswith(f"650 HS_DESC RECEIVED {svc} ")], "; ".join(b.hs_desc()) or "nothing")
    # DEL_ONION ends ownership: a later upload event of that service no longer reaches B.
    b.cmd("DEL_ONION " + svc)
    before = len(b.hs_desc())
    tor.broadcast_hs_desc(f"650 HS_DESC UPLOADED {svc} UNKNOWN {FP}")
    time.sleep(0.5)
    record("40_bisq DEL_ONION: qube B gets no upload event of a service it deleted",
           len(b.hs_desc()) == before, "; ".join(b.hs_desc()[before:]) or "nothing")
    a.close()
    b.close()

    # FAILED is routed by its reason (40_bisq keeps REASON=): an upload rejection goes to the
    # owner only, a lookup failure to the asker only, UNEXPECTED (tor uses it for both) to both.
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    a = RawClient(QUBE_A, port)
    a.cmd("SETEVENTS HS_DESC")
    b.cmd(ADD_ONION["40_bisq"], wait=0.05)
    sids = b.service_ids()
    svc2 = sids[0] if sids else "none"
    a.cmd("HSFETCH " + svc2)
    time.sleep(WAIT)
    na, nb = len(a.hs_desc()), len(b.hs_desc())
    for reason in ("UPLOAD_REJECTED", "NOT_FOUND", "UNEXPECTED"):
        tor.broadcast_hs_desc(f"650 HS_DESC FAILED {svc2} NO_AUTH {FP} {DESC} REASON={reason}")
    time.sleep(0.5)
    new_a = [x for x in a.hs_desc()[na:] if x.startswith("650 HS_DESC FAILED")]
    new_b = [x for x in b.hs_desc()[nb:] if x.startswith("650 HS_DESC FAILED")]
    record("40_bisq FAILED: UPLOAD_REJECTED reaches the owner, not the asker",
           any("UPLOAD_REJECTED" in x for x in new_b) and not any("UPLOAD_REJECTED" in x for x in new_a),
           f"A: {new_a} B: {new_b}")
    record("40_bisq FAILED: NOT_FOUND reaches the asker, not the owner",
           any("NOT_FOUND" in x for x in new_a) and not any("NOT_FOUND" in x for x in new_b),
           f"A: {new_a} B: {new_b}")
    record("40_bisq FAILED: UNEXPECTED reaches both (tor uses it for uploads and lookups)",
           any("UNEXPECTED" in x for x in new_a) and any("UNEXPECTED" in x for x in new_b),
           f"A: {new_a} B: {new_b}")
    a.close()
    b.close()

    # An action outside both lists (IGNORE; tor 0.4.9 doesn't send it) reaches no remote client,
    # not even the owner. 40_onionshare is used because its catch-all rewrites instead of dropping.
    install_profile(profiles_dir, "40_onionshare")
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    b.cmd(ADD_ONION["40_onionshare"], wait=0.05)
    sids = b.service_ids()
    svc3 = sids[0] if sids else "none"
    time.sleep(WAIT)
    nb = len(b.hs_desc())
    tor.broadcast_hs_desc(f"650 HS_DESC IGNORE {svc3} UNKNOWN {FP}")
    time.sleep(0.5)
    record("40_onionshare unknown action: IGNORE of its own service doesn't reach qube B",
           len(b.hs_desc()) == nb, "; ".join(b.hs_desc()[nb:]) or "nothing")
    b.close()
    install_profile(profiles_dir, "40_bisq")

    # Only the last 1000 lookups count: after 1000 newer HSFETCHes the first lookup's events stop.
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    first = onion("evictfirst")
    b.cmd("HSFETCH " + first, wait=0.3)
    for i in range(1000):
        b.sock.sendall(("HSFETCH " + onion("ev" + B32[i % 32] + B32[(i // 32) % 32] + B32[(i // 1024) % 32]) + "\r\n").encode())
    # Wait for the 1002nd "250 OK" (SETEVENTS, the first HSFETCH and 1000 more), bounded at 120 s.
    deadline = time.time() + 120
    while b.text().count("250 OK") < 1002 and time.time() < deadline:
        time.sleep(0.2)
    print(f"INFO eviction: {b.text().count('250 OK')} HSFETCH replies before the check")
    time.sleep(0.5)
    nb = len(b.hs_desc())
    tor.broadcast_hs_desc(f"650 HS_DESC RECEIVED {first} NO_AUTH {FP} {DESC}")
    time.sleep(0.5)
    record("40_bisq bound: after 1000 newer lookups, the first lookup's events no longer pass",
           not [x for x in b.hs_desc()[nb:] if first in x], "; ".join(b.hs_desc()[nb:][:3]) or "nothing")
    b.close()

    # Two qubes look up the same onion: each gets the result of its lookup.
    a = RawClient(QUBE_A, port)
    a.cmd("SETEVENTS HS_DESC")
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    same = onion("same")
    a.cmd("HSFETCH " + same, wait=0.05)
    b.cmd("HSFETCH " + same)
    time.sleep(WAIT)
    record("40_bisq same lookup: both qubes get RECEIVED for an onion both looked up",
           any(x.startswith(f"650 HS_DESC RECEIVED {same} ") for x in a.hs_desc())
           and any(x.startswith(f"650 HS_DESC RECEIVED {same} ") for x in b.hs_desc()),
           f"A: {a.hs_desc()} B: {b.hs_desc()}")
    # A refused HSFETCH (552) is not recorded: a later SOCKS visit of that onion stays hidden.
    refused = onion("refused")
    a.cmd("HSFETCH " + refused + " SERVER=" + "0" * 40)
    tor.socks_visit(refused)
    time.sleep(WAIT)
    got = leaked(a.hs_desc(), refused)
    record("40_bisq refused HSFETCH: qube A does not see a later visit of that onion",
           not got and "552" in a.text(), "; ".join(got) or "nothing")
    a.close()
    b.close()

    # The profile's own response rewriting still runs after the recording (40_onionshare
    # redacts the PrivateKey of a BasicAuth service).
    install_profile(profiles_dir, "40_onionshare")
    b = RawClient(QUBE_B, port)
    b.cmd("SETEVENTS HS_DESC")
    b.cmd("ADD_ONION NEW:BEST Flags=BasicAuth Port=80,17600 ClientAuth=onionshare")
    time.sleep(WAIT)
    sids = b.service_ids()
    record("40_onionshare rewrite: PrivateKey still redacted for qube B",
           "250-PrivateKey=ED25519-V3:redacted" in b.text() and "secret" not in b.text(), b.text())
    record("40_onionshare rewrite: qube B still gets UPLOAD for that service",
           bool(sids) and any(x.startswith(f"650 HS_DESC UPLOAD {sids[0]} ") for x in b.hs_desc()),
           "; ".join(b.hs_desc()) or "nothing")
    b.close()

    # A local client (pid-based, loopback) still gets every HS_DESC event.
    local_profile = "/etc/onion-grater.d/40_bisq.yml"
    install_profile(profiles_dir, "40_bisq")
    with open(local_profile) as fh:
        text = fh.read()
    with open(local_profile, "w") as fh:
        fh.write(text.replace("  hosts:\n", "  apparmor-profiles:\n    - '*'\n  hosts:\n", 1))
    try:
        loc = RawClient("127.0.0.1", port)
        loc.cmd("SETEVENTS HS_DESC")
        b = RawClient(QUBE_B, port)
        b.cmd("SETEVENTS HS_DESC")
        localseen = onion("local")
        b.cmd("HSFETCH " + localseen)
        time.sleep(WAIT)
        record("local client: a loopback client still gets qube B's lookup events (unchanged)",
               bool(leaked(loc.hs_desc(), localseen)), loc.text() or "nothing")
        loc.close()
        b.close()
    except OSError as err:
        record("local client: a loopback client still gets qube B's lookup events (unchanged)", False, repr(err))

    # Artificial, tor-impossible ordering: the owner's event in the same write as the reply.
    install_profile(profiles_dir, "40_bisq")
    tor.immediate = True
    lost_up = lost_rx = 0
    trials = 40
    for i in range(trials):
        b = RawClient(QUBE_B, port)
        b.cmd("SETEVENTS HS_DESC", wait=0.05)
        b.cmd(ADD_ONION["40_bisq"], wait=0.05)
        x = onion("imm" + B32[i % 32] + B32[(i // 32) % 32])
        b.cmd("HSFETCH " + x, wait=0.2)
        lines = b.hs_desc()
        if not any(line.startswith("650 HS_DESC UPLOADED ") for line in lines):
            lost_up += 1
        if not any(line.startswith(f"650 HS_DESC RECEIVED {x} ") for line in lines):
            lost_rx += 1
        b.close()
    tor.immediate = False
    print(f"INFO 0 ms ordering (does not occur with tor): owner lost UPLOADED {lost_up}/{trials}, RECEIVED {lost_rx}/{trials}")
    sys.stdout.flush()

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
