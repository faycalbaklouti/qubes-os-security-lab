#!/usr/bin/python3
"""Live-Tor check of the onion-grater HS_DESC fix (review lane).

Real tor (from the container image) on the real Tor network, the real
onion-grater script as its own process, the shipped 40_bisq profile, and two
control clients with different source addresses (10.137.0.11 = qube A, the
curious one; 10.137.0.12 = qube B). Not a Whonix gateway and no real app.

    python3 live_tor_test.py --og /path/usr/lib/onion-grater \
        --profiles /path/usr/share/doc/onion-grater-merger/examples \
        --label fix --out /rev/logs/live-fix

Writes <out>.json, <out>.timeline.txt and <out>.onion-grater.stderr.
"""

import argparse
import json
import os
import shutil
import socket
import subprocess
import sys
import threading
import time

GRATER = "10.137.0.1"
QA = "10.137.0.11"
QB = "10.137.0.12"
PORT = 9951
TORPROJECT = "2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid"
DDG = "duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad"
T0 = time.monotonic()
TIMELINE = []
TL_LOCK = threading.Lock()


def now():
    return time.monotonic() - T0


def tl(who, direction, text):
    with TL_LOCK:
        TIMELINE.append((now(), who, direction, text))


class Client:
    def __init__(self, name, src):
        self.name = name
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.sock.bind((src, 0))
        self.sock.connect((GRATER, PORT))
        self.lines = []  # (t, line)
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
                line = raw.decode(errors="replace").rstrip("\r")
                t = now()
                with self.lock:
                    self.lines.append((t, line))
                shown = line if len(line) < 300 else line[:300] + "..."
                if line.startswith("250-PrivateKey="):
                    shown = "250-PrivateKey=ED25519-V3:<key of the throwaway test service>"
                tl(self.name, "<-", shown)

    def send(self, line):
        shown = line
        if "ED25519-V3:" in line and "NEW:" not in line:
            shown = line.split("ED25519-V3:")[0] + "ED25519-V3:<key> " + line.split(" ", 2)[2]
        tl(self.name, "->", shown)
        self.sock.sendall((line + "\r\n").encode())
        return now()

    def snapshot(self):
        with self.lock:
            return list(self.lines)

    def wait(self, pred, timeout, since=0.0):
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            for t, line in self.snapshot():
                if t >= since and pred(line):
                    return t, line
            time.sleep(0.05)
        return None

    def events(self, addr, since=0.0):
        return [(t, l) for t, l in self.snapshot() if t >= since and l.startswith("650") and addr in l]

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass


def socks_visit(host, port=80, timeout=90):
    """Open one SOCKS5 stream through tor, as a qube's application would."""
    s = socket.create_connection(("127.0.0.1", 9050), timeout=timeout)
    try:
        s.sendall(b"\x05\x01\x00")
        if s.recv(2) != b"\x05\x00":
            return "socks handshake failed"
        name = (host + ".onion").encode()
        s.sendall(b"\x05\x01\x00\x03" + bytes([len(name)]) + name + port.to_bytes(2, "big"))
        rep = s.recv(10)
        return f"socks reply code {rep[1] if len(rep) > 1 else 'none'}"
    except OSError as err:
        return f"socks error {err!r}"
    finally:
        s.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--og", required=True)
    ap.add_argument("--profiles", required=True)
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    res = {"label": a.label, "og": a.og, "checks": []}

    def check(name, ok, detail=""):
        res["checks"].append({"check": name, "ok": bool(ok), "detail": detail})
        print(f"{'PASS' if ok else 'FAIL'} {name}" + (f": {detail}" if detail else ""))
        sys.stdout.flush()

    def info(name, detail):
        res["checks"].append({"check": name, "ok": None, "detail": detail})
        print(f"INFO {name}: {detail}")
        sys.stdout.flush()

    for addr in (GRATER, QA, QB):
        subprocess.run(["ip", "addr", "add", addr + "/32", "dev", "lo"], check=False, stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

    data = "/tmp/tor-data"
    os.makedirs(data, mode=0o700, exist_ok=True)
    cookie = data + "/control_auth_cookie"
    tor_log = a.out + ".tor.log"
    tor = subprocess.Popen(
        ["tor", "--DataDirectory", data, "--ControlPort", "127.0.0.1:9052", "--CookieAuthentication", "1",
         "--CookieAuthFile", cookie, "--SocksPort", "127.0.0.1:9050", "--Log", "notice file " + tor_log,
         "--RunAsDaemon", "0"],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    res["tor_version"] = subprocess.run(["tor", "--version"], capture_output=True, text=True).stdout.splitlines()[0]

    import stem.control
    ctl = None
    end = time.monotonic() + 240
    boot = ""
    while time.monotonic() < end:
        try:
            if ctl is None:
                ctl = stem.control.Controller.from_port("127.0.0.1", 9052)
                ctl.authenticate()
            boot = ctl.get_info("status/bootstrap-phase")
            if "PROGRESS=100" in boot:
                break
        except Exception:  # noqa: BLE001
            ctl = None
        time.sleep(1)
    if "PROGRESS=100" not in boot:
        check("tor bootstrapped", False, boot)
        tor.kill()
        json.dump(res, open(a.out + ".json", "w"), indent=1)
        sys.exit(2)
    check("tor bootstrapped to 100% on the real network", True, f"{res['tor_version']} after {now():.0f}s")
    ctl.close()

    os.makedirs("/etc/onion-grater.d", exist_ok=True)
    for f in os.listdir("/etc/onion-grater.d"):
        os.unlink(os.path.join("/etc/onion-grater.d", f))
    shutil.copy(os.path.join(a.profiles, "40_bisq.yml"), "/etc/onion-grater.d/40_bisq.yml")
    og_err = open(a.out + ".onion-grater.stderr", "w")
    og = subprocess.Popen([a.og, "--listen-address", GRATER, "--listen-port", str(PORT),
                           "--control-cookie-path", cookie], stdout=og_err, stderr=og_err)
    for _ in range(100):
        try:
            socket.create_connection((GRATER, PORT), timeout=0.2).close()
            break
        except OSError:
            time.sleep(0.1)

    A = Client("qubeA", QA)
    B = Client("qubeB", QB)
    A.send("SETEVENTS HS_DESC")
    B.send("SETEVENTS HS_DESC")
    time.sleep(0.5)

    # S1: qube B hosts a new onion service.
    t_send = B.send("ADD_ONION NEW:ED25519-V3 Port=9999,10000")
    got = B.wait(lambda l: l.startswith("250-ServiceID="), 30, t_send)
    if not got:
        check("S1 ADD_ONION answered", False, str(B.snapshot()[-3:]))
        raise SystemExit(3)
    sid = got[1].split("=", 1)[1]
    key = B.wait(lambda l: l.startswith("250-PrivateKey=ED25519-V3:"), 5, t_send)[1].split("ED25519-V3:", 1)[1]
    t_reply = B.wait(lambda l: l == "250 OK", 5, t_send)[0]
    up = B.wait(lambda l: l.startswith(f"650 HS_DESC UPLOADED {sid} "), 240, t_send)
    created = [t for t, l in B.events(sid, t_send) if l.startswith("650 HS_DESC CREATED ")]
    check("S1 own: qube B gets UPLOADED for its new service", bool(up),
          f"{up[0] - t_reply:.1f}s after the ADD_ONION reply" if up else "none within 240s")
    info("S1 timing: first CREATED for the owner after the ADD_ONION reply",
         f"{(created[0] - t_reply) * 1000:.0f} ms" if created else "owner got no CREATED event")
    time.sleep(3)
    leak = A.events(sid)
    check("S1 leak: qube A sees nothing about qube B's new service", not leak, "; ".join(l for _, l in leak) or "nothing")

    # S2: qube B looks up a public onion with HSFETCH.
    t_send = B.send("HSFETCH " + TORPROJECT)
    rep = B.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 10, t_send)
    result = B.wait(lambda l: l.startswith(f"650 HS_DESC RECEIVED {TORPROJECT} ")
                    or l.startswith(f"650 HS_DESC FAILED {TORPROJECT} "), 120, t_send)
    evs = B.events(TORPROJECT, t_send)
    first_ev = evs[0][0] if evs else None
    check("S2 own: qube B gets the result of its own HSFETCH", bool(result), result[1] if result else "none within 120s")
    info("S2 ordering: HSFETCH reply vs first HS_DESC event at the asking client",
         f"reply '{rep[1]}' at {rep[0]:.3f}s, first event at "
         + (f"{first_ev:.3f}s ({(first_ev - rep[0]) * 1000:.1f} ms later)" if first_ev else "never")
         + f"; events for this lookup: {[l.split()[2] for _, l in evs]}")
    time.sleep(1)
    leak = A.events(TORPROJECT)
    check("S2 leak: qube A sees nothing about qube B's lookup", not leak, "; ".join(l for _, l in leak) or "nothing")

    # S3: hosting confirmation. Qube B's app stops, qube A names B's (public)
    # address in an HSFETCH, qube B's app starts again with its stored key.
    t_send = B.send("DEL_ONION " + sid)
    B.wait(lambda l: l[:3] in ("250", "510", "552"), 10, t_send)
    time.sleep(1)
    t_a = A.send("HSFETCH " + sid)
    a_rep = A.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 10, t_a)
    a_res = A.wait(lambda l: l.startswith(f"650 HS_DESC RECEIVED {sid} ") or l.startswith(f"650 HS_DESC FAILED {sid} "),
                   90, t_a)
    info("S3 qube A's own HSFETCH of qube B's address", f"reply '{a_rep[1] if a_rep else None}', result: "
         + (a_res[1] if a_res else "no result event within 90s"))
    time.sleep(1)
    t_readd = B.send(f"ADD_ONION ED25519-V3:{key} Port=9999,10000")
    up = B.wait(lambda l: l.startswith(f"650 HS_DESC UPLOADED {sid} "), 240, t_readd)
    check("S3 own: qube B gets UPLOADED again after re-adding its service", bool(up),
          f"{up[0] - t_readd:.1f}s after ADD_ONION" if up else "none within 240s")
    time.sleep(3)
    hosting = [(t, l) for t, l in A.events(sid, t_readd) if l.split()[2] in ("CREATED", "UPLOAD", "UPLOADED")]
    check("S3 leak: qube A, having sent HSFETCH for qube B's address, gets no CREATED/UPLOAD/UPLOADED for it",
          not hosting, f"{len(hosting)} events, e.g. " + hosting[0][1] if hosting else "nothing")

    # S4: watch an address without looking it up. Tor refuses the HSFETCH
    # (552, unknown SERVER=), then another qube opens that onion over SOCKS.
    t_a = A.send("HSFETCH " + DDG + " SERVER=" + "0" * 40)
    a_rep = A.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 10, t_a)
    t_a2 = A.send("HSFETCH " + DDG + ".onion")
    a_rep2 = A.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 10, t_a2)
    time.sleep(1)
    before = len(A.events(DDG))
    t_visit = now()
    tl("qubeB", "..", f"opens {DDG}.onion:80 over SOCKS")
    visit = socks_visit(DDG)
    tl("qubeB", "..", "SOCKS result: " + visit)
    time.sleep(3)
    seen = A.events(DDG, t_visit)
    check("S4 leak: an HSFETCH that Tor refuses does not let qube A see another qube's visit of that onion",
          not seen, f"tor replies to qube A: '{a_rep[1] if a_rep else None}', '{a_rep2[1] if a_rep2 else None}'; "
          f"SOCKS visit: {visit}; events for qube A before the visit: {before}; after: "
          + ("; ".join(l for _, l in seen) or "nothing"))

    # S5: does HS_DESC_CONTENT work through onion-grater at all with v3?
    with open(os.path.join(a.profiles, "40_bisq.yml"), encoding="utf-8") as fh:
        text = fh.read()
    marker = "    HS_DESC_CONTENT:\n      suppress: true\n"
    with open("/etc/onion-grater.d/40_bisq.yml", "w", encoding="utf-8") as fh:
        fh.write(text.replace(marker, "    HS_DESC_CONTENT:\n"))
    C = Client("qubeB-content", QB)
    C.send("SETEVENTS HS_DESC HS_DESC_CONTENT")
    time.sleep(0.5)
    t_c = C.send("HSFETCH " + TORPROJECT)
    r1 = C.wait(lambda l: l.startswith(f"650 HS_DESC RECEIVED {TORPROJECT} ")
                or l.startswith(f"650 HS_DESC FAILED {TORPROJECT} "), 120, t_c)
    time.sleep(2)
    content = [l for _, l in C.snapshot() if "HS_DESC_CONTENT" in l]
    t_c2 = C.send("HSFETCH " + DDG)
    r2 = C.wait(lambda l: l.startswith(f"650 HS_DESC RECEIVED {DDG} ") or l.startswith(f"650 HS_DESC FAILED {DDG} "),
                120, t_c2)
    info("S5 HS_DESC_CONTENT with a v3 descriptor through onion-grater (profile variant that allows it)",
         f"first lookup result: {r1[1] if r1 else 'none'}; HS_DESC_CONTENT lines delivered: {len(content)}; "
         f"a second lookup on the same connection still gets a result: {bool(r2)}")

    for c in (A, B, C):
        c.close()
    time.sleep(0.5)
    og.terminate()
    tor.terminate()
    og_err.close()
    with open(a.out + ".onion-grater.stderr", encoding="utf-8", errors="replace") as fh:
        err = fh.read()
    res["onion_grater_tracebacks"] = err.count("Traceback")
    info("onion-grater stderr", f"{err.count('Traceback')} tracebacks")
    with open(a.out + ".timeline.txt", "w", encoding="utf-8") as fh:
        for t, who, d, text in sorted(TIMELINE):
            fh.write(f"{t:9.3f}s {who:14s} {d} {text}\n")
    with open(a.out + ".json", "w", encoding="utf-8") as fh:
        json.dump(res, fh, indent=1)


if __name__ == "__main__":
    main()
