#!/usr/bin/python3
"""Lane D5 probes for the in-flight hold design (mock Tor tier).

Real onion-grater code (socket server, session, stem controller) against the
lane's mock Tor, extended so a test can choose per onion address what the mock
does with an HSFETCH: answer late, refuse, send events before the reply, close
the connection, or answer garbage. Each probe prints what was observed.

    python3 d5_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py \
        --og /path/usr/lib/onion-grater --profiles /path/examples \
        --label d3 --json /w/logs/d5-probes-d3.json

The profile is the shipped 40_bisq.yml plus one REQUESTED pattern that matches
Tor's v3 line (the shipped patterns do not, so shipped profiles never forward
v3 REQUESTED). Results are observations; "ok" means safe and as an app needs.
"""

import argparse
import importlib.machinery
import importlib.util
import json
import os
import socket
import subprocess
import sys
import threading
import time
import types

RESULTS = []


def record(name, ok, detail=""):
    RESULTS.append({"probe": name, "ok": ok, "detail": detail})
    tag = "INFO" if ok is None else ("PASS" if ok else "FAIL")
    print(f"{tag} {name}" + (f": {detail}" if detail else ""))
    sys.stdout.flush()


def load(path, name):
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lane-test", required=True)
    ap.add_argument("--og", required=True)
    ap.add_argument("--profiles", required=True)
    ap.add_argument("--label", required=True)
    ap.add_argument("--json")
    ap.add_argument("--only-m1", action="store_true")
    ap.add_argument("--skip-m10", action="store_true")
    a = ap.parse_args()

    lane = load(a.lane_test, "lane_test")
    FP, DESC, IDX = lane.FP, lane.DESC, lane.IDX
    QA, QB, GR = lane.QUBE_A, lane.QUBE_B, lane.GRATER_ADDR

    class Tor(lane.MockTor):
        def __init__(self):
            self.behaviour = {}
            super().__init__()

        def handle(self, conn, line):
            parts = line.split()
            cmd = parts[0].upper() if parts else ""
            if cmd == "HSFETCH" and len(parts) > 1:
                addr = parts[1].lower()
                beh = self.behaviour.get(addr, {})
                if "seen" in beh:
                    beh["seen"].set()
                if beh.get("once"):
                    self.behaviour.pop(addr, None)
                requested = (
                    f"650 HS_DESC REQUESTED {addr} NO_AUTH {FP} {DESC} HSDIR_INDEX={IDX}"
                )
                reply = beh.get("reply", "250 OK")
                for ev in beh.get("events_before_reply", []):
                    self.broadcast_hs_desc(ev)
                if beh.get("requested_first"):
                    self.broadcast_hs_desc(requested)
                if beh.get("close"):
                    time.sleep(beh.get("close_after", 0.05))
                    try:
                        conn.sock.shutdown(socket.SHUT_RDWR)
                        conn.sock.close()
                    except OSError:
                        pass
                    return
                if beh.get("delay"):
                    time.sleep(beh["delay"])
                if beh.get("garbage"):
                    self.send(conn, "this is not a control port reply\r\n")
                    return
                self.send(conn, reply + "\r\n")
                if reply.startswith("250"):
                    if not beh.get("requested_first"):
                        self.broadcast_hs_desc(requested)
                    self.later(0.2, self.fetch_result, addr)
                return
            super().handle(conn, line)

    class Client:
        def __init__(self, src, port):
            self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            self.sock.bind((src, 0))
            self.sock.connect((GR, port))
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
                    with self.lock:
                        self.lines.append((time.monotonic(), "<EOF>"))
                    return
                buf += d
                while b"\n" in buf:
                    raw, buf = buf.split(b"\n", 1)
                    with self.lock:
                        self.lines.append((time.monotonic(), raw.decode().rstrip("\r")))

        def send(self, line):
            self.sock.sendall((line + "\r\n").encode())
            return time.monotonic()

        def cmd(self, line, wait=0.3):
            t = self.send(line)
            time.sleep(wait)
            return t

        def wait(self, pred, timeout, since=0.0):
            end = time.monotonic() + timeout
            while time.monotonic() < end:
                with self.lock:
                    for t, line in self.lines:
                        if t >= since and pred(line):
                            return t, line
                time.sleep(0.01)
            return None

        def events(self, needle, since=0.0):
            with self.lock:
                return [
                    (t, line)
                    for t, line in self.lines
                    if t >= since and line.startswith("650") and needle in line
                ]

        def close(self):
            try:
                self.sock.close()
            except OSError:
                pass

    for addr in (GR, QA, QB):
        subprocess.run(["ip", "addr", "add", addr + "/32", "dev", "lo"], check=False,
                       stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

    # Shipped Bisq profile plus a REQUESTED pattern for Tor's v3 line.
    os.makedirs("/tmp/d5-prof", exist_ok=True)
    with open(os.path.join(a.profiles, "40_bisq.yml"), encoding="utf-8") as fh:
        text = fh.read()
    marker = "        - pattern:     '650 HS_DESC REQUESTED (\\S+) NO_AUTH'\n"
    assert marker in text
    text = text.replace(
        marker,
        "        - pattern:     '650 HS_DESC REQUESTED (\\S+) NO_AUTH \\S+ \\S+ \\S+'\n"
        "          replacement: '650 HS_DESC REQUESTED {} NO_AUTH redacted redacted redacted'\n"
        + marker,
    )
    with open("/tmp/d5-prof/40_bisq.yml", "w", encoding="utf-8") as fh:
        fh.write(text)
    lane.install_profile("/tmp/d5-prof", "40_bisq")

    mod = load(a.og, "onion_grater_" + a.label.replace("-", "_"))
    cookie = "/tmp/og-cookie"
    with open(cookie, "wb") as fh:
        fh.write(os.urandom(32))
    mod.GLOBAL_ARGS = types.SimpleNamespace(
        disable_filtering=False, debug=False, print_requests=False,
        print_responses=False, complain=False, control_cookie_path=cookie,
    )
    tor = Tor()
    server = mod.FilteredControlPortProxy((GR, 0), mod.FilteredControlPortProxyHandler)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()

    def fetched(qube):
        return list(getattr(mod, "CLIENT_FETCHED_ONIONS", {}).get("host:" + qube, ()))

    def inflight():
        table = getattr(mod, "CLIENT_INFLIGHT_HS", None)
        return None if table is None else {k: sorted(v) for k, v in table.items()}

    def ms(t0, t1):
        return f"{(t1 - t0) * 1000:.0f} ms"

    def never(client, asked):
        time.sleep(6)
        n_never = sum(1 for x in asked if not client.events(f"REQUESTED {x} "))
        del asked[:]
        return n_never

    asked = []
    # M1: Tor's first event reaches the proxy before the reply. One connection.
    lost = 0
    n = 30
    c = Client(QA, port)
    c.cmd("SETEVENTS HS_DESC")
    for i in range(n):
        x = lane.onion(f"mone{'abcdefghij'[i % 10]}{'abcdefghij'[i // 10]}")
        tor.behaviour[x] = {"requested_first": True, "delay": 0.05}
        t = c.send("HSFETCH " + x)
        got = c.wait(lambda l, x=x: l.startswith(f"650 HS_DESC REQUESTED {x} "), 1.5, t)
        lost += 0 if got else 1
        asked.append(x)
    n_never = never(c, asked)
    record("M1 own REQUESTED sent 50 ms before the 250 reply, same connection", n_never == 0,
           f"never delivered {n_never}/{n}; not within 1.5 s: {lost}/{n}")
    c.close()

    # M1b: reply first, event right behind it (what tor <version> does).
    lost = 0
    c = Client(QA, port)
    c.cmd("SETEVENTS HS_DESC")
    for i in range(n):
        x = lane.onion(f"monf{'abcdefghij'[i % 10]}{'abcdefghij'[i // 10]}")
        t = c.send("HSFETCH " + x)
        got = c.wait(lambda l, x=x: l.startswith(f"650 HS_DESC REQUESTED {x} "), 1.5, t)
        lost += 0 if got else 1
        asked.append(x)
    n_never = never(c, asked)
    record("M1b own REQUESTED sent right after the 250 reply, same connection", n_never == 0,
           f"never delivered {n_never}/{n}; not within 1.5 s: {lost}/{n}")
    c.close()

    # M1c: second connection of the same qube listens, the first one asks.
    lost = 0
    listener = Client(QA, port)
    listener.cmd("SETEVENTS HS_DESC")
    asker = Client(QA, port)
    for i in range(n):
        x = lane.onion(f"mong{'abcdefghij'[i % 10]}{'abcdefghij'[i // 10]}")
        t = asker.send("HSFETCH " + x)
        got = listener.wait(lambda l, x=x: l.startswith(f"650 HS_DESC REQUESTED {x} "), 1.5, t)
        lost += 0 if got else 1
        asked.append(x)
    n_never = never(listener, asked)
    record("M1c own REQUESTED right after the reply, listener on a second connection of the qube",
           n_never == 0, f"never delivered {n_never}/{n}; not within 1.5 s: {lost}/{n}")
    listener.close()
    asker.close()
    time.sleep(0.3)

    if a.only_m1:
        if a.json:
            with open(a.json, "w", encoding="utf-8") as fh:
                json.dump({"label": a.label, "og": a.og, "results": RESULTS}, fh, indent=1)
        return

    # M2: refused HSFETCH, another qube's lookup of the same address during the round trip.
    x = lane.onion("mtworefused")
    other = f"650 HS_DESC RECEIVED {x} NO_AUTH {FP} {DESC}"
    tor.behaviour[x] = {"reply": '552 Server "' + "0" * 40 + '" not found',
                        "events_before_reply": [other], "delay": 0.3}
    listener = Client(QA, port)
    listener.cmd("SETEVENTS HS_DESC")
    asker = Client(QA, port)
    t = asker.send(f"HSFETCH {x} SERVER={'0' * 40}")
    rep = asker.wait(lambda l: l.startswith("552"), 3, t)
    time.sleep(0.5)
    tor.broadcast_hs_desc(other)
    time.sleep(0.5)
    seen = listener.events(x)
    record("M2 refused HSFETCH: events for that address during and after the round trip are not passed on",
           not seen and x not in fetched(QA),
           f"reply {rep[1][:20] if rep else None!r}; events seen by the qube: {len(seen)}; kept: {x in fetched(QA)}")
    listener.close()
    asker.close()
    time.sleep(0.3)

    # M3: Tor answers an accepted HSFETCH after 7 s. A second connection of the
    # same qube owns a service; another qube's event is queued in front of the
    # owner's own UPLOADED.
    owner = Client(QA, port)
    owner.cmd("SETEVENTS HS_DESC")
    owner.cmd("ADD_ONION NEW:ED25519-V3 Port=9999,10000", wait=1.2)
    sid = owner.wait(lambda l: l.startswith("250-ServiceID="), 2)[1].split("=", 1)[1]
    x = lane.onion("mthreeslow")
    stranger = lane.onion("mthreestranger")
    seen = threading.Event()
    tor.behaviour[x] = {"delay": 7.0, "requested_first": True, "seen": seen}
    asker = Client(QA, port)
    t0 = asker.send("HSFETCH " + x)
    seen.wait(30)
    time.sleep(0.2)
    tor.broadcast_hs_desc(f"650 HS_DESC UPLOADED {stranger} UNKNOWN {FP}")
    tor.broadcast_hs_desc(f"650 HS_DESC UPLOADED {sid} UNKNOWN {FP}")
    t_ev = time.monotonic()
    own = owner.wait(lambda l: l.startswith(f"650 HS_DESC UPLOADED {sid} "), 20, t_ev - 0.01)
    rep = asker.wait(lambda l: l.startswith("250"), 12, t0)
    time.sleep(0.6)
    req = owner.events(f"REQUESTED {x}")
    res = owner.events(f"RECEIVED {x}")
    delay = (own[0] - t_ev) if own else None
    record("M3 slow reply (7 s): the qube's own UPLOADED is not delayed by other qubes' events",
           delay is not None and delay < 1.0,
           f"own UPLOADED arrived {ms(t_ev, own[0]) if own else 'never'} after Tor sent it")
    record("M3 slow reply (7 s): the lookup's own REQUESTED (sent before the reply) is delivered",
           bool(req), f"REQUESTED delivered: {len(req)}; RECEIVED delivered: {len(res)}; "
           f"reply after {ms(t0, rep[0]) if rep else 'none'}")
    owner_conn = owner
    asker.close()
    time.sleep(0.3)

    # M4: while qube A has a command in flight for 7 s, qube B works normally.
    x = lane.onion("mfourslow")
    seen = threading.Event()
    tor.behaviour[x] = {"delay": 7.0, "seen": seen}
    a_ask = Client(QA, port)
    a_ask.send("HSFETCH " + x)
    seen.wait(30)
    time.sleep(0.2)
    b = Client(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    tb = b.send("ADD_ONION NEW:ED25519-V3 Port=9999,10000")
    up = b.wait(lambda l: l.startswith("650 HS_DESC UPLOADED "), 5, tb)
    y = lane.onion("mfourbfetch")
    tb2 = b.send("HSFETCH " + y)
    rec = b.wait(lambda l: l.startswith(f"650 HS_DESC RECEIVED {y} "), 5, tb2)
    record("M4 another qube is not delayed while qube A has a command in flight",
           bool(up) and bool(rec) and up[0] - tb < 1.5 and rec[0] - tb2 < 1.5,
           f"qube B: UPLOADED after {ms(tb, up[0]) if up else 'never'}, "
           f"RECEIVED after {ms(tb2, rec[0]) if rec else 'never'}")
    leak = [l for _, l in owner_conn.events("")
            if y in l or any(s in l for s in [ln.split("=", 1)[1] for _, ln in b.lines if ln.startswith("250-ServiceID=")])]
    record("M4 leak: qube A saw nothing of qube B's service or lookup", not leak, "; ".join(leak) or "nothing")

    # M9 (runs inside M4's 7 s window): the held event thread and SETEVENTS.
    stranger2 = lane.onion("mninestranger")
    tor.broadcast_hs_desc(f"650 HS_DESC UPLOADED {stranger2} UNKNOWN {FP}")
    time.sleep(0.1)
    ts = owner_conn.send("SETEVENTS")
    ok250 = owner_conn.wait(lambda l: l == "250 OK", 12, ts)
    record("M9 SETEVENTS on a connection whose event thread holds another qube's event",
           bool(ok250) and ok250[0] - ts < 1.0,
           f"reply after {ms(ts, ok250[0]) if ok250 else 'none within 12 s'}")
    time.sleep(7.5)
    b.close()
    a_ask.close()
    owner_conn.close()
    time.sleep(0.5)

    # M5: Tor closes the control connection while a command is in flight and
    # two events about other qubes' onions are queued.
    x = lane.onion("mfiveclose")
    s1, s2, s3 = (lane.onion("mfivestranger" + k) for k in "abc")
    tor.behaviour[x] = {
        "close": True, "once": True,
        "events_before_reply": [f"650 HS_DESC UPLOADED {s} UNKNOWN {FP}" for s in (s1, s2, s3)],
    }
    c = Client(QA, port)
    c.cmd("SETEVENTS HS_DESC")
    t0 = c.send("HSFETCH " + x)
    rep = c.wait(lambda l: l.startswith("250") or l == "<EOF>", 40, t0)
    took = rep[0] - t0 if rep else None
    time.sleep(0.6)
    res = c.events(f"RECEIVED {x}")
    record("M5 Tor closes the connection mid-command with 3 foreign events queued: the retry answers promptly",
           took is not None and took < 2.0,
           f"client got {rep[1] if rep else 'nothing in 40 s'!r} after {ms(t0, rep[0]) if rep else '-'}; "
           f"own RECEIVED after the retry: {len(res)}; kept entries for the address: {fetched(QA).count(x)}")
    c.close()
    time.sleep(0.3)

    # M6: same without queued events: retry bookkeeping.
    x = lane.onion("msixclose")
    tor.behaviour[x] = {"close": True, "once": True}
    c = Client(QA, port)
    c.cmd("SETEVENTS HS_DESC")
    t0 = c.send("HSFETCH " + x)
    rep = c.wait(lambda l: l.startswith("250") or l == "<EOF>", 20, t0)
    time.sleep(0.6)
    res = c.events(f"RECEIVED {x}")
    record("M6 retry after a closed control connection: one entry, own result delivered",
           bool(rep) and rep[1].startswith("250") and fetched(QA).count(x) == 1 and len(res) == 1,
           f"reply {rep[1] if rep else None!r} after {ms(t0, rep[0]) if rep else '-'}; "
           f"entries: {fetched(QA).count(x)}; RECEIVED: {len(res)}")
    c.close()
    time.sleep(0.3)

    # M7: Tor answers garbage (stem raises ProtocolError inside msg()).
    x = lane.onion("msevengarbage")
    tor.behaviour[x] = {"garbage": True}
    c = Client(QA, port)
    t0 = c.send("HSFETCH " + x)
    end = c.wait(lambda l: l == "<EOF>" or l[:3].isdigit(), 5, t0)
    time.sleep(0.5)
    record("M7 malformed reply from Tor: nothing kept, no in-flight entry left behind",
           x not in fetched(QA) and not inflight(),
           f"client saw {end[1] if end else 'nothing'!r}; kept: {x in fetched(QA)}; in-flight table: {inflight()}")
    c.close()
    time.sleep(0.3)

    # M8: --complain passes everything on at once, also during a slow command.
    mod.GLOBAL_ARGS.disable_filtering = True
    x = lane.onion("meightslow")
    stranger3 = lane.onion("meightstranger")
    seen = threading.Event()
    tor.behaviour[x] = {"delay": 3.0, "seen": seen}
    lis = Client(QA, port)
    lis.cmd("SETEVENTS HS_DESC")
    ask = Client(QA, port)
    ask.send("HSFETCH " + x)
    seen.wait(30)
    time.sleep(0.2)
    t_ev = time.monotonic()
    tor.broadcast_hs_desc(f"650 HS_DESC UPLOADED {stranger3} UNKNOWN {FP}")
    got = lis.wait(lambda l: stranger3 in l, 6, t_ev - 0.01)
    record("M8 --complain: events are passed on unfiltered and without delay",
           bool(got) and got[0] - t_ev < 0.5, f"arrived after {ms(t_ev, got[0]) if got else 'never'}")
    time.sleep(3.2)
    lis.close()
    ask.close()
    mod.GLOBAL_ARGS.disable_filtering = False
    time.sleep(0.5)

    # M10: 3000 pipelined accepted HSFETCH on one subscribed connection.
    n_flood = 0 if a.skip_m10 else 3000
    c = Client(QA, port)
    c.cmd("SETEVENTS HS_DESC")
    last = lane.onion("mtenlast")
    t0 = time.monotonic()
    for i in range(n_flood):
        c.sock.sendall(("HSFETCH " + lane.onion(
            "mten" + "".join(lane.B32[(i >> s) & 31] for s in (0, 5, 10))) + "\r\n").encode())
    c.sock.sendall(("HSFETCH " + last + "\r\n").encode())
    t_replies = None
    got = None
    deadline = time.monotonic() + 240
    while time.monotonic() < deadline:
        with c.lock:
            replies = sum(1 for _, l in c.lines if l == "250 OK")
            got = next((t for t, l in c.lines if l.startswith(f"650 HS_DESC RECEIVED {last} ")), None)
        if t_replies is None and replies >= n_flood + 2:
            t_replies = time.monotonic()
        if got:
            break
        time.sleep(0.05)
    with c.lock:
        delivered = sum(1 for _, l in c.lines if l.startswith("650 HS_DESC RECEIVED "))
    record("M10 3001 pipelined HSFETCH: all answered and the newest lookup's result delivered within 240 s",
           t_replies is not None and got is not None,
           f"all replies after {t_replies - t0:.1f} s" if t_replies else f"only {replies} replies in 240 s")
    record("M10 detail", None,
           f"newest result after {got - t0:.1f} s" if got else "newest result not delivered"
           + f"; RECEIVED lines delivered: {delivered}/{n_flood + 1}")
    c.close()
    time.sleep(0.5)

    record("END no in-flight entries left", not inflight(), f"in-flight table: {inflight()}")
    record("threads alive at the end", None, str(threading.active_count()))

    if a.json:
        with open(a.json, "w", encoding="utf-8") as fh:
            json.dump({"label": a.label, "og": a.og, "results": RESULTS}, fh, indent=1)


if __name__ == "__main__":
    main()
