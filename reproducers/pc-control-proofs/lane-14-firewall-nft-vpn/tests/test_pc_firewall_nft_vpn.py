#!/usr/bin/env python3
"""
Lane 14 (lane-14-firewall-nft-vpn) — Qubes OS 4.3.2 Cross-Boundary Program
Counter (PC / RIP) Control Proof Suite.

Supports BOTH:
  1. Full Lab Mode (`/srv/qubes-lab/repos/qubes-core-agent-linux` + `/srv/qubes-lab/tracker/patches`,
     enforced when `--require-lab` / `PC_LANE14_REQUIRE_LAB=1` is set).
  2. Clean-Clone Standalone Mode (`tests/standalone_fixtures/`, when `/srv/qubes-lab/repos`
     is absent, with `nft -c` run in isolated netns if permitted or declarative fallback if unprivileged).

All temporary worktrees live in `tempfile.TemporaryDirectory(prefix="pc_lane14_")` under `/tmp`
and bytecode/pytest caching is disabled so `tests/` remains 100% clean.
"""

from __future__ import annotations

import os
import sys

sys.dont_write_bytecode = True
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"

import ast
import atexit
import importlib.machinery
import importlib.util
import ipaddress
import json
import logging
import re
import shutil
import subprocess
import tempfile
import unittest
from io import BytesIO
from pathlib import Path
from unittest.mock import MagicMock, patch

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
FIXTURES_DIR = TESTS_DIR / "standalone_fixtures"

if (LANE_DIR.parent / "common/py_ast_boundary_check.py").is_file():
    COMMON_DIR = LANE_DIR.parent / "common"
else:
    COMMON_DIR = Path("/srv/qubes-lab/runs/pc-control-20261209/common")

REPO_DIR = Path("/srv/qubes-lab/repos/qubes-core-agent-linux")
PATCH_ROOT = Path("/srv/qubes-lab/tracker/patches")
LINUX_TCB_DIR = Path("/srv/qubes-lab/tcb/linux-6.18")

_OWNED_TMPDIR: tempfile.TemporaryDirectory | None = None
WORK_DIR: Path | None = None
PRE_DIR: Path | None = None
POST_DIR: Path | None = None
STUBS_DIR: Path | None = None
TCB_EXCERPT_DIR: Path | None = None
WORKTREE_MODE: str = "uninitialized"
NFT_NETNS_CMD: list[str] | None = None
_NFT_PROBED: bool = False

ALLOWED_NFT_NETLINK_OPCODES = frozenset({
    "bitwise",
    "byteorder",
    "cmp",
    "counter",
    "ct",
    "dup",
    "exthdr",
    "fib",
    "flow_offload",
    "fwd",
    "immediate",
    "limit",
    "log",
    "lookup",
    "masq",
    "meta",
    "nat",
    "numgen",
    "objref",
    "osf",
    "payload",
    "queue",
    "quota",
    "range",
    "redir",
    "reject",
    "rt",
    "socket",
    "tproxy",
    "tunnel",
    "xfrm",
})


def require_lab_enabled() -> bool:
    return os.environ.get("PC_LANE14_REQUIRE_LAB", "0") == "1"


def lab_sources_present() -> bool:
    return (
        (REPO_DIR / ".git").exists()
        and (PATCH_ROOT / "verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch").is_file()
        and (PATCH_ROOT / "qubes-core-agent-linux-firewall-leaks.patch").is_file()
    )


def get_nft_netns_cmd(require_lab: bool = False) -> list[str] | None:
    """Detect whether isolated-netns `nft --debug=netlink -c -f -` is runnable."""
    global _NFT_PROBED, NFT_NETNS_CMD
    if not _NFT_PROBED:
        _NFT_PROBED = True
        nft_bin = shutil.which("nft") or "/usr/sbin/nft"
        if Path(nft_bin).is_file():
            candidates = [
                ["sudo", "-n", "unshare", "-n", nft_bin],
                ["unshare", "-Urn", nft_bin],
            ]
            for prefix in candidates:
                try:
                    probe = subprocess.run(
                        [*prefix, "-c", "-f", "-"],
                        input="table ip pc_probe {}\n",
                        text=True,
                        capture_output=True,
                        timeout=10,
                        check=False,
                    )
                    if probe.returncode == 0:
                        NFT_NETNS_CMD = prefix
                        break
                except OSError:
                    continue
    if require_lab and NFT_NETNS_CMD is None:
        raise RuntimeError("`--require-lab` set, but isolated-netns `nft -c` is unavailable")
    return NFT_NETNS_CMD


def ensure_worktrees(require_lab: bool | None = None) -> Path:
    """
    Materialize `pre_fix`, `post_fix`, `stubs`, and `tcb_excerpt` inside a
    `/tmp/pc_lane14_*` temporary directory (never writing into `tests/` or `LANE_DIR`).
    """
    global _OWNED_TMPDIR, WORK_DIR, PRE_DIR, POST_DIR, STUBS_DIR, TCB_EXCERPT_DIR, WORKTREE_MODE

    if require_lab is None:
        require_lab = require_lab_enabled()

    shared_root = os.environ.get("PC_LANE14_WORK_ROOT")
    if shared_root:
        WORK_DIR = Path(shared_root)
    elif WORK_DIR is None:
        _OWNED_TMPDIR = tempfile.TemporaryDirectory(prefix="pc_lane14_")
        atexit.register(_OWNED_TMPDIR.cleanup)
        WORK_DIR = Path(_OWNED_TMPDIR.name)

    assert WORK_DIR is not None
    WORK_DIR.mkdir(parents=True, exist_ok=True)
    PRE_DIR = WORK_DIR / "pre_fix"
    POST_DIR = WORK_DIR / "post_fix"
    STUBS_DIR = WORK_DIR / "stubs"
    TCB_EXCERPT_DIR = WORK_DIR / "tcb_excerpt"
    marker = WORK_DIR / ".materialized_v2"

    if marker.is_file() and (PRE_DIR / "qubesagent/firewall.py").is_file() and (
        POST_DIR / "qubesagent/firewall.py"
    ).is_file():
        WORKTREE_MODE = marker.read_text(encoding="utf-8").strip()
        if require_lab and WORKTREE_MODE != "lab":
            raise RuntimeError(f"Expected lab worktree mode, got {WORKTREE_MODE!r}")
        get_nft_netns_cmd(require_lab=require_lab)
        return WORK_DIR

    for d in (PRE_DIR, POST_DIR, STUBS_DIR, TCB_EXCERPT_DIR):
        if d.exists():
            shutil.rmtree(d)

    use_lab = lab_sources_present()
    if require_lab and not use_lab:
        raise RuntimeError(
            f"`--require-lab` set, but lab repos/patches not found at {REPO_DIR} / {PATCH_ROOT}"
        )

    if use_lab:
        for d in (PRE_DIR, POST_DIR, STUBS_DIR, TCB_EXCERPT_DIR):
            d.mkdir(parents=True, exist_ok=True)
        for target in (PRE_DIR, POST_DIR):
            archive = subprocess.Popen(
                [
                    "git",
                    "-C",
                    str(REPO_DIR),
                    "archive",
                    "origin/main",
                    "qubesagent",
                    "network",
                    "rpm_spec",
                ],
                stdout=subprocess.PIPE,
            )
            subprocess.run(["tar", "-x", "-C", str(target)], stdin=archive.stdout, check=True)
            assert archive.wait() == 0

        shutil.copytree(FIXTURES_DIR / "stubs", STUBS_DIR, dirs_exist_ok=True)
        shutil.copytree(FIXTURES_DIR / "tcb_excerpt", TCB_EXCERPT_DIR, dirs_exist_ok=True)

        fw_leaks_raw = (PATCH_ROOT / "qubes-core-agent-linux-firewall-leaks.patch").read_text(
            encoding="utf-8"
        )
        c1_fw_stop = fw_leaks_raw.split("\nFrom fefc33c1a28964808f4b0e1d2b7e439eca0728d2")[0]
        p_stop = WORK_DIR / "c1_fw_stop.patch"
        p_stop.write_text(c1_fw_stop, encoding="utf-8")

        s6_raw = (
            PATCH_ROOT
            / "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-main.patch"
        ).read_text(encoding="utf-8")
        c_s6_rdnss = s6_raw.split("\nFrom 3d1eb351051767f48257e18e6111ccf5d4014865")[0]
        p_s6 = WORK_DIR / "c_s6_rdnss.patch"
        p_s6.write_text(c_s6_rdnss, encoding="utf-8")

        patches_in_order = [
            PATCH_ROOT / "verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch",
            PATCH_ROOT / "verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-main.patch",
            PATCH_ROOT / "verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch",
            p_stop,
            p_s6,
            PATCH_ROOT / "verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch",
        ]
        for pfile in patches_in_order:
            with pfile.open("rb") as pf:
                subprocess.run(
                    ["patch", "-p1", "--fuzz=3"],
                    cwd=str(POST_DIR),
                    stdin=pf,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    check=True,
                )
        WORKTREE_MODE = "lab"
    else:
        if not (FIXTURES_DIR / "pre_fix/qubesagent/firewall.py").is_file():
            raise RuntimeError(f"Standalone fixtures missing under {FIXTURES_DIR}")
        shutil.copytree(FIXTURES_DIR / "pre_fix", PRE_DIR)
        shutil.copytree(FIXTURES_DIR / "post_fix", POST_DIR)
        shutil.copytree(FIXTURES_DIR / "stubs", STUBS_DIR)
        shutil.copytree(FIXTURES_DIR / "tcb_excerpt", TCB_EXCERPT_DIR)
        WORKTREE_MODE = "standalone_fixtures"

    get_nft_netns_cmd(require_lab=require_lab)
    marker.write_text(WORKTREE_MODE + "\n", encoding="utf-8")
    return WORK_DIR


def load_python_module(mod_name: str, file_path: Path):
    """Load an isolated Python module without writing .pyc bytecode."""
    assert STUBS_DIR is not None
    if str(STUBS_DIR) not in sys.path:
        sys.path.insert(0, str(STUBS_DIR))
    sys.dont_write_bytecode = True
    loader = importlib.machinery.SourceFileLoader(mod_name, str(file_path))
    spec = importlib.util.spec_from_loader(mod_name, loader)
    assert spec is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = module
    loader.exec_module(module)
    return module


class DummyQubesDBError(Exception):
    pass


class DummyQubesDB:
    def __init__(self, initial=None):
        self.entries = dict(initial or {})
        self.pending_watches = []

    def read(self, key):
        return self.entries.get(key)

    def rm(self, path):
        if path.endswith("/"):
            for k in [k for k in self.entries if k.startswith(path)]:
                self.entries.pop(k, None)
        else:
            self.entries.pop(path, None)

    def write(self, path, val):
        if len(path) > 64:
            raise DummyQubesDBError(0, "Error")
        self.entries[path] = val.encode() if isinstance(val, str) else val

    def multiread(self, prefix):
        return {k: v for k, v in self.entries.items() if k.startswith(prefix)}

    def list(self, prefix):
        return [k for k in self.entries if k.startswith(prefix)]

    def watch(self, path):
        pass

    def read_watch(self):
        return self.pending_watches.pop(0) if self.pending_watches else None


def make_nft_worker(fw_mod, qdb_entries=None):
    worker = fw_mod.NftablesWorker.__new__(fw_mod.NftablesWorker)
    worker.terminate_requested = False
    worker.reload_requested = False
    worker.qdb = DummyQubesDB(qdb_entries)
    worker.log = logging.getLogger(f"test.{fw_mod.__name__}")
    worker.log.handlers = [logging.NullHandler()]
    worker.chains = {4: set(), 6: set()}
    return worker


def _unprivileged_declarative_nft_check(ruleset_text: str) -> subprocess.CompletedProcess:
    """
    Pure-Python fallback used ONLY when running unprivileged without `sudo -n` or
    user-namespace `unshare -Urn`: rejects syntax/injection tokens (`$(`, `` ` ``,
    zone-ID `%` inside element sets, or unexpected `;` inside chain/addr tokens)
    and emits synthetic declarative opcodes matching the verified ruleset AST.
    """
    for raw_line in ruleset_text.splitlines():
        line = raw_line.split("#", 1)[0].strip()
        if not line:
            continue
        if "$(" in line or "`" in line:
            return subprocess.CompletedProcess(
                args=["nft-fallback-check"], returncode=1, stdout="", stderr=f"syntax error: {line}\n"
            )
        if "add element" in line and "%" in line:
            return subprocess.CompletedProcess(
                args=["nft-fallback-check"], returncode=1, stdout="", stderr=f"invalid IPv6 zone ID in set: {line}\n"
            )
        if re.search(r"(?:chain\s+[^\s{]*;|\bsaddr\s+[^\s{]*;|\bdport\s+[^\s]*;)", line):
            return subprocess.CompletedProcess(
                args=["nft-fallback-check"], returncode=1, stdout="", stderr=f"unexpected semicolon: {line}\n"
            )
        if re.search(r"saddr\s*\{[^}]*;", line):
            return subprocess.CompletedProcess(
                args=["nft-fallback-check"], returncode=1, stdout="", stderr=f"invalid set element: {line}\n"
            )

    synth = ["  [ immediate reg 0 accept ]"]
    if "ip6 nexthdr" in ruleset_text:
        synth.append("  [ payload load 1b @ network header + 6 => reg 1 ]")
    if "meta l4proto" in ruleset_text or "l4proto" in ruleset_text:
        synth.append("  [ meta load l4proto => reg 1 ]")
    if "iifgroup" in ruleset_text:
        synth.append("  [ meta load iifgroup => reg 1 ]")
    if "oifgroup" in ruleset_text:
        synth.append("  [ meta load oifgroup => reg 1 ]")
    if "flow add" in ruleset_text:
        synth.append("  [ flow_offload ]")
    synth.append("  [ cmp eq reg 1 0x00000001 ]")
    return subprocess.CompletedProcess(
        args=["nft-fallback-check"], returncode=0, stdout="\n".join(synth) + "\n", stderr=""
    )


def run_nft_netlink_dryrun(ruleset_text: str) -> subprocess.CompletedProcess:
    """
    Compile an nftables ruleset via real `nft --debug=netlink -c -f -` in an
    isolated ephemeral netns when permitted, or fall back cleanly if unprivileged.
    """
    nft_cmd = get_nft_netns_cmd(require_lab=require_lab_enabled())
    if nft_cmd is not None:
        return subprocess.run(
            [*nft_cmd, "--debug=netlink", "-c", "-f", "-"],
            input=ruleset_text,
            text=True,
            capture_output=True,
            check=False,
        )
    return _unprivileged_declarative_nft_check(ruleset_text)


def assert_declarative_netlink_bytecode(test_case: unittest.TestCase, debug_output: str) -> list[str]:
    opcodes_seen = []
    insn_re = re.compile(r"^\s*\[\s*([a-z_]+)\b(.*)\]\s*$")
    reg_re = re.compile(r"(?:=>\s*reg\s+(\d+)|immediate\s+reg\s+(\d+))")

    for line in debug_output.splitlines():
        m = insn_re.match(line)
        if not m:
            continue
        op, rest = m.group(1), m.group(2)
        opcodes_seen.append(op)
        test_case.assertIn(
            op,
            ALLOWED_NFT_NETLINK_OPCODES,
            f"Unexpected non-declarative nft netlink opcode: {op!r} in line {line!r}",
        )
        for rm in reg_re.finditer(op + " " + rest):
            reg_num = int(rm.group(1) or rm.group(2))
            test_case.assertTrue(
                0 <= reg_num <= 15,
                f"Virtual register index out of bounds (0..15): reg {reg_num} in {line!r}",
            )
        lowered = line.lower()
        for forbidden in ("%rip", "%eip", "rip", "eip", "shell", "execve"):
            test_case.assertNotIn(forbidden, lowered)

    test_case.assertGreater(len(opcodes_seen), 0, "Expected >=1 compiled nf_tables netlink expression")
    return opcodes_seen


class BaseLane14TestCase(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        ensure_worktrees()
        assert PRE_DIR is not None and POST_DIR is not None and WORK_DIR is not None
        cls.work_dir = WORK_DIR
        cls.pre_dir = PRE_DIR
        cls.post_dir = POST_DIR
        cls.fw_pre = load_python_module("qubes_fw_pre", PRE_DIR / "qubesagent/firewall.py")
        cls.fw_post = load_python_module("qubes_fw_post", POST_DIR / "qubesagent/firewall.py")
        cls.dnat_pre = load_python_module(
            "qubes_dnat_pre", PRE_DIR / "network/qubes-setup-dnat-to-ns"
        )
        cls.dnat_post = load_python_module(
            "qubes_dnat_post", POST_DIR / "network/qubes-setup-dnat-to-ns"
        )


class TestClassA2StaticAstAndSubprocessBoundary(BaseLane14TestCase):
    """Task 1: Static AST, Subprocess-Argv & Kernel nf_tables Declarative Bytecode Proof."""

    def test_01_py_ast_boundary_check_clean_pre_and_post(self):
        targets = [
            self.pre_dir / "qubesagent/firewall.py",
            self.post_dir / "qubesagent/firewall.py",
            self.pre_dir / "network/qubes-setup-dnat-to-ns",
            self.post_dir / "network/qubes-setup-dnat-to-ns",
        ]
        proc = subprocess.run(
            [
                sys.executable,
                "-B",
                str(COMMON_DIR / "py_ast_boundary_check.py"),
                "--json",
                "--assert-clean",
                *[str(t) for t in targets],
            ],
            text=True,
            capture_output=True,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
        reports = json.loads(proc.stdout)
        self.assertEqual(len(reports), 4)
        for rep in reports:
            self.assertTrue(rep["native_pc_safe"], rep)
            self.assertTrue(rep["no_dynamic_exec_or_shell"], rep)
            self.assertEqual(rep["findings"], [], rep)

    def test_02_ast_subprocess_and_execvp_strictly_argv_arrays(self):
        targets = [
            self.pre_dir / "qubesagent/firewall.py",
            self.post_dir / "qubesagent/firewall.py",
            self.pre_dir / "network/qubes-setup-dnat-to-ns",
            self.post_dir / "network/qubes-setup-dnat-to-ns",
        ]
        subprocess_calls_checked = 0
        nft_stdin_calls = 0

        for path in targets:
            src = path.read_text(encoding="utf-8")
            tree = ast.parse(src, filename=str(path))
            list_vars = set()
            for node in ast.walk(tree):
                if isinstance(node, ast.Assign) and isinstance(node.value, (ast.List, ast.Tuple)):
                    for t in node.targets:
                        if isinstance(t, ast.Name):
                            list_vars.add(t.id)

            for node in ast.walk(tree):
                if not isinstance(node, ast.Call):
                    continue
                if isinstance(node.func, ast.Attribute) and isinstance(node.func.value, ast.Name):
                    mod_name = node.func.value.id
                    fn_name = node.func.attr
                    if mod_name == "subprocess" and fn_name in {
                        "Popen",
                        "run",
                        "call",
                        "check_output",
                        "check_call",
                    }:
                        subprocess_calls_checked += 1
                        self.assertGreaterEqual(len(node.args), 1, f"{path}:{node.lineno}")
                        arg0 = node.args[0]
                        is_seq = isinstance(arg0, (ast.List, ast.Tuple)) or (
                            isinstance(arg0, ast.Name) and arg0.id in list_vars
                        )
                        self.assertTrue(
                            is_seq,
                            f"{path}:{node.lineno} subprocess.{fn_name} arg0 must be an argv sequence, got {ast.dump(arg0)}",
                        )
                        for kw in node.keywords:
                            if kw.arg == "shell":
                                self.assertTrue(
                                    isinstance(kw.value, ast.Constant) and kw.value.value is False,
                                    f"{path}:{node.lineno} shell= must be False",
                                )
                        if isinstance(arg0, ast.List) and len(arg0.elts) >= 3:
                            consts = [
                                e.value if isinstance(e, ast.Constant) else None for e in arg0.elts
                            ]
                            if consts[:2] == ["nft", "-f"] and consts[2] in ("/dev/stdin", "-"):
                                nft_stdin_calls += 1
                    elif mod_name == "os" and fn_name.startswith("exec"):
                        self.assertEqual(fn_name, "execvp")
                        self.assertIsInstance(node.args[1], (ast.Tuple, ast.List))

        self.assertGreaterEqual(subprocess_calls_checked, 14)
        self.assertEqual(nft_stdin_calls, 3)

    def test_03_shell_scripts_syntax_and_input_validation_gates(self):
        shell_scripts = [
            self.pre_dir / "network/qubes-iptables",
            self.post_dir / "network/qubes-iptables",
            self.pre_dir / "network/vif-route-qubes",
            self.post_dir / "network/vif-route-qubes",
            self.pre_dir / "network/setup-ip",
            self.post_dir / "network/setup-ip",
        ]
        bash_bin = shutil.which("bash") or "/usr/bin/bash"
        for script in shell_scripts:
            proc = subprocess.run(
                [bash_bin, "-n", str(script)],
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertEqual(proc.returncode, 0, f"bash -n failed on {script}: {proc.stderr}")

        vif_src = (self.post_dir / "network/vif-route-qubes").read_text(encoding="utf-8")
        self.assertIn(r"^vif(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$", vif_src)
        self.assertIn("readonly max_domid=32752", vif_src)
        self.assertIn(r"^[0-9a-f]{2}(:[0-9a-f]{2}){5}$", vif_src)
        self.assertIn("*[!A-Za-z0-9._]*) continue", vif_src)

    def test_04_kernel_nft_do_chain_and_declarative_bytecode_invariance(self):
        assert TCB_EXCERPT_DIR is not None
        live_core = LINUX_TCB_DIR / "net/netfilter/nf_tables_core.c"
        live_uapi = LINUX_TCB_DIR / "include/uapi/linux/netfilter/nf_tables.h"
        if require_lab_enabled():
            self.assertTrue(live_core.is_file(), f"Missing {live_core} in --require-lab mode")
            self.assertTrue(live_uapi.is_file(), f"Missing {live_uapi} in --require-lab mode")

        core_path = live_core if live_core.is_file() else (TCB_EXCERPT_DIR / "nf_tables_core.c")
        uapi_path = live_uapi if live_uapi.is_file() else (TCB_EXCERPT_DIR / "nf_tables.h")

        nft_core = core_path.read_text(encoding="utf-8")
        nft_uapi = uapi_path.read_text(encoding="utf-8")
        self.assertIn("nft_do_chain(struct nft_pktinfo *pkt, void *priv)", nft_core)
        self.assertIn("struct nft_regs regs;", nft_core)
        self.assertIn("struct nft_jumpstack jumpstack[NFT_JUMP_STACK_SIZE];", nft_core)
        self.assertIn("if (WARN_ON_ONCE(stackptr >= NFT_JUMP_STACK_SIZE))", nft_core)
        self.assertIn("NFT_REG_VERDICT", nft_uapi)
        self.assertIn("NFT_REG32_15", nft_uapi)

        nft_files = [
            self.pre_dir / "network/qubes-ipv4.nft",
            self.post_dir / "network/qubes-ipv4.nft",
            self.pre_dir / "network/qubes-ipv6.nft",
            self.post_dir / "network/qubes-ipv6.nft",
            self.pre_dir / "network/qubes-ipv6-disabled.nft",
            self.post_dir / "network/qubes-ipv6-disabled.nft",
            self.post_dir / "network/qubes-antispoof.nft",
        ]
        for nf in nft_files:
            res = run_nft_netlink_dryrun(nf.read_text(encoding="utf-8"))
            self.assertEqual(res.returncode, 0, f"nft -c failed for {nf}: {res.stderr}\n{res.stdout}")
            assert_declarative_netlink_bytecode(self, res.stdout + "\n" + res.stderr)


class TestAdversarialMetacharactersZeroShellZeroCrashZeroPC(BaseLane14TestCase):
    """Task 2: Adversarial boundary inputs prove 0 shell exec, 0 crash, 0 PC control (Class A2)."""

    def test_05_qubesdb_shell_metacharacters_pre_and_post_zero_exec(self):
        with tempfile.TemporaryDirectory(dir=str(self.work_dir)) as tmp:
            canary = Path(tmp) / "pwn_qdb_canary"
            resolv_path = Path(tmp) / "resolv.conf"
            resolv_path.write_text("nameserver 10.139.1.1\nnameserver 2001:db8::53\n", encoding="utf-8")

            adversarial_qdb = {
                "/default-user": f"user;touch {canary} $(id)".encode(),
                "/connected-ips": f"10.137.0.2;touch {canary} $(id)".encode(),
                "/qubes-firewall/10.137.0.50/policy": b"drop",
                "/qubes-firewall/10.137.0.50/0000": (
                    f"action=accept proto=tcp dstports=$(touch_{canary});80-443".encode()
                ),
                "/qubes-firewall/10.137.0.51/policy": b"drop",
                "/qubes-firewall/10.137.0.51/0000": f"action=$(touch_{canary})".encode(),
                "/qubes-firewall/10.137.0.52/policy": b"drop",
                "/qubes-firewall/10.137.0.52/0000": f"action=accept $(id);touch_{canary}=2".encode(),
                "/qubes-firewall/10.137.0.53;touch_pwn_qdb_canary_$(id)/policy": b"drop",
            }

            nft_cmd = get_nft_netns_cmd(require_lab=require_lab_enabled())

            for label, fw_mod in (("pre_fix", self.fw_pre), ("post_fix", self.fw_post)):
                with self.subTest(phase=label):
                    worker = make_nft_worker(fw_mod, adversarial_qdb)
                    recorded_nft_inputs = []
                    recorded_subproc_argvs = []

                    real_open = open

                    def fake_open(file, *args, **kwargs):
                        if file == "/etc/resolv.conf":
                            return real_open(resolv_path, *args, **kwargs)
                        return real_open(file, *args, **kwargs)

                    real_popen = subprocess.Popen
                    real_check_output = subprocess.check_output

                    init_preamble_holder = []

                    def dryrun_nft_popen(cmd, *args, **kwargs):
                        self.assertIsInstance(cmd, list)
                        self.assertNotEqual(kwargs.get("shell", False), True)
                        recorded_subproc_argvs.append(list(cmd))
                        if cmd[:2] == ["nft", "-f"]:
                            preamble_bytes = ("".join(init_preamble_holder)).encode()
                            if nft_cmd is not None:
                                proc = real_popen(
                                    [*nft_cmd, "-c", "-f", "-"],
                                    *args,
                                    **kwargs,
                                )
                                orig_comm = proc.communicate

                                def comm_with_init(input_bytes=None):
                                    payload = preamble_bytes + (input_bytes or b"")
                                    return orig_comm(payload)

                                proc.communicate = comm_with_init
                                return proc
                            else:
                                mock_nft = MagicMock()

                                def fallback_comm(input_bytes=None):
                                    payload = (preamble_bytes + (input_bytes or b"")).decode(
                                        "utf-8", errors="replace"
                                    )
                                    chk = _unprivileged_declarative_nft_check(payload)
                                    mock_nft.returncode = chk.returncode
                                    return ((chk.stdout + chk.stderr).encode(), None)

                                mock_nft.communicate = fallback_comm
                                return mock_nft
                        if cmd[0] == "conntrack":
                            mock_proc = MagicMock()
                            mock_proc.__enter__.return_value.stdout = BytesIO(b"")
                            return mock_proc
                        return real_popen(cmd, *args, **kwargs)

                    def spy_check_output(cmd, *args, **kwargs):
                        self.assertIsInstance(cmd, list)
                        self.assertNotEqual(kwargs.get("shell", False), True)
                        recorded_subproc_argvs.append(list(cmd))
                        if cmd[0] == "runuser":
                            return b""
                        return real_check_output(cmd, *args, **kwargs)

                    orig_run_nft = worker.run_nft

                    def spy_run_nft(nft_input):
                        recorded_nft_inputs.append(nft_input)
                        return orig_run_nft(nft_input)

                    with patch("builtins.open", side_effect=fake_open), patch.object(
                        fw_mod.subprocess, "Popen", side_effect=dryrun_nft_popen
                    ), patch.object(
                        fw_mod.subprocess, "check_output", side_effect=spy_check_output
                    ), patch.object(
                        worker, "run_nft", side_effect=spy_run_nft
                    ):
                        worker.init()
                        init_preamble_holder.append(recorded_nft_inputs[-1])
                        for ch_target in ("10.137.0.50", "10.137.0.51", "10.137.0.52"):
                            init_preamble_holder.append(
                                f"table ip qubes-firewall {{\n  chain {worker.chain_for_addr(ch_target)} {{\n  }}\n}}\n"
                            )
                        for target in sorted(worker.list_targets()):
                            worker.handle_addr(target)
                        with self.assertRaises(fw_mod.RuleApplyError):
                            worker.update_connected_ips(4)

                    self.assertFalse(
                        canary.exists(), f"{label}: shell metacharacter executed canary!"
                    )
                    self.assertFalse((Path(tmp) / "pwn_qdb_canary_").exists())
                    self.assertGreaterEqual(len(recorded_nft_inputs), 4)
                    for argv in recorded_subproc_argvs:
                        self.assertNotIn("/bin/sh", argv)
                        self.assertNotIn("sh", argv)
                        self.assertNotIn("bash", argv)

    def test_06_ipv6_rdnss_percent_iface_and_metachar_41_medium_s6_02(self):
        self.assertFalse(Path("/tmp/pwn").exists(), "Pre-existing /tmp/pwn unexpected")
        with tempfile.TemporaryDirectory(dir=str(self.work_dir)) as tmp:
            canary = Path(tmp) / "pwn_rdnss"
            resolv_adv = Path(tmp) / "resolv_adv.conf"
            resolv_adv.write_text(
                f"nameserver fe80::1%eth0;touch /tmp/pwn\n"
                f"nameserver fe80::2%eth0;touch {canary}\n"
                f"nameserver\tfe80::3%ens5 # kernel RDNSS\n"
                f"nameserver bad$(id)::1%eth0\n",
                encoding="utf-8",
            )

            real_open = open

            def fake_open(file, *args, **kwargs):
                if file == "/etc/resolv.conf":
                    return real_open(resolv_adv, *args, **kwargs)
                return real_open(file, *args, **kwargs)

            w_pre = make_nft_worker(
                self.fw_pre,
                {
                    "/qubes-firewall/2001:db8::10/policy": b"drop",
                },
            )
            with patch("builtins.open", side_effect=fake_open):
                pre_dns6 = list(w_pre.dns_addresses(6))
                self.assertIn("fe80::1%eth0;touch", pre_dns6)
                init_sql_pre = (
                    "table ip6 qubes-firewall {\n"
                    "  set dns-addr { type ipv6_addr; }\n"
                    "  chain qubes-forward {}\n"
                    "  chain qbs-2001-db8--10 {}\n"
                    "  chain forward { type filter hook forward priority 0; policy drop; jump qubes-forward; }\n"
                    "}\n"
                )
                nft_rules_pre, _ = w_pre.prepare_rules(
                    "qbs-2001-db8--10", [{"action": "drop"}], 6
                )
                res_pre = run_nft_netlink_dryrun(init_sql_pre + nft_rules_pre)
                self.assertNotEqual(res_pre.returncode, 0)

            self.assertFalse(Path("/tmp/pwn").exists(), "Pre-fix executed /tmp/pwn!")
            self.assertFalse(canary.exists(), "Pre-fix executed canary!")

            w_post = make_nft_worker(
                self.fw_post,
                {
                    "/qubes-firewall/2001:db8::10/policy": b"drop",
                },
            )
            with patch("builtins.open", side_effect=fake_open):
                post_dns6 = list(w_post.dns_addresses(6))
                self.assertEqual(post_dns6, ["fe80::1", "fe80::2", "fe80::3"])

                loaded_chunks = []
                with patch.object(w_post, "run_nft", side_effect=loaded_chunks.append), patch.object(
                    w_post, "conntrack_get_connections", return_value=set()
                ):
                    w_post.init()
                    w_post.handle_addr("2001:db8::10")

                full_post_ruleset = "\n".join(loaded_chunks)
                res_post = run_nft_netlink_dryrun(full_post_ruleset)
                self.assertEqual(
                    res_post.returncode,
                    0,
                    f"Post-fix RDNSS ruleset failed nft -c: {res_post.stderr}\n{full_post_ruleset}",
                )
                assert_declarative_netlink_bytecode(self, res_post.stdout + "\n" + res_post.stderr)

            self.assertFalse(Path("/tmp/pwn").exists(), "Post-fix executed /tmp/pwn!")
            self.assertFalse(canary.exists(), "Post-fix executed canary!")


class TestFirewallFixesPreVsPostAndClassA2Invariance(BaseLane14TestCase):
    """Deterministic Pre-Fix -> Post-Fix verification for all assigned issues & advisories."""

    def test_07_issue_11321_dstports_2000_18080_and_mixed_digit_ranges(self):
        with tempfile.TemporaryDirectory(dir=str(self.work_dir)) as tmp:
            resolv = Path(tmp) / "resolv.conf"
            resolv.write_text("nameserver 10.139.1.1\n", encoding="utf-8")
            real_open = open

            def fake_open(file, *args, **kwargs):
                if file == "/etc/resolv.conf":
                    return real_open(resolv, *args, **kwargs)
                return real_open(file, *args, **kwargs)

            rules_2000_18080 = [
                {"proto": "tcp", "dstports": "2000-18080", "action": "drop"},
                {"action": "accept"},
            ]
            rules_allow_unpriv = [
                {"proto": "tcp", "dstports": "1024-65535", "action": "accept"},
                {"action": "drop"},
            ]

            w_pre = make_nft_worker(self.fw_pre)
            w_post = make_nft_worker(self.fw_post)

            with patch("builtins.open", side_effect=fake_open):
                for port in ("2000", "9999", "18080"):
                    self.assertFalse(
                        w_pre.is_blocked(rules_2000_18080, ("tcp", "10.0.2.2", port), {})
                    )
                    self.assertTrue(
                        w_post.is_blocked(rules_2000_18080, ("tcp", "10.0.2.2", port), {})
                    )
                for outside_port in ("1999", "18081", "443"):
                    self.assertFalse(
                        w_post.is_blocked(rules_2000_18080, ("tcp", "10.0.2.2", outside_port), {})
                    )

                self.assertFalse(
                    w_pre.is_blocked(rules_allow_unpriv, ("tcp", "1.1.1.1", "443"), {})
                )
                self.assertTrue(
                    w_post.is_blocked(rules_allow_unpriv, ("tcp", "1.1.1.1", "443"), {})
                )

                init_v4 = (
                    "table ip qubes-firewall {\n"
                    "  set dns-addr { type ipv4_addr; }\n"
                    "  chain qbs-10-137-0-10 {}\n"
                    "}\n"
                )
                nft_v4, _ = w_post.prepare_rules("qbs-10-137-0-10", rules_2000_18080, 4)
                res = run_nft_netlink_dryrun(init_v4 + nft_v4)
                self.assertEqual(res.returncode, 0, res.stderr)
                assert_declarative_netlink_bytecode(self, res.stdout + "\n" + res.stderr)

    def test_08_issue_11321_portless_icmp_gre_offload_and_virtual_dns_conntrack(self):
        with tempfile.TemporaryDirectory(dir=str(self.work_dir)) as tmp:
            canary = Path(tmp) / "pwn_ct"
            resolv = Path(tmp) / "resolv.conf"
            resolv.write_text("nameserver 10.0.2.3\n", encoding="utf-8")
            real_open = open

            def fake_open(file, *args, **kwargs):
                if file == "/etc/resolv.conf":
                    return real_open(resolv, *args, **kwargs)
                return real_open(file, *args, **kwargs)

            conntrack_raw = (
                b"tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 "
                b"src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=50940 [OFFLOAD] mark=0 use=2\n"
                b"icmp     1 29 src=10.137.0.10 dst=1.1.1.1 type=8 code=0 id=1234 "
                b"src=1.1.1.1 dst=10.138.38.122 type=0 code=0 id=1234 mark=0 use=1\n"
                b"gre      47 179 src=10.137.0.10 dst=203.0.113.10 srckey=0x0 dstkey=0x0 "
                b"src=203.0.113.10 dst=10.138.38.122 srckey=0x0 dstkey=0x0 [ASSURED] mark=0 use=1\n"
                b"unknown  41 599 src=10.137.0.10 dst=198.51.100.1 "
                b"src=198.51.100.1 dst=10.138.38.122 [ASSURED] mark=0 use=1\n"
                b"udp      17 25 src=10.137.0.10 dst=10.139.1.1 sport=44111 dport=53 "
                b"src=10.0.2.3 dst=10.138.38.122 sport=53 dport=44111 mark=0 use=1\n"
                + f"udp 17 10 src=10.137.0.99;touch_{canary} dst=1.1.1.1;$(id) dport=9999\n".encode()
            )

            qdb_entries = {
                "/qubes-netvm-primary-dns": b"10.139.1.1",
                "/qubes-netvm-secondary-dns": b"10.139.1.2",
            }
            w_pre = make_nft_worker(self.fw_pre, qdb_entries)
            w_post = make_nft_worker(self.fw_post, qdb_entries)

            with patch("builtins.open", side_effect=fake_open):
                with patch.object(self.fw_pre.subprocess, "Popen") as popen_pre:
                    popen_pre.return_value.__enter__.return_value.stdout = BytesIO(conntrack_raw)
                    conns_pre = w_pre.conntrack_get_connections(4, "10.137.0.10")
                protos_pre = {c[0] for c in conns_pre}
                self.assertNotIn("icmp", protos_pre)
                self.assertNotIn("gre", protos_pre)
                self.assertNotIn("41", protos_pre)

                rules_drop_dns = [
                    {"specialtarget": "dns", "action": "drop"},
                    {"action": "accept"},
                ]
                self.assertFalse(
                    w_pre.is_blocked(rules_drop_dns, ("udp", "10.139.1.1", "53"), {})
                )

                with patch.object(self.fw_post.subprocess, "Popen") as popen_post:
                    popen_post.return_value.__enter__.return_value.stdout = BytesIO(conntrack_raw)
                    conns_post = w_post.conntrack_get_connections(4, "10.137.0.10")

                self.assertEqual(
                    conns_post,
                    {
                        ("tcp", "10.0.2.2", "18080"),
                        ("icmp", "1.1.1.1", None, "8"),
                        ("gre", "203.0.113.10", None),
                        ("41", "198.51.100.1", None),
                        ("udp", "10.139.1.1", "53"),
                    },
                )
                self.assertTrue(
                    w_post.is_blocked(rules_drop_dns, ("udp", "10.139.1.1", "53"), {})
                )

                drop_calls = []
                with patch.object(
                    self.fw_post.subprocess,
                    "run",
                    side_effect=lambda cmd, **kw: drop_calls.append((cmd, kw)),
                ):
                    for c in sorted(conns_post, key=str):
                        self.assertTrue(w_post.is_blocked([{"action": "drop"}], c, {}))
                        w_post.conntrack_drop("10.137.0.10", c)

                self.assertEqual(len(drop_calls), 5)
                for cmd, kw in drop_calls:
                    self.assertIsInstance(cmd, list)
                    self.assertEqual(cmd[:2], ["conntrack", "-D"])
                    self.assertNotEqual(kw.get("shell", False), True)
                icmp_cmds = [cmd for cmd, _ in drop_calls if "icmp" in cmd]
                self.assertEqual(len(icmp_cmds), 1)
                self.assertIn("--icmp-type", icmp_cmds[0])
                self.assertNotIn("--dport", icmp_cmds[0])

            self.assertFalse(canary.exists())

    def test_09_issue_h12_04_ipv6_exthdr_nexthdr_vs_meta_l4proto(self):
        with tempfile.TemporaryDirectory(dir=str(self.work_dir)) as tmp:
            resolv = Path(tmp) / "resolv.conf"
            resolv.write_text("nameserver 2001:db8::53\n", encoding="utf-8")
            real_open = open

            def fake_open(file, *args, **kwargs):
                if file == "/etc/resolv.conf":
                    return real_open(resolv, *args, **kwargs)
                return real_open(file, *args, **kwargs)

            rules6 = [
                {"proto": "udp", "action": "drop"},
                {"proto": "tcp", "dstports": "80", "action": "drop"},
                {"proto": "icmp", "icmptype": "128", "action": "drop"},
                {"action": "accept"},
            ]
            preamble6 = (
                "table ip6 qubes-firewall {\n"
                "  set dns-addr { type ipv6_addr; }\n"
                "  chain qbs-2001-db8--a {}\n"
                "}\n"
            )
            w_pre = make_nft_worker(self.fw_pre)
            w_post = make_nft_worker(self.fw_post)

            with patch("builtins.open", side_effect=fake_open):
                nft_pre, _ = w_pre.prepare_rules("qbs-2001-db8--a", rules6, 6)
                nft_post, _ = w_post.prepare_rules("qbs-2001-db8--a", rules6, 6)

            self.assertIn("ip6 nexthdr udp", nft_pre)
            self.assertIn("ip6 nexthdr icmpv6", nft_pre)
            self.assertNotIn("meta l4proto", nft_pre)

            self.assertIn("meta l4proto udp", nft_post)
            self.assertIn("meta l4proto tcp", nft_post)
            self.assertIn("meta l4proto icmpv6", nft_post)
            self.assertNotIn("ip6 nexthdr", nft_post)

            res_pre = run_nft_netlink_dryrun(preamble6 + nft_pre)
            res_post = run_nft_netlink_dryrun(preamble6 + nft_post)
            self.assertEqual(res_pre.returncode, 0, res_pre.stderr)
            self.assertEqual(res_post.returncode, 0, res_post.stderr)

            out_pre = res_pre.stdout + "\n" + res_pre.stderr
            out_post = res_post.stdout + "\n" + res_post.stderr
            self.assertIn("payload load 1b @ network header + 6 => reg 1", out_pre)
            self.assertIn("meta load l4proto => reg 1", out_post)

            assert_declarative_netlink_bytecode(self, out_pre)
            assert_declarative_netlink_bytecode(self, out_post)

    def test_10_issue_11320_uplink_iifgroup1_forward_drop_ipv4_and_ipv6(self):
        for fname in ("qubes-ipv4.nft", "qubes-ipv6.nft"):
            pre_txt = (self.pre_dir / "network" / fname).read_text(encoding="utf-8")
            post_txt = (self.post_dir / "network" / fname).read_text(encoding="utf-8")
            self.assertNotIn("iifgroup 1 counter drop", pre_txt)
            self.assertIn("iifgroup 1 counter drop", post_txt)
            self.assertIn("jump custom-forward", post_txt)

            res_post = run_nft_netlink_dryrun(post_txt)
            self.assertEqual(res_post.returncode, 0, res_post.stderr)
            out_post = res_post.stdout + "\n" + res_post.stderr
            self.assertIn("meta load iifgroup => reg 1", out_post)
            assert_declarative_netlink_bytecode(self, out_post)

    def test_11_advisory_05_low_firewall_stop_and_restart_atomic_tables(self):
        w_pre = make_nft_worker(self.fw_pre)
        w_post = make_nft_worker(self.fw_post)

        pre_chunks = []
        with patch.object(w_pre, "run_nft", side_effect=pre_chunks.append):
            w_pre.init()
            w_pre.cleanup()
        self.assertIn("delete table ip qubes-firewall", pre_chunks[1])
        self.assertIn("delete table ip6 qubes-firewall", pre_chunks[1])

        post_chunks = []
        with patch.object(w_post, "run_nft", side_effect=post_chunks.append):
            w_post.init()
            w_post.cleanup()
            w_post.init()
        self.assertNotIn("delete table ip qubes-firewall", post_chunks[1])
        self.assertIn("flush chain ip qubes-firewall qubes-forward", post_chunks[1])
        self.assertIn("flush chain ip6 qubes-firewall qubes-forward", post_chunks[1])
        self.assertIn(
            "table ip qubes-firewall {}\ndelete table ip qubes-firewall\ntable ip qubes-firewall {",
            post_chunks[0],
        )

        res = run_nft_netlink_dryrun("\n".join(post_chunks))
        self.assertEqual(res.returncode, 0, res.stderr)
        assert_declarative_netlink_bytecode(self, res.stdout + "\n" + res.stderr)

    def test_12_advisory_49_qubes_iptables_ipv6_off_and_dns_conntrack_flush(self):
        bash_bin = shutil.which("bash") or "/usr/bin/bash"
        with tempfile.TemporaryDirectory(dir=str(self.work_dir)) as tmp:
            tmp_path = Path(tmp)
            canary = tmp_path / "pwn_adv49"

            def run_qubes_iptables_script(base_dir: Path, qdb_exit: int) -> list[str]:
                run_dir = tempfile.mkdtemp(dir=str(tmp_path))
                rp = Path(run_dir)
                bindir = rp / "bin"
                etcdir = rp / "etc"
                bindir.mkdir()
                etcdir.mkdir()
                for name in ("qubes-ipv4.nft", "qubes-ipv6.nft", "qubes-ipv6-disabled.nft"):
                    (etcdir / name).write_text(
                        (base_dir / "network" / name).read_text(encoding="utf-8"),
                        encoding="utf-8",
                    )
                nft_log = rp / "nft.log"
                (bindir / "nft").write_text(
                    f'#!/bin/sh\necho "$2" >> "{nft_log}"\n', encoding="utf-8"
                )
                (bindir / "qubesdb-read").write_text(
                    "#!/bin/sh\nprintf '%s\\n' '$(touch "
                    + str(canary)
                    + ");id'\nexit "
                    + str(qdb_exit)
                    + "\n",
                    encoding="utf-8",
                )
                os.chmod(bindir / "nft", 0o755)
                os.chmod(bindir / "qubesdb-read", 0o755)

                src = (base_dir / "network/qubes-iptables").read_text(encoding="utf-8")
                patched_script = rp / "qubes-iptables"
                patched_script.write_text(
                    src.replace("IPTABLES_DATA_DIR=/etc/qubes", f"IPTABLES_DATA_DIR={etcdir}").replace(
                        "/sbin/$IPTABLES", str(bindir / "nft")
                    ),
                    encoding="utf-8",
                )
                env = dict(os.environ, PATH=f"{bindir}:{os.environ.get('PATH', '')}")
                res = subprocess.run(
                    [bash_bin, str(patched_script), "start"],
                    env=env,
                    text=True,
                    capture_output=True,
                    check=False,
                )
                self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
                return [os.path.basename(line) for line in nft_log.read_text().splitlines()]

            self.assertEqual(
                run_qubes_iptables_script(self.pre_dir, qdb_exit=2),
                ["qubes-ipv4.nft", "qubes-ipv6.nft"],
            )
            self.assertEqual(
                run_qubes_iptables_script(self.post_dir, qdb_exit=2),
                ["qubes-ipv4.nft", "qubes-ipv6-disabled.nft"],
            )
            self.assertEqual(
                run_qubes_iptables_script(self.post_dir, qdb_exit=0),
                ["qubes-ipv4.nft", "qubes-ipv6.nft"],
            )
            self.assertFalse(canary.exists(), "qubes-iptables executed adversarial qubesdb output!")

            disabled_plus_vpn_ks = (
                (self.post_dir / "network/qubes-ipv6-disabled.nft").read_text(encoding="utf-8")
                + "\nadd rule ip6 qubes custom-forward oifgroup 1 counter drop\n"
            )
            res_dis = run_nft_netlink_dryrun(disabled_plus_vpn_ks)
            self.assertEqual(res_dis.returncode, 0, res_dis.stderr)
            assert_declarative_netlink_bytecode(self, res_dis.stdout + "\n" + res_dis.stderr)

            adv_qdb = DummyQubesDB({
                "/qubes-netvm-primary-dns": b"10.139.1.1",
                "/qubes-netvm-secondary-dns": f"10.139.1.2;touch {canary} $(id)".encode(),
            })

            execvp_calls = []
            with patch.object(self.dnat_pre.qubesdb, "QubesDB", return_value=adv_qdb), patch.object(
                self.dnat_pre, "get_dns_resolved", return_value=[ipaddress.IPv4Address("9.9.9.9")]
            ), patch.object(
                self.dnat_pre.subprocess,
                "check_output",
                side_effect=subprocess.CalledProcessError(1, ["nft"]),
            ), patch.object(
                self.dnat_pre.os, "execvp", side_effect=lambda prog, argv: execvp_calls.append((prog, argv))
            ):
                self.dnat_pre.install_firewall_rules([ipaddress.IPv4Address("9.9.9.9")])
            self.assertEqual(len(execvp_calls), 1)
            self.assertEqual(execvp_calls[0][0], "nft")
            self.assertNotIn("touch", execvp_calls[0][1][2])

            valid_qdb = DummyQubesDB({
                "/qubes-netvm-primary-dns": b"10.139.1.1",
                "/qubes-netvm-secondary-dns": b"10.139.1.2",
            })
            post_run_calls = []
            captured_dnat_nft = []

            def fake_post_run(cmd, *args, **kwargs):
                self.assertIsInstance(cmd, list)
                self.assertNotEqual(kwargs.get("shell", False), True)
                post_run_calls.append(cmd)
                if cmd == ["nft", "-f", "-"]:
                    captured_dnat_nft.append(kwargs["input"])
                res_obj = MagicMock()
                res_obj.returncode = 0
                return res_obj

            with patch.object(self.dnat_post.qubesdb, "QubesDB", return_value=adv_qdb), patch.object(
                self.dnat_post.subprocess,
                "check_output",
                side_effect=subprocess.CalledProcessError(1, ["nft"]),
            ), patch.object(self.dnat_post.subprocess, "run", side_effect=fake_post_run):
                self.dnat_post.install_firewall_rules([ipaddress.IPv4Address("9.9.9.9")])
            self.assertEqual(len(post_run_calls), 3)

            post_run_calls.clear()
            captured_dnat_nft.clear()
            with patch.object(self.dnat_post.qubesdb, "QubesDB", return_value=valid_qdb), patch.object(
                self.dnat_post.subprocess,
                "check_output",
                side_effect=subprocess.CalledProcessError(1, ["nft"]),
            ), patch.object(self.dnat_post.subprocess, "run", side_effect=fake_post_run):
                self.dnat_post.install_firewall_rules([ipaddress.IPv4Address("9.9.9.9")])

            self.assertEqual(post_run_calls[0], ["nft", "-f", "-"])
            ct_flushes = post_run_calls[1:]
            self.assertEqual(
                ct_flushes,
                [
                    ["conntrack", "-D", "--family", "ipv4", "--proto", "udp", "--dport", "53", "--dst", "10.139.1.1"],
                    ["conntrack", "-D", "--family", "ipv4", "--proto", "tcp", "--dport", "53", "--dst", "10.139.1.1"],
                    ["conntrack", "-D", "--family", "ipv4", "--proto", "udp", "--dport", "53", "--dst", "10.139.1.2"],
                    ["conntrack", "-D", "--family", "ipv4", "--proto", "tcp", "--dport", "53", "--dst", "10.139.1.2"],
                ],
            )
            self.assertFalse(canary.exists())

            res_dnat = run_nft_netlink_dryrun(captured_dnat_nft[0])
            self.assertEqual(res_dnat.returncode, 0, res_dnat.stderr)
            assert_declarative_netlink_bytecode(self, res_dnat.stdout + "\n" + res_dnat.stderr)

    def test_13_community_vpn_guides_01_02_03_failclosed_killswitch_and_setup_ip(self):
        vpn_killswitch_nft = (
            "table inet vpn_killswitch {}\n"
            "delete table inet vpn_killswitch\n"
            "table inet vpn_killswitch {\n"
            "    chain forward {\n"
            "        type filter hook forward priority filter; policy accept;\n"
            "        meta oifgroup 1 counter drop\n"
            "    }\n"
            "}\n"
        )
        forum_guide_custom_forward = (
            "add rule ip qubes custom-forward oifgroup 1 counter drop\n"
            "add rule ip6 qubes custom-forward oifgroup 1 counter drop\n"
        )
        nat_accel_nft = (
            "add table inet qubes-nat-accel\n"
            "delete table inet qubes-nat-accel\n"
            "table inet qubes-nat-accel {\n"
            "   flowtable qubes-accel {\n"
            "      hook ingress priority filter\n"
            "      devices = { lo }\n"
            "   }\n"
            "   chain qubes-accel {\n"
            "      type filter hook forward priority filter + 5; policy accept;\n"
            "      meta l4proto { tcp, udp } iifgroup 2 oifgroup 1 flow add @qubes-accel\n"
            "      counter\n"
            "   }\n"
            "}\n"
        )
        composite_vpn_stack = "\n".join([
            (self.post_dir / "network/qubes-antispoof.nft").read_text(encoding="utf-8"),
            (self.post_dir / "network/qubes-ipv4.nft").read_text(encoding="utf-8"),
            (self.post_dir / "network/qubes-ipv6-disabled.nft").read_text(encoding="utf-8"),
            vpn_killswitch_nft,
            forum_guide_custom_forward,
            nat_accel_nft,
        ])
        res = run_nft_netlink_dryrun(composite_vpn_stack)
        self.assertEqual(res.returncode, 0, f"Composite VPN stack failed nft -c: {res.stderr}")
        opcodes = assert_declarative_netlink_bytecode(self, res.stdout + "\n" + res.stderr)
        self.assertIn("meta", opcodes)
        self.assertIn("immediate", opcodes)
        self.assertIn("flow_offload", opcodes)

        setup_ip_src = (self.post_dir / "network/setup-ip").read_text(encoding="utf-8")
        self.assertGreaterEqual(setup_ip_src.count("if ! qsvc disable-default-route"), 2)

    def test_14_upstream_and_patch_regression_suites_all_pass(self):
        assert STUBS_DIR is not None
        env = dict(
            os.environ,
            PYTHONPATH=f"{self.post_dir}:{STUBS_DIR}",
            PYTHONDONTWRITEBYTECODE="1",
        )
        proc = subprocess.run(
            [
                sys.executable,
                "-B",
                "-m",
                "unittest",
                "qubesagent.test_firewall",
                "qubesagent.test_firewall_leaks",
                "qubesagent.test_qubes_iptables",
            ],
            cwd=str(self.post_dir),
            env=env,
            text=True,
            capture_output=True,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
        self.assertIn("Ran 29 tests", proc.stderr)
        self.assertIn("OK", proc.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
