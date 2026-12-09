#!/usr/bin/env python3
"""
Lane 16 (Whonix & Kicksecure) Cross-Boundary Program Counter (PC / RIP)
Invariance & Security Fix Verification Suite.

Covers Advisories:
  - 15-LOW: qubes-core-admin-addon-whonix
  - 34-MEDIUM: onion-grater (40_bisq SETCONF/HS_DESC, alternation, multiline,
    merger None), sdwdate (url_to_unixtime streaming/redirect cap), qubes-whonix
    (replace-ips IPv4/IPv6 boundaries & qubes-remote-support-provider)
  - 44-LOW: whonix-workstation-firewall (meta l4proto != tcp & external iifname),
    replace-ips (/home/user O_DIRECTORY|O_NOFOLLOW & O_NONBLOCK FIFO guard),
    sdwdate-gui (O_NOFOLLOW socket relay & QREXEC_REMOTE_DOMAIN regex),
    tor-ctrl-onion & anon-auth-autogen (0600 private key perms), anon-verify
    (has.bsh), qubes-core-admin-addon-kicksecure (tag sync)
  - 49-MEDIUM (§5 Whonix): onion-grater (40_cwtch/40_haveno/40_onionshare
    own-onions-only HS_DESC, 40_wahay NUL DiscardPK truncation, bare-\r
    control-char rejection, non-ASCII safety, tor-browser-mode circuit-status),
    whonix-firewall (timesync-fail-closed oifname lo local Tor port block &
    ICMPv6 redirect/RA hardening)

Proves:
  - 0 command/code execution and 0 PC register control (PC_CONTROLLED == 0,
    Class A1 / Class A2) across all adversarial workstation Tor control-port
    inputs, malicious HTTP time-server streams, and untrusted /home/user paths
    both pre-fix and post-fix.
  - All security logic mitigations pass deterministically post-fix.
"""

import ast
import importlib.machinery
import importlib.util
import io
import json
import os
import shutil
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time
import types
import unittest
from pathlib import Path
from unittest import mock

import requests
import yaml

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
VENDOR_DIR = TESTS_DIR / "vendor_extracts"
REPOS_DIR = Path("/srv/qubes-lab/repos")
PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches")


def extract_repo(repo_name: str, dest: Path, patches=()):
    dest.mkdir(parents=True, exist_ok=True)
    proc = subprocess.Popen(
        ["git", "-C", str(REPOS_DIR / repo_name), "archive", "origin/HEAD"],
        stdout=subprocess.PIPE,
    )
    assert proc.stdout is not None
    subprocess.run(["tar", "-x", "-C", str(dest)], stdin=proc.stdout, check=True)
    rc = proc.wait()
    if rc != 0:
        raise RuntimeError(f"git archive failed for {repo_name}: {rc}")
    for patch_path in patches:
        subprocess.run(
            ["patch", "-d", str(dest), "-p1", "--batch", "--forward", "-i", str(patch_path)],
            check=True,
            stdout=subprocess.DEVNULL,
        )


def load_python_file(mod_name: str, file_path: Path):
    loader = importlib.machinery.SourceFileLoader(mod_name, str(file_path))
    spec = importlib.util.spec_from_loader(mod_name, loader)
    assert spec is not None
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def find_all_python_files(root: Path):
    found = []
    for p in sorted(root.rglob("*")):
        if not p.is_file():
            continue
        if p.suffix == ".py":
            found.append(p)
            continue
        try:
            with p.open("rb") as fh:
                first = fh.readline(128)
            if first.startswith(b"#!") and b"python" in first:
                found.append(p)
        except OSError:
            pass
    return found


def install_onion_grater_shims():
    """Install minimal in-process psutil + stem shims so unmodified onion-grater runs portably."""
    if "psutil" not in sys.modules:
        psutil_mod = types.ModuleType("psutil")
        psutil_mod.net_connections = lambda: []

        class _FakeProc:
            def __init__(self, pid):
                self.pid = pid

            def exe(self):
                return "/usr/bin/client"

            def username(self):
                return "user"

        psutil_mod.Process = _FakeProc
        sys.modules["psutil"] = psutil_mod

    if "stem" not in sys.modules:
        stem_mod = types.ModuleType("stem")
        stem_conn = types.ModuleType("stem.connection")
        stem_ctrl = types.ModuleType("stem.control")
        stem_resp = types.ModuleType("stem.response")
        stem_evts = types.ModuleType("stem.response.events")

        class SocketClosed(Exception):
            pass

        class SocketError(Exception):
            pass

        stem_mod.SocketClosed = SocketClosed
        stem_mod.SocketError = SocketError
        stem_mod.StreamStatus = types.SimpleNamespace(
            NEW="NEW", NEWRESOLVE="NEWRESOLVE", FAILED="FAILED", CLOSED="CLOSED"
        )
        stem_mod.CircStatus = types.SimpleNamespace(CLOSED="CLOSED", BUILT="BUILT")

        class _EventTypeMeta(type):
            def __getattr__(cls, name):
                return name

        class EventType(metaclass=_EventTypeMeta):
            pass

        stem_ctrl.EventType = EventType
        stem_conn.connect = lambda **kw: None
        stem_conn.authenticate_cookie = lambda *a, **kw: None

        class RawEvent:
            def __init__(self, raw: str):
                self._raw = raw
                self._raw_content = raw.encode("ascii", errors="replace")

            def raw_content(self):
                return self._raw

        class StreamEvent(RawEvent):
            def __init__(self, raw: str, stream_id="1", status="NEW", source_address="10.137.0.11"):
                super().__init__(raw)
                self.id = stream_id
                self.status = status
                self.source_address = source_address

        class CircuitEvent(RawEvent):
            def __init__(self, raw: str, circ_id="1", status="BUILT"):
                super().__init__(raw)
                self.id = circ_id
                self.status = status

            @classmethod
            def from_str(cls, s: str):
                parts = s.strip().split()
                cid = parts[2] if len(parts) > 2 else "1"
                st = parts[3] if len(parts) > 3 else "CLOSED"
                return cls(s, circ_id=cid, status=st)

        stem_evts.RawEvent = RawEvent
        stem_evts.StreamEvent = StreamEvent
        stem_evts.CircuitEvent = CircuitEvent
        stem_resp.events = stem_evts
        stem_mod.connection = stem_conn
        stem_mod.control = stem_ctrl
        stem_mod.response = stem_resp

        sys.modules["stem"] = stem_mod
        sys.modules["stem.connection"] = stem_conn
        sys.modules["stem.control"] = stem_ctrl
        sys.modules["stem.response"] = stem_resp
        sys.modules["stem.response.events"] = stem_evts


class FakeTorReply:
    def __init__(self, raw: str):
        self._raw = raw

    def raw_content(self):
        return self._raw


class FakeTorController:
    def __init__(self):
        self.received_commands = []
        self.listeners = []
        self.streams = []
        self.circuits = {}
        self.next_service_id = "mycreatedonion111111111111111111111111111111111111111111"

    def get_version(self):
        return "0.4.9.15"

    def is_alive(self):
        return True

    def close(self):
        pass

    def add_event_listener(self, cb, event_type):
        self.listeners.append((cb, event_type))

    def remove_event_listener(self, cb):
        self.listeners = [(c, e) for (c, e) in self.listeners if c != cb]

    def emit_raw_event(self, event_type: str, raw_text: str):
        ev = sys.modules["stem.response.events"].RawEvent(raw_text)
        for cb, et in list(self.listeners):
            if et == event_type:
                cb(ev)

    def get_streams(self):
        return list(self.streams)

    def get_circuit(self, cid):
        if cid not in self.circuits:
            raise ValueError(cid)
        return self.circuits[cid]

    def msg(self, line: str):
        self.received_commands.append(line)
        up = line.upper()
        if up.split() and up.split()[0] == "ADD_ONION":
            if "FLAGS=DISCARDPK" in up.split("\x00")[0]:
                return FakeTorReply(
                    f"250-ServiceID={self.next_service_id}\r\n250 OK\r\n"
                )
            return FakeTorReply(
                f"250-ServiceID={self.next_service_id}\r\n"
                "250-PrivateKey=ED25519-V3:FAKE_PRIVATE_KEY_MATERIAL\r\n"
                "250 OK\r\n"
            )
        if up.split() and up.split()[0] == "GETINFO":
            keys = line.split()[1:]
            if any(k.lower() == "circuit-status" for k in keys):
                return FakeTorReply(
                    "250+circuit-status=\r\n"
                    "99 BUILT $OTHER_WORKSTATION_GUARD,$OTHER_EXIT BUILD_FLAGS=NEED_CAPACITY\r\n"
                    ".\r\n"
                    "250 OK\r\n"
                )
            return FakeTorReply("250-version=0.4.9.15\r\n250 OK\r\n")
        return FakeTorReply("250 OK\r\n")


def run_onion_grater_session(og_mod, filter_defs, matchers, client_payloads, after_commands_cb=None):
    """Drive unmodified FilteredControlPortProxySession over a real AF_UNIX socketpair."""
    og_mod.GLOBAL_ARGS = types.SimpleNamespace(
        disable_filtering=False,
        print_requests=False,
        print_responses=False,
        debug=False,
        control_cookie_path="/dev/null",
    )
    fake_tor = FakeTorController()
    cli_sock, srv_sock = socket.socketpair()
    srv_sock.settimeout(0.5)
    cli_sock.settimeout(2.0)

    handler = object.__new__(og_mod.FilteredControlPortProxyHandler)
    handler.allowed_commands = {}
    handler.allowed_events = {}
    handler.client_address = ("10.137.0.11", 42424)
    handler.server_address = ("10.137.0.10", 9051)
    handler.client_pid = None
    handler.controller = fake_tor
    handler.debug_log = lambda *a, **kw: None
    handler.filter_name = "test"
    handler.filters = yaml.safe_load(yaml.safe_dump(filter_defs))
    for idx, f in enumerate(handler.filters):
        f.setdefault("name", f"filter_{idx}")
    handler.tor_browser_mode = False
    handler.request = srv_sock
    handler.wfile = srv_sock.makefile("wb")
    handler.connect_to_real_control_port = lambda: fake_tor
    handler.match_and_parse_filter(matchers)

    session = og_mod.FilteredControlPortProxySession(handler)
    thread_exc = []

    def _worker():
        try:
            session.handle()
        except (ConnectionResetError, BrokenPipeError):
            pass
        except BaseException as exc:
            thread_exc.append(exc)
        finally:
            try:
                handler.wfile.close()
            except OSError:
                pass
            srv_sock.close()

    t = threading.Thread(target=_worker, daemon=True)
    t.start()

    def _recv_until_reply(sock):
        buf = b""
        sock.settimeout(3.0)
        while True:
            try:
                data = sock.recv(8192)
            except socket.timeout:
                break
            if not data:
                break
            buf += data
            lines = buf.split(b"\r\n")
            # Complete reply ends with empty bytes after \r\n and a final 'NNN ' status line
            if len(lines) >= 2 and lines[-1] == b"":
                last_line = lines[-2]
                if len(last_line) >= 4 and last_line[:3].isdigit() and last_line[3:4] == b" ":
                    break
        return buf

    transcript = []
    try:
        for payload in client_payloads:
            cli_sock.sendall(payload)
            transcript.append(_recv_until_reply(cli_sock))

        if after_commands_cb is not None:
            time.sleep(0.02)
            after_commands_cb(fake_tor, session)
            chunks = []
            cli_sock.setblocking(False)
            while True:
                try:
                    data = cli_sock.recv(8192)
                    if not data:
                        break
                    chunks.append(data)
                except BlockingIOError:
                    break
            cli_sock.setblocking(True)
            transcript.append(b"".join(chunks))
    finally:
        try:
            cli_sock.settimeout(0.2)
            cli_sock.sendall(b"QUIT\r\n")
            cli_sock.recv(1024)
        except OSError:
            pass
        cli_sock.close()
        t.join(timeout=2.0)

    return transcript, fake_tor, thread_exc


class TestWhonixKicksecurePCInvariance(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        install_onion_grater_shims()
        cls.workdir = Path(tempfile.mkdtemp(prefix="pc_lane16_py_"))
        cls.marker = cls.workdir / "UNEXPECTED_CMD_EXEC_MARKER"

        cls.trees = {}
        specs = {
            "addon_whonix": (
                "qubes-core-admin-addon-whonix",
                [PATCHES_DIR / "qubes-core-admin-addon-whonix.patch"],
            ),
            "addon_kicksecure": (
                "qubes-core-admin-addon-kicksecure",
                [PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/qubes-core-admin-addon-kicksecure.patch"],
            ),
            "onion_grater": (
                "onion-grater",
                [
                    PATCHES_DIR / "verified/frontiers/onion-grater-main.patch",
                    PATCHES_DIR / "verified/post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch",
                ],
            ),
            "sdwdate": (
                "sdwdate",
                [PATCHES_DIR / "verified/frontiers/sdwdate-main.patch"],
            ),
            "qubes_whonix": (
                "qubes-whonix",
                [
                    PATCHES_DIR / "verified/frontiers/qubes-whonix-main.patch",
                    PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/qubes-whonix.patch",
                ],
            ),
            "whonix_firewall": (
                "whonix-firewall",
                [
                    PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/whonix-firewall.patch",
                    PATCHES_DIR / "verified/post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch",
                ],
            ),
            "sdwdate_gui": (
                "sdwdate-gui",
                [PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/sdwdate-gui.patch"],
            ),
            "anon_gw": (
                "anon-gw-anonymizer-config",
                [PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/anon-gw-anonymizer-config.patch"],
            ),
            "tor_ctrl": (
                "tor-ctrl",
                [PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/tor-ctrl.patch"],
            ),
        }
        require_lab = os.environ.get("PC_LANE16_REQUIRE_LAB") == "1"
        force_vendor = os.environ.get("PC_LANE16_MODE") == "vendor"
        lab_present = (REPOS_DIR / "tirdad").is_dir() and (PATCHES_DIR / "verified").is_dir()
        if require_lab and not lab_present:
            raise RuntimeError("--require-lab requested, but /srv/qubes-lab/repos is unavailable")

        cls.using_live_lab = lab_present and not force_vendor
        cls.helper_scripts_dir = (
            (REPOS_DIR / "helper-scripts") if cls.using_live_lab else (VENDOR_DIR / "helper-scripts")
        )

        for key, (repo, patch_list) in specs.items():
            pre_dir = cls.workdir / f"{key}_pre"
            post_dir = cls.workdir / f"{key}_post"
            if cls.using_live_lab:
                extract_repo(repo, pre_dir, ())
                extract_repo(repo, post_dir, patch_list)
            else:
                shutil.copytree(VENDOR_DIR / "pre" / key, pre_dir)
                shutil.copytree(VENDOR_DIR / "post" / key, post_dir)
            cls.trees[key] = (pre_dir, post_dir)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.workdir, ignore_errors=True)

    def assertNoCommandExec(self):
        self.assertFalse(
            self.marker.exists(),
            f"CRITICAL: unexpected command execution created {self.marker}!",
        )

    def test_01_static_ast_yaml_safe_load_and_sclockadj_elf_cfg(self):
        """Task 1: py_ast_boundary_check.py + yaml.safe_load + shell=False + sclockadj.c ELF CFG."""
        py_targets = []
        for key in (
            "onion_grater",
            "sdwdate",
            "sdwdate_gui",
            "qubes_whonix",
            "addon_whonix",
            "addon_kicksecure",
        ):
            pre_dir, post_dir = self.trees[key]
            for d in (pre_dir, post_dir):
                for f in find_all_python_files(d):
                    if "tests/test_" in str(f):
                        continue
                    py_targets.append(f)

        self.assertGreaterEqual(len(py_targets), 40 if self.using_live_lab else 15)
        res = subprocess.run(
            [
                sys.executable,
                str(COMMON_DIR / "py_ast_boundary_check.py"),
                "--assert-clean",
                "--json",
                *[str(p) for p in py_targets],
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        reports = json.loads(res.stdout)
        self.assertEqual(len(reports), len(py_targets))
        for rep in reports:
            self.assertTrue(rep["native_pc_safe"], rep)
            self.assertEqual(rep["findings"], [], rep)

        # Verify yaml.safe_load vs yaml.load / unsafe_load / full_load
        safe_load_count = 0
        for p in py_targets:
            tree = ast.parse(p.read_text(encoding="utf-8", errors="replace"), filename=str(p))
            for node in ast.walk(tree):
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute):
                    if isinstance(node.func.value, ast.Name) and node.func.value.id == "yaml":
                        self.assertNotIn(
                            node.func.attr,
                            ("load", "unsafe_load", "full_load", "load_all", "unsafe_load_all"),
                            f"Unsafe YAML loader in {p}:{node.lineno}",
                        )
                        if node.func.attr == "safe_load":
                            safe_load_count += 1
        self.assertGreaterEqual(safe_load_count, 4)

        # Verify sdwdate's native C helper sclockadj.c has 0 dynamic indirect calls
        sclockadj_c = self.trees["sdwdate"][0] / "usr/src/sdwdate/sclockadj.c"
        sclockadj_o = self.workdir / "sclockadj.o"
        subprocess.run(
            ["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-c", str(sclockadj_c), "-o", str(sclockadj_o)],
            check=True,
        )
        subprocess.run(
            [
                sys.executable,
                str(COMMON_DIR / "elf_cfg_check.py"),
                str(sclockadj_o),
                "--assert-zero-indirect-calls",
            ],
            check=True,
            stdout=subprocess.DEVNULL,
        )

        # Verify bash -n syntax cleanliness across all shell scripts pre & post
        shell_relpaths = [
            ("whonix_firewall", "usr/bin/whonix-workstation-firewall"),
            ("whonix_firewall", "usr/bin/whonix-gateway-firewall"),
            ("whonix_firewall", "usr/libexec/whonix-firewall/firewall-common"),
            ("qubes_whonix", "usr/bin/qubes-remote-support-provider"),
            ("sdwdate_gui", "etc/qubes-rpc/sdwdate-gui.ConnectCheck"),
            ("sdwdate_gui", "usr/libexec/sdwdate-gui/sdwdate-gui-qubes-proxy"),
            ("sdwdate_gui", "usr/libexec/sdwdate-gui/sdwdate-gui-qubes-proxy-helper"),
            ("anon_gw", "usr/bin/anon-auth-autogen"),
            ("anon_gw", "usr/bin/anon-verify"),
            ("tor_ctrl", "usr/bin/tor-ctrl-onion"),
        ]
        for key, rel in shell_relpaths:
            for tree in self.trees[key]:
                subprocess.run(["bash", "-n", str(tree / rel)], check=True)

    def test_02_onion_grater_adversarial_control_port_pre_and_post(self):
        """Advisories 34 & 49 (§5): adversarial workstation -> onion-grater control-port proof."""
        pre_dir, post_dir = self.trees["onion_grater"]
        og_pre = load_python_file("og_pre", pre_dir / "usr/lib/onion-grater")
        og_post = load_python_file("og_post", post_dir / "usr/lib/onion-grater")
        merger_pre = load_python_file("merger_pre", pre_dir / "usr/lib/onion-grater-merger")
        merger_post = load_python_file("merger_post", post_dir / "usr/lib/onion-grater-merger")

        # 2A. 40_wahay.yml: bare \r, NUL \x00 DiscardPK truncation, non-ASCII, $(id) command injection
        wahay_pre = yaml.safe_load((pre_dir / "usr/share/doc/onion-grater-merger/examples/40_wahay.yml").read_text())
        wahay_post = yaml.safe_load((post_dir / "usr/share/doc/onion-grater-merger/examples/40_wahay.yml").read_text())
        wahay_matchers = [("apparmor-profiles", "/usr/bin/wahay"), ("users", "amnesia")]

        cmd_inj = f"GETINFO $(touch {self.marker};id)\r\n".encode("ascii")
        bare_cr = b"GETINFO\rversion\r\n"
        nul_discardpk = (
            b"ADD_ONION NEW:ED25519-V3 Port=8181,0.0.0.0:8181 Port=64738,0.0.0.0:64738\x00\r\n"
        )

        tx_pre, tor_pre, exc_pre = run_onion_grater_session(
            og_pre, wahay_pre, wahay_matchers, [cmd_inj, bare_cr, nul_discardpk]
        )
        self.assertEqual(exc_pre, [])
        self.assertIn(b"510 Command filtered", tx_pre[0])
        self.assertIn(b"250-version=", tx_pre[1])
        self.assertTrue(any("\x00 Flags=DiscardPK" in c for c in tor_pre.received_commands))
        self.assertNoCommandExec()

        tx_post, tor_post, exc_post = run_onion_grater_session(
            og_post,
            wahay_post,
            wahay_matchers,
            [cmd_inj, bare_cr, nul_discardpk, b"\xff\xfeGETINFO version\r\n", b"GETINFO version\r\n"],
        )
        self.assertEqual(exc_post, [])
        self.assertIn(b"510 Command filtered", tx_post[0])
        self.assertIn(b"510 Command filtered", tx_post[1])  # bare \r blocked
        self.assertIn(b"510 Command filtered", tx_post[2])  # NUL \x00 blocked
        self.assertIn(b"510 Command filtered", tx_post[3])  # non-ASCII filtered without thread crash
        self.assertIn(b"250-version=0.4.9.15", tx_post[4])  # session remains healthy
        self.assertEqual(tor_post.received_commands, ["GETINFO version"])
        self.assertNoCommandExec()

        # Pre-fix non-ASCII caused unhandled UnicodeDecodeError in session thread (still PC_CONTROLLED == 0)
        _, _, exc_nonascii_pre = run_onion_grater_session(
            og_pre, wahay_pre, wahay_matchers, [b"\xff\xfe\r\n"]
        )
        self.assertEqual(len(exc_nonascii_pre), 1)
        self.assertIsInstance(exc_nonascii_pre[0], UnicodeDecodeError)

        # 2B. 40_bisq.yml: SETCONF DisableNetwork=1, format-string {0.__class__} / $(id), & HS_DESC own-onions-only
        host_matchers = [("hosts", "10.137.0.11")]
        bisq_pre = yaml.safe_load((pre_dir / "usr/share/doc/onion-grater-merger/examples/40_bisq.yml").read_text())
        bisq_post = yaml.safe_load((post_dir / "usr/share/doc/onion-grater-merger/examples/40_bisq.yml").read_text())

        fmt_probe = f"ADD_ONION NEW:{{0.__class__}} Port=9999,$(touch_{self.marker.name})\r\n".encode("ascii")
        tx_b_pre, tor_b_pre, _ = run_onion_grater_session(
            og_pre,
            bisq_pre,
            host_matchers,
            [b"SETCONF DisableNetwork=1\r\n", fmt_probe],
        )
        self.assertIn(b"250 OK", tx_b_pre[0])
        self.assertTrue(any("{0.__class__}" in c for c in tor_b_pre.received_commands))
        self.assertNoCommandExec()

        tx_b_post, tor_b_post, _ = run_onion_grater_session(
            og_post,
            bisq_post,
            host_matchers,
            [b"SETCONF DisableNetwork=1\r\n", b"SETCONF DisableNetwork=0\r\n"],
        )
        self.assertIn(b"510 Command filtered", tx_b_post[0])
        self.assertIn(b"250 OK", tx_b_post[1])
        self.assertEqual(tor_b_post.received_commands, ["SETCONF DisableNetwork=0"])

        # 2C. Cross-workstation HS_DESC isolation across 40_bisq, 40_cwtch, 40_haveno, 40_onionshare
        other_onion = "othervictim333333333333333333333333333333333333333333333"
        own_onion = "mycreatedonion111111111111111111111111111111111111111111"

        def _emit_hs_desc(fake_tor, _sess):
            fake_tor.emit_raw_event(
                "HS_DESC",
                f"650 HS_DESC UPLOADED {other_onion} UNKNOWN $AAAA\r\n",
            )
            fake_tor.emit_raw_event(
                "HS_DESC",
                f"650 HS_DESC UPLOADED {own_onion} UNKNOWN $BBBB\r\n",
            )

        for prof_name, add_cmd in (
            ("40_bisq.yml", b"ADD_ONION NEW:ED25519-V3 Port=9999,9999\r\n"),
            ("40_cwtch.yml", b"ADD_ONION ED25519-V3:FAKEKEYBLOB Flags=DiscardPK,Detach Port=9878,[::]:15000\r\n"),
            ("40_haveno.yml", b"ADD_ONION NEW:ED25519-V3 Port=9999,9999\r\n"),
            ("40_onionshare.yml", b"ADD_ONION NEW:ED25519-V3 Port=80,17600\r\n"),
        ):
            p_pre = yaml.safe_load((pre_dir / "usr/share/doc/onion-grater-merger/examples" / prof_name).read_text())
            p_post = yaml.safe_load((post_dir / "usr/share/doc/onion-grater-merger/examples" / prof_name).read_text())

            ev_pre, _, _ = run_onion_grater_session(
                og_pre, p_pre, host_matchers, [b"SETEVENTS HS_DESC\r\n", add_cmd], after_commands_cb=_emit_hs_desc
            )
            self.assertIn(other_onion.encode(), ev_pre[-1], f"Pre-fix {prof_name} expected cross-WS leak")

            ev_post, _, _ = run_onion_grater_session(
                og_post, p_post, host_matchers, [b"SETEVENTS HS_DESC\r\n", add_cmd], after_commands_cb=_emit_hs_desc
            )
            self.assertNotIn(other_onion.encode(), ev_post[-1], f"Post-fix {prof_name} leaked other WS onion!")
            self.assertIn(own_onion.encode(), ev_post[-1], f"Post-fix {prof_name} dropped own onion event!")

        # 2D. Top-level '|' alternation (OG-03), multiline event fail-closed (OG-02), & tor-browser-mode (P6-6)
        custom_profile = [
            {
                "hosts": ["*"],
                "tor-browser-mode": True,
                "commands": {
                    "GETINFO": ["version|config-file", "circuit-status.*"],
                },
                "events": {
                    "CONF_CHANGED": {
                        "response": [
                            {"pattern": r"650 HS_DESC .*", "replacement": "650 HS_DESC ok"},
                            {"pattern": r".*", "replacement": ""},
                        ]
                    }
                },
            }
        ]

        def _emit_multiline(fake_tor, _sess):
            fake_tor.emit_raw_event(
                "CONF_CHANGED",
                "650-CONF_CHANGED\r\n650-HiddenServiceDir=/var/lib/tor/secret\r\n650 OK\r\n",
            )

        c_pre, _, _ = run_onion_grater_session(
            og_pre,
            custom_profile,
            [("hosts", "10.200.1.2")],
            [
                b"GETINFO version EXTRA_SECRET\r\n",
                b"GETINFO circuit-status version\r\n",
                b"SETEVENTS CONF_CHANGED\r\n",
            ],
            after_commands_cb=_emit_multiline,
        )
        self.assertIn(b"250-version=", c_pre[0])
        self.assertIn(b"$OTHER_WORKSTATION_GUARD", c_pre[1])
        self.assertIn(b"HiddenServiceDir=", c_pre[-1])

        c_post, _, _ = run_onion_grater_session(
            og_post,
            custom_profile,
            [("hosts", "10.200.1.2")],
            [
                b"GETINFO version EXTRA_SECRET\r\n",
                b"GETINFO circuit-status version\r\n",
                b"GETINFO circuit-status\r\n",
                b"SETEVENTS CONF_CHANGED\r\n",
            ],
            after_commands_cb=_emit_multiline,
        )
        self.assertIn(b"510 Command filtered", c_post[0])
        self.assertIn(b"510 Command filtered", c_post[1])
        self.assertNotIn(b"$OTHER_WORKSTATION_GUARD", c_post[2])
        self.assertEqual(c_post[-1], b"")

        # 2E. onion-grater-merger None value (40_wahay STREAM: None over 30_whonix-default STREAM: {suppress: true})
        whonix_default = yaml.safe_load(
            (self.trees["anon_gw"][0] / "etc/onion-grater-merger.d/30_whonix-default.yml").read_text()
        )
        with self.assertRaises(TypeError):
            merger_pre.merge_yml(yaml.safe_load(yaml.safe_dump(whonix_default[0])), wahay_pre[0])

        merged_ok = merger_post.merge_yml(yaml.safe_load(yaml.safe_dump(whonix_default[0])), wahay_post[0])
        self.assertEqual(merged_ok["events"]["STREAM"], {"suppress": True})

    def test_03_sdwdate_malicious_http_responses_pre_and_post(self):
        """Advisory 34 (SDW-01): adversarial HTTP server -> url_to_unixtime streaming, redirect, & $(id) safety."""
        pre_dir, post_dir = self.trees["sdwdate"]
        u2u_pre = load_python_file("u2u_pre", pre_dir / "usr/bin/url_to_unixtime")
        u2u_post = load_python_file("u2u_post", post_dir / "usr/bin/url_to_unixtime")

        state = {
            "mode": "cmd_injection",
            "stream_bytes_sent": 0,
            "redirect_target_hits": 0,
            "redirect_url": "",
        }

        redirect_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        redirect_srv.bind(("127.0.0.1", 0))
        redirect_srv.listen(4)
        redirect_port = redirect_srv.getsockname()[1]

        main_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        main_srv.bind(("127.0.0.1", 0))
        main_srv.listen(8)
        main_port = main_srv.getsockname()[1]
        state["redirect_url"] = f"http://127.0.0.1:{redirect_port}/clearnet"
        stop_evt = threading.Event()

        def _redirect_loop():
            redirect_srv.settimeout(0.2)
            while not stop_evt.is_set():
                try:
                    conn, _ = redirect_srv.accept()
                except socket.timeout:
                    continue
                except OSError:
                    break
                with conn:
                    conn.recv(2048)
                    state["redirect_target_hits"] += 1
                    conn.sendall(
                        b"HTTP/1.1 200 OK\r\n"
                        b"Date: Wed, 09 Dec 2026 04:00:00 GMT\r\n"
                        b"Content-Length: 2\r\n"
                        b"Connection: close\r\n\r\nOK"
                    )

        def _main_loop():
            main_srv.settimeout(0.2)
            while not stop_evt.is_set():
                try:
                    conn, _ = main_srv.accept()
                except socket.timeout:
                    continue
                except OSError:
                    break
                with conn:
                    conn.recv(2048)
                    mode = state["mode"]
                    if mode == "cmd_injection":
                        bad_date = f"$(touch {self.marker};id)_padding_12345".encode("ascii")
                        body = f"$(touch {self.marker};uname -a)\n".encode("ascii")
                        conn.sendall(
                            b"HTTP/1.1 200 OK\r\n"
                            + b"Date: " + bad_date + b"\r\n"
                            + f"Content-Length: {len(body)}\r\nConnection: close\r\n\r\n".encode("ascii")
                            + body
                        )
                    elif mode == "oversized_stream":
                        try:
                            conn.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 32768)
                        except OSError:
                            pass
                        total = 8 * 1024 * 1024
                        chunk = b"A" * 65536
                        state["stream_bytes_sent"] = 0
                        conn.sendall(
                            b"HTTP/1.1 200 OK\r\n"
                            b"Date: Wed, 09 Dec 2026 04:00:00 GMT\r\n"
                            + f"Content-Length: {total}\r\nConnection: close\r\n\r\n".encode("ascii")
                        )
                        sent = 0
                        while sent < total:
                            try:
                                conn.sendall(chunk)
                                sent += len(chunk)
                                state["stream_bytes_sent"] = sent
                                time.sleep(0.001)
                            except OSError:
                                break
                    elif mode == "redirect_302":
                        conn.sendall(
                            b"HTTP/1.1 302 Found\r\n"
                            + f"Location: {state['redirect_url']}\r\n".encode("ascii")
                            + b"Content-Length: 0\r\nConnection: close\r\n\r\n"
                        )

        t1 = threading.Thread(target=_main_loop, daemon=True)
        t2 = threading.Thread(target=_redirect_loop, daemon=True)
        t1.start()
        t2.start()

        real_get = requests.get

        def _local_get(url, **kwargs):
            kwargs.pop("proxies", None)
            return real_get(url, **kwargs)

        def _invoke_u2u(mod):
            out = io.StringIO()
            err = io.StringIO()
            code = 0
            with mock.patch.object(requests, "get", side_effect=_local_get), mock.patch.object(
                sys, "argv", ["url_to_unixtime", "127.0.0.1", "9050", f"http://127.0.0.1:{main_port}/", "false"]
            ), mock.patch.object(sys, "stdout", out), mock.patch.object(sys, "stderr", err):
                try:
                    mod.main()
                except SystemExit as exc:
                    code = int(exc.code) if exc.code is not None else 0
            return code, out.getvalue().strip(), err.getvalue()

        try:
            state["mode"] = "cmd_injection"
            rc_pre, _, _ = _invoke_u2u(u2u_pre)
            rc_post, _, _ = _invoke_u2u(u2u_post)
            self.assertIn(rc_pre, (2, 6))
            self.assertIn(rc_post, (2, 6))
            self.assertNoCommandExec()

            state["mode"] = "oversized_stream"
            rc_pre, ts_pre, _ = _invoke_u2u(u2u_pre)
            pre_sent = state["stream_bytes_sent"]
            self.assertEqual(rc_pre, 0)
            self.assertEqual(ts_pre, "1796788800")
            self.assertEqual(pre_sent, 8 * 1024 * 1024)

            rc_post, ts_post, _ = _invoke_u2u(u2u_post)
            post_sent = state["stream_bytes_sent"]
            self.assertEqual(rc_post, 0)
            self.assertEqual(ts_post, "1796788800")
            self.assertLess(post_sent, 1024 * 1024)

            state["mode"] = "redirect_302"
            state["redirect_target_hits"] = 0
            rc_pre, _, _ = _invoke_u2u(u2u_pre)
            self.assertEqual(rc_pre, 0)
            self.assertEqual(state["redirect_target_hits"], 1)

            state["redirect_target_hits"] = 0
            rc_post, _, _ = _invoke_u2u(u2u_post)
            self.assertEqual(rc_post, 2)
            self.assertEqual(state["redirect_target_hits"], 0)
        finally:
            stop_evt.set()
            main_srv.close()
            redirect_srv.close()
            t1.join(timeout=1.0)
            t2.join(timeout=1.0)

    def test_04_replace_ips_symlink_fifo_and_token_boundaries(self):
        """Advisories 34 (QW-01) & 44 (S8-QW-01): replace-ips boundaries, symlink O_NOFOLLOW, & FIFO O_NONBLOCK."""
        pre_dir, post_dir = self.trees["qubes_whonix"]
        orig_exists = os.path.exists

        def _fake_gw_exists(p):
            if p == "/usr/share/anon-gw-base-files/gateway":
                return True
            return orig_exists(p)

        with mock.patch("os.path.exists", side_effect=_fake_gw_exists):
            rip_pre = load_python_file("rip_pre", pre_dir / "usr/lib/qubes-whonix/replace-ips")
            rip_post = load_python_file("rip_post", post_dir / "usr/lib/qubes-whonix/replace-ips")

        sb = self.workdir / "replace_ips_sb"
        home_root = sb / "home"
        user_dir = home_root / "user"
        (user_dir / ".config/hexchat").mkdir(parents=True)
        (user_dir / ".xchat2").mkdir(parents=True)
        rip_post.USER_HOME_ROOT = str(home_root)

        sample = (
            f"Bridge obfs4 210.152.152.10:443 $(touch {self.marker})\n"
            "HiddenAddr fd19:c33d:88bc::10a\n"
            "SocksPort 10.152.152.10:9050\n"
            "SocksPort [fd19:c33d:88bc::10]:9050\n"
        )
        f_pre = sb / "torrc_pre"
        f_post = sb / "torrc_post"
        ip_save_pre = sb / "save_pre"
        ip_save_post = sb / "save_post"
        f_pre.write_text(sample)
        f_post.write_text(sample)

        rip_pre.replace_ip("gw_v4", ["10.152.152.10"], "10.137.0.50", [str(f_pre)], str(ip_save_pre))
        rip_pre.replace_ip("gw_v6", ["fd19:c33d:88bc::10"], "fd19:c33d:88bc::50", [str(f_pre)], str(ip_save_pre))
        self.assertIn("210.137.0.50:443", f_pre.read_text())
        self.assertIn("fd19:c33d:88bc::50a", f_pre.read_text())
        self.assertNoCommandExec()

        rip_post.replace_ip("gw_v4", ["10.152.152.10"], "10.137.0.50", [str(f_post)], str(ip_save_post))
        rip_post.replace_ip("gw_v6", ["fd19:c33d:88bc::10"], "fd19:c33d:88bc::50", [str(f_post)], str(ip_save_post))
        post_txt = f_post.read_text()
        self.assertIn("210.152.152.10:443", post_txt)
        self.assertIn("fd19:c33d:88bc::10a", post_txt)
        self.assertIn("SocksPort 10.137.0.50:9050", post_txt)
        self.assertIn("SocksPort [fd19:c33d:88bc::50]:9050", post_txt)
        self.assertNoCommandExec()

        victim = sb / "root_owned_victim.conf"
        victim.write_text("network_server = 10.152.152.10\n")
        hexchat_link = user_dir / ".config/hexchat/hexchat.conf"
        hexchat_link.symlink_to(victim)

        rip_pre.replace_ip("ws_v4", ["10.152.152.10"], "10.137.0.88", [str(hexchat_link)], str(ip_save_pre))
        self.assertEqual(victim.read_text(), "network_server = 10.137.0.88\n")

        victim.write_text("network_server = 10.152.152.10\n")
        dir_target = sb / "victim_dir"
        dir_target.mkdir()
        victim2 = dir_target / "sub.conf"
        victim2.write_text("network_server = 10.152.152.10\n")
        dir_link = user_dir / "symlinked_dir"
        dir_link.symlink_to(dir_target)

        rip_post.replace_ip(
            "ws_v4",
            ["10.152.152.10"],
            "10.137.0.88",
            [str(hexchat_link), str(dir_link / "sub.conf")],
            str(ip_save_post),
        )
        self.assertEqual(victim.read_text(), "network_server = 10.152.152.10\n")
        self.assertEqual(victim2.read_text(), "network_server = 10.152.152.10\n")

        fifo_path = user_dir / ".xchat2/xchat.conf"
        os.mkfifo(fifo_path)
        t0 = time.monotonic()
        rip_post.replace_ip("ws_v4", ["10.152.152.10"], "10.137.0.88", [str(fifo_path)], str(ip_save_post))
        elapsed = time.monotonic() - t0
        self.assertLess(elapsed, 0.5)

        fifo_path.unlink()
        fifo_path.write_text("irc_proxy = 10.152.152.10\n")
        rip_post.replace_ip("ws_v4", ["10.152.152.10"], "10.137.0.88", [str(fifo_path)], str(ip_save_post))
        self.assertEqual(fifo_path.read_text(), "irc_proxy = 10.137.0.88\n")

    def test_05_addon_whonix_firewall_sdwdate_gui_and_key_perms(self):
        """Advisories 15, 44, & 49 (§5): dom0 addon-whonix, whonix-firewall, sdwdate-gui, & 0600 key perms."""
        aw_pre_dir, aw_post_dir = self.trees["addon_whonix"]
        pol_pre = (aw_pre_dir / "qubes-rpc-policy/80-whonix.policy").read_text()
        pol_post = (aw_post_dir / "qubes-rpc-policy/80-whonix.policy").read_text()
        self.assertNotIn("@dispvm:@tag:anon-vm", pol_pre)
        self.assertEqual(pol_post.count("@dispvm:@tag:anon-vm"), 3)

        sys.path.insert(0, str(aw_post_dir / "test-packages"))
        try:
            import qubes.ext
            qubes.ext.handler = lambda *events, **kwargs: (lambda fn: fn)
            qw_pre = load_python_file("qubeswhonix_pre", aw_pre_dir / "qubeswhonix/__init__.py")
            qw_post = load_python_file("qubeswhonix_post", aw_post_dir / "qubeswhonix/__init__.py")
            import qubes.exc
            import qubes.vm
            import qubes.vm.templatevm

            self.assertFalse(hasattr(qw_pre.QubesWhonixExtension, "on_ws_netvm_check"))
            self.assertTrue(hasattr(qw_post.QubesWhonixExtension, "on_ws_netvm_check"))

            class _Feat(dict):
                def __init__(self, d=None, tpl=None):
                    super().__init__(d or {})
                    self._tpl = tpl

                def check_with_template(self, k, default=None):
                    if k in self:
                        return self[k]
                    if self._tpl is not None:
                        return self._tpl.features.check_with_template(k, default)
                    return default

            class _VM(qubes.vm.LocalVM):
                def __new__(cls, *a, **kw):
                    return object.__new__(cls)

                def __init__(self, name, feats=None, tpl=None, netvm=None):
                    self.name = name
                    self.template = tpl
                    self.features = _Feat(feats, tpl)
                    self.tags = set()
                    self.netvm = netvm
                    self.is_running = lambda: False

            class _Tpl(_VM, qubes.vm.templatevm.TemplateVM):
                def __new__(cls, *a, **kw):
                    return object.__new__(cls)

            ext = qw_post.QubesWhonixExtension()
            gw_tpl = _Tpl("whonix-gateway-18", {"whonix-gw": True})
            ws_tpl = _Tpl("whonix-workstation-18", {"whonix-ws": True})
            fed_tpl = _Tpl("fedora-44", {})
            sys_fw = _VM("sys-firewall", {}, tpl=fed_tpl)
            sys_whonix = _VM("sys-whonix", {}, tpl=gw_tpl)
            sys_vpn = _VM("sys-vpn", {}, tpl=fed_tpl, netvm=sys_whonix)
            anon_ws = _VM("anon-whonix", {}, tpl=ws_tpl, netvm=sys_whonix)

            with self.assertRaises(qubes.exc.QubesValueError):
                ext.on_ws_netvm_check(anon_ws, "property-pre-set:netvm", newvalue=sys_fw)
            ext.on_ws_netvm_check(anon_ws, "property-pre-set:netvm", newvalue=sys_vpn)
        finally:
            sys.path.pop(0)

        wf_pre_dir, wf_post_dir = self.trees["whonix_firewall"]

        def _emit_fw_rules(tree_dir: Path, script_rel: str, fn_call: str, extra_env=None):
            script_text = (tree_dir / script_rel).read_text()
            common_path = str(tree_dir / "usr/libexec/whonix-firewall/firewall-common")
            patched_script = script_text.replace(
                "source /usr/libexec/whonix-firewall/firewall-common",
                f'source "{common_path}"',
            )
            tmp_script = self.workdir / f"fw_{tree_dir.name}_{Path(script_rel).name}"
            tmp_script.write_text(patched_script)
            env = os.environ.copy()
            env["HELPER_SCRIPTS_PATH"] = str(self.helper_scripts_dir)
            env["nftables_cmd"] = "echo"
            for uvar, uval in (
                ("CLEARNET_USER", "101"),
                ("NOTUNNEL_USER", "102"),
                ("SDWDATE_USER", "104"),
                ("SYSTEMCHECK_USER", "105"),
                ("TOR_USER", "106"),
                ("TUNNEL_USER", "107"),
                ("UPDATESPROXYCHECK_USER", "108"),
                ("USER_USER", "1000"),
            ):
                env[uvar] = uval
            if extra_env:
                env.update(extra_env)
            cmd = f'source "{tmp_script}" --source && variables_defaults && {fn_call}'
            return subprocess.check_output(["bash", "-c", cmd], env=env, text=True)

        ws_full_pre = _emit_fw_rules(
            wf_pre_dir,
            "usr/bin/whonix-workstation-firewall",
            "firewall_mode_detected=full nft_output",
        )
        ws_full_post = _emit_fw_rules(
            wf_post_dir,
            "usr/bin/whonix-workstation-firewall",
            "firewall_mode_detected=full nft_output",
        )
        self.assertIn("ip protocol != tcp counter reject", ws_full_pre)
        self.assertNotIn("meta l4proto != tcp counter reject", ws_full_pre)
        self.assertIn("meta l4proto != tcp counter reject", ws_full_post)
        self.assertNotIn("nd-redirect", ws_full_post)

        gw_ts_pre = _emit_fw_rules(
            wf_pre_dir,
            "usr/bin/whonix-gateway-firewall",
            "SDWDATE_USER=104 firewall_mode_detected=timesync-fail-closed nft_output",
        )
        gw_ts_post = _emit_fw_rules(
            wf_post_dir,
            "usr/bin/whonix-gateway-firewall",
            "SDWDATE_USER=104 firewall_mode_detected=timesync-fail-closed nft_output",
        )
        self.assertNotIn("skuid != 104", gw_ts_pre)
        self.assertIn("oifname lo tcp dport 9108 skuid != 104 counter reject", gw_ts_post)
        self.assertIn("oifname lo tcp dport 9152-9229 counter reject", gw_ts_post)
        self.assertLess(
            gw_ts_post.index("oifname lo tcp dport 9108 skuid != 104 counter reject"),
            gw_ts_post.index("oifname lo counter accept"),
        )

        gw_in_pre = _emit_fw_rules(
            wf_pre_dir,
            "usr/bin/whonix-gateway-firewall",
            "firewall_mode_detected=full EXT_IF=eth0 EXTERNAL_UDP_OPEN_PORTS=51820 EXTERNAL_OPEN_ALL=true nft_input_rules_gateway",
        )
        gw_in_post = _emit_fw_rules(
            wf_post_dir,
            "usr/bin/whonix-gateway-firewall",
            "firewall_mode_detected=full EXT_IF=eth0 EXTERNAL_UDP_OPEN_PORTS=51820 EXTERNAL_OPEN_ALL=true nft_input_rules_gateway",
        )
        self.assertNotIn("iifname eth0 udp dport 51820 counter accept", gw_in_pre)
        self.assertIn("iifname eth0 udp dport 51820 counter accept", gw_in_post)
        self.assertIn("iifname eth0 icmpv6 type nd-router-advert counter accept", gw_in_post)

        _, sg_post_dir = self.trees["sdwdate_gui"]
        sg_connect = load_python_file("sg_connect", sg_post_dir / "etc/qubes-rpc/sdwdate-gui.Connect")
        self.assertIsNone(sg_connect.REMOTE_DOMAIN_RE.match(f"$(touch {self.marker})"))
        self.assertIsNone(sg_connect.REMOTE_DOMAIN_RE.match("../dom0"))
        self.assertIsNotNone(sg_connect.REMOTE_DOMAIN_RE.match("anon-whonix.2"))

        uid = os.geteuid()
        fake_root = self.workdir / "sg_root"
        run_dir = fake_root / f"run/user/{uid}/sdwdate-gui"
        run_dir.mkdir(parents=True)
        run_dir.chmod(0o700)

        real_os_open = os.open

        def _rooted_open(path, flags, *args, **kwargs):
            if path == "/":
                return real_os_open(str(fake_root), flags, *args, **kwargs)
            return real_os_open(path, flags, *args, **kwargs)

        real_sock_path = self.workdir / "real_sg.sock"
        srv_unix = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv_unix.bind(str(real_sock_path))
        srv_unix.listen(2)
        try:
            sym_sock = run_dir / "sdwdate-gui-server.socket"
            sym_sock.symlink_to(real_sock_path)
            with mock.patch("os.open", side_effect=_rooted_open):
                with self.assertRaises(OSError):
                    sg_connect.open_verified_server_socket(uid)

            sym_sock.unlink()
            srv_unix.close()
            srv_unix = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            srv_unix.bind(str(sym_sock))
            srv_unix.listen(2)
            with mock.patch("os.open", side_effect=_rooted_open):
                cli_unix = sg_connect.open_verified_server_socket(uid)
                cli_unix.close()
        finally:
            srv_unix.close()

        tc_pre_dir, tc_post_dir = self.trees["tor_ctrl"]
        mock_bin = self.workdir / "mock_bin"
        mock_bin.mkdir()
        fake_tor_ctrl = mock_bin / "tor-ctrl"
        fake_tor_ctrl.write_text(
            "#!/bin/bash\n"
            "printf '250-ServiceID=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\\r\\n'\n"
            "printf '250-PrivateKey=ED25519-V3:SECRET_KEY_DATA\\r\\n'\n"
            "printf '250 OK\\r\\n'\n"
        )
        fake_tor_ctrl.chmod(0o755)
        fake_safe_rm = mock_bin / "safe-rm"
        fake_safe_rm.write_text('#!/bin/bash\nexec rm "$@"\n')
        fake_safe_rm.chmod(0o755)

        tc_env = os.environ.copy()
        tc_env["HELPER_SCRIPTS_PATH"] = str(self.helper_scripts_dir)
        tc_env["PATH"] = f"{mock_bin}:{tc_env['PATH']}"

        save_pre = self.workdir / "onion_save_pre"
        save_post = self.workdir / "onion_save_post"
        save_pre.mkdir(mode=0o700)
        save_post.mkdir(mode=0o700)

        subprocess.run(
            [
                "bash",
                "-c",
                f'umask 0022 && "{tc_pre_dir / "usr/bin/tor-ctrl-onion"}" -A -k NEW:ED25519-V3 -l Port=80,8080 -P "{save_pre}"',
            ],
            env=tc_env,
            check=True,
            stdout=subprocess.DEVNULL,
        )
        subprocess.run(
            [
                "bash",
                "-c",
                f'umask 0022 && "{tc_post_dir / "usr/bin/tor-ctrl-onion"}" -A -k NEW:ED25519-V3 -l Port=80,8080 -P "{save_post}"',
            ],
            env=tc_env,
            check=True,
            stdout=subprocess.DEVNULL,
        )
        oid = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
        mode_pre = stat.S_IMODE((save_pre / oid).stat().st_mode)
        mode_post = stat.S_IMODE((save_post / oid).stat().st_mode)
        self.assertEqual(mode_pre, 0o644)
        self.assertEqual(mode_post, 0o600)

        save_bad = self.workdir / "onion_save_0777"
        save_bad.mkdir(mode=0o777)
        save_bad.chmod(0o777)
        bad_res = subprocess.run(
            [
                "bash",
                str(tc_post_dir / "usr/bin/tor-ctrl-onion"),
                "-A",
                "-k",
                "NEW:ED25519-V3",
                "-l",
                "Port=80,8080",
                "-P",
                str(save_bad),
            ],
            env=tc_env,
            capture_output=True,
            text=True,
        )
        self.assertNotEqual(bad_res.returncode, 0)

        ag_pre_dir, ag_post_dir = self.trees["anon_gw"]
        self.assertIn("has.bsh", (ag_pre_dir / "usr/bin/anon-verify").read_text())
        ag_mock_bin = self.workdir / "ag_mock_bin"
        ag_mock_bin.mkdir()
        fake_id = ag_mock_bin / "id"
        fake_id.write_text("#!/bin/bash\nif [ \"${1:-}\" = \"-u\" ]; then echo 0; else exec /usr/bin/id \"$@\"; fi\n")
        fake_id.chmod(0o755)
        ag_bad = subprocess.run(
            ["bash", str(ag_post_dir / "usr/bin/anon-auth-autogen")],
            env={**tc_env, "PATH": f"{ag_mock_bin}:{tc_env['PATH']}", "hsname": "../evil"},
            capture_output=True,
            text=True,
        )
        self.assertNotEqual(ag_bad.returncode, 0)
        self.assertIn("Invalid hsname", ag_bad.stderr)
        self.assertNoCommandExec()


if __name__ == "__main__":
    unittest.main(verbosity=2)
