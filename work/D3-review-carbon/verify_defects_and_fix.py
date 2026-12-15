import importlib.machinery
import importlib.util
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
import types


def load_mod(path, name):
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def run_defect1(og_path, profiles_dir, label):
    os.makedirs("/etc/onion-grater.d", exist_ok=True)
    for fn in os.listdir("/etc/onion-grater.d"):
        os.remove("/etc/onion-grater.d/" + fn)
    shutil.copy(
        os.path.join(profiles_dir, "40_haveno.yml"),
        "/etc/onion-grater.d/40_haveno.yml",
    )

    d = tempfile.mkdtemp()
    cookie = os.path.join(d, "cookie")
    torrc = os.path.join(d, "torrc")
    with open(torrc, "w", encoding="utf-8") as fh:
        fh.write(
            f"DataDirectory {d}\nDisableNetwork 1\nSocksPort 0\n"
            f"ControlPort 127.0.0.1:9052\nCookieAuthentication 1\n"
            f"CookieAuthFile {cookie}\n"
        )
    tor_proc = subprocess.Popen(
        ["tor", "-f", torrc], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
    )
    try:
        for _ in range(50):
            if os.path.exists(cookie) and os.path.getsize(cookie) == 32:
                break
            time.sleep(0.1)
        time.sleep(0.3)

        mod = load_mod(og_path, "og_d1")
        mod.GLOBAL_ARGS = types.SimpleNamespace(
            disable_filtering=False,
            debug=False,
            print_requests=False,
            print_responses=False,
            complain=False,
            control_cookie_path=cookie,
        )
        server = mod.FilteredControlPortProxy(
            ("10.137.0.1", 0), mod.FilteredControlPortProxyHandler
        )
        port = server.server_address[1]
        threading.Thread(target=server.serve_forever, daemon=True).start()

        watched = "duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad"
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.settimeout(5.0)
        s.bind(("10.137.0.11", 0))
        s.connect(("10.137.0.1", port))

        def send_cmd(line):
            s.sendall((line + "\r\n").encode())
            out = b""
            while not out.endswith(b"\r\n"):
                chunk = s.recv(4096)
                if not chunk:
                    break
                out += chunk
            return out.decode().strip()

        r1 = send_cmd("AUTHCHALLENGE SAFECOOKIE bad")
        time.sleep(0.05)
        r2 = send_cmd(f"HSFETCH {watched} SERVER={'0' * 40}")
        kept = list(mod.CLIENT_FETCHED_ONIONS.get("host:10.137.0.11", ()))
        s.close()
        ok = watched not in kept
        print(
            f"[Defect 1 / {label}] {'PASS (no poison)' if ok else 'FAIL (POISONED)'}: "
            f"r1={r1!r}, r2={r2!r}, CLIENT_FETCHED_ONIONS={kept}",
            flush=True,
        )
        sys.exit(0 if ok else 2)
    finally:
        tor_proc.terminate()
        tor_proc.wait(timeout=5)


def run_defect2(og_path, profiles_dir, lane_test_path, label):
    lane = load_mod(lane_test_path, "lt")
    mod = load_mod(og_path, "og_d2")
    cookie = f"/tmp/og-cookie-{label}"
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

    class Tor552(lane.MockTor):
        def handle(self, conn, line):
            parts = line.split()
            if (
                parts
                and parts[0].upper() == "HSFETCH"
                and any(p.startswith("SERVER=") for p in parts[2:])
            ):
                self.send(
                    conn,
                    '552 Server "0000000000000000000000000000000000000000" not found\r\n',
                )
                return
            super().handle(conn, line)

    tor = Tor552()
    lane.install_profile(profiles_dir, "40_bisq")
    server = mod.FilteredControlPortProxy(
        ("10.137.0.1", 0), mod.FilteredControlPortProxyHandler
    )
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()

    victim = lane.onion("race552")
    listener = lane.RawClient("10.137.0.11", port)
    listener.cmd("SETEVENTS HS_DESC")

    stop = False

    def spammer():
        c = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        c.settimeout(2.0)
        c.bind(("10.137.0.11", 0))
        c.connect(("10.137.0.1", port))
        cmd = f"HSFETCH {victim} SERVER={'0' * 40}\r\n".encode()
        while not stop:
            try:
                c.sendall(cmd)
                if not c.recv(4096):
                    break
            except Exception:
                break
        c.close()

    threads = [threading.Thread(target=spammer, daemon=True) for _ in range(2)]
    for t in threads:
        t.start()
    time.sleep(0.2)

    caught = 0
    trials = 20
    for _ in range(trials):
        before = len(listener.hs_desc())
        tor.socks_visit(victim)
        time.sleep(0.04)
        if len(listener.hs_desc()) > before:
            caught += 1

    stop = True
    for t in threads:
        t.join(timeout=1)
    total_leaked = len(listener.hs_desc())
    listener.close()
    ok = caught == 0 and total_leaked == 0
    print(
        f"[Defect 2 / {label}] {'PASS (0 leaks)' if ok else 'FAIL (LEAKED)'}: "
        f"caught {caught}/{trials} Qube B visits ({total_leaked} leaked events)",
        flush=True,
    )
    sys.exit(0 if ok else 2)


def main():
    if len(sys.argv) > 1:
        mode, og_path, label = sys.argv[1], sys.argv[2], sys.argv[3]
        profiles = "/d2/og/usr/share/doc/onion-grater-merger/examples"
        lane_test = "/lane/tests/test_hsdesc_isolation.py"
        if mode == "d1":
            run_defect1(og_path, profiles, label)
        else:
            run_defect2(og_path, profiles, lane_test, label)
        return

    for addr in ("10.137.0.1", "10.137.0.11", "10.137.0.12"):
        subprocess.run(
            ["ip", "addr", "add", addr + "/32", "dev", "lo"],
            check=False,
            stderr=subprocess.DEVNULL,
        )
    subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

    cases = [
        ("d1", "/d2/og/usr/lib/onion-grater", "2d7decca", 2),
        ("d2", "/d2/og/usr/lib/onion-grater", "2d7decca", 2),
        ("d1", "/out/og-fixed/usr/lib/onion-grater", "d3_fixed", 0),
        ("d2", "/out/og-fixed/usr/lib/onion-grater", "d3_fixed", 0),
    ]
    for mode, og_path, label, expected_rc in cases:
        res = subprocess.run(
            [sys.executable, __file__, mode, og_path, label], timeout=30
        )
        assert res.returncode == expected_rc, (
            f"{mode} {label}: got rc={res.returncode}, expected {expected_rc}"
        )
    print("ALL PRE-FIX FAIL -> POST-FIX PASS VERIFIED", flush=True)


if __name__ == "__main__":
    main()
