#!/usr/bin/env python3
import argparse
import datetime
import http.server
import os
import re
import shutil
import signal
import socket
import socketserver
import subprocess
import sys
import threading
import time
from email.utils import formatdate
from pathlib import Path

BASE_DIR = Path("/run/exp-u73-tornet")
ADDR = "198.51.100.10"
TOR_BIN = "/usr/bin/tor"
GENCERT_BIN = "/usr/bin/tor-gencert"


class TimeHTTPHandler(http.server.BaseHTTPRequestHandler):
    offset_seconds = 0

    def log_message(self, fmt, *args):
        pass

    def _reply(self, send_body=True):
        now = time.time() + self.offset_seconds
        date_hdr = formatdate(now, usegmt=True)
        body = b"OK\n"
        self.send_response_only(200, "OK")
        self.send_header("Date", date_hdr)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if send_body:
            self.wfile.write(body)

    def do_GET(self):
        self._reply(True)

    def do_HEAD(self):
        self._reply(False)


class ReusableTCPServer(socketserver.ThreadingMixIn, socketserver.TCPServer):
    allow_reuse_address = True
    daemon_threads = True


def start_http_servers(ports):
    servers = []
    for p in ports:
        srv = ReusableTCPServer(("127.0.0.1", p), TimeHTTPHandler)
        t = threading.Thread(target=srv.serve_forever, daemon=True)
        t.start()
        servers.append(srv)
    return servers


def run_cmd(cmd, **kw):
    return subprocess.run(cmd, check=True, text=True, capture_output=True, **kw)


def set_sys_time(ts_float):
    s = f"@{ts_float:.6f}"
    run_cmd(["date", "-u", "-s", s])


def ensure_dummy_ip(addr):
    r = subprocess.run(["ip", "link", "show", "dummy0"], capture_output=True)
    if r.returncode != 0:
        run_cmd(["ip", "link", "add", "dummy0", "type", "dummy"])
    run_cmd(["ip", "link", "set", "dummy0", "up"])
    r2 = subprocess.run(["ip", "addr", "show", "dev", "dummy0"], capture_output=True, text=True)
    if addr not in r2.stdout:
        run_cmd(["ip", "addr", "add", f"{addr}/24", "dev", "dummy0"])


def gen_authority(idx, addr, cert_time_ts):
    d = BASE_DIR / f"auth{idx}"
    keys = d / "keys"
    keys.mkdir(parents=True, exist_ok=True)
    os.chmod(d, 0o700)
    os.chmod(keys, 0o700)
    orport = 5000 + idx
    dirport = 7000 + idx

    saved_now = time.time()
    set_sys_time(cert_time_ts)
    try:
        subprocess.run(
            [
                GENCERT_BIN,
                "--create-identity-key",
                "-m", "12",
                "-a", f"{addr}:{dirport}",
                "-i", str(keys / "authority_identity_key"),
                "-s", str(keys / "authority_signing_key"),
                "-c", str(keys / "authority_certificate"),
                "--passphrase-fd", "0",
            ],
            input="testpass\n",
            text=True,
            capture_output=True,
            check=True,
        )
    finally:
        set_sys_time(saved_now)

    cert_txt = (keys / "authority_certificate").read_text()
    m_v3 = re.search(r"^fingerprint\s+([0-9A-Fa-f]{40})", cert_txt, re.M)
    v3ident = m_v3.group(1)

    tmp_rc = d / "torrc.init"
    tmp_rc.write_text(f"DataDirectory {d}\nORPort {addr}:{orport}\nAddress {addr}\nExitRelay 0\n")
    r_fp = run_cmd([TOR_BIN, "--list-fingerprint", "-f", str(tmp_rc)])
    m_fp = re.search(r"([0-9A-Fa-f]{4}(?:\s+[0-9A-Fa-f]{4}){9})", r_fp.stdout)
    fp = m_fp.group(1).replace(" ", "")
    tmp_rc.unlink()

    return {
        "name": f"auth{idx}",
        "dir": d,
        "orport": orport,
        "dirport": dirport,
        "v3ident": v3ident,
        "fp": fp,
        "dirauth_line": f"DirAuthority auth{idx} orport={orport} no-v2 v3ident={v3ident} {addr}:{dirport} {fp}",
    }


def write_torrc_and_start(node_dir, text):
    rc = node_dir / "torrc"
    rc.write_text(text)
    log = node_dir / "notice.log"
    p = subprocess.Popen(
        [TOR_BIN, "-f", str(rc)],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    return p


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--addr", default=ADDR)
    ap.add_argument("--real-utc", type=float, default=None, help="True UTC unixtime at start")
    args = ap.parse_args()

    real_start = args.real_utc if args.real_utc is not None else time.time()
    mono_start = time.monotonic()

    def true_now():
        return real_start + (time.monotonic() - mono_start)

    if BASE_DIR.exists():
        shutil.rmtree(BASE_DIR)
    BASE_DIR.mkdir(parents=True)
    ensure_dummy_ip(args.addr)

    cert_ts = real_start - 60 * 86400
    auths = [gen_authority(i, args.addr, cert_ts) for i in (1, 2, 3)]
    dirauth_block = "\n".join(a["dirauth_line"] for a in auths)

    cur_hour_ts = int(real_start // 3600) * 3600
    vote_start_ts = cur_hour_ts - 65

    common = f"""TestingTorNetwork 1
Address {args.addr}
AssumeReachable 1
PublishServerDescriptor 1
AuthDirHasIPv6Connectivity 0
ProtocolWarnings 1
SafeLogging 0
EnforceDistinctSubnets 0
{dirauth_block}
"""

    auth_extra = """AuthoritativeDirectory 1
V3AuthoritativeDirectory 1
ExitRelay 0
ContactInfo exp-u73-auth@local
V3AuthVotingInterval 1 hour
TestingV3AuthInitialVotingInterval 20 seconds
V3AuthVoteDelay 5 seconds
TestingV3AuthInitialVoteDelay 5 seconds
V3AuthDistDelay 5 seconds
TestingV3AuthInitialDistDelay 5 seconds
V3AuthNIntervalsValid 3
TestingDirAuthVoteGuard *
TestingDirAuthVoteHSDir *
TestingDirAuthVoteExit *
TestingMinExitFlagThreshold 0
"""

    procs = []
    try:
        http_ports = [18080, 18081, 18082]
        start_http_servers(http_ports)

        set_sys_time(vote_start_ts)
        print(f"[tornet] Set netvm clock to {datetime.datetime.fromtimestamp(vote_start_ts, datetime.timezone.utc)} for fast 3h consensus vote", flush=True)

        for a in auths:
            cfg = (
                f"{common}\n{auth_extra}\n"
                f"DataDirectory {a['dir']}\nNickname {a['name']}\n"
                f"ORPort {args.addr}:{a['orport']}\nDirPort {args.addr}:{a['dirport']}\n"
                f"SocksPort 0\nLog notice file {a['dir']}/notice.log\n"
            )
            procs.append(write_torrc_and_start(a["dir"], cfg))

        for i in (1, 2, 3):
            rd = BASE_DIR / f"relay{i}"
            rd.mkdir(parents=True, exist_ok=True)
            os.chmod(rd, 0o700)
            cfg = (
                f"{common}\nDataDirectory {rd}\nNickname relay{i}\n"
                f"ORPort {args.addr}:{5010+i}\nDirPort {args.addr}:{7010+i}\n"
                f"ExitRelay 1\nExitPolicy accept *:*\n"
                f"SocksPort 0\nLog notice file {rd}/notice.log\n"
            )
            procs.append(write_torrc_and_start(rd, cfg))

        cons_file = auths[0]["dir"] / "cached-microdesc-consensus"
        deadline = time.monotonic() + 150
        got_cons = False
        while time.monotonic() < deadline:
            if cons_file.exists() and cons_file.stat().st_size > 200:
                txt = cons_file.read_text(errors="replace")
                m_va = re.search(r"^valid-after (\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})", txt, re.M)
                m_vu = re.search(r"^valid-until (\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})", txt, re.M)
                routers = len(re.findall(r"^r ", txt, re.M))
                if m_va and m_vu and routers >= 5:
                    dt_va = datetime.datetime.strptime(m_va.group(1), "%Y-%m-%d %H:%M:%S")
                    dt_vu = datetime.datetime.strptime(m_vu.group(1), "%Y-%m-%d %H:%M:%S")
                    if (dt_vu - dt_va).total_seconds() == 10800 and dt_va.minute == 0 and dt_va.second == 0:
                        print(f"[tornet] Consensus ready with {routers} relays", flush=True)
                        got_cons = True
                        break
            time.sleep(1)

        if not got_cons:
            print("[tornet] ERROR: consensus not formed in 90s!", file=sys.stderr, flush=True)
            for a in auths:
                lf = a["dir"] / "notice.log"
                if lf.exists():
                    print(f"--- {a['name']} ---\n" + lf.read_text()[-1500:], file=sys.stderr)
            sys.exit(1)

        txt = cons_file.read_text(errors="replace")
        for line in txt.splitlines()[:10]:
            if line.startswith(("valid-after", "fresh-until", "valid-until")):
                print(f"[tornet] CONSENSUS: {line}", flush=True)

        t_real = true_now()
        set_sys_time(t_real)
        print(f"[tornet] Restored netvm clock to true UTC {datetime.datetime.fromtimestamp(t_real, datetime.timezone.utc)}", flush=True)

        onions = []
        for idx, hport in enumerate(http_ports):
            hd = BASE_DIR / f"hs{idx}"
            hs_dir = hd / "hsv3"
            hs_dir.mkdir(parents=True, exist_ok=True)
            os.chmod(hd, 0o700)
            os.chmod(hs_dir, 0o700)
            cfg = (
                f"{common}\nDataDirectory {hd}\nSocksPort 0\n"
                f"HiddenServiceDir {hs_dir}\nHiddenServiceVersion 3\n"
                f"HiddenServicePort 80 127.0.0.1:{hport}\n"
                f"Log notice file {hd}/notice.log\n"
            )
            procs.append(write_torrc_and_start(hd, cfg))

        deadline = time.monotonic() + 90
        while time.monotonic() < deadline:
            ready = 0
            for idx in range(3):
                hn = BASE_DIR / f"hs{idx}" / "hsv3" / "hostname"
                lg = BASE_DIR / f"hs{idx}" / "notice.log"
                if hn.exists() and lg.exists() and "Bootstrapped 100%" in lg.read_text(errors="replace"):
                    ready += 1
            if ready == 3:
                break
            time.sleep(1)

        for idx in range(3):
            hn = (BASE_DIR / f"hs{idx}" / "hsv3" / "hostname").read_text().strip()
            onions.append(hn)
            print(f"[tornet] ONION pool {idx}: http://{hn}", flush=True)

        gw_torrc = (
            f"{dirauth_block}\n"
            "TestingTorNetwork 1\n"
            "EnforceDistinctSubnets 0\n"
            "ClientRejectInternalAddresses 0\n"
        )
        (BASE_DIR / "gw_torrc.conf").write_text(gw_torrc)

        sdw_conf = (
            f'SDWDATE_POOL_ZERO=(\n    "http://{onions[0]} # local-exp-u73-pool0"\n)\n'
            f'SDWDATE_POOL_ONE=(\n    "http://{onions[1]} # local-exp-u73-pool1"\n)\n'
            f'SDWDATE_POOL_TWO=(\n    "http://{onions[2]} # local-exp-u73-pool2"\n)\n'
        )
        (BASE_DIR / "sdwdate_50_user.conf").write_text(sdw_conf)
        (BASE_DIR / "READY").write_text("OK\n")
        print("[tornet] READY", flush=True)

        stop = False
        def _sig(signum, frame):
            nonlocal stop
            stop = True
        signal.signal(signal.SIGTERM, _sig)
        signal.signal(signal.SIGINT, _sig)
        while not stop:
            time.sleep(1)
    finally:
        for p in procs:
            try:
                p.terminate()
            except Exception:
                pass
        for p in procs:
            try:
                p.wait(timeout=5)
            except Exception:
                p.kill()


if __name__ == "__main__":
    main()
