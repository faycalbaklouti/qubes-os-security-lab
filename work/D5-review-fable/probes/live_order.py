#!/usr/bin/python3
"""Lane D5 live-Tor ordering check.

Real tor on the public network in a container, the real onion-grater script as
its own process. Not a Whonix gateway, no real apps.

1. Straight on Tor's control port: how long after the HSFETCH reply does the
   first HS_DESC event arrive on the same connection?
2. Through onion-grater, with the shipped Bisq profile plus one REQUESTED
   pattern that matches Tor's v3 line (no shipped profile forwards it):
   how many of the client's own REQUESTED events arrive, on the asking
   connection and on a second connection of the same qube?

    python3 live_order.py --og /t/usr/lib/onion-grater --profiles /t/.../examples \
        --label d3 --out /w/logs/live-order-d3 [--n 30]
"""

import argparse
import json
import os
import socket
import subprocess
import sys
import threading
import time

GRATER = "10.137.0.1"
QA = "10.137.0.11"
PORT = 9951


class Client:
    def __init__(self, src, dst):
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        if src:
            self.sock.bind((src, 0))
        self.sock.connect(dst)
        self.sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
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
            t = time.monotonic()
            buf += d
            while b"\n" in buf:
                raw, buf = buf.split(b"\n", 1)
                with self.lock:
                    self.lines.append((t, raw.decode(errors="replace").rstrip("\r")))

    def send(self, line):
        self.sock.sendall((line + "\r\n").encode())
        return time.monotonic()

    def wait(self, pred, timeout, since=0.0):
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            with self.lock:
                for t, line in self.lines:
                    if t >= since and pred(line):
                        return t, line
            time.sleep(0.005)
        return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--og", required=True)
    ap.add_argument("--profiles", required=True)
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--n", type=int, default=30)
    a = ap.parse_args()
    res = {"label": a.label, "og": a.og}

    for addr in (GRATER, QA):
        subprocess.run(["ip", "addr", "add", addr + "/32", "dev", "lo"], check=False,
                       stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

    data = "/tmp/tor-data"
    os.makedirs(data, mode=0o700, exist_ok=True)
    cookie = data + "/control_auth_cookie"
    tor = subprocess.Popen(
        ["tor", "--DataDirectory", data, "--ControlPort", "127.0.0.1:9052",
         "--CookieAuthentication", "1", "--CookieAuthFile", cookie, "--SocksPort", "0",
         "--Log", "notice file " + a.out + ".tor.log", "--RunAsDaemon", "0"],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    res["tor_version"] = subprocess.run(["tor", "--version"], capture_output=True,
                                        text=True).stdout.splitlines()[0]

    import stem.control
    ctl = None
    boot = ""
    end = time.monotonic() + 240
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
        print("FAIL tor did not bootstrap: " + boot)
        tor.kill()
        sys.exit(2)
    print(f"tor bootstrapped: {res['tor_version']}")

    # Valid v3 addresses nobody hosts: let Tor make them and remove them again.
    addrs = []
    for _ in range(3 * a.n):
        r = ctl.msg("ADD_ONION NEW:ED25519-V3 Flags=DiscardPK Port=9,127.0.0.1:9")
        sid = [l for l in str(r).splitlines() if l.startswith("ServiceID=")][0].split("=", 1)[1]
        ctl.msg("DEL_ONION " + sid)
        addrs.append(sid)
    ctl.close()
    time.sleep(2)

    with open(cookie, "rb") as fh:
        cookie_hex = fh.read().hex()

    # 1. straight on Tor's control port
    d = Client(None, ("127.0.0.1", 9052))
    d.send("AUTHENTICATE " + cookie_hex)
    d.wait(lambda l: l.startswith("250"), 5)
    d.send("SETEVENTS HS_DESC")
    time.sleep(0.5)
    gaps = []
    order_wrong = 0
    for x in addrs[: a.n]:
        t = d.send("HSFETCH " + x)
        rep = d.wait(lambda l: l == "250 OK", 5, t)
        ev = d.wait(lambda l, x=x: l.startswith(f"650 HS_DESC REQUESTED {x} "), 5, t)
        if rep and ev:
            gaps.append((ev[0] - rep[0]) * 1000)
            with d.lock:
                since = [l for ts, l in d.lines if ts >= t]
            if since.index(ev[1]) < since.index("250 OK"):
                order_wrong += 1
        time.sleep(0.2)
    gaps.sort()
    res["direct"] = {
        "lookups": a.n, "with_requested_event": len(gaps),
        "event_before_reply": order_wrong,
        "gap_ms_min": round(gaps[0], 3) if gaps else None,
        "gap_ms_median": round(gaps[len(gaps) // 2], 3) if gaps else None,
        "gap_ms_max": round(gaps[-1], 3) if gaps else None,
        "same_read_as_reply": sum(1 for g in gaps if g == 0.0),
    }
    print("direct on Tor's control port:", json.dumps(res["direct"]))
    d.sock.close()

    # 2. through onion-grater
    os.makedirs("/etc/onion-grater.d", exist_ok=True)
    for f in os.listdir("/etc/onion-grater.d"):
        os.unlink(os.path.join("/etc/onion-grater.d", f))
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
    with open("/etc/onion-grater.d/40_bisq.yml", "w", encoding="utf-8") as fh:
        fh.write(text)
    og_err = open(a.out + ".onion-grater.stderr", "w")
    og = subprocess.Popen([a.og, "--listen-address", GRATER, "--listen-port", str(PORT),
                           "--control-cookie-path", cookie], stdout=og_err, stderr=og_err)
    for _ in range(100):
        try:
            socket.create_connection((GRATER, PORT), timeout=0.2).close()
            break
        except OSError:
            time.sleep(0.1)

    def through(name, sample, two_conns):
        asker = Client(QA, (GRATER, PORT))
        listener = Client(QA, (GRATER, PORT)) if two_conns else asker
        listener.send("SETEVENTS HS_DESC")
        time.sleep(0.5)
        got_req = got_req_1s = got_res = answered = 0
        for x in sample:
            t = asker.send("HSFETCH " + x)
            rep = asker.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 5, t)
            answered += 1 if rep and rep[1].startswith("250") else 0
            if listener.wait(lambda l, x=x: l.startswith(f"650 HS_DESC REQUESTED {x} "), 1.0, t):
                got_req_1s += 1
            time.sleep(0.2)
        time.sleep(20)
        for x in sample:
            if listener.wait(lambda l, x=x: l.startswith(f"650 HS_DESC FAILED {x} ")
                             or l.startswith(f"650 HS_DESC RECEIVED {x} "), 0.01):
                got_res += 1
            if listener.wait(lambda l, x=x: l.startswith(f"650 HS_DESC REQUESTED {x} "), 0.01):
                got_req += 1
        res[name] = {"lookups": len(sample), "accepted": answered,
                     "own_REQUESTED_delivered": got_req,
                     "own_REQUESTED_within_1s": got_req_1s, "own_result_delivered": got_res}
        print(f"{name}:", json.dumps(res[name]))
        asker.sock.close()
        if two_conns:
            listener.sock.close()

    through("through onion-grater, one connection", addrs[a.n: 2 * a.n], False)
    through("through onion-grater, listener on a second connection", addrs[2 * a.n:], True)

    og.terminate()
    tor.terminate()
    og_err.close()
    with open(a.out + ".onion-grater.stderr", encoding="utf-8", errors="replace") as fh:
        res["onion_grater_tracebacks"] = fh.read().count("Traceback")
    with open(a.out + ".json", "w", encoding="utf-8") as fh:
        json.dump(res, fh, indent=1)


if __name__ == "__main__":
    main()
