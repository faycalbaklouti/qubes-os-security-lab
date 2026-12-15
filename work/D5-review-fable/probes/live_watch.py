#!/usr/bin/python3
"""Lane D5 live-Tor check of the remaining limit ("P3").

Real tor on the public network in a container, the real onion-grater script as
its own process, the shipped 40_bisq.yml. Not a Whonix gateway, no real apps.

Qube A (10.137.0.11) sends one HSFETCH that Tor accepts, then only listens.
Afterwards an application of another qube opens the same onion over SOCKS.
Does qube A see the lookup that visit causes?

  W1: HSFETCH <onion 1> SERVER=<a relay from the consensus picked at random>.
      Tor accepts (250) and asks that one relay, which normally does not hold
      the descriptor, so nothing lands in Tor's descriptor cache.
  W2: plain HSFETCH <onion 2>. Tor fetches and caches the descriptor.
  W3: plain HSFETCH <onion 3>, then SIGNAL NEWNYM, which the default Whonix
      profile allows to every workstation and which empties Tor's client-side
      descriptor cache.
  W4: plain HSFETCH of an address whose descriptor cannot be found, so
      nothing is cached.

The profile is what the real onion-grater-merger makes of the default Whonix
profile plus the shipped 40_bisq.yml.

    python3 live_watch.py --og /t/usr/lib/onion-grater --profiles /t/.../examples \
        --label d3 --out /w/logs/live-watch-d3
"""

import argparse
import json
import os
import random
import shutil
import socket
import subprocess
import sys
import threading
import time

GRATER = "10.137.0.1"
QA = "10.137.0.11"
PORT = 9951
ONION1 = "duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad"
ONION2 = "2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid"
ONION3 = "facebookwkhpilnemxj7asaniu7vnjjbiltxjqhye3mhbshg7kx5tfyd"
# An address whose descriptor the HSDirs did not have on 12 Dec 2026.
ONION4 = "p53lf57qovyuvwsc6xnrppyply3vtqm7l6pcobkmyqsiofyeznfu5uqd"
T0 = time.monotonic()
TIMELINE = []


def now():
    return time.monotonic() - T0


class Client:
    def __init__(self, src):
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.sock.bind((src, 0))
        self.sock.connect((GRATER, PORT))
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
                line = raw.decode(errors="replace").rstrip("\r")
                with self.lock:
                    self.lines.append((now(), line))
                TIMELINE.append((now(), "qubeA", "<-", line[:200]))

    def send(self, line):
        TIMELINE.append((now(), "qubeA", "->", line))
        self.sock.sendall((line + "\r\n").encode())
        return now()

    def wait(self, pred, timeout, since=0.0):
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            with self.lock:
                for t, line in self.lines:
                    if t >= since and pred(line):
                        return t, line
            time.sleep(0.05)
        return None

    def events(self, addr, since=0.0):
        with self.lock:
            return [(t, l) for t, l in self.lines if t >= since and l.startswith("650") and addr in l]


def socks_visit(host, port=80, timeout=90):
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
    ap.add_argument("--default-profile", required=True,
                    help="30_whonix-default.yml from anon-gw-anonymizer-config")
    ap.add_argument("--merger", required=True, help="usr/lib/onion-grater-merger")
    a = ap.parse_args()
    res = {"label": a.label, "og": a.og, "checks": []}

    def note(name, ok, detail):
        res["checks"].append({"check": name, "ok": ok, "detail": detail})
        tag = "INFO" if ok is None else ("PASS" if ok else "FAIL")
        print(f"{tag} {name}: {detail}")
        sys.stdout.flush()

    for addr in (GRATER, QA):
        subprocess.run(["ip", "addr", "add", addr + "/32", "dev", "lo"], check=False,
                       stderr=subprocess.DEVNULL)
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

    data = "/tmp/tor-data"
    os.makedirs(data, mode=0o700, exist_ok=True)
    cookie = data + "/control_auth_cookie"
    tor = subprocess.Popen(
        ["tor", "--DataDirectory", data, "--ControlPort", "127.0.0.1:9052",
         "--CookieAuthentication", "1", "--CookieAuthFile", cookie,
         "--SocksPort", "127.0.0.1:9050", "--Log", "notice file " + a.out + ".tor.log",
         "--RunAsDaemon", "0"],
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
        note("tor bootstrapped", False, boot)
        tor.kill()
        sys.exit(2)
    relays = [r for r in ctl.get_network_statuses()
              if {"Fast", "Stable", "Running", "Valid", "V2Dir"} <= set(r.flags)]
    relay = random.Random(20261212).choice(relays)
    ctl.close()
    note("tor bootstrapped on the real network", True,
         f"{res['tor_version']}; relay for SERVER= picked from {len(relays)} candidates: ${relay.fingerprint}~{relay.nickname}")

    os.makedirs("/etc/onion-grater.d", exist_ok=True)
    for f in os.listdir("/etc/onion-grater.d"):
        os.unlink(os.path.join("/etc/onion-grater.d", f))
    # As on a gateway where the user enabled the Bisq profile: the real
    # onion-grater-merger merges it with the default Whonix profile.
    os.makedirs("/etc/onion-grater-merger.d", exist_ok=True)
    for f in os.listdir("/etc/onion-grater-merger.d"):
        os.unlink(os.path.join("/etc/onion-grater-merger.d", f))
    shutil.copy(a.default_profile, "/etc/onion-grater-merger.d/30_whonix-default.yml")
    shutil.copy(os.path.join(a.profiles, "40_bisq.yml"), "/etc/onion-grater-merger.d/40_bisq.yml")
    m = subprocess.run([sys.executable, a.merger], capture_output=True, text=True)
    note("onion-grater-merger wrote the merged profile", m.returncode == 0
         and os.listdir("/etc/onion-grater.d") == ["30_autogenerated.yml"],
         f"rc={m.returncode}, /etc/onion-grater.d: {os.listdir('/etc/onion-grater.d')} {m.stderr.strip()[:200]}")
    og_err = open(a.out + ".onion-grater.stderr", "w")
    og = subprocess.Popen([a.og, "--listen-address", GRATER, "--listen-port", str(PORT),
                           "--control-cookie-path", cookie], stdout=og_err, stderr=og_err)
    for _ in range(100):
        try:
            socket.create_connection((GRATER, PORT), timeout=0.2).close()
            break
        except OSError:
            time.sleep(0.1)

    A = Client(QA)
    A.send("SETEVENTS HS_DESC")
    time.sleep(0.5)

    def scenario(tag, onion, command, newnym=False):
        t = A.send(command)
        rep = A.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 30, t)
        own = A.wait(lambda l: l.startswith(f"650 HS_DESC RECEIVED {onion} ")
                     or l.startswith(f"650 HS_DESC FAILED {onion} "), 120, t)
        time.sleep(5)
        if newnym:
            tn = A.send("SIGNAL NEWNYM")
            nrep = A.wait(lambda l: l[:3] in ("250", "510", "513", "552"), 30, tn)
            note(f"{tag} qube A sends SIGNAL NEWNYM (allowed by the default Whonix profile)", None,
                 f"reply '{nrep[1] if nrep else None}'")
            time.sleep(12)
        before = A.events(onion)
        t_visit = now()
        TIMELINE.append((t_visit, "otherqube", "..", f"opens {onion}.onion:80 over SOCKS"))
        visit = socks_visit(onion)
        TIMELINE.append((now(), "otherqube", "..", "SOCKS result: " + visit))
        time.sleep(3)
        seen = A.events(onion, t_visit)
        note(f"{tag} qube A's own lookup", None,
             f"command '{command}', reply '{rep[1] if rep else None}', result: "
             + (own[1] if own else "no result event within 120 s")
             + f"; events for qube A before the visit: {len(before)}")
        note(f"{tag} after one accepted HSFETCH, qube A does not see another qube's visit of that onion",
             not seen, f"SOCKS visit: {visit}; events for qube A caused by the visit: "
             + ("; ".join(l for _, l in seen) or "nothing"))

    scenario("W1", ONION1, f"HSFETCH {ONION1} SERVER={relay.fingerprint}")
    scenario("W2", ONION2, f"HSFETCH {ONION2}")
    scenario("W3", ONION3, f"HSFETCH {ONION3}", newnym=True)
    scenario("W4", ONION4, f"HSFETCH {ONION4}")

    A.sock.close()
    time.sleep(0.5)
    og.terminate()
    tor.terminate()
    og_err.close()
    with open(a.out + ".onion-grater.stderr", encoding="utf-8", errors="replace") as fh:
        res["onion_grater_tracebacks"] = fh.read().count("Traceback")
    with open(a.out + ".timeline.txt", "w", encoding="utf-8") as fh:
        for t, who, d, text in sorted(TIMELINE):
            fh.write(f"{t:9.3f}s {who:10s} {d} {text}\n")
    with open(a.out + ".json", "w", encoding="utf-8") as fh:
        json.dump(res, fh, indent=1)


if __name__ == "__main__":
    main()
