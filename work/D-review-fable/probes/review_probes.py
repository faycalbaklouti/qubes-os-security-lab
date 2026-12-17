#!/usr/bin/python3
"""Hostile-review probes for the onion-grater HS_DESC fix (mock Tor tier).

Reuses the lane's MockTor/RawClient (tests/test_hsdesc_isolation.py) and the
real onion-grater code, and adds the cases the lane's harness does not cover.
The mock rejects HSFETCH arguments that are not 56 base32 characters with 513,
like tor <version> (hs_parse_address_no_log: "Invalid length").

    python3 review_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py \
        --og /path/usr/lib/onion-grater --profiles /path/examples --label fix

Each probe prints PASS (behaves safely / as an app needs) or FAIL.
Exit status is 0 always; results are written as JSON with --json.
"""

import argparse
import base64
import gc
import hashlib
import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
import threading
import time
import types

RESULTS = []


def record(name, ok, detail=""):
    RESULTS.append({"probe": name, "ok": bool(ok), "detail": detail[:600]})
    print(f"{'PASS' if ok else 'FAIL'} {name}" + (f": {detail[:600]}" if detail else ""))
    sys.stdout.flush()


def load(path, name):
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def rss_kb():
    with open("/proc/self/status", encoding="ascii") as fh:
        for line in fh:
            if line.startswith("VmRSS:"):
                return int(line.split()[1])
    return -1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lane-test", required=True)
    ap.add_argument("--og", required=True)
    ap.add_argument("--profiles", required=True)
    ap.add_argument("--label", default="target")
    ap.add_argument("--default-profile", help="30_whonix-default.yml from anon-gw-anonymizer-config")
    ap.add_argument("--json")
    ap.add_argument("--flood", type=int, default=3000)
    a = ap.parse_args()

    lane = load(a.lane_test, "lane_test")
    B32 = lane.B32

    class Tor(lane.MockTor):
        """Lane mock + Tor's HSFETCH argument check + stable ServiceID for a given key."""

        immediate_publish = False

        def handle(self, conn, line):
            parts = line.split()
            cmd = parts[0].upper() if parts else ""
            if cmd == "HSFETCH":
                addr = parts[1] if len(parts) > 1 else ""
                if len(addr) != 56 or any(c not in B32 for c in addr.lower()):
                    self.send(conn, f'513 Invalid argument "{addr}"\r\n')
                    return
                if any(p.upper() == "SERVER=" + "0" * 40 for p in parts[2:]):
                    self.send(conn, '552 Server "' + "0" * 40 + '" not found\r\n')
                    return
                # Tor prints events with the address it derives from the key: lower case.
                self.send(conn, "250 OK\r\n")
                low = addr.lower()
                self.broadcast_hs_desc(
                    f"650 HS_DESC REQUESTED {low} NO_AUTH {lane.FP} {lane.DESC} HSDIR_INDEX={lane.IDX}"
                )
                self.later(0.2, self.fetch_result, low)
                return
            if cmd == "ADD_ONION" and len(parts) > 1 and parts[1].startswith("ED25519-V3:"):
                digest = hashlib.sha256(parts[1].encode()).digest() + b"\x00\x00\x03"
                sid = base64.b32encode(digest).decode().lower()
                self.send(conn, f"250-ServiceID={sid}\r\n250 OK\r\n")
                if self.immediate_publish:
                    self.publish_events(sid)
                else:
                    self.later(0.3, self.publish_events, sid)
                return
            super().handle(conn, line)

    def sid_for(key):
        return base64.b32encode(hashlib.sha256(("ED25519-V3:" + key).encode()).digest() + b"\x00\x00\x03").decode().lower()

    for addr in (lane.GRATER_ADDR, lane.QUBE_A, lane.QUBE_B):
        subprocess.run(["ip", "addr", "add", addr + "/32", "dev", "lo"], check=False,
                       stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

    mod = load(a.og, "onion_grater_" + a.label.replace("-", "_"))
    cookie = "/tmp/og-cookie"
    with open(cookie, "wb") as fh:
        fh.write(os.urandom(32))
    mod.GLOBAL_ARGS = types.SimpleNamespace(
        disable_filtering=False, debug=False, print_requests=False,
        print_responses=False, complain=False, control_cookie_path=cookie,
    )
    tor = Tor()
    server = mod.FilteredControlPortProxy((lane.GRATER_ADDR, 0), mod.FilteredControlPortProxyHandler)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()
    QA, QB = lane.QUBE_A, lane.QUBE_B

    def kept_for(qube):
        """HSFETCH arguments the daemon keeps for a qube: (entries, bytes)."""
        items = []
        table = getattr(mod, "CLIENT_FETCHED_ONIONS", None)
        if table is not None:
            items += list(table.get("host:" + qube, ()))
        for obj in gc.get_objects():
            if type(obj).__name__ == "FilteredControlPortProxySession" and hasattr(obj, "fetched_onions"):
                if obj.client_address[0] == qube:
                    items += list(obj.fetched_onions)
        return len(items), sum(len(x) for x in items)

    # P0: the default Whonix profile alone (no opt-in profile added).
    if a.default_profile:
        os.makedirs("/tmp/prof-default", exist_ok=True)
        lane.shutil.copy(a.default_profile, "/tmp/prof-default/30_whonix-default.yml")
        lane.install_profile("/tmp/prof-default", "30_whonix-default")
        a_ = lane.RawClient(QA, port)
        a_.cmd("SETEVENTS HS_DESC")
        a_.cmd("HSFETCH " + lane.onion("default"))
        tor.socks_visit(lane.onion("defaultvisit"))
        time.sleep(0.5)
        txt = a_.text()
        record("P0 default profile: SETEVENTS HS_DESC and HSFETCH are filtered, no HS_DESC event arrives",
               txt.count("510 Command filtered") == 2 and not a_.hs_desc(), txt.replace("\n", " | "))
        a_.close()
    print(f"# target: {a.label} ({a.og})")

    lane.install_profile(a.profiles, "40_bisq")

    # P1: hosting confirmation. Qube B runs a P2P app with a persistent key
    # (Bisq 2, Haveno, Cwtch re-add the same key at every start), so its
    # address is known to its peers. Qube A names that address in an HSFETCH
    # and then watches for the events only the hosting Tor emits.
    key = "aG9zdGluZy1jb25maXJtYXRpb24"
    victim = sid_for(key)
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC")
    a_.cmd("HSFETCH " + victim)
    time.sleep(0.6)  # A's own lookup finishes (RECEIVED)
    own = [l for l in a_.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {victim} ")]
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    b.cmd(f"ADD_ONION ED25519-V3:{key} Port=9999,10000")
    time.sleep(1.0)
    hosting = [l for l in a_.hs_desc() if victim in l and l.split()[2] in ("CREATED", "UPLOAD", "UPLOADED")]
    b_up = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC UPLOADED {victim} ")]
    record("P1a own lookup: qube A gets RECEIVED for the address it fetched", bool(own), "; ".join(own) or a_.text())
    record("P1b owner: qube B gets UPLOADED for its own service", bool(b_up), "; ".join(b_up) or b.text())
    record("P1c leak: HSFETCH of qube B's address does not show qube A that B hosts it "
           "(no CREATED/UPLOAD/UPLOADED)", not hosting, "; ".join(hosting) or "nothing")
    a_.close()
    b.close()

    # P2: same, but the HSFETCH is one Tor rejects (513, ".onion" suffix), so
    # no lookup happens at all and qube A still subscribes itself.
    key = "cmVqZWN0ZWQtZmV0Y2g"
    victim = sid_for(key)
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC")
    a_.cmd("HSFETCH " + victim + ".onion")
    rejected = "513 " in a_.text()
    b = lane.RawClient(QB, port)
    b.cmd(f"ADD_ONION ED25519-V3:{key} Port=9999,10000")
    time.sleep(1.0)
    got = lane.leaked(a_.hs_desc(), victim)
    record("P2 leak: an HSFETCH that Tor rejects (513) does not subscribe qube A to qube B's onion",
           not got, f"tor_rejected={rejected}; " + ("; ".join(got) or "nothing"))
    a_.close()
    b.close()

    # P3: qube A fetched X once; later qube B visits X over SOCKS. (Residual
    # the lane documents. Not closable without per-fetch accounting.)
    visited = lane.onion("revisit")
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC")
    a_.cmd("HSFETCH " + visited)
    time.sleep(0.6)
    before = len(lane.leaked(a_.hs_desc(), visited))
    tor.socks_visit(visited)
    time.sleep(0.6)
    after = len(lane.leaked(a_.hs_desc(), visited))
    record("P3 residual: after its own HSFETCH of X, qube A sees no events for qube B's later visit of X",
           after == before, f"events before B's visit: {before}, after: {after}")
    a_.close()

    # P3b: the same without any lookup of its own: Tor refuses the HSFETCH
    # (513 for the ".onion" suffix, 552 for an unknown SERVER=), so nothing
    # is fetched or cached, and qube A watches for other qubes' lookups.
    for how, suffix in (("513 '.onion' suffix", ".onion"), ("552 unknown SERVER=", " SERVER=" + "0" * 40)):
        watched = lane.onion("watch" + ("a" if suffix == ".onion" else "b"))
        a_ = lane.RawClient(QA, port)
        a_.cmd("SETEVENTS HS_DESC")
        a_.cmd("HSFETCH " + watched + suffix)
        refused = [l for l in a_.lines if l[:3] in ("513", "552")]
        tor.socks_visit(watched)
        time.sleep(0.6)
        got = lane.leaked(a_.hs_desc(), watched)
        record(f"P3b leak: an HSFETCH that Tor refuses ({how}) does not let qube A watch qube B's visits of that onion",
               not got, f"tor reply: {refused}; " + ("; ".join(got) or "nothing"))
        a_.close()

    # P4: "UNKNOWN" is what Tor prints for an event without an address.
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC")
    a_.cmd("HSFETCH UNKNOWN")
    tor.broadcast_hs_desc(f"650 HS_DESC FAILED UNKNOWN NO_AUTH {lane.FP} {lane.DESC} REASON=NOT_FOUND")
    time.sleep(0.5)
    got = a_.hs_desc()
    record("P4 nit: 'HSFETCH UNKNOWN' does not unlock address-less events", not got, "; ".join(got) or "nothing")
    a_.close()

    # P5: address normalisation. Tor accepts upper case in HSFETCH and prints lower case in events.
    up = lane.onion("uppercase")
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    b.cmd("HSFETCH " + up.upper())
    time.sleep(0.6)
    got = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {up} ")]
    record("P5 own lookup: upper-case HSFETCH argument still gets its RECEIVED", bool(got), "; ".join(got) or b.text())
    b.close()

    # P6: HSFETCH with SERVER= (allowed by the profiles).
    srv = lane.onion("withserver")
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    b.cmd("HSFETCH " + srv + " SERVER=3655BA69BDB86299057FDE2FF1A788003BE1043D")
    time.sleep(0.6)
    got = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {srv} ")]
    record("P6 own lookup: HSFETCH <id> SERVER=<fp> still gets its RECEIVED", bool(got), "; ".join(got) or b.text())
    b.close()

    # P7: reconnect. Events for a service added on an earlier connection still arrive.
    b1 = lane.RawClient(QB, port)
    b1.cmd("ADD_ONION ED25519-V3:cmVjb25uZWN0 Port=9999,10000")
    sid = sid_for("cmVjb25uZWN0")
    time.sleep(0.6)
    b1.close()
    b2 = lane.RawClient(QB, port)
    b2.cmd("SETEVENTS HS_DESC")
    tor.publish_events(sid)
    time.sleep(0.5)
    got = [l for l in b2.hs_desc() if l.startswith(f"650 HS_DESC UPLOADED {sid} ")]
    record("P7 reconnect: a new connection from qube B still gets its own service's UPLOADED", bool(got),
           "; ".join(got) or b2.text())
    b2.close()

    # P8: ownership is recorded only after the ADD_ONION reply is read, so
    # events Tor sends in the same instant can be dropped for the owner.
    tor.immediate_publish = True
    n, miss_created, miss_uploaded = 40, 0, 0
    for i in range(n):
        b = lane.RawClient(QB, port)
        b.cmd("SETEVENTS HS_DESC", wait=0.05)
        k = f"cmFjZS17{i:03d}"
        b.cmd(f"ADD_ONION ED25519-V3:{k} Port=9999,10000", wait=0.25)
        sid = sid_for(k)
        lines = b.hs_desc()
        if not any(l.startswith(f"650 HS_DESC CREATED {sid} ") for l in lines):
            miss_created += 1
        if not any(l.startswith(f"650 HS_DESC UPLOADED {sid} ") for l in lines):
            miss_uploaded += 1
        b.close()
    tor.immediate_publish = False
    record("P8 race: owner gets its events even when Tor sends them in the same instant as the ADD_ONION reply",
           miss_uploaded == 0 and miss_created == 0,
           f"{n} runs with 0 ms between reply and events: CREATED missed {miss_created}x, UPLOADED missed {miss_uploaded}x "
           "(real Tor: CREATED can follow within the same second-tick, UPLOAD/UPLOADED need intro circuits first)")

    # P9: odd events that stem can still parse must not kill the session.
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    for bad in ("650 HS_DESC FOO BAR UNKNOWN UNKNOWN", "650 HS_DESC UPLOADED UNKNOWN UNKNOWN UNKNOWN",
                "650 HS_DESC RECEIVED UNKNOWN NO_AUTH UNKNOWN"):
        tor.broadcast_hs_desc(bad)
    ok_addr = lane.onion("afterodd")
    b.cmd("HSFETCH " + ok_addr)
    time.sleep(0.6)
    got = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {ok_addr} ")]
    record("P9 robustness: session survives odd HS_DESC events (unknown action, UNKNOWN address)", bool(got),
           "; ".join(b.hs_desc()) or b.text())
    b.close()

    # P9x (informational): an HS_DESC event cut short before the HSDir field
    # raises TypeError inside stem 1.8.2 (HSDescEvent._parse) and ends stem's
    # event thread for that session. Tor does not emit such events. This is
    # in stem, before onion-grater's callback, so it is the same on every tree.
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    tor.broadcast_hs_desc("650 HS_DESC CREATED")
    ok_addr = lane.onion("aftertruncated")
    b.cmd("HSFETCH " + ok_addr)
    time.sleep(0.6)
    got = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {ok_addr} ")]
    record("P9x pre-existing (stem, not this patch): session still gets events after a truncated HS_DESC event",
           bool(got), "; ".join(b.hs_desc()) or "no further events on this connection")
    b.close()

    # P10: HS_DESC_CONTENT (profile variant that does not suppress it).
    os.makedirs("/tmp/prof-content", exist_ok=True)
    with open(os.path.join(a.profiles, "40_bisq.yml"), encoding="utf-8") as fh:
        text = fh.read()
    marker = "    HS_DESC_CONTENT:\n      suppress: true\n"
    assert marker in text
    with open("/tmp/prof-content/40_bisq.yml", "w", encoding="utf-8") as fh:
        fh.write(text.replace(marker, "    HS_DESC_CONTENT:\n"))
    lane.install_profile("/tmp/prof-content", "40_bisq")
    other = lane.onion("contentother")
    mine = lane.onion("contentmine")
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC HS_DESC_CONTENT")
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC HS_DESC_CONTENT")
    b.cmd("HSFETCH " + mine)
    with tor.lock:
        targets = list(tor.conns)
    for c in targets:
        # UNKNOWN: stem turns it into address None
        for addr in ("UNKNOWN", other, mine):
            tor.send(c, f"650+HS_DESC_CONTENT {addr} {lane.DESC} {lane.FP}\r\n.\r\n650 OK\r\n")
    time.sleep(0.6)
    a_txt, b_txt = a_.text(), b.text()
    record("P10c robustness: HS_DESC_CONTENT without an address (None in stem) is dropped without an error",
           "UNKNOWN" not in a_txt and "UNKNOWN" not in b_txt and f"HS_DESC_CONTENT {mine}" in b_txt,
           "later event still delivered" if f"HS_DESC_CONTENT {mine}" in b_txt else b_txt.replace("\n", " | "))
    record("P10a leak: qube A gets no HS_DESC_CONTENT for addresses it did not fetch",
           other not in a_txt and mine not in a_txt, a_txt.replace("\n", " | "))
    record("P10b own: qube B gets HS_DESC_CONTENT for the address it fetched and not for the other",
           f"HS_DESC_CONTENT {mine}" in b_txt and other not in b_txt, b_txt.replace("\n", " | "))
    a_.close()
    b.close()
    lane.install_profile(a.profiles, "40_bisq")

    # P11: memory. Every allowed HSFETCH argument is kept for the life of the daemon.
    a_ = lane.RawClient(QA, port)
    junk = "A" * 10000
    rss0 = rss_kb()
    t0 = time.time()
    for i in range(a.flood):
        a_.sock.sendall(f"HSFETCH {i:08d}{junk}\r\n".encode())
    # wait until the proxy answered all of them
    deadline = time.time() + 120
    while time.time() < deadline:
        with a_.lock:
            done = sum(1 for l in a_.lines if l.startswith("513 ") or l.startswith("250 "))
        if done >= a.flood:
            break
        time.sleep(0.1)
    dt = time.time() - t0
    rss1 = rss_kb()
    kept, kept_bytes = kept_for(QA)
    record("P11 memory: rejected junk HSFETCH arguments are not kept",
           kept_bytes < 1_000_000,
           f"{a.flood} x 10 kB junk HSFETCH (Tor answers 513) in {dt:.1f}s: {kept} entries kept for qube A, "
           f"{kept_bytes / 1e6:.1f} MB of strings, harness RSS {rss0} -> {rss1} kB")
    a_.close()

    # P12: many valid-looking HSFETCH arguments. How much does one qube make the daemon keep?
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC")
    first = lane.onion("floodfirst")
    a_.sock.sendall(("HSFETCH " + first + "\r\n").encode())
    n_valid = 5000
    for i in range(n_valid):
        a_.sock.sendall(("HSFETCH " + lane.onion("flood" + "".join(B32[(i >> s) & 31] for s in (0, 5, 10))) + "\r\n").encode())
    last = lane.onion("floodlast")
    a_.sock.sendall(("HSFETCH " + last + "\r\n").encode())
    deadline = time.time() + 120
    while time.time() < deadline:
        if any(l.startswith(f"650 HS_DESC RECEIVED {last} ") for l in a_.hs_desc()):
            break
        time.sleep(0.2)
    time.sleep(1.0)
    kept, _ = kept_for(QA)
    got_last = any(l.startswith(f"650 HS_DESC RECEIVED {last} ") for l in a_.hs_desc())
    record("P12 memory: the per-qube HSFETCH table is bounded and the newest lookup still gets its result",
           kept <= 1000 and got_last,
           f"{n_valid + 2} valid-looking HSFETCH from one qube: {kept} entries kept, result of the newest lookup delivered: {got_last}")
    a_.close()

    # P13 (informational): Tor reports a rejected descriptor upload with the
    # same FAILED format as a failed lookup, so it cannot be told apart.
    key = "dXBsb2FkLXJlamVjdGVk"
    victim = sid_for(key)
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC")
    a_.cmd("HSFETCH " + victim)
    time.sleep(0.6)
    before = len(lane.leaked(a_.hs_desc(), victim))
    tor.broadcast_hs_desc(f"650 HS_DESC FAILED {victim} NO_AUTH {lane.FP} {lane.DESC} REASON=UPLOAD_REJECTED")
    time.sleep(0.5)
    after = len(lane.leaked(a_.hs_desc(), victim))
    record("P13 residual: a rejected upload (FAILED REASON=UPLOAD_REJECTED) of qube B's service is not shown to qube A",
           after == before, f"events before: {before}, after: {after}")
    a_.close()

    # P14: two qubes look up the same onion at the same time.
    same = lane.onion("sametime")
    a_ = lane.RawClient(QA, port)
    a_.cmd("SETEVENTS HS_DESC", wait=0.1)
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC", wait=0.1)
    a_.cmd("HSFETCH " + same, wait=0)
    b.cmd("HSFETCH " + same, wait=0)
    time.sleep(0.8)
    ga = [l for l in a_.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {same} ")]
    gb = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {same} ")]
    record("P14 own: two qubes that look up the same onion at the same time both get a result",
           bool(ga) and bool(gb), f"qube A RECEIVED x{len(ga)}, qube B RECEIVED x{len(gb)}")
    a_.close()
    b.close()

    # P15: the same onion looked up again and again on one connection (Bisq 2 re-checks peers).
    again = lane.onion("again")
    b = lane.RawClient(QB, port)
    b.cmd("SETEVENTS HS_DESC")
    for _ in range(3):
        b.cmd("HSFETCH " + again, wait=0.5)
    got = [l for l in b.hs_desc() if l.startswith(f"650 HS_DESC RECEIVED {again} ")]
    record("P15 own: three lookups of the same onion on one connection give three results", len(got) == 3,
           f"RECEIVED x{len(got)}")
    b.close()

    # P16: HSFETCH on one connection of a qube, events on another connection of the same qube.
    cross = lane.onion("crossconn")
    b_ev = lane.RawClient(QB, port)
    b_ev.cmd("SETEVENTS HS_DESC")
    b_cmd = lane.RawClient(QB, port)
    b_cmd.cmd("SETEVENTS HS_DESC")
    b_cmd.cmd("HSFETCH " + cross)
    time.sleep(0.6)
    asker = any(l.startswith(f"650 HS_DESC RECEIVED {cross} ") for l in b_cmd.hs_desc())
    other = any(l.startswith(f"650 HS_DESC RECEIVED {cross} ") for l in b_ev.hs_desc())
    record("P16 own: the connection that sent HSFETCH gets the result", asker,
           f"asking connection: {asker}; another connection of the same qube: {other}")
    b_ev.close()
    b_cmd.close()

    # P17: --complain with an HSFETCH without argument must not end the session.
    mod.GLOBAL_ARGS.disable_filtering = True
    b = lane.RawClient(QB, port)
    b.cmd("HSFETCH")
    b.cmd("HSFETCH   ")
    b.cmd("GETINFO version")
    record("P17 complain mode: session survives an HSFETCH without argument", "250-version=" in b.text(),
           b.text().replace("\n", " | "))
    mod.GLOBAL_ARGS.disable_filtering = False
    b.close()

    # P18: a local (loopback) client is not filtered.
    try:
        with open("/tmp/prof-local.yml", "w", encoding="utf-8") as fh:
            fh.write("---\n- apparmor-profiles:\n    - '*'\n  users:\n    - '*'\n  hosts:\n    - '*'\n"
                     "  commands:\n    HSFETCH:\n      - '\\S+'\n  events:\n    HS_DESC:\n")
        for f in os.listdir("/etc/onion-grater.d"):
            os.unlink(os.path.join("/etc/onion-grater.d", f))
        lane.shutil.copy("/tmp/prof-local.yml", "/etc/onion-grater.d/local.yml")
        loc = lane.RawClient("127.0.0.1", port)
        loc.cmd("SETEVENTS HS_DESC")
        seen = lane.onion("localsees")
        tor.socks_visit(seen)
        tor.publish_events(seen)
        time.sleep(0.6)
        got = lane.leaked(loc.hs_desc(), seen)
        record("P18 local client: still gets every HS_DESC event (not filtered)", len(got) >= 4,
               f"{len(got)} events; replies: " + " | ".join(l for l in loc.lines if not l.startswith("650"))[:200])
        loc.close()
    except Exception as err:  # noqa: BLE001
        record("P18 local client: still gets every HS_DESC event (not filtered)", False, "not testable here: " + repr(err))

    server.shutdown()
    failed = [r["probe"] for r in RESULTS if not r["ok"]]
    print(f"# {len(RESULTS) - len(failed)}/{len(RESULTS)} probes passed")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as fh:
            json.dump({"label": a.label, "og": a.og, "results": RESULTS}, fh, indent=1)


if __name__ == "__main__":
    main()
