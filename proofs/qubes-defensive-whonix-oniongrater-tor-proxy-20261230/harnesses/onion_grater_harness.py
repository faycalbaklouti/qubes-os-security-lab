#!/usr/bin/python3 -B
"""Runs the real onion-grater against a real tor and checks what tor sees.

Usage: onion_grater_harness.py TREE

TREE is a checkout of Whonix/onion-grater. The script moves itself into a new
mount and network namespace (so it needs root, or a user namespace), where it
has an interface of its own with the addresses of three Workstations, an
overlay on /etc for /etc/onion-grater.d, and no network to the outside:

  tor 0.4.x with DisableNetwork 1, control port 127.0.0.1:9053
  a relay on 127.0.0.1:9052 that logs what onion-grater sends to tor
  onion-grater from TREE, listening on 10.137.0.15:9051

Every check prints "ok" or "not ok". The exit status is 1 if one failed.
"""

import importlib.machinery
import importlib.util
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time

if os.environ.get("OG_HARNESS_IN_NS") != "1":
    os.environ["OG_HARNESS_IN_NS"] = "1"
    unshare = ["unshare", "--mount", "--net"]
    if os.geteuid() != 0:
        unshare.insert(1, "--map-root-user")
    os.execvp(unshare[0], unshare + [sys.executable, "-B"] + sys.argv)

import yaml  # noqa: E402

TREE = os.path.abspath(sys.argv[1])
SCRATCH = tempfile.mkdtemp(
    prefix="og-harness-", dir=os.environ.get("VERIFY_TMP") or None
)
ONION_GRATER = f"{TREE}/usr/lib/onion-grater"
MERGER = f"{TREE}/usr/lib/onion-grater-merger"
EXAMPLES = f"{TREE}/usr/share/doc/onion-grater-merger/examples"
WS_A, WS_B = "10.137.0.15", "10.137.0.16"
FAILED = 0
CHECKS = 0


def check(ok, text):
    global FAILED, CHECKS
    CHECKS += 1
    if not ok:
        FAILED += 1
    print(("ok - " if ok else "not ok - ") + text, flush=True)


def run(*args):
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL)


def setup_namespace():
    run("mount", "--make-rprivate", "/")
    run("ip", "link", "set", "lo", "up")
    run("ip", "link", "add", "ws0", "type", "dummy")
    for address in (WS_A, WS_B, "10.137.0.17"):
        run("ip", "addr", "add", f"{address}/24", "dev", "ws0")
    run("ip", "link", "set", "ws0", "up")
    for name, target in (("etc", "/etc"), ("usr-local-etc", "/usr/local/etc")):
        os.makedirs(target, exist_ok=True)
        upper = f"{SCRATCH}/{name}-upper"
        os.makedirs(upper)
        os.makedirs(f"{SCRATCH}/{name}-work")
        run(
            "mount", "-t", "overlay", "overlay", "-o",
            f"lowerdir={target},upperdir={upper},workdir={SCRATCH}/{name}-work",
            target,
        )
    os.makedirs("/etc/onion-grater.d")


class Relay(threading.Thread):
    """Forwards 127.0.0.1:9052 to tor and keeps what the client sent."""

    def __init__(self):
        super().__init__(daemon=True)
        self.sock = socket.socket()
        self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.sock.bind(("127.0.0.1", 9052))
        self.sock.listen(64)
        self.lock = threading.Lock()
        self.sent = b""
        self.connections = 0

    def pump(self, source, target, log):
        try:
            while True:
                data = source.recv(65536)
                if not data:
                    break
                if log:
                    with self.lock:
                        self.sent += data
                target.sendall(data)
        except OSError:
            pass
        for sock in (source, target):
            try:
                sock.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass

    def run(self):
        while True:
            client, _ = self.sock.accept()
            with self.lock:
                self.connections += 1
            tor = socket.create_connection(("127.0.0.1", 9053))
            threading.Thread(
                target=self.pump, args=(client, tor, True), daemon=True
            ).start()
            threading.Thread(
                target=self.pump, args=(tor, client, False), daemon=True
            ).start()

    def seen(self):
        with self.lock:
            return self.sent


class Control:
    """A control connection, to tor itself or to onion-grater."""

    def __init__(self, address, port, source=None, cookie=None, timeout=5):
        self.sock = socket.create_connection(
            (address, port), timeout=timeout, source_address=(source, 0) if source else None
        )
        self.buf = b""
        if cookie:
            self.cmd(b"AUTHENTICATE " + cookie.hex().encode() + b"\r\n")

    def send(self, data):
        self.sock.sendall(data)

    def cmd(self, data):
        """Sends data and returns the reply up to its status line, or what
        came before the connection ended."""
        try:
            self.sock.sendall(data)
        except OSError:
            return ""
        return self.reply()

    def reply(self):
        try:
            while not re.search(rb"(^|\r\n)\d{3} [^\r\n]*\r\n$", self.buf):
                chunk = self.sock.recv(65536)
                if not chunk:
                    break
                self.buf += chunk
        except OSError:
            pass
        reply, self.buf = self.buf, b""
        return reply.decode("latin-1")

    def close(self):
        self.sock.close()


def service_ids(text):
    return re.findall(r"[a-z2-7]{56}", text)


class Stack:
    def __init__(self):
        os.makedirs(f"{SCRATCH}/data", mode=0o700)
        self.cookie_path = f"{SCRATCH}/data/control.authcookie"
        with open(f"{SCRATCH}/torrc", "w") as torrc:
            torrc.write(
                f"DataDirectory {SCRATCH}/data\nDisableNetwork 1\nSocksPort 0\n"
                "ControlPort 127.0.0.1:9053\nCookieAuthentication 1\n"
                f"CookieAuthFile {self.cookie_path}\n"
                f"Log notice file {SCRATCH}/tor.log\n"
            )
        self.tor = subprocess.Popen(
            ["tor", "-f", f"{SCRATCH}/torrc"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        wait_for(lambda: self.tor_up(), "tor")
        with open(self.cookie_path, "rb") as cookie:
            self.cookie = cookie.read()
        self.relay = Relay()
        self.relay.start()
        self.log = open(f"{SCRATCH}/onion-grater.log", "w+")
        self.og = subprocess.Popen(
            [sys.executable, "-IBu", ONION_GRATER,
             "--listen-address", WS_A, "--listen-port", "9051",
             "--control-cookie-path", self.cookie_path, "--debug"],
            stdout=self.log, stderr=self.log,
        )
        wait_for(lambda: port_open(WS_A, 9051), "onion-grater")

    def tor_up(self):
        try:
            if not (os.path.exists(self.cookie_path) and port_open("127.0.0.1", 9053)):
                return False
            with open(self.cookie_path, "rb") as cookie:
                return len(cookie.read()) == 32
        except OSError:
            return False

    def tor_direct(self):
        return Control("127.0.0.1", 9053, cookie=self.cookie)

    def client(self, source=WS_A):
        return Control(WS_A, 9051, source=source)

    def og_log(self):
        self.log.flush()
        with open(f"{SCRATCH}/onion-grater.log") as log:
            return log.read()

    def stop(self):
        self.og.terminate()
        self.tor.terminate()
        self.og.wait()
        self.tor.wait()


def port_open(address, port):
    with socket.socket() as sock:
        sock.settimeout(1)
        return sock.connect_ex((address, port)) == 0


def wait_for(condition, what, seconds=30):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if condition():
            return
        time.sleep(0.1)
    raise SystemExit(f"{what} did not come up")


def install_profiles(*files, extra_commands=None):
    """Makes the given example profiles the only ones in /etc/onion-grater.d."""
    for old in os.listdir("/etc/onion-grater.d"):
        os.remove(f"/etc/onion-grater.d/{old}")
    for name in files:
        with open(f"{EXAMPLES}/{name}") as source:
            profile = yaml.safe_load(source)
        for command, rules in (extra_commands or {}).items():
            profile[0].setdefault("commands", {}).setdefault(command, []).extend(rules)
        with open(f"/etc/onion-grater.d/{name}", "w") as target:
            yaml.safe_dump(profile, target)


def onions_of(stack_client, what="current"):
    return service_ids(stack_client.cmd(f"GETINFO onions/{what}\r\n".encode()))


def finding_1_nul_byte(stack):
    print("# NUL byte in ADD_ONION against 40_bisq.yml")
    install_profiles("40_bisq.yml", extra_commands={"GETINFO": [{"pattern": "onions/current"}]})

    direct = stack.tor_direct()
    reply = direct.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,198.51.100.77:8888\x00,9999\r\n")
    check("250 OK" in reply and service_ids(reply),
          "premise: tor itself reads a line with a NUL byte as the text before the NUL")
    reply = direct.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,not-a-target\x00,9999\r\n")
    check(reply.startswith("512"),
          "premise: tor refuses a bad text before the NUL, so it does parse that text")
    direct.close()

    sent_before = len(stack.relay.seen())
    client = stack.client()
    reply = client.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,198.51.100.77:8888\x00,9999\r\n")
    created = onions_of(client)
    forwarded = stack.relay.seen()[sent_before:]
    print(f"info: reply to the NUL byte line: {reply.strip()[:40]!r}")
    print(f"info: onions/current after it: {len(created)} onion service(s)")
    sent_line = re.search(rb"ADD_ONION[^\r\n]*", forwarded)
    print(f"info: ADD_ONION line onion-grater sent to tor: {sent_line.group(0) if sent_line else None!r}")
    check(reply.startswith("510"), "NUL byte line is answered with 510 Command filtered")
    check(not created, "tor holds no onion service for the NUL byte line")
    check(b"198.51.100.77" not in forwarded,
          "the address chosen by the client never reaches tor")
    client.close()

    sent_before = len(stack.relay.seen())
    client = stack.client()
    reply = client.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,9999\r\n")
    created = onions_of(client)
    forwarded = stack.relay.seen()[sent_before:]
    check("250 OK" in reply and len(created) == 1,
          "the plain ADD_ONION still creates one onion service")
    check(f"Port=81,{WS_A}:9999".encode() in forwarded,
          "the target of the plain ADD_ONION is rewritten to the client address")
    client.close()

    client = stack.client()
    reply = client.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,9999\xff\r\n")
    check(reply.startswith("510"), "a non-ASCII byte is answered with 510, not a dropped session")
    reply = client.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,1,2\r\n")
    check(reply.startswith("510"), "a port list with a comma matches no rule")
    reply = client.cmd(b"ADD_ONION NEW:ED25519-V3 Port=81,9999\r\n")
    check("250 OK" in reply, "the session still works after a rejected line")
    client.close()


def finding_2_bisq_upload():
    print("# HS_DESC UPLOAD redaction in 40_bisq.yml")
    with open(f"{EXAMPLES}/40_bisq.yml") as profile:
        rules = yaml.safe_load(profile)[0]["events"]["HS_DESC"]["response"]
    loader = importlib.machinery.SourceFileLoader("onion_grater", ONION_GRATER)
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader("onion_grater", loader))
    loader.exec_module(module)
    session = object.__new__(module.FilteredControlPortProxySession)
    session.client_address = (WS_A, 1)
    session.server_address = ("10.137.0.1", 9051)
    event = (
        "650 HS_DESC UPLOAD " + "a" * 56 + " UNKNOWN $3655BA69BDB86299057FDE2FF1A788003BE1043D~relay "
        "reuFJS+ry/nUxDUEXZMoi8jD++LgI8umwdjz4g884vw HSDIR_INDEX=BF61420E1273BC56D38560BE45A2B0DF\r\n"
    )
    rewritten = session.rewrite_matched_line(rules, event)
    check("3655BA69" not in rewritten and "HSDIR_INDEX" not in rewritten and "reuFJS" not in rewritten,
          "the HsDir, the descriptor ID and HSDIR_INDEX do not reach the client")
    check(rewritten.startswith("650 HS_DESC UPLOAD " + "a" * 56 + " UNKNOWN "),
          "the onion address and the reason stay in the event")


def finding_3_del_onion(stack):
    print("# DEL_ONION of a detached onion service of another client, 40_cwtch.yml")
    install_profiles("40_cwtch.yml")
    direct = stack.tor_direct()
    reply = direct.cmd(b"ADD_ONION NEW:ED25519-V3 Flags=Detach Port=9878,127.0.0.1:1\r\n")
    key = re.search(r"PrivateKey=ED25519-V3:(\S+)", reply).group(1)
    direct.cmd(f"DEL_ONION {service_ids(reply)[0]}\r\n".encode())

    owner = stack.client(WS_A)
    reply = owner.cmd(
        f"ADD_ONION ED25519-V3:{key} Flags=DiscardPK,Detach Port=9878,[::]:15000\r\n".encode()
    )
    ids = service_ids(reply)
    check("250 OK" in reply and len(ids) == 1, "the first Workstation adds a detached onion service")
    onion = ids[0]
    owner.close()

    other = stack.client(WS_B)
    reply = other.cmd(f"DEL_ONION {onion}\r\n".encode())
    other.close()
    detached = service_ids(direct.cmd(b"GETINFO onions/detached\r\n"))
    check(reply.startswith("510"), "the second Workstation gets 510 for DEL_ONION of that service")
    check(onion in detached, "tor still holds the onion service of the first Workstation")

    owner = stack.client(WS_A)
    reply = owner.cmd(f"DEL_ONION {onion}\r\n".encode())
    owner.close()
    detached = service_ids(direct.cmd(b"GETINFO onions/detached\r\n"))
    check(reply.startswith("250") and onion not in detached,
          "the first Workstation can still delete its own onion service")
    direct.close()


def finding_4_tor_browser_mode(stack):
    print("# tor-browser-mode on a client outside the veth network")
    for old in os.listdir("/etc/onion-grater.d"):
        os.remove(f"/etc/onion-grater.d/{old}")
    with open("/etc/onion-grater.d/50_browser.yml", "w") as profile:
        yaml.safe_dump([{
            "hosts": ["*"], "tor-browser-mode": True,
            "commands": {"GETINFO": ["circuit-status"]},
            "events": {"CIRC": {}, "STREAM": {}},
        }], profile)
    client = stack.client()
    reply = client.cmd(b"SETEVENTS CIRC STREAM\r\n")
    check(reply.startswith("250"), "the client can still subscribe to CIRC and STREAM")
    reply = client.cmd(b"GETINFO circuit-status\r\n")
    check(reply.startswith("510"), "GETINFO circuit-status is filtered without tor-browser-mode")
    client.close()
    rules = stack.og_log().split("Final rules:")[-1]
    check(re.search(r"events:\n  CIRC:\n    suppress: true\n  STREAM:\n    suppress: true\n", rules) is not None,
          "CIRC and STREAM events are suppressed for that client")


def finding_5_merger():
    print("# onion-grater-merger keys and priority")
    for folder in ("/etc/onion-grater-merger.d", "/usr/local/etc/onion-grater-merger.d"):
        os.makedirs(folder, exist_ok=True)
    with open("/etc/onion-grater-merger.d/30_default.yml", "w") as profile:
        yaml.safe_dump([{
            "users": ["*"], "hosts": ["*"],
            "commands": {"SIGNAL": ["NEWNYM"]},
        }], profile)
    with open("/usr/local/etc/onion-grater-merger.d/50_user.yml", "w") as profile:
        yaml.safe_dump([{
            "users": ["user"], "hosts": ["10.137.0.15"],
            "commands": {"SIGNAL": ["NEWNYM"]},
        }], profile)
    subprocess.run([sys.executable, "-B", MERGER], check=True, stdout=subprocess.DEVNULL)
    with open("/etc/onion-grater.d/30_autogenerated.yml") as merged:
        merged_filter = list(yaml.safe_load_all(merged))[0][0]
    check(merged_filter["hosts"] == ["10.137.0.15"],
          "the hosts of /usr/local/etc replace the hosts of /etc, not join them")
    check(merged_filter["users"] in ("*", ["*"]),
          "users of two files merge to the wildcard")
    with open(f"{EXAMPLES}/40_haveno.yml") as profile:
        getinfo = yaml.safe_load(profile)[0]["commands"]["GETINFO"]
    check("net/listeners/socks" not in getinfo,
          "40_haveno.yml has no plain net/listeners/socks rule")


def finding_6_robustness(stack):
    print("# lower-case command, filter names, early tor connection, connection limit")
    install_profiles("40_bisq.yml")
    client = stack.client()
    reply = client.cmd(b"add_onion NEW:ED25519-V3 Port=81,9999\r\n")
    check("250 OK" in reply and len(service_ids(reply)) == 1,
          "a lower-case add_onion reaches the rewrite rule and works")
    client.close()
    check("NoRewriteMatch" not in stack.og_log(), "no NoRewriteMatch traceback in the log")

    install_profiles("40_bisq.yml", "40_haveno.yml")
    client = stack.client()
    client.cmd(b"PROTOCOLINFO\r\n")
    client.close()
    log = stack.og_log()
    check(re.search(r"multiple filters matched: 40_(bisq|haveno), 40_(haveno|bisq)", log) is not None
          and "TypeError" not in log,
          "two matching filters are named in the error, not a TypeError")

    for old in os.listdir("/etc/onion-grater.d"):
        os.remove(f"/etc/onion-grater.d/{old}")
    with open("/etc/onion-grater.d/50_file_name.yml", "w") as profile:
        yaml.safe_dump([{"name": "set-in-file", "hosts": ["*"], "commands": {"GETINFO": ["version"]}}], profile)
    client = stack.client()
    client.cmd(b"PROTOCOLINFO\r\n")
    client.close()
    check("(filter: set-in-file)" in stack.og_log(), "the name set in a profile is kept")

    for old in os.listdir("/etc/onion-grater.d"):
        os.remove(f"/etc/onion-grater.d/{old}")
    with open("/etc/onion-grater.d/50_other_host.yml", "w") as profile:
        yaml.safe_dump([{"hosts": ["10.137.0.99"], "commands": {"GETINFO": ["version"]}}], profile)
    connections = stack.relay.connections
    client = stack.client()
    try:
        client.sock.sendall(b"PROTOCOLINFO\r\n")
        client.sock.settimeout(2)
        answered = client.sock.recv(1024) != b""
    except OSError:
        answered = False
    client.close()
    check(stack.relay.connections == connections,
          "a client without a matching filter costs no connection to tor")
    check(not answered, "a client without a matching filter is not served")

    install_profiles("40_bisq.yml")
    clients = [stack.client(WS_B) for _ in range(40)]
    answered = 0
    for client in clients:
        try:
            client.sock.sendall(b"PROTOCOLINFO\r\n")
            client.sock.settimeout(3)
            if client.sock.recv(1024):
                answered += 1
        except OSError:
            pass
    for client in clients:
        client.close()
    check(answered <= 32, f"at most 32 connections of one address are served ({answered} of 40)")

    with open(f"{EXAMPLES}/40_onionshare.yml") as profile:
        replacements = [
            rule["replacement"]
            for rule in yaml.safe_load(profile)[0]["events"]["HS_DESC"]["response"]
        ]
    check(all(item == "" or item.startswith("650 ") for item in replacements),
          "every HS_DESC replacement of 40_onionshare.yml is empty or an event line")


def main():
    setup_namespace()
    stack = Stack()
    steps = [
        lambda: finding_1_nul_byte(stack),
        finding_2_bisq_upload,
        lambda: finding_3_del_onion(stack),
        lambda: finding_4_tor_browser_mode(stack),
        finding_5_merger,
        lambda: finding_6_robustness(stack),
    ]
    try:
        for step in steps:
            try:
                step()
            except Exception as error:
                check(False, f"a step ended with {type(error).__name__}: {error}")
    finally:
        stack.stop()
        shutil.rmtree(SCRATCH, ignore_errors=True)
    print(f"{CHECKS} checks, {FAILED} failed")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
