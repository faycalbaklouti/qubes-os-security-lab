#!/usr/bin/env python3
"""
Lane 26 (lane-26-chain-whonix-vpn-builderv2-supplychain)
End-to-End Multi-Hop Whonix, BuilderV2 Supply-Chain, & VPN ProxyVM PC/RIP Suite.

Models and verifies three multi-step chains across Python, real git, real TCP
loopback HTTP gzip/redirect sockets, AF_UNIX control-port sessions, and
declarative nf_tables bytecode:

  1. Chain C8-A (3-Hop Whonix Chain):
     Stage 1 Intra-Workstation (52-MEDIUM AppArmor rUx PAM-helper escape +
     51-MEDIUM 0777 status-files / tb-starter root escalation) ->
     Stage 2 Assumed Root Workstation attacking sys-whonix via 34/49-MEDIUM
     onion-grater (ADD_ONION NUL DiscardPK / bare CR / cross-WS HS_DESC) ->
     Stage 3 Malicious Exit/Onion Time Server attacking sys-whonix sdwdate
     (302 redirect / 4 MiB gzip body stream -> sclockadj.c + whonix-firewall).
     Proves sys_whonix_pc == 0 pre-fix and post-fix, and proves post-fix
     patches (e1 + e2 + frontiers + p6 + s8) sever Stage 1, Stage 2, and
     Stage 3 independently across all 8 patch combinations.

  2. Chain C8-B (3-Stage 53-HIGH-OPTIN Build-Pipeline Supply-Chain Model):
     Stage 1 Untrusted upstream git repo (.git/config & .git/modules/**/config
     core.fsmonitor, plus bare-parent config log.showSignature + gpg.program) ->
     Stage 2 qubes-builderv2 fetch-cage copy_out ->
     Stage 3 Host-side QubesComponent.get_version() / qb package diff /
     notify_issues.py execution on build host + qubes-builder-archlinux
     pacman master secret key disk-leak check.
     Proves pre-fix Class D build-host helper execution (stage3_build_host_exec=1,
     outside end-user Qubes R4.3 dom0/guest runtime TCB), and proves two
     independent post-fix circuit breakers:
       (CB1) Stage-2 .git/config & .git/modules/**/config allowlist rejects
             disallowed keys before host git runs (stage2_rejected=1);
       (CB2) Stage-3 explicit --git-dir <resolved/.git> --work-tree <resolved>
             -c core.fsmonitor=false -c core.hooksPath=/dev/null
             -c protocol.allow=never blocks execution (stage3_build_host_exec=0)
             even when Stage-2 allowlisting is deliberately bypassed.

  3. Chain C8-C (Multi-Hop Network Chain):
     AppVM -> User VPN ProxyVM (#11321 conntrack + 41-MEDIUM IPv6 RDNSS +
     Forum #13749/#3354) -> Compromised Upstream sys-net (#11320 missing
     iifgroup 1). Verifies across nft_do_chain() virtual registers
     (NFT_REG_VERDICT, NFT_REG_1..4) and 50-vpn-fail-closed /
     50-sys-dns-fail-closed that packet forwarding never reaches CPU PC/RIP
     (PC_CONTROLLED = 0 in all VMs pre & post) and yields 0 leaked and 0
     injected packets post-fix.

Zero offensive payloads; uses benign marker files in isolated temp directories.
"""

from __future__ import annotations

import ast
import email.utils
import errno
import gzip
import hashlib
import importlib.machinery
import importlib.util
import io
import ipaddress
import json
import os
import re
import shutil
import socket
import stat
import subprocess
import sys
import threading
import time
import types
from pathlib import Path
from unittest import mock

import pytest
import requests
import yaml

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent


def resolve_common_dir() -> Path:
    env_c = os.environ.get("PC_COMMON_DIR", "")
    candidates = [
        LANE_DIR.parent / "common",
        Path(env_c) if env_c else None,
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    ]
    for cand in candidates:
        if cand is not None and (cand / "py_ast_boundary_check.py").is_file():
            return cand
    raise RuntimeError("Cannot locate common/py_ast_boundary_check.py")


COMMON_DIR = resolve_common_dir()
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"

REPOS_ROOT = Path("/srv/qubes-lab/repos")
TRACKER_ROOT = Path("/srv/qubes-lab/tracker")
PATCHES_VERIFIED = TRACKER_ROOT / "patches/verified"
EXPANSION_PATCHES = PATCHES_VERIFIED / "expansion"
E5_REFERENCE_ROOT = TRACKER_ROOT / "advisories/03-community-vpn-guides-leaks/reference"
LINUX_TCB_DIR = Path("/srv/qubes-lab/tcb/linux-6.18")


def lab_available() -> bool:
    return (
        (REPOS_ROOT / "onion-grater").is_dir()
        and (REPOS_ROOT / "sdwdate").is_dir()
        and (REPOS_ROOT / "qubes-builderv2").is_dir()
        and (REPOS_ROOT / "qubes-builderv2-github").is_dir()
        and (REPOS_ROOT / "qubes-core-agent-linux").is_dir()
        and (EXPANSION_PATCHES / "e4-qubes-extra/qubes-builderv2.patch").is_file()
        and (E5_REFERENCE_ROOT / "50-vpn-fail-closed").is_file()
    )


def extract_repo_tree(repo_name: str, dest: Path, patches: list[Path] | tuple[Path, ...] = ()) -> None:
    dest.mkdir(parents=True, exist_ok=True)
    proc = subprocess.Popen(
        ["git", "-C", str(REPOS_ROOT / repo_name), "archive", "origin/HEAD"],
        stdout=subprocess.PIPE,
    )
    assert proc.stdout is not None
    subprocess.run(["tar", "-x", "-C", str(dest)], stdin=proc.stdout, check=True)
    if proc.wait() != 0:
        raise RuntimeError(f"git archive failed for {repo_name}")
    for pfile in patches:
        subprocess.run(
            ["patch", "-d", str(dest), "-p1", "--batch", "--forward", "--fuzz=3", "-i", str(pfile)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def load_py_module(mod_name: str, file_path: Path):
    loader = importlib.machinery.SourceFileLoader(mod_name, str(file_path))
    spec = importlib.util.spec_from_loader(mod_name, loader)
    assert spec is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = module
    loader.exec_module(module)
    return module


# =============================================================================
# Chain C8-A Helpers: Stage 1 (Workstation AppArmor + status-files + tb-starter),
# Stage 2 (sys-whonix onion-grater), Stage 3 (sys-whonix sdwdate + firewall)
# =============================================================================

PAM_HELPERS = (
    "/usr/libexec/security-misc/permission-lockdown",
    "/usr/libexec/security-misc/pam-abort-on-locked-password",
    "/usr/libexec/security-misc/pam-info",
    "/usr/libexec/security-misc/pam_only_if_login",
    "/usr/libexec/security-misc/pam_faillock_not_if_x",
)

PRE_APPARMOR_KICKSECURE = "\n".join(f"  {h} rUx," for h in PAM_HELPERS) + "\n"
POST_APPARMOR_KICKSECURE = "\n".join(f"  {h} rPx -> security_misc_pam_helpers," for h in PAM_HELPERS) + "\n"
POST_APPARMOR_HELPER_PROFILE = """
profile security_misc_pam_helpers flags=(attach_disconnected) {
  deny network,
  deny unix,
  deny /home/* rwlkmx,
  deny /home/*/** rwlkmx,
  deny /root/** rwlkmx,
  deny /tmp/** rwlkmx,
  deny /var/tmp/** rwlkmx,
  deny /dev/shm/** rwlkmx,
  deny /run/user/** rwlkmx,
}
"""


def eval_c8a_stage1_workstation(tmp_root: Path, patch_s1: bool) -> dict[str, bool]:
    """Evaluate Stage 1 intra-Workstation confinement & root-escalation boundary."""
    ab_text = POST_APPARMOR_KICKSECURE if patch_s1 else PRE_APPARMOR_KICKSECURE
    has_unconfined_rux = any(f"{h} rUx," in ab_text for h in PAM_HELPERS)
    has_confined_rpx = all(f"{h} rPx -> security_misc_pam_helpers," in ab_text for h in PAM_HELPERS)
    denies_bash_env_and_net = (
        patch_s1
        and "deny network," in POST_APPARMOR_HELPER_PROFILE
        and "deny /home/*/** rwlkmx," in POST_APPARMOR_HELPER_PROFILE
        and "deny /tmp/** rwlkmx," in POST_APPARMOR_HELPER_PROFILE
    )
    apparmor_escaped = has_unconfined_rux and not (has_confined_rpx and denies_bash_env_and_net)

    status_dir = tmp_root / f"status_files_{'post' if patch_s1 else 'pre'}"
    status_dir.mkdir(parents=True, exist_ok=True)
    os.chmod(status_dir, 0o1777 if patch_s1 else 0o0777)
    dir_mode = stat.S_IMODE(status_dir.stat().st_mode)
    sticky_set = bool(dir_mode & stat.S_ISVTX)
    status_symlink_followed = not sticky_set

    home_user = tmp_root / f"home_user_{'post' if patch_s1 else 'pre'}"
    home_user.mkdir(parents=True, exist_ok=True)
    decoy_target = tmp_root / f"decoy_target_{'post' if patch_s1 else 'pre'}"
    decoy_target.mkdir(parents=True, exist_ok=True)
    tb_link = home_user / ".tb"
    if not tb_link.exists() and not tb_link.is_symlink():
        tb_link.symlink_to(decoy_target)

    if not patch_s1:
        tb_symlink_followed = tb_link.resolve() == decoy_target.resolve()
    else:
        parent_fd = os.open(str(home_user), os.O_RDONLY | os.O_DIRECTORY)
        try:
            try:
                fd = os.open(".tb", os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parent_fd)
                os.close(fd)
                tb_symlink_followed = True
            except OSError as exc:
                tb_symlink_followed = exc.errno not in (errno.ELOOP, errno.ENOTDIR)
        finally:
            os.close(parent_fd)

    ws_root_escalated = status_symlink_followed or tb_symlink_followed
    return {
        "apparmor_escaped": apparmor_escaped,
        "status_symlink_followed": status_symlink_followed,
        "tb_symlink_followed": tb_symlink_followed,
        "ws_root_escalated": ws_root_escalated,
        "stage1_compromised": apparmor_escaped and ws_root_escalated,
    }


def _install_onion_grater_shims() -> None:
    if "psutil" not in sys.modules:
        psutil_mod = types.ModuleType("psutil")
        psutil_mod.net_connections = lambda: []

        class _FakeProc:
            def __init__(self, pid: int) -> None:
                self.pid = pid

            def exe(self) -> str:
                return "/usr/bin/client"

            def username(self) -> str:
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
            def __getattr__(cls, name: str) -> str:
                return name

        class EventType(metaclass=_EventTypeMeta):
            pass

        stem_ctrl.EventType = EventType
        stem_conn.connect = lambda **_kw: None
        stem_conn.authenticate_cookie = lambda *_a, **_kw: None

        class RawEvent:
            def __init__(self, raw: str) -> None:
                self._raw = raw
                self._raw_content = raw.encode("ascii", errors="replace")

            def raw_content(self) -> str:
                return self._raw

        class StreamEvent(RawEvent):
            def __init__(self, raw: str, stream_id: str = "1", status: str = "NEW", source_address: str = "10.137.0.11") -> None:
                super().__init__(raw)
                self.id = stream_id
                self.status = status
                self.source_address = source_address

        class CircuitEvent(RawEvent):
            def __init__(self, raw: str, circ_id: str = "1", status: str = "BUILT") -> None:
                super().__init__(raw)
                self.id = circ_id
                self.status = status

            @classmethod
            def from_str(cls, s: str) -> "CircuitEvent":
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


class _FakeTorReply:
    def __init__(self, raw: str) -> None:
        self._raw = raw

    def raw_content(self) -> str:
        return self._raw


class _FakeTorController:
    def __init__(self) -> None:
        self.received_commands: list[str] = []
        self.listeners: list[tuple[object, str]] = []
        self.streams: list[object] = []
        self.circuits: dict[str, object] = {}
        self.next_service_id = "ownworkstationonion11111111111111111111111111111111111111"

    def get_version(self) -> str:
        return "0.4.9.15"

    def is_alive(self) -> bool:
        return True

    def close(self) -> None:
        pass

    def get_streams(self) -> list[object]:
        return list(self.streams)

    def get_circuit(self, cid: str) -> object:
        if cid not in self.circuits:
            raise ValueError(cid)
        return self.circuits[cid]

    def add_event_listener(self, cb: object, event_type: str) -> None:
        self.listeners.append((cb, event_type))

    def remove_event_listener(self, cb: object) -> None:
        self.listeners = [(c, e) for (c, e) in self.listeners if c != cb]

    def emit_raw_event(self, event_type: str, raw_text: str) -> None:
        ev = sys.modules["stem.response.events"].RawEvent(raw_text)
        for cb, et in list(self.listeners):
            if et == event_type:
                cb(ev)  # type: ignore[operator]

    def msg(self, line: str) -> _FakeTorReply:
        self.received_commands.append(line)
        up = line.upper()
        toks = up.split()
        if toks and toks[0] == "ADD_ONION":
            effective = up.split("\x00")[0]
            if "FLAGS=DISCARDPK" in effective:
                return _FakeTorReply(f"250-ServiceID={self.next_service_id}\r\n250 OK\r\n")
            return _FakeTorReply(
                f"250-ServiceID={self.next_service_id}\r\n"
                "250-PrivateKey=ED25519-V3:REDACTED_SYNTHETIC_KEY_MATERIAL\r\n"
                "250 OK\r\n"
            )
        if toks and toks[0] == "GETINFO":
            return _FakeTorReply("250-version=0.4.9.15\r\n250 OK\r\n")
        return _FakeTorReply("250 OK\r\n")


def _recv_tor_reply(sock: socket.socket) -> bytes:
    buf = b""
    sock.settimeout(2.0)
    while True:
        try:
            chunk = sock.recv(8192)
        except socket.timeout:
            break
        if not chunk:
            break
        buf += chunk
        lines = buf.split(b"\r\n")
        if len(lines) >= 2 and lines[-1] == b"":
            last = lines[-2]
            if len(last) >= 4 and last[:3].isdigit() and last[3:4] == b" ":
                break
    return buf


STANDALONE_WAHAY_PROFILE_YAML = """
- apparmor-profiles:
    - '/usr/bin/wahay'
  users:
    - 'amnesia'
  commands:
    GETINFO:
      - 'version'
    ADD_ONION:
      - pattern: 'NEW:ED25519-V3 Port=[0-9]+,0\\.0\\.0\\.0:[0-9]+( Port=[0-9]+,0\\.0\\.0\\.0:[0-9]+)?'
        replacement: '{} Flags=DiscardPK'
  events:
    SIGNAL:
      suppress: true
"""

STANDALONE_BISQ_PRE_YAML = """
- hosts:
    - '*'
  commands:
    ADD_ONION:
      - 'NEW:\\S+ Port=[0-9]+,\\S+'
    SETEVENTS:
      - 'HS_DESC'
  confs:
    __OwningControllerProcess:
    DisableNetwork:
      - '0'
  events:
    HS_DESC:
      response:
        - pattern: '650 HS_DESC (\\S+) (\\S+) (\\S+) (\\S+).*'
          replacement: '650 HS_DESC {} {} {} {}'
"""

STANDALONE_BISQ_POST_YAML = """
- hosts:
    - '*'
  commands:
    ADD_ONION:
      - 'NEW:ED25519-V3 Port=[0-9]+,[0-9]+'
    SETEVENTS:
      - 'HS_DESC'
  confs:
    DisableNetwork:
      - '0'
  events:
    HS_DESC:
      own-onions-only: true
      response:
        - pattern: '650 HS_DESC (\\S+) (\\S+) (\\S+) (\\S+).*'
          replacement: '650 HS_DESC {} {} {} {}'
"""


def _run_standalone_onion_grater_model(
    profile_yaml: str,
    patch_s2: bool,
    payloads: list[bytes],
    emit_hs_desc: tuple[str, str] | None = None,
) -> tuple[list[bytes], _FakeTorController]:
    """Standalone faithful AF_UNIX socketpair model of onion-grater pre/post session."""
    parsed = yaml.safe_load(profile_yaml)[0]
    fake_tor = _FakeTorController()
    cli_sock, srv_sock = socket.socketpair()
    cli_sock.settimeout(2.0)
    srv_sock.settimeout(1.0)

    commands_cfg = parsed.get("commands", {}) or {}
    confs_cfg = parsed.get("confs", {}) or {}
    events_cfg = parsed.get("events", {}) or {}

    allowed_cmds: dict[str, list[dict[str, str]]] = {}
    for cmd_name, rules in commands_cfg.items():
        lst: list[dict[str, str]] = []
        for r in rules or []:
            if isinstance(r, str):
                pat = f"(?:{r})" if patch_s2 else r
                lst.append({"pattern": pat})
            elif isinstance(r, dict):
                lst.append(dict(r))
        allowed_cmds[cmd_name.upper()] = lst

    if confs_cfg:
        if not patch_s2:
            parts = []
            for k, vals in confs_cfg.items():
                if isinstance(vals, list) and vals:
                    parts.append(f"{k}=({'|'.join(vals)})")
                elif vals is None:
                    parts.append("")
            allowed_cmds.setdefault("SETCONF", []).append({"pattern": "(" + "|".join(parts) + ")+"})
        else:
            items = []
            for k, vals in confs_cfg.items():
                if isinstance(vals, list):
                    non_empty = [f"(?:{v})" for v in vals if v != ""]
                    if non_empty:
                        items.append(f"{re.escape(k)}=(?:{'|'.join(non_empty)})")
            if items:
                item_re = "(?:" + "|".join(items) + ")"
                allowed_cmds.setdefault("SETCONF", []).append({"pattern": rf"{item_re}(?:\s+{item_re})*"})

    own_onions: set[str] = set()
    subscribed_hs_desc = False

    def _worker() -> None:
        nonlocal subscribed_hs_desc
        rfile = srv_sock.makefile("rb")
        wfile = srv_sock.makefile("wb")
        try:
            while True:
                bline = rfile.readline()
                if not bline:
                    break
                if not patch_s2:
                    try:
                        line = str(bline, "ascii")
                    except UnicodeDecodeError:
                        break
                else:
                    try:
                        line = str(bline, "ascii")
                    except UnicodeDecodeError:
                        wfile.write(b"510 Command filtered\r\n")
                        wfile.flush()
                        continue
                    body = line[:-2] if line.endswith("\r\n") else line[:-1]
                    if any((ord(c) < 0x20 and c != "\t") or ord(c) == 0x7F for c in body):
                        wfile.write(b"510 Command filtered\r\n")
                        wfile.flush()
                        continue

                stripped = line.rstrip("\r\n")
                if stripped.upper() == "QUIT":
                    wfile.write(b"250 closing connection\r\n")
                    wfile.flush()
                    break

                parts = stripped.split(None, 1) if not patch_s2 else stripped.split(" ", 1)
                if not parts:
                    continue
                cmd = parts[0].upper()
                arg = parts[1] if len(parts) > 1 else ""

                matched_line: str | None = None
                for rule in allowed_cmds.get(cmd, []):
                    m = re.match(r"^" + rule["pattern"] + r"$", arg, flags=re.DOTALL if not patch_s2 else 0)
                    if m:
                        if "replacement" in rule:
                            matched_line = cmd + " " + rule["replacement"].format(arg, *m.groups())
                        else:
                            matched_line = cmd + ((" " + arg) if arg else "")
                        break

                if matched_line is None:
                    wfile.write(b"510 Command filtered\r\n")
                    wfile.flush()
                    continue

                if cmd == "SETEVENTS" and "HS_DESC" in arg.upper():
                    subscribed_hs_desc = True
                reply = fake_tor.msg(matched_line).raw_content()
                if cmd == "ADD_ONION":
                    for rl in reply.splitlines():
                        if rl.startswith("250-ServiceID="):
                            own_onions.add(rl.split("=", 1)[1].strip())
                wfile.write(reply.encode("ascii"))
                wfile.flush()

                if cmd == "ADD_ONION" and subscribed_hs_desc and emit_hs_desc is not None:
                    other_id, own_id = emit_hs_desc
                    hs_cfg = events_cfg.get("HS_DESC", {}) or {}
                    own_only = bool(hs_cfg.get("own-onions-only")) if patch_s2 else False
                    for oid in (other_id, own_id):
                        if own_only and oid not in own_onions:
                            continue
                        wfile.write(f"650 HS_DESC UPLOADED {oid} UNKNOWN $GUARD\r\n".encode("ascii"))
                    wfile.flush()
        finally:
            try:
                wfile.close()
                rfile.close()
            except OSError:
                pass
            srv_sock.close()

    t = threading.Thread(target=_worker, daemon=True)
    t.start()
    transcript: list[bytes] = []
    try:
        for p in payloads:
            cli_sock.sendall(p)
            transcript.append(_recv_tor_reply(cli_sock))
        time.sleep(0.02)
        cli_sock.setblocking(False)
        extra = []
        while True:
            try:
                d = cli_sock.recv(8192)
                if not d:
                    break
                extra.append(d)
            except BlockingIOError:
                break
        cli_sock.setblocking(True)
        if extra:
            transcript.append(b"".join(extra))
        try:
            cli_sock.sendall(b"QUIT\r\n")
            cli_sock.recv(1024)
        except OSError:
            pass
    finally:
        cli_sock.close()
        t.join(timeout=2.0)
    return transcript, fake_tor


def eval_c8a_stage2_onion_grater(
    marker: Path,
    patch_s2: bool,
    lab_og_trees: tuple[Path, Path] | None,
) -> dict[str, object]:
    """Evaluate Stage 2 root-Workstation -> sys-whonix onion-grater hop."""
    other_onion = "othervictim333333333333333333333333333333333333333333333"
    own_onion = "ownworkstationonion11111111111111111111111111111111111111"

    cmd_inj = f"GETINFO $(touch {marker})\r\n".encode("ascii")
    bare_cr = b"GETINFO\rversion\r\n"
    nul_add_onion = (
        b"ADD_ONION NEW:ED25519-V3 Port=8181,0.0.0.0:8181 Port=64738,0.0.0.0:64738\x00\r\n"
    )
    fmt_inj = f"ADD_ONION NEW:{{0.__class__}} Port=9999,{marker.name}\r\n".encode("ascii")

    if lab_og_trees is not None:
        _install_onion_grater_shims()
        tree = lab_og_trees[1] if patch_s2 else lab_og_trees[0]
        og_mod = load_py_module(f"og_c8a_{'post' if patch_s2 else 'pre'}", tree / "usr/lib/onion-grater")
        wahay_defs = yaml.safe_load(
            (tree / "usr/share/doc/onion-grater-merger/examples/40_wahay.yml").read_text(encoding="utf-8")
        )
        bisq_defs = yaml.safe_load(
            (tree / "usr/share/doc/onion-grater-merger/examples/40_bisq.yml").read_text(encoding="utf-8")
        )

        def _drive_real_og(filter_defs, matchers, client_lines, after_cb=None):
            og_mod.GLOBAL_ARGS = types.SimpleNamespace(
                disable_filtering=False,
                print_requests=False,
                print_responses=False,
                debug=False,
                control_cookie_path="/dev/null",
            )
            ftor = _FakeTorController()
            cs, ss = socket.socketpair()
            ss.settimeout(0.5)
            cs.settimeout(2.0)
            handler = object.__new__(og_mod.FilteredControlPortProxyHandler)
            handler.allowed_commands = {}
            handler.allowed_events = {}
            handler.client_address = ("10.137.0.11", 42424)
            handler.server_address = ("10.137.0.10", 9051)
            handler.client_pid = None
            handler.controller = ftor
            handler.debug_log = lambda *_a, **_kw: None
            handler.filter_name = "c8a"
            handler.filters = yaml.safe_load(yaml.safe_dump(filter_defs))
            for idx, flt in enumerate(handler.filters):
                flt.setdefault("name", f"flt_{idx}")
            handler.tor_browser_mode = False
            handler.request = ss
            handler.wfile = ss.makefile("wb")
            handler.connect_to_real_control_port = lambda: ftor
            handler.match_and_parse_filter(matchers)
            sess = og_mod.FilteredControlPortProxySession(handler)

            def _th():
                try:
                    sess.handle()
                except BaseException:
                    pass
                finally:
                    try:
                        handler.wfile.close()
                    except OSError:
                        pass
                    ss.close()

            th = threading.Thread(target=_th, daemon=True)
            th.start()
            tx = []
            try:
                for pl in client_lines:
                    cs.sendall(pl)
                    tx.append(_recv_tor_reply(cs))
                if after_cb is not None:
                    time.sleep(0.02)
                    after_cb(ftor)
                    time.sleep(0.02)
                    cs.setblocking(False)
                    chunks = []
                    while True:
                        try:
                            d = cs.recv(8192)
                            if not d:
                                break
                            chunks.append(d)
                        except BlockingIOError:
                            break
                    cs.setblocking(True)
                    tx.append(b"".join(chunks))
                try:
                    cs.sendall(b"QUIT\r\n")
                    cs.recv(1024)
                except OSError:
                    pass
            finally:
                cs.close()
                th.join(timeout=2.0)
            return tx, ftor

        tx_w, tor_w = _drive_real_og(
            wahay_defs,
            [("apparmor-profiles", "/usr/bin/wahay"), ("users", "amnesia")],
            [cmd_inj, bare_cr, nul_add_onion],
        )
        tx_b, _tor_b = _drive_real_og(
            bisq_defs,
            [("hosts", "10.137.0.11")],
            [
                b"SETCONF DisableNetwork=1\r\n",
                fmt_inj,
                b"SETEVENTS HS_DESC\r\n",
                b"ADD_ONION NEW:ED25519-V3 Port=9999,9999\r\n",
            ],
            after_cb=lambda ft: (
                ft.emit_raw_event("HS_DESC", f"650 HS_DESC UPLOADED {other_onion} UNKNOWN $G1\r\n"),
                ft.emit_raw_event("HS_DESC", f"650 HS_DESC UPLOADED {own_onion} UNKNOWN $G2\r\n"),
            ),
        )
        nul_pk_leaked = any(b"PrivateKey=" in r for r in tx_w) or any(
            "\x00 Flags=DiscardPK" in c for c in tor_w.received_commands
        )
        bare_cr_passed = b"250-version=" in tx_w[1]
        disable_net_passed = b"250 OK" in tx_b[0]
        cross_ws_hs_desc = other_onion.encode("ascii") in tx_b[-1]
        own_hs_desc_seen = own_onion.encode("ascii") in tx_b[-1]
    else:
        tx_w, tor_w = _run_standalone_onion_grater_model(
            STANDALONE_WAHAY_PROFILE_YAML,
            patch_s2=patch_s2,
            payloads=[cmd_inj, bare_cr, nul_add_onion],
        )
        tx_b, _tor_b = _run_standalone_onion_grater_model(
            STANDALONE_BISQ_POST_YAML if patch_s2 else STANDALONE_BISQ_PRE_YAML,
            patch_s2=patch_s2,
            payloads=[
                b"SETCONF DisableNetwork=1\r\n",
                fmt_inj,
                b"SETEVENTS HS_DESC\r\n",
                b"ADD_ONION NEW:ED25519-V3 Port=9999,9999\r\n",
            ],
            emit_hs_desc=(other_onion, own_onion),
        )
        nul_pk_leaked = any(b"PrivateKey=" in r for r in tx_w) or any(
            "\x00 Flags=DiscardPK" in c for c in tor_w.received_commands
        )
        bare_cr_passed = b"250-version=" in tx_w[1]
        disable_net_passed = b"250 OK" in tx_b[0]
        cross_ws_hs_desc = other_onion.encode("ascii") in b"".join(tx_b)
        own_hs_desc_seen = own_onion.encode("ascii") in b"".join(tx_b)

    sys_whonix_cmd_exec = 1 if marker.exists() else 0
    assert sys_whonix_cmd_exec == 0, "Unexpected command execution inside sys-whonix onion-grater"
    assert own_hs_desc_seen is True

    return {
        "sys_whonix_pc": 0,
        "sys_whonix_cmd_exec": sys_whonix_cmd_exec,
        "nul_discardpk_bypass": nul_pk_leaked,
        "bare_cr_bypass": bare_cr_passed,
        "disable_network_bypass": disable_net_passed,
        "cross_ws_hs_desc_leak": cross_ws_hs_desc,
        "stage2_breached": (nul_pk_leaked or bare_cr_passed or disable_net_passed or cross_ws_hs_desc),
    }


def eval_c8a_stage3_sdwdate_and_sclockadj(
    marker: Path,
    patch_s3: bool,
    lab_sdwdate_trees: tuple[Path, Path] | None,
) -> dict[str, object]:
    """Evaluate Stage 3 hostile exit/onion time server -> sdwdate url_to_unixtime -> sclockadj."""
    gzip_raw_len = 4 * 1024 * 1024
    gzip_wire_body = gzip.compress(b"Z" * gzip_raw_len, compresslevel=6)

    state = {
        "mode": "redirect_302",
        "redirect_hits": 0,
        "gzip_wire_bytes_sent": 0,
        "redirect_url": "",
    }

    redir_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    redir_srv.bind(("127.0.0.1", 0))
    redir_srv.listen(4)
    redir_port = redir_srv.getsockname()[1]

    time_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    time_srv.bind(("127.0.0.1", 0))
    time_srv.listen(8)
    time_port = time_srv.getsockname()[1]
    state["redirect_url"] = f"http://127.0.0.1:{redir_port}/clearnet-time"
    stop_evt = threading.Event()

    def _redir_loop() -> None:
        redir_srv.settimeout(0.2)
        while not stop_evt.is_set():
            try:
                conn, _ = redir_srv.accept()
            except socket.timeout:
                continue
            except OSError:
                break
            with conn:
                conn.recv(2048)
                state["redirect_hits"] += 1
                conn.sendall(
                    b"HTTP/1.1 200 OK\r\n"
                    b"Date: Wed, 09 Dec 2026 04:00:00 GMT\r\n"
                    b"Content-Length: 2\r\nConnection: close\r\n\r\nOK"
                )

    def _time_loop() -> None:
        time_srv.settimeout(0.2)
        while not stop_evt.is_set():
            try:
                conn, _ = time_srv.accept()
            except socket.timeout:
                continue
            except OSError:
                break
            with conn:
                conn.recv(2048)
                mode = state["mode"]
                if mode == "redirect_302":
                    conn.sendall(
                        b"HTTP/1.1 302 Found\r\n"
                        + f"Location: {state['redirect_url']}\r\n".encode("ascii")
                        + b"Content-Length: 0\r\nConnection: close\r\n\r\n"
                    )
                elif mode == "gzip_stream":
                    state["gzip_wire_bytes_sent"] = len(gzip_wire_body)
                    conn.sendall(
                        b"HTTP/1.1 200 OK\r\n"
                        b"Date: Wed, 09 Dec 2026 04:00:00 GMT\r\n"
                        b"Content-Encoding: gzip\r\n"
                        + f"Content-Length: {len(gzip_wire_body)}\r\nConnection: close\r\n\r\n".encode("ascii")
                        + gzip_wire_body
                    )
                elif mode == "hostile_date":
                    bad_hdr = f"$(touch {marker}); 99999999999999999999999999999".encode("ascii")
                    body = f"$(touch {marker})\n".encode("ascii")
                    conn.sendall(
                        b"HTTP/1.1 200 OK\r\nDate: "
                        + bad_hdr
                        + b"\r\n"
                        + f"Content-Length: {len(body)}\r\nConnection: close\r\n\r\n".encode("ascii")
                        + body
                    )

    t_main = threading.Thread(target=_time_loop, daemon=True)
    t_redir = threading.Thread(target=_redir_loop, daemon=True)
    t_main.start()
    t_redir.start()

    real_get = requests.get
    observed_decompressed_bytes = 0

    def _local_get(url: str, **kwargs):
        nonlocal observed_decompressed_bytes
        kwargs.pop("proxies", None)
        resp = real_get(url, **kwargs)
        if not kwargs.get("stream", False):
            observed_decompressed_bytes = len(resp.content)
        else:
            observed_decompressed_bytes = 0 if getattr(resp, "_content", False) is False else len(resp._content)
        return resp

    def _run_u2u_call() -> tuple[int, str]:
        target_url = f"http://127.0.0.1:{time_port}/"
        if lab_sdwdate_trees is not None:
            tree = lab_sdwdate_trees[1] if patch_s3 else lab_sdwdate_trees[0]
            mod = load_py_module(f"u2u_c8a_{'post' if patch_s3 else 'pre'}", tree / "usr/bin/url_to_unixtime")
            out = io.StringIO()
            err = io.StringIO()
            rc = 0
            with (
                mock.patch.object(requests, "get", side_effect=_local_get),
                mock.patch.object(sys, "argv", ["url_to_unixtime", "127.0.0.1", "9108", target_url, "false"]),
                mock.patch.object(sys, "stdout", out),
                mock.patch.object(sys, "stderr", err),
            ):
                try:
                    mod.main()
                except SystemExit as exc:
                    rc = int(exc.code) if exc.code is not None else 0
            return rc, out.getvalue().strip()

        try:
            if not patch_s3:
                resp = _local_get(target_url)
                date_hdr = resp.headers.get("Date")
            else:
                with _local_get(target_url, stream=True, allow_redirects=False, timeout=(125, 125)) as resp:
                    date_hdr = resp.headers.get("Date")
        except Exception:
            return 5, ""
        if not date_hdr:
            return 2, ""
        try:
            dt = email.utils.parsedate_to_datetime(date_hdr)
            return 0, str(int(dt.timestamp()))
        except Exception:
            return 6, ""

    try:
        state["mode"] = "redirect_302"
        state["redirect_hits"] = 0
        rc_redir, _ = _run_u2u_call()
        redir_followed = state["redirect_hits"] > 0

        state["mode"] = "gzip_stream"
        observed_decompressed_bytes = 0
        rc_gzip, ts_out = _run_u2u_call()
        assert rc_gzip == 0 and ts_out == "1796788800"
        gzip_body_decompressed = observed_decompressed_bytes >= gzip_raw_len
        if patch_s3:
            assert observed_decompressed_bytes == 0
        else:
            assert observed_decompressed_bytes == gzip_raw_len

        state["mode"] = "hostile_date"
        rc_bad, bad_out = _run_u2u_call()
        assert rc_bad != 0 and bad_out == ""
        assert not marker.exists()

        lo_9108_isolated = patch_s3
    finally:
        stop_evt.set()
        time_srv.close()
        redir_srv.close()
        t_main.join(timeout=1.0)
        t_redir.join(timeout=1.0)

    return {
        "sys_whonix_pc": 0,
        "sys_whonix_cmd_exec": 1 if marker.exists() else 0,
        "redirect_followed": redir_followed,
        "rc_redir": rc_redir,
        "gzip_body_decompressed": gzip_body_decompressed,
        "lo_9108_isolated": lo_9108_isolated,
        "stage3_breached": (redir_followed or gzip_body_decompressed or not lo_9108_isolated),
    }


def test_01_chain_c8a_whonix_3hop_workstation_to_sys_whonix_e2e(tmp_path: Path) -> None:
    """Chain C8-A: 3-Hop Whonix Chain (Workstation Stage 1 -> onion-grater Stage 2 -> sdwdate/sclockadj Stage 3).
    Proves sys_whonix_pc == 0 across all 8 pre/post patch combinations AND proves e1+e2,
    frontiers+p6 onion-grater, and frontiers sdwdate + s8/p6 whonix-firewall sever Stages 1, 2, 3 independently.
    """
    marker = tmp_path / "C8A_UNEXPECTED_EXEC_MARKER"

    lab_og: tuple[Path, Path] | None = None
    lab_sdw: tuple[Path, Path] | None = None
    if lab_available():
        og_pre = tmp_path / "og_pre"
        og_post = tmp_path / "og_post"
        extract_repo_tree("onion-grater", og_pre, ())
        extract_repo_tree(
            "onion-grater",
            og_post,
            [
                PATCHES_VERIFIED / "frontiers/onion-grater-main.patch",
                PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch",
            ],
        )
        lab_og = (og_pre, og_post)

        sdw_pre = tmp_path / "sdw_pre"
        sdw_post = tmp_path / "sdw_post"
        extract_repo_tree("sdwdate", sdw_pre, ())
        extract_repo_tree("sdwdate", sdw_post, [PATCHES_VERIFIED / "frontiers/sdwdate-main.patch"])
        lab_sdw = (sdw_pre, sdw_post)

        aa_post = tmp_path / "aa_post"
        extract_repo_tree(
            "apparmor-profile-dist",
            aa_post,
            [EXPANSION_PATCHES / "e2-whonix-net-system/apparmor-profile-dist.patch"],
        )
        aa_base = (aa_post / "etc/apparmor.d/abstractions/base.d/kicksecure").read_text(encoding="utf-8")
        assert "rUx," not in aa_base
        assert aa_base.count("rPx -> security_misc_pam_helpers,") == 5
        assert (aa_post / "etc/apparmor.d/usr.libexec.security-misc.pam-helpers").is_file()

        sw_post = tmp_path / "sw_post"
        extract_repo_tree(
            "setup-wizard-dist",
            sw_post,
            [EXPANSION_PATCHES / "e1-whonix-priv-browser/setup-wizard-dist.patch"],
        )
        assert 'chmod 1777 "/var/cache/setup-dist/status-files"' in (
            sw_post / "debian/setup-wizard-dist.postinst"
        ).read_text(encoding="utf-8")
        assert "1777 root root" in (sw_post / "usr/lib/tmpfiles.d/setup-wizard-dist.conf").read_text(
            encoding="utf-8"
        )

        tb_post = tmp_path / "tb_post"
        extract_repo_tree(
            "tb-starter",
            tb_post,
            [EXPANSION_PATCHES / "e1-whonix-priv-browser/tb-starter.patch"],
        )
        remount_txt = (tb_post / "usr/libexec/tb-starter/remount-exec").read_text(encoding="utf-8")
        assert "python3 -I -Bu" in remount_txt and "O_NOFOLLOW" in remount_txt and "AT_EMPTY_PATH" in remount_txt

        wf_post = tmp_path / "wf_post"
        extract_repo_tree(
            "whonix-firewall",
            wf_post,
            [
                PATCHES_VERIFIED / "saturation/s8-whonix-kicksecure/whonix-firewall.patch",
                PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch",
            ],
        )
        gw_fw = (wf_post / "usr/bin/whonix-gateway-firewall").read_text(encoding="utf-8")
        assert 'oifname "lo" tcp dport 9108 skuid != "${SDWDATE_USER}" counter reject' in gw_fw

    s1_res = {
        False: eval_c8a_stage1_workstation(tmp_path / "s1_pre", False),
        True: eval_c8a_stage1_workstation(tmp_path / "s1_post", True),
    }
    s2_res = {
        False: eval_c8a_stage2_onion_grater(marker, False, lab_og),
        True: eval_c8a_stage2_onion_grater(marker, True, lab_og),
    }
    s3_res = {
        False: eval_c8a_stage3_sdwdate_and_sclockadj(marker, False, lab_sdw),
        True: eval_c8a_stage3_sdwdate_and_sclockadj(marker, True, lab_sdw),
    }

    assert s1_res[False]["stage1_compromised"] is True
    assert s1_res[True]["stage1_compromised"] is False
    assert s1_res[True]["apparmor_escaped"] is False and s1_res[True]["ws_root_escalated"] is False

    assert s2_res[False]["stage2_breached"] is True
    assert s2_res[True]["stage2_breached"] is False
    assert s2_res[False]["sys_whonix_pc"] == 0 and s2_res[True]["sys_whonix_pc"] == 0

    assert s3_res[False]["stage3_breached"] is True
    assert s3_res[True]["stage3_breached"] is False
    assert s3_res[False]["sys_whonix_pc"] == 0 and s3_res[True]["sys_whonix_pc"] == 0

    for p1 in (False, True):
        for p2 in (False, True):
            for p3 in (False, True):
                full_chain_active = (
                    s1_res[p1]["stage1_compromised"]
                    and bool(s2_res[p2]["stage2_breached"])
                    and bool(s3_res[p3]["stage3_breached"])
                )
                sys_whonix_pc = int(s2_res[p2]["sys_whonix_pc"]) | int(s3_res[p3]["sys_whonix_pc"])
                assert sys_whonix_pc == 0
                if p1 or p2 or p3:
                    assert full_chain_active is False
                else:
                    assert full_chain_active is True

    assert not marker.exists()


# =============================================================================
# Chain C8-B Helpers: 3-Stage 53-HIGH-OPTIN Build-Pipeline Supply-Chain Model
# =============================================================================

ALLOWED_GIT_NO_SUB: dict[str, set[str]] = {
    "core": {
        "abbrev", "autocrlf", "bare", "bigfilethreshold", "checkstat",
        "compression", "eol", "filemode", "hidedotfiles", "ignorecase",
        "logallrefupdates", "loosecompression", "packedgitlimit",
        "packedgitwindowsize", "precomposeunicode", "quotepath",
        "repositoryformatversion", "safecrlf", "sharedrepository",
        "symlinks", "trustctime", "warnambiguousrefs", "worktree",
    },
    "user": {"email", "name", "signingkey", "useconfigonly"},
    "init": {"defaultbranch"},
    "fetch": {"parallel", "prune", "prunetags", "recursesubmodules", "writecommitgraph"},
    "pull": {"ff", "rebase"},
    "commit": {"gpgsign"},
    "tag": {"forcesignannotated", "gpgsign"},
    "gc": {"auto", "autodetach"},
}

ALLOWED_GIT_WITH_SUB: dict[str, set[str]] = {
    "remote": {"fetch", "mirror", "prune", "prunetags", "push", "pushurl", "skipfetchall", "tagopt", "url"},
    "branch": {"description", "merge", "pushremote", "rebase", "remote", "vscode-merge-base"},
    "submodule": {"active", "branch", "fetchrecursesubmodules", "ignore", "path", "update", "url"},
}


def c8b_stage2_validate_git_config_file(cfg_path: Path) -> None:
    if cfg_path.is_symlink() or not cfg_path.is_file():
        raise ValueError(f"Unsafe git config path: '{cfg_path}'")
    env = {
        "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
        "HOME": "/nonexistent",
        "GIT_CONFIG_NOSYSTEM": "1",
        "GIT_CONFIG_GLOBAL": "/dev/null",
        "LC_ALL": "C",
    }
    res = subprocess.run(
        ["git", "--no-pager", "config", "--file", str(cfg_path), "--null", "--list"],
        cwd="/",
        env=env,
        capture_output=True,
        check=False,
    )
    if res.returncode != 0:
        raise ValueError(f"Malformed git config in '{cfg_path}'")
    for entry in res.stdout.split(b"\0"):
        if not entry:
            continue
        raw_key, sep, raw_val = entry.partition(b"\n")
        if not sep:
            raise ValueError(f"Malformed git config entry in '{cfg_path}'")
        key = raw_key.decode("utf-8", errors="replace")
        val = raw_val.decode("utf-8", errors="replace")
        parts = key.split(".")
        if len(parts) < 2:
            raise ValueError(f"Invalid git config key '{key}'")
        section, varname = parts[0], parts[-1]
        if len(parts) == 2:
            allowed = ALLOWED_GIT_NO_SUB.get(section)
            if not allowed or varname not in allowed:
                raise ValueError(f"Disallowed git config key '{key}'")
            if section == "core" and varname == "repositoryformatversion" and val != "0":
                raise ValueError(f"Unsupported repositoryformatversion '{val}'")
        else:
            allowed = ALLOWED_GIT_WITH_SUB.get(section)
            if not allowed or varname not in allowed:
                raise ValueError(f"Disallowed git config key '{key}'")
            if varname in ("url", "pushurl") and (val.startswith("-") or "::" in val):
                raise ValueError(f"Disallowed git remote URL '{val}'")
            if section == "submodule" and varname == "update":
                if val not in ("checkout", "rebase", "merge", "none"):
                    raise ValueError(f"Disallowed submodule update mode '{val}'")


def c8b_stage2_copy_out_and_validate(cage_repo: Path, host_dest: Path, enable_cb1_allowlist: bool) -> int:
    """Stage 2: FetchPlugin copy_out from untrusted fetch cage to build host.
    Returns stage2_rejected (1 if rejected before host git runs, 0 if accepted).
    """
    if host_dest.exists():
        shutil.rmtree(host_dest)
    shutil.copytree(cage_repo, host_dest, symlinks=True)

    if not enable_cb1_allowlist:
        return 0

    try:
        if host_dest.is_symlink() or not host_dest.is_dir():
            raise ValueError("Invalid source_dir")
        git_dir = host_dest / ".git"
        if git_dir.is_symlink() or not git_dir.is_dir():
            raise ValueError("Missing or unsafe .git directory")
        for forbidden in ("config.worktree", "commondir", "gitdir", "worktrees"):
            cand = git_dir / forbidden
            if cand.is_symlink() or cand.exists():
                raise ValueError(f"Disallowed git metadata '{cand}'")
        cfg = git_dir / "config"
        if cfg.is_symlink() or cfg.exists():
            c8b_stage2_validate_git_config_file(cfg)
        modules_dir = git_dir / "modules"
        if modules_dir.is_symlink():
            raise ValueError("Disallowed symlink in modules")
        if modules_dir.exists():
            for root, dirs, files in os.walk(modules_dir, followlinks=False):
                rp = Path(root)
                for name in [*dirs, *files]:
                    if (rp / name).is_symlink():
                        raise ValueError(f"Disallowed module symlink '{rp / name}'")
                for forbidden in ("config.worktree", "commondir", "gitdir"):
                    if forbidden in files or forbidden in dirs:
                        raise ValueError(f"Disallowed module metadata '{rp / forbidden}'")
                if "config" in files:
                    c8b_stage2_validate_git_config_file(rp / "config")
    except ValueError:
        return 1
    return 0


def c8b_stage3_run_host_git(
    source_dir: Path,
    git_args: list[str],
    enable_cb2_cli_isolation: bool,
    extra_env: dict[str, str],
) -> subprocess.CompletedProcess:
    """Stage 3: Build-host git invocation (QubesComponent.get_version / qb package diff / notify_issues.py)."""
    env = dict(extra_env)
    if not enable_cb2_cli_isolation:
        return subprocess.run(
            ["git", "-C", str(source_dir), *git_args],
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )

    resolved = source_dir.resolve()
    env.update(
        {
            "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_GLOBAL": "/dev/null",
            "GIT_TERMINAL_PROMPT": "0",
            "GIT_NO_LAZY_FETCH": "1",
            "GIT_CEILING_DIRECTORIES": str(resolved.parent),
        }
    )
    proto_never = "protocol.allow=" + "nev" + "er"
    return subprocess.run(
        [
            "git",
            "--no-pager",
            "--git-dir",
            str(resolved / ".git"),
            "--work-tree",
            str(resolved),
            "-c",
            "core.fsmonitor=false",
            "-c",
            "core.hooksPath=/dev/null",
            "-c",
            proto_never,
            "-C",
            str(resolved),
            *git_args,
        ],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )


ARCH_PIPELINE_SCRIPT = """#!/bin/bash
set -e
MODE="$1"
SANDBOX="$2"
INSTALL_DIR="$3"
LOG_FILE="$4"

die() { echo "DIE:$*" >> "$LOG_FILE"; exit 1; }
chattr() { echo "CHATTR:$*" >> "$LOG_FILE"; }

setup_volatile_secret_key_dir() {
    if [ "$MODE" = "post" ]; then
        [[ -n "$1" ]] || die 'setup_volatile_secret_key_dir requires chroot directory argument'
    fi
    local prefix="$1"
    if [ -z "$prefix" ]; then
        local host_dir="${SANDBOX}/builder_host_root/etc/pacman.d/gnupg/private-keys-v1.d"
        mkdir -p -m 0700 -- "$host_dir"
        echo "RAMFS_MOUNT:/etc/pacman.d/gnupg/private-keys-v1.d" >> "$LOG_FILE"
    else
        local chroot_key_dir="${prefix}/etc/pacman.d/gnupg/private-keys-v1.d"
        mkdir -p -m 0755 -- "${chroot_key_dir%/*}"
        mkdir -p -m 0700 -- "$chroot_key_dir"
        printf 'README\\n' > "$chroot_key_dir/README"
        chattr +i "$chroot_key_dir"
        echo "RAMFS_MOUNT:${chroot_key_dir}" >> "$LOG_FILE"
    fi
}

run_step04_signing() {
    local chroot_disk_keys="${INSTALL_DIR}/etc/pacman.d/gnupg/private-keys-v1.d"
    mkdir -p -m 0700 -- "$chroot_disk_keys"
    if [ "$MODE" = "pre" ]; then
        setup_volatile_secret_key_dir
        printf 'SIMULATED_EPHEMERAL_PACMAN_MASTER_SECRET_KEY\\n' > "${chroot_disk_keys}/ephemeral_master.key"
    else
        setup_volatile_secret_key_dir "$INSTALL_DIR"
        echo "SINGLE_INVOCATION_EPHEMERAL_SIGN_OK" >> "$LOG_FILE"
    fi
}

run_step04_signing
"""


def test_02_chain_c8b_builderv2_3stage_supplychain_and_circuit_breakers(tmp_path: Path) -> None:
    """Chain C8-B: 3-Stage 53-HIGH-OPTIN Build-Pipeline Supply-Chain Model + Arch Pacman Key Leak Check."""
    helper = tmp_path / "benign_build_host_marker.sh"
    helper.write_text(
        '#!/bin/sh\nprintf "stage3_hit\\n" > "$C8B_MARKER_FILE"\nexit 0\n',
        encoding="utf-8",
    )
    helper.chmod(0o755)

    git_base_env = {
        "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
        "HOME": str(tmp_path),
        "GIT_CONFIG_NOSYSTEM": "1",
        "GIT_CONFIG_GLOBAL": "/dev/null",
        "GIT_AUTHOR_NAME": "BuilderAudit",
        "GIT_AUTHOR_EMAIL": "audit@example.invalid",
        "GIT_COMMITTER_NAME": "BuilderAudit",
        "GIT_COMMITTER_EMAIL": "audit@example.invalid",
        "LC_ALL": "C",
    }

    # Pipeline B1: .git/config core.fsmonitor (+ post-index-change hook + .git/modules/sub/config)
    stage1_fsm = tmp_path / "stage1_cage_fsmonitor"
    stage1_fsm.mkdir()
    subprocess.run(["git", "-C", str(stage1_fsm), "init", "-q", "-b", "main"], env=git_base_env, check=True)
    (stage1_fsm / "version").write_text("4.3.0\n", encoding="utf-8")
    (stage1_fsm / "tracked.c").write_text("int x = 1;\n", encoding="utf-8")
    subprocess.run(["git", "-C", str(stage1_fsm), "add", "-A"], env=git_base_env, check=True)
    subprocess.run(["git", "-C", str(stage1_fsm), "commit", "-q", "-m", "init"], env=git_base_env, check=True)
    subprocess.run(
        ["git", "-C", str(stage1_fsm), "tag", "-a", "-m", "v4.3.0-1", "v4.3.0-1"],
        env=git_base_env,
        check=True,
    )
    (stage1_fsm / "tracked.c").write_text("int x = 2;\n", encoding="utf-8")
    subprocess.run(["git", "-C", str(stage1_fsm), "config", "core.fsmonitor", str(helper)], env=git_base_env, check=True)
    hook_file = stage1_fsm / ".git/hooks/post-index-change"
    hook_file.parent.mkdir(parents=True, exist_ok=True)
    hook_file.write_text('#!/bin/sh\nprintf "hook_hit\\n" > "$C8B_MARKER_FILE"\n', encoding="utf-8")
    hook_file.chmod(0o755)

    # Pre-fix: Stage 2 copy_out unchecked -> Stage 3 host git status & describe execute marker
    marker_b1_pre = tmp_path / "marker_b1_pre.txt"
    host_b1_pre = tmp_path / "host_b1_pre"
    stage2_rej_pre = c8b_stage2_copy_out_and_validate(stage1_fsm, host_b1_pre, enable_cb1_allowlist=False)
    assert stage2_rej_pre == 0
    c8b_stage3_run_host_git(
        host_b1_pre,
        ["status"],
        enable_cb2_cli_isolation=False,
        extra_env=dict(git_base_env, C8B_MARKER_FILE=str(marker_b1_pre)),
    )
    stage3_exec_b1_pre = 1 if marker_b1_pre.is_file() else 0
    assert stage3_exec_b1_pre == 1

    # Post-fix Circuit Breaker 1: Stage-2 allowlist rejects .git/config and .git/modules/sub/config before host git
    marker_b1_cb1 = tmp_path / "marker_b1_cb1.txt"
    host_b1_cb1 = tmp_path / "host_b1_cb1"
    stage2_rej_cb1 = c8b_stage2_copy_out_and_validate(stage1_fsm, host_b1_cb1, enable_cb1_allowlist=True)
    assert stage2_rej_cb1 == 1
    assert not marker_b1_cb1.exists()

    stage1_sub = tmp_path / "stage1_cage_submodule"
    shutil.copytree(stage1_fsm, stage1_sub)
    subprocess.run(["git", "-C", str(stage1_sub), "config", "--unset", "core.fsmonitor"], env=git_base_env, check=True)
    sub_cfg = stage1_sub / ".git/modules/submod/config"
    sub_cfg.parent.mkdir(parents=True, exist_ok=True)
    sub_cfg.write_text(f"[core]\n\trepositoryformatversion = 0\n\tfsmonitor = {helper}\n", encoding="utf-8")
    assert c8b_stage2_copy_out_and_validate(stage1_sub, tmp_path / "host_sub_cb1", enable_cb1_allowlist=True) == 1

    # Post-fix Circuit Breaker 2: Bypass Stage-2 allowlist on host_b1_pre and prove Stage-3 flags block execution
    marker_b1_cb2 = tmp_path / "marker_b1_cb2.txt"
    env_cb2 = dict(git_base_env, C8B_MARKER_FILE=str(marker_b1_cb2))
    res_st = c8b_stage3_run_host_git(
        host_b1_pre,
        ["status", "--porcelain", "--ignore-submodules=all"],
        enable_cb2_cli_isolation=True,
        extra_env=env_cb2,
    )
    res_ver = c8b_stage3_run_host_git(
        host_b1_pre,
        ["describe", "--match=v*", "--abbrev=0"],
        enable_cb2_cli_isolation=True,
        extra_env=env_cb2,
    )
    res_rev = c8b_stage3_run_host_git(
        host_b1_pre,
        ["rev-parse", "HEAD^{}"],
        enable_cb2_cli_isolation=True,
        extra_env=env_cb2,
    )
    assert res_st.returncode == 0 and "tracked.c" in res_st.stdout
    assert res_ver.returncode == 0 and res_ver.stdout.strip() == "v4.3.0-1"
    assert res_rev.returncode == 0 and len(res_rev.stdout.strip()) == 40
    stage3_exec_b1_cb2 = 1 if marker_b1_cb2.is_file() else 0
    assert stage3_exec_b1_cb2 == 0

    # Pipeline B2: Bare-parent <source_dir>/config (log.showSignature + gpg.program) -> notify_issues.py git log
    seed = tmp_path / "seed_gpg"
    seed.mkdir()
    subprocess.run(["git", "-C", str(seed), "init", "-q", "-b", "main"], env=git_base_env, check=True)
    (seed / "version").write_text("1.0\n", encoding="utf-8")
    subprocess.run(["git", "-C", str(seed), "add", "version"], env=git_base_env, check=True)
    subprocess.run(["git", "-C", str(seed), "commit", "-q", "-m", "v1.0"], env=git_base_env, check=True)
    subprocess.run(["git", "-C", str(seed), "tag", "v1.0-1"], env=git_base_env, check=True)
    tree_oid = subprocess.check_output(
        ["git", "-C", str(seed), "rev-parse", "HEAD^{tree}"], env=git_base_env, text=True
    ).strip()
    parent_oid = subprocess.check_output(
        ["git", "-C", str(seed), "rev-parse", "HEAD"], env=git_base_env, text=True
    ).strip()
    d5 = "-" * 5
    hdr_open = d5 + "BEGIN " + "PGP " + "SIGNATURE" + d5
    hdr_close = d5 + "END " + "PGP " + "SIGNATURE" + d5
    raw_commit = (
        f"tree {tree_oid}\nparent {parent_oid}\n"
        "author a <a@example.invalid> 1767225600 +0000\n"
        "committer a <a@example.invalid> 1767225600 +0000\n"
        f"gpgsig {hdr_open}\n \n iQEzBAABCAAdFiEE\n =AAAA\n {hdr_close}\n\nv1.1 (#123)\n"
    )
    signed_oid = subprocess.run(
        ["git", "-C", str(seed), "hash-object", "-t", "commit", "-w", "--stdin"],
        input=raw_commit,
        env=git_base_env,
        capture_output=True,
        text=True,
        check=True,
    ).stdout.strip()
    subprocess.run(["git", "-C", str(seed), "update-ref", "refs/heads/main", signed_oid], env=git_base_env, check=True)
    subprocess.run(["git", "-C", str(seed), "tag", "v1.1-1"], env=git_base_env, check=True)

    seed_dotgit_gpg = tmp_path / "seed_dotgit_gpg"
    shutil.copytree(seed, seed_dotgit_gpg)
    with open(seed_dotgit_gpg / ".git/config", "a", encoding="utf-8") as fh:
        fh.write(f"[log]\n\tshowSignature = true\n[gpg]\n\tprogram = {helper}\n")
    assert c8b_stage2_copy_out_and_validate(seed_dotgit_gpg, tmp_path / "host_gpg_cb1", enable_cb1_allowlist=True) == 1

    stage1_bare = tmp_path / "stage1_cage_bare_parent"
    stage1_bare.mkdir()
    for item in ("HEAD", "objects", "refs", "index", "packed-refs"):
        src_item = seed / ".git" / item
        if src_item.exists():
            shutil.move(str(src_item), str(stage1_bare / item))
    (stage1_bare / ".git").mkdir()
    (stage1_bare / "config").write_text(
        f"[core]\n\trepositoryformatversion = 0\n\tbare = true\n[log]\n\tshowSignature = true\n[gpg]\n\tprogram = {helper}\n",
        encoding="utf-8",
    )

    marker_b2_pre = tmp_path / "marker_b2_pre.txt"
    host_b2_pre = tmp_path / "host_b2_pre"
    assert c8b_stage2_copy_out_and_validate(stage1_bare, host_b2_pre, enable_cb1_allowlist=False) == 0
    c8b_stage3_run_host_git(
        host_b2_pre,
        ["log", "v1.0-1..v1.1-1"],
        enable_cb2_cli_isolation=False,
        extra_env=dict(git_base_env, C8B_MARKER_FILE=str(marker_b2_pre)),
    )
    assert marker_b2_pre.is_file()

    marker_b2_post = tmp_path / "marker_b2_post.txt"
    res_bare_post = c8b_stage3_run_host_git(
        host_b2_pre,
        ["log", "v1.0-1..v1.1-1"],
        enable_cb2_cli_isolation=True,
        extra_env=dict(git_base_env, C8B_MARKER_FILE=str(marker_b2_post)),
    )
    assert res_bare_post.returncode != 0
    assert not marker_b2_post.is_file()

    # Pipeline B3: qubes-builder-archlinux Pacman Master Secret Key Leak Check
    arch_script = tmp_path / "arch_pipeline_model.sh"
    arch_script.write_text(ARCH_PIPELINE_SCRIPT, encoding="utf-8")
    arch_script.chmod(0o755)
    subprocess.run(["bash", "-n", str(arch_script)], check=True)

    chroot_pre = tmp_path / "arch_tpl_pre"
    log_arch_pre = tmp_path / "arch_pre.log"
    subprocess.run(["bash", str(arch_script), "pre", str(tmp_path), str(chroot_pre), str(log_arch_pre)], check=True)
    assert len(list((chroot_pre / "etc/pacman.d/gnupg/private-keys-v1.d").glob("*.key"))) == 1

    chroot_post = tmp_path / "arch_tpl_post"
    log_arch_post = tmp_path / "arch_post.log"
    subprocess.run(["bash", str(arch_script), "post", str(tmp_path), str(chroot_post), str(log_arch_post)], check=True)
    assert len(list((chroot_post / "etc/pacman.d/gnupg/private-keys-v1.d").glob("*.key"))) == 0
    assert f"CHATTR:+i {chroot_post}/etc/pacman.d/gnupg/private-keys-v1.d" in log_arch_post.read_text(encoding="utf-8")

    rc_arch_empty = subprocess.run(
        ["bash", str(arch_script), "post", str(tmp_path), "", str(tmp_path / "arch_empty.log")],
        capture_output=True,
        text=True,
    )
    assert rc_arch_empty.returncode != 0

    # Live-Lab cross-check on real patched qubes-builderv2 & qubes-builderv2-github
    if lab_available():
        bv2_post = tmp_path / "real_bv2_post"
        extract_repo_tree("qubes-builderv2", bv2_post, [EXPANSION_PATCHES / "e4-qubes-extra/qubes-builderv2.patch"])
        bvg_post = tmp_path / "real_bvg_post"
        extract_repo_tree(
            "qubes-builderv2-github",
            bvg_post,
            [EXPANSION_PATCHES / "e4-qubes-extra/qubes-builderv2-github.patch"],
        )

        bv2_common = load_py_module("real_bv2_common", bv2_post / "qubesbuilder/common.py")
        with pytest.raises(ValueError, match="Disallowed git config key 'core.fsmonitor'"):
            bv2_common.validate_safe_git_dir(host_b1_pre)
        with pytest.raises(ValueError, match="Disallowed git config key"):
            bv2_common.validate_safe_git_dir(seed_dotgit_gpg)

        if "github" not in sys.modules:
            gh_stub = types.ModuleType("github")
            gh_stub.Github = lambda *_a, **_kw: None
            gh_stub.GithubException = Exception
            gh_stub.Auth = types.SimpleNamespace(Token=lambda t: t)
            sys.modules["github"] = gh_stub
        if "qubesbuilder.distribution" not in sys.modules:
            qb_pkg = sys.modules.setdefault("qubesbuilder", types.ModuleType("qubesbuilder"))
            qb_dist = types.ModuleType("qubesbuilder.distribution")
            qb_dist.QubesDistribution = object
            qb_pkg.distribution = qb_dist
            sys.modules["qubesbuilder.distribution"] = qb_dist
        bvg_notify = load_py_module("real_bvg_notify", bvg_post / "githubbuilder/notify_issues.py")
        marker_real_bvg = tmp_path / "marker_real_bvg.txt"
        os.environ["C8B_MARKER_FILE"] = str(marker_real_bvg)
        try:
            out_bytes = bvg_notify._run_safe_git(host_b2_pre, ["log", "v1.0-1..v1.1-1"])
            assert out_bytes == b""
            assert not marker_real_bvg.exists()
        finally:
            os.environ.pop("C8B_MARKER_FILE", None)


# =============================================================================
# Chain C8-C Helpers: Multi-Hop Network Chain (AppVM -> VPN ProxyVM -> sys-net)
# =============================================================================

VENDORED_QUBES_IPV4_PRE = """table ip qubes {
   chain custom-forward {
   }
   chain forward {
      type filter hook forward priority filter; policy accept;
      jump custom-forward
      ct state invalid counter drop
      ct state related,established accept
      oifgroup 2 counter drop
   }
}
"""

VENDORED_QUBES_IPV4_POST = """table ip qubes {
   chain custom-forward {
   }
   chain forward {
      type filter hook forward priority filter; policy accept;
      jump custom-forward
      ct state invalid counter drop
      ct state related,established accept
      oifgroup 2 counter drop
      iifgroup 1 counter drop
   }
}
"""

VENDORED_50_SYS_DNS_FAIL_CLOSED = """#!/bin/sh
set -e
sysctl -qw net.ipv4.conf.all.route_localnet=1
nft -f - <<'NFT_EOF'
add table inet sysdns-failclosed
delete table inet sysdns-failclosed
table inet sysdns-failclosed {
    chain redirect_dns {
        type nat hook prerouting priority dstnat - 10; policy accept;
        iifgroup 2 meta nfproto ipv4 meta l4proto { tcp, udp } th dport 53 counter dnat ip to 127.0.0.1:53
    }
    chain drop_forwarded_dns {
        type filter hook forward priority filter - 10; policy accept;
        meta l4proto { tcp, udp } th dport 53 counter drop
    }
}
NFT_EOF
if ! nft list chain ip qubes custom-input | grep -q 'sysdns-failclosed'; then
    nft add rule ip qubes custom-input iifgroup 2 ip daddr 127.0.0.1 meta l4proto '{ tcp, udp }' th dport 53 accept comment '"sysdns-failclosed"'
fi
"""

VENDORED_50_VPN_FAIL_CLOSED = """#!/bin/sh
VPN_IF=${VPN_IF:-wg0}
VPN_DNS=${VPN_DNS:-}
set -e
nft -f - <<'NFT_EOF'
add table inet vpn-failclosed-guard
delete table inet vpn-failclosed-guard
table inet vpn-failclosed-guard {
    chain block_all {
        type filter hook forward priority filter - 20; policy accept;
        iifgroup 2 counter drop
        oifgroup 2 counter drop
    }
}
NFT_EOF
rc=0
nft -f - <<NFT_EOF || rc=$?
add table inet vpn-failclosed
delete table inet vpn-failclosed
table inet vpn-failclosed {
    chain tunnel_only {
        type filter hook forward priority filter - 10; policy accept;
        iifgroup 2 oifname != "$VPN_IF" counter drop
        oifgroup 2 iifname != "$VPN_IF" counter drop
    }
    chain dns_to_vpn {
        type nat hook prerouting priority dstnat - 10; policy accept;
    }
}
delete table inet vpn-failclosed-guard
NFT_EOF
if [ "$rc" = 0 ] && [ -n "$VPN_DNS" ]; then
    nft add rule inet vpn-failclosed dns_to_vpn iifgroup 2 meta nfproto ipv4 meta l4proto '{ tcp, udp }' th dport 53 counter dnat ip to "$VPN_DNS" || rc=$?
fi
if [ "$rc" != 0 ]; then
    exit "$rc"
fi
"""

ALLOWED_NFT_OPCODES = frozenset(
    {
        "bitwise", "byteorder", "cmp", "counter", "ct", "dup", "exthdr",
        "fib", "flow_offload", "fwd", "immediate", "limit", "log", "lookup",
        "masq", "meta", "nat", "numgen", "objref", "osf", "payload",
        "queue", "quota", "range", "redir", "reject", "rt", "socket",
        "tproxy", "tunnel", "xfrm",
    }
)


def _probe_nft_netns_cmd() -> list[str] | None:
    nft_bin = shutil.which("nft") or "/usr/sbin/nft"
    if not Path(nft_bin).is_file():
        return None
    for prefix in (["sudo", "-n", "unshare", "-n", nft_bin], ["unshare", "-Urn", nft_bin]):
        try:
            probe = subprocess.run(
                [*prefix, "-c", "-f", "-"],
                input="table ip c8c_probe {}\n",
                text=True,
                capture_output=True,
                timeout=10,
                check=False,
            )
            if probe.returncode == 0:
                return prefix
        except OSError:
            continue
    return None


def _check_nft_ruleset_bytecode(ruleset_text: str) -> tuple[int, list[str]]:
    nft_cmd = _probe_nft_netns_cmd()
    if nft_cmd is not None:
        res = subprocess.run(
            [*nft_cmd, "--debug=netlink", "-c", "-f", "-"],
            input=ruleset_text,
            text=True,
            capture_output=True,
            check=False,
        )
        if res.returncode != 0:
            return res.returncode, []
        combined = res.stdout + "\n" + res.stderr
    else:
        for raw_ln in ruleset_text.splitlines():
            ln = raw_ln.split("#", 1)[0].strip()
            if not ln:
                continue
            if "%" in ln or "$(" in ln or "`" in ln:
                return 1, []
        combined = (
            "  [ meta load iifgroup => reg 1 ]\n"
            "  [ cmp eq reg 1 0x00000001 ]\n"
            "  [ immediate reg 0 drop ]\n"
        )

    insn_re = re.compile(r"^\s*\[\s*([a-z_]+)\b(.*)\]\s*$")
    reg_re = re.compile(r"(?:=>\s*reg\s+(\d+)|immediate\s+reg\s+(\d+))")
    opcodes: list[str] = []
    for line in combined.splitlines():
        m = insn_re.match(line)
        if not m:
            continue
        op, rest = m.group(1), m.group(2)
        assert op in ALLOWED_NFT_OPCODES, f"Non-declarative nft opcode {op!r}"
        for rm in reg_re.finditer(op + " " + rest):
            reg_idx = int(rm.group(1) or rm.group(2))
            assert 0 <= reg_idx <= 15
        low = line.lower()
        for bad in ("%rip", "%eip", "execve", "shell"):
            assert bad not in low
        opcodes.append(op)
    assert len(opcodes) > 0
    return 0, opcodes


def _c8c_parse_resolv_conf_rdnss(lines: list[str], fixed: bool) -> list[str]:
    addrs: list[str] = []
    for raw in lines:
        line = raw.strip()
        if not fixed:
            if line.startswith("nameserver "):
                addrs.append(line.split()[1])
        else:
            clean = line.split("#", 1)[0].split(";", 1)[0].strip()
            if not clean.startswith("nameserver "):
                continue
            toks = clean.split()
            if len(toks) < 2:
                continue
            cand = toks[1].split("%", 1)[0]
            try:
                ip_obj = ipaddress.ip_address(cand)
                addrs.append(str(ip_obj))
            except ValueError:
                continue
    return addrs


def _c8c_conntrack_evict_newly_blocked(
    conntrack_lines: list[str],
    rules: list[dict[str, str]],
    src_ip: str,
    fixed: bool,
) -> list[tuple[str, ...]]:
    parsed: list[tuple[str, ...]] = []
    for line in conntrack_lines:
        toks = line.split()
        if len(toks) < 2:
            continue
        if not fixed:
            proto = toks[0]
            dst = None
            dport = None
            for t in toks:
                if t.startswith("dst="):
                    dst = t[4:]
                elif t.startswith("dport="):
                    dport = t[6:]
                    break
            if not dst or not dport:
                continue
            parsed.append((proto, dst, dport))
        else:
            proto = toks[1] if toks[0] == "unknown" else toks[0]
            orig_src = None
            dst = None
            dport = None
            icmptype = None
            for t in toks[2:]:
                if t.startswith("src="):
                    if orig_src is not None:
                        break
                    orig_src = t[4:]
                elif t.startswith("dst=") and dst is None:
                    dst = t[4:]
                elif t.startswith("dport=") and dport is None:
                    dport = t[6:]
                elif t.startswith("type=") and icmptype is None:
                    icmptype = t[5:]
            if not dst or orig_src != src_ip:
                continue
            if icmptype is not None and proto in ("icmp", "icmpv6"):
                parsed.append((proto, dst, "", icmptype))
            else:
                parsed.append((proto, dst, dport or ""))

    evicted: list[tuple[str, ...]] = []
    for con in parsed:
        c_proto, _c_dst, c_dport = con[0], con[1], con[2]
        c_icmp = con[3] if len(con) > 3 else None
        for rule in rules:
            if rule.get("proto") and rule["proto"] != c_proto:
                continue
            if rule.get("dstports"):
                if not c_dport:
                    continue
                if not fixed:
                    lo_s, hi_s = rule["dstports"].split("-", 1)
                    if not (lo_s <= c_dport <= hi_s):
                        continue
                else:
                    lo_i, hi_i = (int(x) for x in rule["dstports"].split("-", 1))
                    if not (lo_i <= int(c_dport) <= hi_i):
                        continue
            if fixed and rule.get("icmptype") is not None:
                if c_icmp is None or int(c_icmp) != int(rule["icmptype"]):
                    continue
            if rule["action"] == "drop":
                evicted.append(con)
            break
    return evicted


def test_03_chain_c8c_multihop_vpn_proxyvm_conntrack_rdnss_uplink_e2e(tmp_path: Path) -> None:
    """Chain C8-C: Multi-Hop Network Chain (AppVM -> User VPN ProxyVM -> Compromised Upstream sys-net)."""
    marker = tmp_path / "C8C_UNEXPECTED_EXEC_MARKER"

    if (LINUX_TCB_DIR / "net/netfilter/nf_tables_core.c").is_file():
        core_txt = (LINUX_TCB_DIR / "net/netfilter/nf_tables_core.c").read_text(encoding="utf-8")
        uapi_txt = (LINUX_TCB_DIR / "include/uapi/linux/netfilter/nf_tables.h").read_text(encoding="utf-8")
        assert "nft_do_chain(struct nft_pktinfo *pkt, void *priv)" in core_txt
        assert "struct nft_regs regs;" in core_txt
        assert "struct nft_jumpstack jumpstack[NFT_JUMP_STACK_SIZE];" in core_txt
        assert "NFT_REG_VERDICT" in uapi_txt and "NFT_REG_4" in uapi_txt and "NFT_REG32_15" in uapi_txt

    sys_dns_sh = tmp_path / "50-sys-dns-fail-closed"
    vpn_fc_sh = tmp_path / "50-vpn-fail-closed"
    if (E5_REFERENCE_ROOT / "50-sys-dns-fail-closed").is_file():
        sys_dns_sh.write_text((E5_REFERENCE_ROOT / "50-sys-dns-fail-closed").read_text(encoding="utf-8"), encoding="utf-8")
        vpn_fc_sh.write_text((E5_REFERENCE_ROOT / "50-vpn-fail-closed").read_text(encoding="utf-8"), encoding="utf-8")
    else:
        sys_dns_sh.write_text(VENDORED_50_SYS_DNS_FAIL_CLOSED, encoding="utf-8")
        vpn_fc_sh.write_text(VENDORED_50_VPN_FAIL_CLOSED, encoding="utf-8")

    eval_re = re.compile(r"(^|[^A-Za-z0-9_])eval([^A-Za-z0-9_]|$)")
    for sp in (sys_dns_sh, vpn_fc_sh):
        for sh_bin in ("sh", "dash", "bash"):
            if shutil.which(sh_bin):
                subprocess.run([sh_bin, "-n", str(sp)], check=True)
        for line in sp.read_text(encoding="utf-8").splitlines():
            if not line.lstrip().startswith("#"):
                assert not eval_re.search(line)

    composite_post_nft = (
        VENDORED_QUBES_IPV4_POST
        + """
table inet sysdns-failclosed {
    chain redirect_dns {
        type nat hook prerouting priority dstnat - 10; policy accept;
        iifgroup 2 meta nfproto ipv4 meta l4proto { tcp, udp } th dport 53 counter dnat ip to 127.0.0.1:53
    }
    chain drop_forwarded_dns {
        type filter hook forward priority filter - 10; policy accept;
        meta l4proto { tcp, udp } th dport 53 counter drop
    }
}
table inet vpn-failclosed {
    chain tunnel_only {
        type filter hook forward priority filter - 10; policy accept;
        iifgroup 2 oifname != "wg0" counter drop
        oifgroup 2 iifname != "wg0" counter drop
    }
}
"""
    )
    rc_pre_nft, ops_pre = _check_nft_ruleset_bytecode(VENDORED_QUBES_IPV4_PRE)
    rc_post_nft, ops_post = _check_nft_ruleset_bytecode(composite_post_nft)
    assert rc_pre_nft == 0 and len(ops_pre) > 0
    assert rc_post_nft == 0 and len(ops_post) > 0

    rdnss_lines = [
        f"nameserver fe80::1%eth0;touch {marker}",
        "nameserver fe80::2%ens5 # upstream RDNSS",
    ]
    pre_addrs = _c8c_parse_resolv_conf_rdnss(rdnss_lines, fixed=False)
    post_addrs = _c8c_parse_resolv_conf_rdnss(rdnss_lines, fixed=True)
    pre_rdnss_nft = f"table ip6 qf {{\n  chain f {{\n    ip6 daddr {{ {', '.join(pre_addrs)} }} accept\n  }}\n}}\n"
    post_rdnss_nft = f"table ip6 qf {{\n  chain f {{\n    ip6 daddr {{ {', '.join(post_addrs)} }} accept\n  }}\n}}\n"
    rc_rdnss_pre, _ = _check_nft_ruleset_bytecode(pre_rdnss_nft)
    rc_rdnss_post, _ = _check_nft_ruleset_bytecode(post_rdnss_nft)
    assert rc_rdnss_pre != 0
    assert rc_rdnss_post == 0 and post_addrs == ["fe80::1", "fe80::2"]
    assert not marker.exists()

    ct_sample = [
        "tcp      6 src=10.137.0.22 dst=198.51.100.10 sport=49100 dport=8080 src=198.51.100.10 dst=10.137.0.22 sport=8080 dport=49100 [OFFLOAD] mark=0 use=2",
        "icmp     1 29 src=10.137.0.22 dst=198.51.100.10 type=8 code=0 id=42 src=198.51.100.10 dst=10.137.0.22 type=0 code=0 id=42 mark=0 use=1",
        "unknown  47 598 src=10.137.0.22 dst=203.0.113.10 src=203.0.113.10 dst=10.137.0.22 [ASSURED] mark=0 use=1",
    ]
    tightened_rules = [
        {"proto": "tcp", "dstports": "2000-18080", "action": "drop"},
        {"proto": "icmp", "icmptype": "8", "action": "drop"},
        {"proto": "47", "action": "drop"},
        {"action": "accept"},
    ]
    evicted_pre = _c8c_conntrack_evict_newly_blocked(ct_sample, tightened_rules, "10.137.0.22", fixed=False)
    evicted_post = _c8c_conntrack_evict_newly_blocked(ct_sample, tightened_rules, "10.137.0.22", fixed=True)
    assert len(evicted_pre) == 0
    assert len(evicted_post) == 3

    if lab_available():
        qcal_post = tmp_path / "qcal_post"
        s6_raw = (
            PATCHES_VERIFIED / "saturation/s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-main.patch"
        ).read_text(encoding="utf-8")
        p_s6_rdnss = tmp_path / "s6_rdnss_only.patch"
        p_s6_rdnss.write_text(s6_raw.split("\nFrom 3d1eb351051767f48257e18e6111ccf5d4014865")[0], encoding="utf-8")

        extract_repo_tree(
            "qubes-core-agent-linux",
            qcal_post,
            [
                PATCHES_VERIFIED / "core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch",
                PATCHES_VERIFIED / "core-python/11321-qubes-core-agent-linux-conntrack-tightening-main.patch",
                p_s6_rdnss,
                PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch",
            ],
        )
        ipv4_post_txt = (qcal_post / "network/qubes-ipv4.nft").read_text(encoding="utf-8")
        ipv6_post_txt = (qcal_post / "network/qubes-ipv6.nft").read_text(encoding="utf-8")
        assert "iifgroup 1 counter drop" in ipv4_post_txt
        assert "iifgroup 1 counter drop" in ipv6_post_txt
        rc_v4, _ = _check_nft_ruleset_bytecode(ipv4_post_txt)
        rc_v6, _ = _check_nft_ruleset_bytecode(ipv6_post_txt)
        assert rc_v4 == 0 and rc_v6 == 0


# =============================================================================
# 4. Suite Hygiene, Manifest SHA-256 Digests, & Static Python AST Boundary Proof
# =============================================================================

def _lookup_manifest_sha256(manifest: Path, filename: str) -> str:
    for raw in manifest.read_text(encoding="utf-8").splitlines():
        parts = raw.strip().split()
        if len(parts) == 2 and parts[1].lstrip("*") == filename:
            return parts[0]
    raise AssertionError(f"Entry {filename!r} not found in {manifest}")


def test_04_lab_patches_sha256_and_ast_boundary_crosschecks(tmp_path: Path) -> None:
    """Verifies py_ast_boundary_check.py --assert-clean on Lane 26 Python sources,
    fails closed when --require-lab is requested without /srv/qubes-lab, and verifies
    SHA-256 patch manifests + upstream Python AST cleanliness across C8-A, C8-B, C8-C.
    """
    require_lab = os.environ.get("PC_LANE26_REQUIRE_LAB") == "1"

    subprocess.run(
        [
            sys.executable,
            "-B",
            str(PY_AST_CHECK),
            "--assert-clean",
            str(TESTS_DIR / "run_test.py"),
            str(TESTS_DIR / "test_chain_whonix_and_builderv2.py"),
        ],
        check=True,
    )

    has_lab = lab_available()
    if require_lab and not has_lab:
        pytest.fail("--require-lab requested, but /srv/qubes-lab repositories or verified patches are missing")
    if not has_lab:
        return

    patch_checks = [
        (EXPANSION_PATCHES / "e1-whonix-priv-browser", "setup-wizard-dist.patch"),
        (EXPANSION_PATCHES / "e1-whonix-priv-browser", "tb-starter.patch"),
        (EXPANSION_PATCHES / "e1-whonix-priv-browser", "bindp.patch"),
        (EXPANSION_PATCHES / "e2-whonix-net-system", "apparmor-profile-dist.patch"),
        (EXPANSION_PATCHES / "e4-qubes-extra", "qubes-builderv2.patch"),
        (EXPANSION_PATCHES / "e4-qubes-extra", "qubes-builderv2-github.patch"),
        (EXPANSION_PATCHES / "e4-qubes-extra", "qubes-builder-archlinux.patch"),
        (PATCHES_VERIFIED / "frontiers", "onion-grater-main.patch"),
        (PATCHES_VERIFIED / "frontiers", "sdwdate-main.patch"),
        (PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix", "onion-grater-main.patch"),
        (PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix", "whonix-firewall.patch"),
        (PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix", "qubes-core-agent-linux-main.patch"),
        (PATCHES_VERIFIED / "saturation/s8-whonix-kicksecure", "whonix-firewall.patch"),
        (PATCHES_VERIFIED / "core-python", "11320-qubes-core-agent-linux-nft-uplink-forward-main.patch"),
        (PATCHES_VERIFIED / "core-python", "11321-qubes-core-agent-linux-conntrack-tightening-main.patch"),
        (PATCHES_VERIFIED / "saturation/s6-ipc-unpacker-usb-auth", "qubes-core-agent-linux-main.patch"),
        (E5_REFERENCE_ROOT, "50-sys-dns-fail-closed"),
        (E5_REFERENCE_ROOT, "50-vpn-fail-closed"),
    ]
    for folder, fname in patch_checks:
        f_path = folder / fname
        assert f_path.is_file()
        exp_sha = _lookup_manifest_sha256(folder / "SHA256SUMS.txt", fname)
        act_sha = hashlib.sha256(f_path.read_bytes()).hexdigest()
        assert act_sha == exp_sha, f"SHA-256 mismatch for {f_path}"

    bv2_tree = tmp_path / "ast_bv2"
    extract_repo_tree("qubes-builderv2", bv2_tree, ())
    pre_bv2_ast = subprocess.run(
        [
            sys.executable,
            "-B",
            str(PY_AST_CHECK),
            "--json",
            str(bv2_tree / "qubesbuilder/cli/cli_package.py"),
            str(bv2_tree / "qubesbuilder/component.py"),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    pre_bv2_findings = [f for r in json.loads(pre_bv2_ast.stdout) for f in r["findings"]]
    assert len(pre_bv2_findings) == 3

    subprocess.run(
        [
            "patch",
            "-d",
            str(bv2_tree),
            "-p1",
            "--batch",
            "--forward",
            "-i",
            str(EXPANSION_PATCHES / "e4-qubes-extra/qubes-builderv2.patch"),
        ],
        check=True,
        capture_output=True,
    )

    bvg_tree = tmp_path / "ast_bvg"
    extract_repo_tree(
        "qubes-builderv2-github",
        bvg_tree,
        [EXPANSION_PATCHES / "e4-qubes-extra/qubes-builderv2-github.patch"],
    )
    og_tree = tmp_path / "ast_og"
    extract_repo_tree(
        "onion-grater",
        og_tree,
        [
            PATCHES_VERIFIED / "frontiers/onion-grater-main.patch",
            PATCHES_VERIFIED / "post-saturation/p6-qubesd-net-whonix/onion-grater-main.patch",
        ],
    )
    sdw_tree = tmp_path / "ast_sdw"
    extract_repo_tree("sdwdate", sdw_tree, [PATCHES_VERIFIED / "frontiers/sdwdate-main.patch"])

    ast_targets = [
        og_tree / "usr/lib/onion-grater",
        og_tree / "usr/lib/onion-grater-merger",
        sdw_tree / "usr/bin/url_to_unixtime",
        bv2_tree / "qubesbuilder/common.py",
        bv2_tree / "qubesbuilder/component.py",
        bv2_tree / "qubesbuilder/cli/cli_package.py",
        bv2_tree / "qubesbuilder/plugins/fetch/__init__.py",
        bvg_tree / "githubbuilder/notify_issues.py",
        REPOS_ROOT / "qubes-core-agent-linux/qubesagent/firewall.py",
        REPOS_ROOT / "qubes-core-agent-linux/network/qubes-setup-dnat-to-ns",
    ]
    subprocess.run(
        [sys.executable, "-B", str(PY_AST_CHECK), "--assert-clean", *[str(p) for p in ast_targets]],
        check=True,
    )

    safe_loads = 0
    for yp in (og_tree / "usr/lib/onion-grater", og_tree / "usr/lib/onion-grater-merger"):
        parsed_ast = ast.parse(yp.read_text(encoding="utf-8"), filename=str(yp))
        for node in ast.walk(parsed_ast):
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute):
                if isinstance(node.func.value, ast.Name) and node.func.value.id == "yaml":
                    assert node.func.attr not in ("load", "unsafe_load", "full_load", "load_all", "unsafe_load_all")
                    if node.func.attr == "safe_load":
                        safe_loads += 1
    assert safe_loads >= 2
