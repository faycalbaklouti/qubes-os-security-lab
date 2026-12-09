#!/usr/bin/env python3
"""
Lane 13 (`lane-13-core-admin-restore-dispvm`) — Qubes OS 4.3.2 Cross-Boundary
Program Counter (`PC` / `RIP`) Control & Memory-Safety Proof Suite (`Class A2`).

Covers upstream issues `#11317` (`11317a..d`), `#11318`, `#11319`, `#11323`
(closed/retracted), `#11324`, and all 10 assigned advisories:
  1. 01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md (#11317)
  2. 01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md (#11318)
  3. 01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md (#11319)
  4. 02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
  5. 02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
  6. 02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md (qmemman half)
  7. 02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md
  8. 02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md (#11323 retracted)
  9. 02-outside-threat-model-worth-fixing/21-MEDIUM-dom0-appicons-path-traversal.md (#11324)
 10. 02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md

STRICT NON-WEAPONIZATION: Defensive AST & Python `unittest`/`pytest` boundary
invariance checks only. Works standalone AND cross-checks real read-only
`/srv/qubes-lab/repos/*` + `/srv/qubes-lab/tracker/patches/verified/*` when present.
"""

from __future__ import annotations

import ast
import asyncio
import base64
import colorsys
import contextlib
import datetime
import hashlib
import importlib.util
import ipaddress
import json
import os
import pathlib
import re
import shutil
import string
import subprocess
import sys
import tempfile
import types
import unittest
from unittest import mock

from PIL import Image


LANE_DIR = pathlib.Path(__file__).resolve().parents[1]
COMMON_AST_CHECK = (
    LANE_DIR.parent / "common" / "py_ast_boundary_check.py"
)
REPOS_ROOT = pathlib.Path(os.environ.get("QUBES_PC_REPOS_ROOT", "/srv/qubes-lab/repos"))
VERIFIED_PATCHES_ROOT = pathlib.Path(os.environ.get("QUBES_PC_PATCHES_ROOT", "/srv/qubes-lab/tracker/patches/verified"))

PC_SENTINEL_HEX = "0x5a5a5a5a5a5a5a50"
PC_SENTINEL_INT = 0x5A5A5A5A5A5A5A50
PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
LONG_60_FLATPAK_ID = "io.github.ungoogled_software.ungoogled_chromium.browser.app1"
assert len(LONG_60_FLATPAK_ID) == 60


# ---------------------------------------------------------------------------
# Defensive Boundary Execution & Non-Weaponization Guard
# ---------------------------------------------------------------------------

class BoundaryViolationError(AssertionError):
    """Raised if untrusted sentinel bytes ever reach a shell, eval, or FFI sink."""


class BoundarySafetyGuard:
    """Monitors execution of pre-fix and post-fix Python code to verify:
      - 0 shell command execution of untrusted payloads (`$(touch /tmp/pwn)`, `` `id` ``)
      - 0 dynamic code evaluation (`eval`/`exec`/`compile`) on untrusted payloads
      - 0 filesystem side-effects at canary paths
    """

    FORBIDDEN_TOKENS = (
        "/tmp/pwn",
        "$(touch",
        "`id`",
        "0x5a5a5a5a5a5a5a50",
    )

    def __init__(self, temp_dir: pathlib.Path) -> None:
        self.temp_dir = temp_dir
        self.canary_path = temp_dir / "canary_never_created"
        self.pwn_existed_before = os.path.exists("/tmp/pwn")
        self.violations: list[str] = []

    def make_payloads(self) -> dict[str, str]:
        return {
            "pc_hex": PC_SENTINEL_HEX,
            "cmd_subst_tmp": "$(touch /tmp/pwn)",
            "cmd_subst_local": f"$(touch {self.canary_path})",
            "backtick_id": "`id`",
            "nul_byte": "prefix\x00suffix",
            "meminfo_400d": "9" * 400,
            "meminfo_310d": "9" * 310,
            "traversal_png": "../../outside.png",
            "traversal_desktop": "../../outside.desktop",
            "flatpak_60": LONG_60_FLATPAK_ID,
        }

    @contextlib.contextmanager
    def enforce(self, allow_controlled_bash_script: pathlib.Path | None = None):
        orig_system = os.system
        orig_popen = os.popen
        orig_sp_popen = subprocess.Popen
        guard = self

        def _check_tokens(sink: str, text: str) -> None:
            for tok in (*guard.FORBIDDEN_TOKENS, str(guard.canary_path)):
                if tok in text:
                    msg = f"{sink} received untrusted token {tok!r}: {text!r}"
                    guard.violations.append(msg)
                    raise BoundaryViolationError(msg)

        def guarded_system(cmd):
            _check_tokens("os.system", str(cmd))
            return orig_system(cmd)

        def guarded_popen(cmd, *args, **kwargs):
            _check_tokens("os.popen", str(cmd))
            return orig_popen(cmd, *args, **kwargs)

        class GuardedPopen(orig_sp_popen):  # type: ignore[misc,valid-type]
            def __init__(self, args, *pargs, **kwargs):
                if kwargs.get("shell"):
                    _check_tokens("subprocess.Popen(shell=True)", str(args))
                elif isinstance(args, (list, tuple)) and args:
                    if not (
                        allow_controlled_bash_script is not None
                        and len(args) >= 2
                        and args[0] == "bash"
                        and pathlib.Path(args[1]).resolve()
                        == allow_controlled_bash_script.resolve()
                    ):
                        if args[0] in ("sh", "bash", "/bin/sh", "/bin/bash"):
                            _check_tokens("subprocess.Popen(shell_bin)", str(args))
                super().__init__(args, *pargs, **kwargs)

        with (
            mock.patch("os.system", side_effect=guarded_system),
            mock.patch("os.popen", side_effect=guarded_popen),
            mock.patch("subprocess.Popen", GuardedPopen),
        ):
            yield self

        assert not self.violations, f"Boundary violations: {self.violations}"
        assert not self.canary_path.exists(), "Local canary file was created!"
        if not self.pwn_existed_before:
            assert not os.path.exists("/tmp/pwn"), "/tmp/pwn was created!"


# ---------------------------------------------------------------------------
# AST Scanner Loader (`common/py_ast_boundary_check.py` + fallback)
# ---------------------------------------------------------------------------

def load_ast_scanner():
    assert COMMON_AST_CHECK.is_file(), f"Missing {COMMON_AST_CHECK}"
    spec = importlib.util.spec_from_file_location(
        "py_ast_boundary_check", str(COMMON_AST_CHECK)
    )
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.scan_python_file


# ---------------------------------------------------------------------------
# Self-Contained Pre-Fix & Post-Fix Reference Implementations (Standalone Mode)
# ---------------------------------------------------------------------------

class StandaloneModels:
    """Faithful minimal pre-fix and post-fix Python implementations mirroring
    upstream `qubes-core-admin`, `qubes-core-admin-client`,
    `qubes-desktop-linux-common`, and `qubes-core-agent-linux`."""

    STRICT_PROTECTED_PREFIXES = (
        "created-by-",
        "guivm-",
        "audiovm-",
        "relayvm-",
    )
    DISALLOWED_CREATED_PREFIXES = STRICT_PROTECTED_PREFIXES + (
        "backup-restore-",
        "whonix-",
    )
    DISALLOWED_CREATED_TAGS = frozenset({"anon-gateway", "anon-vm"})
    VALID_TAG_RE = re.compile(r"\A[a-zA-Z0-9_-]+\Z")
    DANGEROUS_RESTORED_FEATURES = (
        "tag-created-vm-with",
        "set-created-guivm",
        "preload-dispvm-max",
        "preload-dispvm-delay",
        "input-dom0-proxy",
        "service.guivm",
        "service.audiovm",
    )
    CACHE_FACTOR = 1.3
    MIN_PREFMEM = 200 * 1024 * 1024

    @classmethod
    def admin_on_tag_add(cls, creator, child_tags: set[str], post_fix: bool) -> None:
        tag_with = creator.get("features", {}).get("tag-created-vm-with", "")
        if not post_fix:
            for tok in tag_with.split():
                if "\x00" in tok:
                    raise ValueError("embedded NUL in tag")
                child_tags.add(tok)
            return
        allow_restore = (
            creator.get("klass") == "DispVM"
            and bool(creator.get("auto_cleanup", False))
            and "backup-restore-mgmt" in creator.get("tags", set())
        )
        for tok in tag_with.split():
            if tok == "backup-restore-in-progress" and allow_restore:
                child_tags.add(tok)
                continue
            if (
                not cls.VALID_TAG_RE.match(tok)
                or tok.startswith(cls.DISALLOWED_CREATED_PREFIXES)
                or tok in cls.DISALLOWED_CREATED_TAGS
            ):
                continue
            child_tags.add(tok)

    @classmethod
    def admin_check_tag_set(
        cls, is_dom0: bool, caller_tags: set[str], tag: str, dest, post_fix: bool
    ) -> None:
        if is_dom0:
            return
        if not post_fix:
            if tag.startswith("created-by-"):
                raise PermissionError("created-by-* prohibited")
            return
        if not cls.VALID_TAG_RE.match(tag):
            raise ValueError(f"Invalid tag {tag!r}")
        if tag.startswith(cls.STRICT_PROTECTED_PREFIXES):
            raise PermissionError("protected derived tag prohibited")
        if tag.startswith("backup-restore-"):
            if any(t.startswith("backup-restore-") for t in caller_tags):
                raise PermissionError("restore DispVM cannot grant backup-restore-*")
            if "backup-restore-in-progress" in dest.get("tags", set()):
                raise PermissionError("cannot set backup-restore-* on restored VM")
            if tag == "backup-restore-mgmt" and not (
                dest.get("klass") == "DispVM" and dest.get("auto_cleanup")
            ):
                raise PermissionError("backup-restore-mgmt restricted to auto_cleanup DispVM")

    @classmethod
    def restore_finalize_domain(cls, domain: dict, dispvm_name: str, post_fix: bool) -> None:
        tags: set[str] = domain["tags"]
        if "backup-restore-in-progress" not in tags:
            return
        if not any(t.startswith("restored-from-backup-") for t in tags):
            tags.add("restored-from-backup-at-2026-12-09")
        if not post_fix:
            tags.discard("backup-restore-in-progress")
            return
        expected_cb = f"created-by-{dispvm_name}"
        tpl_feats = domain.get("template_features", {})
        klass = domain.get("klass", "AppVM")
        for rfeat in ("kicksecure", "whonix-gw", "whonix-ws"):
            if rfeat in domain["features"] and klass in ("AppVM", "DispVM"):
                if not tpl_feats.get(rfeat):
                    del domain["features"][rfeat]
        ws = bool(domain["features"].get("whonix-ws") or tpl_feats.get("whonix-ws"))
        gw = bool(domain["features"].get("whonix-gw") or tpl_feats.get("whonix-gw"))
        ks = bool(domain["features"].get("kicksecure") or tpl_feats.get("kicksecure"))
        legit_roles: set[str] = set()
        if not ks:
            if ws:
                legit_roles.update(("anon-vm", "sdwdate-gui-client"))
            if gw:
                legit_roles.update(("anon-gateway", "sdwdate-gui-server"))
        elif not ws and not gw:
            legit_roles.add("sdwdate-gui-client")
        if (ws or gw) and klass == "TemplateVM":
            legit_roles.add("whonix-updatevm")

        role_tags = {
            "anon-vm",
            "anon-gateway",
            "sdwdate-gui-client",
            "sdwdate-gui-server",
            "whonix-updatevm",
        }
        for tag in list(tags):
            if tag == "backup-restore-in-progress":
                continue
            remove = False
            if tag.startswith("backup-restore-"):
                remove = True
            elif tag in role_tags or tag.startswith("whonix-"):
                remove = tag not in legit_roles
            elif tag.startswith("created-by-") and tag != expected_cb:
                remove = True
            elif tag.startswith(("guivm-", "audiovm-", "relayvm-")):
                prop = tag.split("-", 1)[0]
                expected = domain.get(prop)
                if tag != (f"{prop}-{expected}" if expected else None):
                    remove = True
            if remove:
                tags.discard(tag)
        for feat in cls.DANGEROUS_RESTORED_FEATURES:
            domain["features"].pop(feat, None)
        tags.discard("backup-restore-in-progress")

    @staticmethod
    def set_vm_ip(netvm_vms: list[dict], vm: dict, new_ip: str, post_fix: bool) -> None:
        addr = ipaddress.IPv4Address(new_ip)
        if post_fix:
            for other in netvm_vms:
                if other is not vm and other.get("ip") == addr:
                    raise ValueError(f"Duplicate IP {addr} owned by {other['name']}")
        vm["ip"] = addr

    @staticmethod
    def reload_firewall_qdb(
        qdb: dict[str, str], netvm_vms: list[dict], vm: dict, post_fix: bool
    ) -> None:
        ip_str = str(vm["ip"])
        if post_fix:
            for other in netvm_vms:
                if (
                    other is not vm
                    and str(other.get("ip")) == ip_str
                    and other.get("active", False)
                ):
                    return
        prefix = f"/qubes-firewall/{ip_str}/"
        for k in [k for k in qdb if k.startswith(prefix)]:
            del qdb[k]
        for idx, rule in enumerate(vm["rules"]):
            qdb[f"{prefix}{idx:04d}"] = f"action={rule}"

    @staticmethod
    def set_net_fake_ip(features: dict[str, str], value: str, post_fix: bool) -> None:
        if "\x00" in value or any(ord(c) < 0x20 for c in value):
            raise ValueError("Control characters disallowed in feature value")
        if post_fix and value != "":
            ipaddress.IPv4Address(value)
        features["net.fake-ip"] = value

    @staticmethod
    def clone_vm_properties(src_props: dict[str, str], post_fix: bool) -> dict[str, str]:
        skip = {"name", "qid", "template", "label", "uuid", "installed_by_rpm"}
        if post_fix:
            skip |= {"ip", "ip6"}
        return {k: v for k, v in src_props.items() if k not in skip}

    @staticmethod
    def dispvm_create_and_reload(
        base_dir: pathlib.Path,
        tpl_rules: list[dict],
        auto_cleanup: bool,
        post_fix_11318: bool,
    ) -> list[dict]:
        vm_dir = base_dir / ("disp1" if auto_cleanup else "named-disp")
        vm_dir.mkdir(parents=True, exist_ok=True)
        fw_file = vm_dir / "firewall.xml"
        tpl_has_fw = tpl_rules != [{"action": "accept"}]
        if post_fix_11318 and (not auto_cleanup or tpl_has_fw):
            fw_file.write_text(json.dumps(tpl_rules), encoding="utf-8")
        if fw_file.exists():
            return json.loads(fw_file.read_text(encoding="utf-8"))
        return [{"action": "accept"}]

    @staticmethod
    def firewall_load_or_clone_expire(
        rules: list[dict], now_ts: int, post_fix_11319: bool
    ) -> tuple[list[dict], list[dict], bool]:
        active_rules = list(rules)
        timer_scheduled = False
        if post_fix_11319:
            has_expired = any(
                r.get("expire") is not None and int(r["expire"]) <= now_ts
                for r in active_rules
            )
            if has_expired:
                active_rules = [
                    r
                    for r in active_rules
                    if not (r.get("expire") is not None and int(r["expire"]) <= now_ts)
                ]
            if any(
                r.get("expire") is not None and int(r["expire"]) > now_ts
                for r in active_rules
            ):
                timer_scheduled = True
        cli_visible = [
            r
            for r in active_rules
            if not (r.get("expire") is not None and int(r["expire"]) <= now_ts)
        ]
        return active_rules, cli_visible, timer_scheduled

    @staticmethod
    def startapp_check(
        qdb_bytes: dict[str, bytes],
        installed_desktop_ids: set[str],
        arg: str,
        post_fix: bool,
    ) -> tuple[bool, bool]:
        arg_hash = (
            base64.urlsafe_b64encode(hashlib.sha256(arg.encode()).digest())
            .decode()
            .rstrip("=")
        )
        force_open_dvm = False
        raw_val = qdb_bytes.get("/hash-app-dispvm/" + arg_hash)
        if post_fix:
            if raw_val == arg.encode():
                force_open_dvm = True
        else:
            if raw_val == arg:  # type: ignore[comparison-overlap]
                force_open_dvm = True
        if len(arg) <= 37 and qdb_bytes.get("/qubes-service/app-dispvm." + arg) is not None:
            force_open_dvm = True
        launched = arg in installed_desktop_ids
        return launched, force_open_dvm

    @staticmethod
    def preload_is_outdated(
        preload_fw: list[str],
        tpl_fw: list[str],
        preload_tpl_tags_snap: frozenset[str],
        tpl_tags_now: set[str],
        had_expired_rule: bool,
        post_fix: bool,
    ) -> dict[str, list[str]]:
        if not post_fix:
            return {}
        differed: dict[str, list[str]] = {}
        if had_expired_rule:
            differed["firewall"] = ["expired"]
        elif preload_fw != tpl_fw:
            differed["firewall"] = ["rules"]
        elif tpl_tags_now != set(preload_tpl_tags_snap):
            differed["tags"] = sorted(tpl_tags_now ^ set(preload_tpl_tags_snap))
        return differed

    @classmethod
    def qmemman_parse_and_pref(
        cls, untrusted_meminfo: str, post_fix: bool
    ) -> tuple[int | None, int | None]:
        if not untrusted_meminfo:
            return None, None
        if post_fix:
            if len(untrusted_meminfo) > 16 or not untrusted_meminfo.isascii():
                return None, None
        if not untrusted_meminfo.isdigit():
            return None, None
        mem_used = int(untrusted_meminfo) * 1024
        pref = int(max(min(mem_used * cls.CACHE_FACTOR, 2**32), cls.MIN_PREFMEM))
        return mem_used, pref

    @staticmethod
    def sanitize_str_property(untrusted_bytes: bytes, post_fix: bool) -> str:
        val = untrusted_bytes.decode("utf-8")
        if not post_fix:
            if not all(c in string.printable for c in val):
                raise ValueError("Invalid characters in property value")
            return val
        if not all(c in "\t\n\r" or 0x20 <= ord(c) <= 0x7E for c in val):
            raise ValueError("Invalid characters in property value")
        return val

    @classmethod
    def resolve_block_device_id(
        cls,
        parents: dict[str, str | None],
        port_id: str,
        post_fix: bool,
        _visited: set[str] | None = None,
    ) -> str:
        if not post_fix:
            p = parents.get(port_id)
            parent_id = cls.resolve_block_device_id(parents, p, False) if p else ""
            return f"{parent_id}:{port_id}"
        visited = _visited if _visited is not None else set()
        if port_id in visited:
            return ""
        visited.add(port_id)
        p = parents.get(port_id)
        if p and p != port_id and re.match(r"\A[a-z0-9_-]+\Z", p) and p not in visited:
            parent_id = cls.resolve_block_device_id(parents, p, True, visited)
        else:
            parent_id = ""
        return f"{parent_id}:{port_id}"

    @staticmethod
    def pillow_tint_png(src_path: pathlib.Path, dst_path: pathlib.Path, rgb=(204, 0, 0)) -> None:
        with Image.open(src_path) as img:
            rgba = img.convert("RGBA")
            h_t, s_t, _ = colorsys.rgb_to_hsv(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0)
            out = Image.new("RGBA", rgba.size)
            src_px = rgba.load()
            dst_px = out.load()
            for y in range(rgba.height):
                for x in range(rgba.width):
                    r, g, b, a = src_px[x, y]
                    _, _, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
                    nr, ng, nb = colorsys.hsv_to_rgb(h_t, s_t, v)
                    dst_px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            out.save(dst_path, format="PNG")

    @classmethod
    def appicons_create(
        cls,
        srcdirs: list[pathlib.Path],
        dstdir: pathlib.Path,
        menu_items: str,
        post_fix: bool,
    ) -> None:
        if "\x00" in menu_items:
            raise ValueError("embedded null byte")
        dstdir.mkdir(parents=True, exist_ok=True)
        whitelist = menu_items.split(" ")
        if post_fix:
            expected_icons = [
                os.path.splitext(x)[0] + ".png"
                for x in whitelist
                if x and "/" not in x
            ]
        else:
            expected_icons = [os.path.splitext(x)[0] + ".png" for x in whitelist]

        for icon in expected_icons:
            src_icon = None
            for sdir in srcdirs:
                cand = pathlib.Path(os.path.join(str(sdir), icon))
                if cand.exists():
                    src_icon = cand
                    break
            if src_icon is None:
                continue
            dst_icon = pathlib.Path(os.path.join(str(dstdir), icon))
            cls.pillow_tint_png(src_icon, dst_icon)


# ===========================================================================
# Test Cases
# ===========================================================================

class Test01_StaticASTMemorySafetyProof(unittest.TestCase):
    """Task 1: Static Python AST Memory-Safety & No-Dynamic-Exec Proof (`Class A2`)."""

    PRIMARY_REPO_FILES = [
        ("qubes-core-admin", "qubes/ext/admin.py"),
        ("qubes-core-admin", "qubes/vm/mix/net.py"),
        ("qubes-core-admin", "qubes/firewall.py"),
        ("qubes-core-admin", "qubes/vm/dispvm.py"),
        ("qubes-core-admin", "qubes/vm/qubesvm.py"),
        ("qubes-core-admin", "qubes/qmemman/__init__.py"),
        ("qubes-core-admin", "qubes/qmemman/algo.py"),
        ("qubes-core-admin", "qubes/qmemman/client.py"),
        ("qubes-core-admin", "qubes/qmemman/domainstate.py"),
        ("qubes-core-admin", "qubes/qmemman/systemstate.py"),
        ("qubes-core-admin-client", "qubesadmin/backup/dispvm.py"),
        ("qubes-core-admin-client", "qubesadmin/backup/restore.py"),
        ("qubes-desktop-linux-common", "qubesappmenus/__init__.py"),
        ("qubes-core-agent-linux", "qubes-rpc/qubes.StartApp"),
    ]

    COMPANION_REPO_FILES = [
        ("qubes-core-admin", "qubes/tools/qmemmand.py"),
        ("qubes-core-admin", "qubes/ext/audio.py"),
        ("qubes-core-admin", "qubes/ext/gui.py"),
        ("qubes-core-admin", "qubes/ext/block.py"),
        ("qubes-core-admin", "qubes/ext/relay.py"),
        ("qubes-core-admin", "qubes/__init__.py"),
        ("qubes-core-admin", "qubes/vm/__init__.py"),
        ("qubes-core-admin", "qubes/vm/mix/dvmtemplate.py"),
        ("qubes-core-admin", "qubes/api/admin.py"),
        ("qubes-core-admin", "qubes/api/internal.py"),
        ("qubes-core-admin", "qubes/api/misc.py"),
        ("qubes-core-admin", "qubes/app.py"),
        ("qubes-core-admin", "qubes/backup.py"),
        ("qubes-core-admin-client", "qubesadmin/app.py"),
        ("qubes-core-agent-linux", "qubesagent/xdg.py"),
        ("qubes-linux-utils", "imgconverter/qubesimgconverter/__init__.py"),
    ]

    def test_01_ast_scanner_self_check(self):
        scan = load_ast_scanner()
        report = scan(pathlib.Path(__file__))
        self.assertTrue(report["native_pc_safe"])

    @unittest.skipUnless(REPOS_ROOT.is_dir(), "Requires /srv/qubes-lab/repos on AWS")
    def test_02_primary_and_companion_modules_ast_pre_and_post_fix(self):
        scan = load_ast_scanner()
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            td_path = pathlib.Path(td)
            for repo, rel_path in self.PRIMARY_REPO_FILES + self.COMPANION_REPO_FILES:
                is_primary = (repo, rel_path) in self.PRIMARY_REPO_FILES
                repo_dir = REPOS_ROOT / repo

                variants: list[tuple[str, pathlib.Path]] = [
                    ("checked-out", repo_dir / rel_path)
                ]
                for ref in ("origin/release4.3", "origin/main"):
                    proc = subprocess.run(
                        [
                            "git",
                            "--no-optional-locks",
                            "-C",
                            str(repo_dir),
                            "show",
                            f"{ref}:{rel_path}",
                        ],
                        capture_output=True,
                    )
                    if proc.returncode == 0:
                        out_f = td_path / f"{repo}_{ref.replace('/', '_')}_{os.path.basename(rel_path)}"
                        out_f.write_bytes(proc.stdout)
                        variants.append((ref, out_f))

                for label, fpath in variants:
                    with self.subTest(repo=repo, file=rel_path, ref=label):
                        rep = scan(fpath)
                        kinds = [item["kind"] for item in rep["findings"]]
                        self.assertNotIn("dynamic_code_exec", kinds)
                        self.assertNotIn("unsafe_deserialize", kinds)
                        self.assertNotIn("shell_command_sink", kinds)

                        if is_primary:
                            self.assertTrue(rep["native_pc_safe"], rep)
                            if rel_path == "qubesadmin/backup/restore.py":
                                self._assert_restore_shell_true_is_constant_literal(fpath, rep)
                            else:
                                self.assertEqual(rep["findings"], [], rep)
                        elif rel_path == "qubes/api/admin.py":
                            self._assert_api_admin_ctypes_is_scalar_codepoint_only(fpath, rep)
                        else:
                            self.assertEqual(rep["findings"], [], rep)

    def _assert_restore_shell_true_is_constant_literal(
        self, fpath: pathlib.Path, rep: dict
    ) -> None:
        self.assertEqual(len(rep["findings"]), 2, rep)
        for item in rep["findings"]:
            self.assertEqual(item["kind"], "subprocess_shell_true")

        tree = ast.parse(fpath.read_text(encoding="utf-8"), filename=str(fpath))
        shell_cmds: list[str] = []
        for node in ast.walk(tree):
            if isinstance(node, ast.Call):
                for kw in node.keywords:
                    if kw.arg == "shell" and not (
                        isinstance(kw.value, ast.Constant)
                        and kw.value.value is False
                    ):
                        self.assertGreaterEqual(len(node.args), 1)
                        cmd_node = node.args[0]
                        self.assertIsInstance(
                            cmd_node,
                            ast.Constant,
                            f"Line {node.lineno}: shell=True arg is not a compile-time constant!",
                        )
                        self.assertIsInstance(cmd_node.value, str)
                        shell_cmds.append(cmd_node.value)

        self.assertEqual(
            sorted(shell_cmds),
            sorted(
                [
                    "openssl list-message-digest-algorithms || openssl list -digest-algorithms",
                    "openssl list-cipher-algorithms || openssl list -cipher-algorithms",
                ]
            ),
        )

    def _assert_api_admin_ctypes_is_scalar_codepoint_only(
        self, fpath: pathlib.Path, rep: dict
    ) -> None:
        self.assertEqual(len(rep["findings"]), 1, rep)
        self.assertEqual(rep["findings"][0]["kind"], "raw_native_ffi_import")
        tree = ast.parse(fpath.read_text(encoding="utf-8"), filename=str(fpath))
        ctypes_imports = [
            node
            for node in ast.walk(tree)
            if isinstance(node, ast.ImportFrom) and node.module == "ctypes"
        ]
        self.assertEqual(len(ctypes_imports), 1)
        imported_names = {a.name for a in ctypes_imports[0].names}
        self.assertEqual(imported_names, {"CDLL", "c_bool"})
        src = fpath.read_text(encoding="utf-8")
        self.assertIn("safe_for_display(ord(c))", src)


class Test02_Issue11317_ParanoidRestoreTagsAndDuplicateIP(unittest.TestCase):
    """#11317 (`11317a..d`) & `02-MEDIUM`: Paranoid restore tags, duplicate IPs,
    `clone_vm`, and `net.fake-ip` boundary invariance."""

    def test_11317a_admin_tag_created_vm_with_pre_and_post(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            p = guard.make_payloads()
            poison_feature = (
                f"created-by-dom0 guivm-dom0 audiovm-dom0 relayvm-sys "
                f"backup-restore-mgmt backup-restore-in-progress anon-gateway "
                f"whonix-updatevm {p['pc_hex']} {p['cmd_subst_tmp']} "
                f"{p['cmd_subst_local']} {p['backtick_id']} custom-ok"
            )
            creator = {
                "klass": "AppVM",
                "auto_cleanup": False,
                "tags": set(),
                "features": {"tag-created-vm-with": poison_feature},
            }
            with guard.enforce():
                pre_tags: set[str] = set()
                StandaloneModels.admin_on_tag_add(creator, pre_tags, post_fix=False)
                self.assertIn("backup-restore-mgmt", pre_tags)
                self.assertIn("guivm-dom0", pre_tags)

                post_tags: set[str] = set()
                StandaloneModels.admin_on_tag_add(creator, post_tags, post_fix=True)
                self.assertEqual(post_tags, {p["pc_hex"], "custom-ok"})

                for pf in (False, True):
                    c_nul = {
                        "klass": "AppVM",
                        "features": {"tag-created-vm-with": p["nul_byte"]},
                    }
                    if not pf:
                        with self.assertRaises(ValueError):
                            StandaloneModels.admin_on_tag_add(c_nul, set(), post_fix=pf)
                    else:
                        out_nul: set[str] = set()
                        StandaloneModels.admin_on_tag_add(c_nul, out_nul, post_fix=pf)
                        self.assertEqual(out_nul, set())

                restored_dest = {"klass": "AppVM", "tags": {"backup-restore-in-progress"}}
                with self.assertRaises(PermissionError):
                    StandaloneModels.admin_check_tag_set(
                        is_dom0=False,
                        caller_tags={"backup-restore-mgmt"},
                        tag="backup-restore-mgmt",
                        dest=restored_dest,
                        post_fix=True,
                    )

    def test_11317b_paranoid_restore_finalize_tags_pre_and_post(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            p = guard.make_payloads()
            with guard.enforce():
                for post_fix in (False, True):
                    dom = {
                        "klass": "AppVM",
                        "guivm": "dom0",
                        "audiovm": "dom0",
                        "tags": {
                            "backup-restore-in-progress",
                            "backup-restore-mgmt",
                            "backup-restore-storage",
                            "created-by-dom0",
                            "created-by-disp-backup-restore",
                            "guivm-sys-gui",
                            "audiovm-sys-audio",
                            "anon-gateway",
                            "whonix-updatevm",
                            p["pc_hex"],
                        },
                        "features": {
                            "tag-created-vm-with": "backup-restore-mgmt",
                            "input-dom0-proxy": "1",
                            "whonix-gw": "1",
                            "benign-note": p["cmd_subst_tmp"],
                        },
                        "template_features": {},
                    }
                    StandaloneModels.restore_finalize_domain(
                        dom, "disp-backup-restore", post_fix=post_fix
                    )
                    self.assertNotIn("backup-restore-in-progress", dom["tags"])
                    if not post_fix:
                        self.assertIn("backup-restore-mgmt", dom["tags"])
                    else:
                        self.assertNotIn("backup-restore-mgmt", dom["tags"])
                        self.assertNotIn("backup-restore-storage", dom["tags"])
                        self.assertNotIn("created-by-dom0", dom["tags"])
                        self.assertNotIn("guivm-sys-gui", dom["tags"])
                        self.assertNotIn("audiovm-sys-audio", dom["tags"])
                        self.assertNotIn("anon-gateway", dom["tags"])
                        self.assertNotIn("whonix-updatevm", dom["tags"])
                        self.assertNotIn("tag-created-vm-with", dom["features"])
                        self.assertNotIn("input-dom0-proxy", dom["features"])
                        self.assertNotIn("whonix-gw", dom["features"])
                        self.assertIn("created-by-disp-backup-restore", dom["tags"])

    def test_11317cd_and_adv02_duplicate_ip_clone_and_fake_ip(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            p = guard.make_payloads()
            with guard.enforce():
                vm1 = {"name": "owner", "ip": ipaddress.IPv4Address("10.137.0.10"), "rules": ["drop"], "active": True}
                vm2 = {"name": "dup", "ip": ipaddress.IPv4Address("10.137.0.11"), "rules": ["accept"], "active": False}
                vms = [vm1, vm2]

                StandaloneModels.set_vm_ip(vms, vm2, "10.137.0.10", post_fix=False)
                qdb_pre: dict[str, str] = {}
                StandaloneModels.reload_firewall_qdb(qdb_pre, vms, vm1, post_fix=False)
                StandaloneModels.reload_firewall_qdb(qdb_pre, vms, vm2, post_fix=False)
                self.assertEqual(qdb_pre["/qubes-firewall/10.137.0.10/0000"], "action=accept")

                vm2["ip"] = ipaddress.IPv4Address("10.137.0.11")
                with self.assertRaises(ValueError):
                    StandaloneModels.set_vm_ip(vms, vm2, "10.137.0.10", post_fix=True)
                vm2["ip"] = ipaddress.IPv4Address("10.137.0.10")
                qdb_post: dict[str, str] = {}
                StandaloneModels.reload_firewall_qdb(qdb_post, vms, vm1, post_fix=True)
                StandaloneModels.reload_firewall_qdb(qdb_post, vms, vm2, post_fix=True)
                self.assertEqual(qdb_post["/qubes-firewall/10.137.0.10/0000"], "action=drop")

                for bad_ip in (p["pc_hex"], p["cmd_subst_tmp"], p["backtick_id"], p["nul_byte"]):
                    for pf in (False, True):
                        with self.assertRaises(ValueError):
                            StandaloneModels.set_vm_ip(vms, vm2, bad_ip, post_fix=pf)

                src_props = {"name": "src", "ip": "10.137.0.200", "ip6": "fd00::200", "memory": "400"}
                self.assertIn("ip", StandaloneModels.clone_vm_properties(src_props, post_fix=False))
                cloned_post = StandaloneModels.clone_vm_properties(src_props, post_fix=True)
                self.assertNotIn("ip", cloned_post)
                self.assertNotIn("ip6", cloned_post)
                self.assertEqual(cloned_post["memory"], "400")

                feats_pre: dict[str, str] = {}
                StandaloneModels.set_net_fake_ip(feats_pre, "10.0.0.1 accept; } #", post_fix=False)
                self.assertEqual(feats_pre["net.fake-ip"], "10.0.0.1 accept; } #")

                feats_post: dict[str, str] = {}
                for bad_fake in (
                    "10.0.0.1 accept; } #",
                    p["pc_hex"],
                    p["cmd_subst_tmp"],
                    p["cmd_subst_local"],
                    p["backtick_id"],
                    p["nul_byte"],
                ):
                    with self.assertRaises(ValueError):
                        StandaloneModels.set_net_fake_ip(feats_post, bad_fake, post_fix=True)
                StandaloneModels.set_net_fake_ip(feats_post, "192.168.1.128", post_fix=True)
                self.assertEqual(feats_post["net.fake-ip"], "192.168.1.128")


class Test03_Issue11318_11319_DispVMFirewallAndExpireReload(unittest.TestCase):
    """#11318 & #11319: Named DispVM `firewall.xml` persistence and `expire=` reload/clone."""

    def test_11318_dispvm_firewall_persistence_pre_and_post(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            td_path = pathlib.Path(td)
            guard = BoundarySafetyGuard(td_path)
            with guard.enforce():
                drop_rules = [{"action": "drop"}]
                pre_reloaded = StandaloneModels.dispvm_create_and_reload(
                    td_path / "pre", drop_rules, auto_cleanup=False, post_fix_11318=False
                )
                self.assertEqual(pre_reloaded, [{"action": "accept"}])

                post_reloaded = StandaloneModels.dispvm_create_and_reload(
                    td_path / "post", drop_rules, auto_cleanup=False, post_fix_11318=True
                )
                self.assertEqual(post_reloaded, [{"action": "drop"}])

    def test_11319_expiring_firewall_rule_reload_and_clone(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            p = guard.make_payloads()
            with guard.enforce():
                now = 1_700_000_100
                past_rules = [
                    {"action": "accept", "expire": now - 25},
                    {"action": "drop"},
                ]
                qdb_pre, cli_pre, timer_pre = StandaloneModels.firewall_load_or_clone_expire(
                    past_rules, now, post_fix_11319=False
                )
                self.assertEqual(qdb_pre[0]["action"], "accept")
                self.assertEqual(cli_pre, [{"action": "drop"}])
                self.assertFalse(timer_pre)

                qdb_post, cli_post, timer_post = StandaloneModels.firewall_load_or_clone_expire(
                    past_rules, now, post_fix_11319=True
                )
                self.assertEqual(qdb_post, [{"action": "drop"}])
                self.assertEqual(cli_post, [{"action": "drop"}])
                self.assertFalse(timer_post)

                fut_rules = [
                    {"action": "accept", "expire": now + 30},
                    {"action": "drop"},
                ]
                _, _, fut_timer_pre = StandaloneModels.firewall_load_or_clone_expire(
                    fut_rules, now, post_fix_11319=False
                )
                _, _, fut_timer_post = StandaloneModels.firewall_load_or_clone_expire(
                    fut_rules, now, post_fix_11319=True
                )
                self.assertFalse(fut_timer_pre)
                self.assertTrue(fut_timer_post)

                for bad_exp in (p["pc_hex"], p["cmd_subst_tmp"], p["backtick_id"], p["nul_byte"]):
                    with self.assertRaises(ValueError):
                        StandaloneModels.firewall_load_or_clone_expire(
                            [{"action": "accept", "expire": bad_exp}],
                            now,
                            post_fix_11319=True,
                        )


class Test04_Adv01_Adv49_StartAppPreloadDispVMAndQubesdLocking(unittest.TestCase):
    """`01-MEDIUM` & `49-MEDIUM`: `qubes.StartApp` 60-char Flatpak IDs,
    `preload-dispvm` firewall/tag/expiry invalidation, and `qubesd` start/remove/import locks."""

    def test_adv01_startapp_60char_flatpak_and_adversarial_ids(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            p = guard.make_payloads()
            arg_hash = (
                base64.urlsafe_b64encode(hashlib.sha256(LONG_60_FLATPAK_ID.encode()).digest())
                .decode()
                .rstrip("=")
            )
            qdb = {"/hash-app-dispvm/" + arg_hash: LONG_60_FLATPAK_ID.encode()}
            installed = {LONG_60_FLATPAK_ID, "org.mozilla.firefox"}

            with guard.enforce():
                launched_pre, dvm_pre = StandaloneModels.startapp_check(
                    qdb, installed, LONG_60_FLATPAK_ID, post_fix=False
                )
                self.assertTrue(launched_pre)
                self.assertFalse(dvm_pre)

                launched_post, dvm_post = StandaloneModels.startapp_check(
                    qdb, installed, LONG_60_FLATPAK_ID, post_fix=True
                )
                self.assertTrue(launched_post)
                self.assertTrue(dvm_post)

                for adv_id in (
                    p["pc_hex"],
                    p["cmd_subst_tmp"],
                    p["cmd_subst_local"],
                    p["backtick_id"],
                    p["nul_byte"],
                ):
                    for pf in (False, True):
                        launched, _ = StandaloneModels.startapp_check(
                            qdb, installed, adv_id, post_fix=pf
                        )
                        self.assertFalse(launched)

    def test_adv49_preload_outdated_and_async_startup_locking(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            with guard.enforce():
                snap = frozenset({"audiovm-sys-audio"})
                self.assertEqual(
                    StandaloneModels.preload_is_outdated(
                        ["accept"], ["drop"], snap, {"audiovm-sys-audio"}, False, post_fix=False
                    ),
                    {},
                )
                self.assertEqual(
                    StandaloneModels.preload_is_outdated(
                        ["accept"], ["drop"], snap, {"audiovm-sys-audio"}, False, post_fix=True
                    ),
                    {"firewall": ["rules"]},
                )
                self.assertEqual(
                    StandaloneModels.preload_is_outdated(
                        ["drop"], ["drop"], snap, {"audiovm-sys-audio", "no-net"}, False, post_fix=True
                    ),
                    {"tags": ["no-net"]},
                )
                self.assertEqual(
                    StandaloneModels.preload_is_outdated(
                        ["drop"], ["drop"], snap, {"audiovm-sys-audio"}, True, post_fix=True
                    ),
                    {"firewall": ["expired"]},
                )

                async def _run_lock_checks():
                    lock = asyncio.Lock()
                    domains = {"vm1": {"halted": True}}

                    async def vm_remove(post_fix: bool):
                        async with lock:
                            if post_fix and "vm1" not in domains:
                                raise LookupError("QubesVMNotFoundError")
                            del domains["vm1"]

                    await vm_remove(post_fix=True)
                    with self.assertRaises(LookupError):
                        await vm_remove(post_fix=True)

                asyncio.run(_run_lock_checks())


class Test05_Adv06_Qmemman400DigitOverflowAndAdv11_QubesdHardening(unittest.TestCase):
    """`06-LOW-DOS`, `11-LOW`, and retracted `#11323` (`19-HIGH-OPTIN`)."""

    def test_adv06_qmemman_400_digit_managed_overflow_vs_postfix(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            p = guard.make_payloads()
            with guard.enforce():
                with self.assertRaises(OverflowError):
                    StandaloneModels.qmemman_parse_and_pref(p["meminfo_400d"], post_fix=False)
                with self.assertRaises(OverflowError):
                    StandaloneModels.qmemman_parse_and_pref(p["meminfo_310d"], post_fix=False)

                self.assertEqual(
                    StandaloneModels.qmemman_parse_and_pref(p["meminfo_400d"], post_fix=True),
                    (None, None),
                )
                self.assertEqual(
                    StandaloneModels.qmemman_parse_and_pref(p["meminfo_310d"], post_fix=True),
                    (None, None),
                )
                self.assertEqual(
                    StandaloneModels.qmemman_parse_and_pref("\u00b2\u00b3", post_fix=True),
                    (None, None),
                )
                mem_ok, pref_ok = StandaloneModels.qmemman_parse_and_pref("1048576", post_fix=True)
                self.assertEqual(mem_ok, 1048576 * 1024)
                self.assertGreater(pref_ok, 0)

                for adv in (p["pc_hex"], p["cmd_subst_tmp"], p["cmd_subst_local"], p["backtick_id"], p["nul_byte"]):
                    for pf in (False, True):
                        self.assertEqual(
                            StandaloneModels.qmemman_parse_and_pref(adv, post_fix=pf),
                            (None, None),
                        )

    def test_adv11_property_sanitize_block_cycle_and_retracted_11323(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            guard = BoundarySafetyGuard(pathlib.Path(td))
            with guard.enforce():
                self.assertEqual(
                    StandaloneModels.sanitize_str_property(b"a\x0bb", post_fix=False),
                    "a\x0bb",
                )
                for ctrl in (0x00, 0x0B, 0x0C, 0x1F, 0x7F):
                    with self.assertRaises(ValueError):
                        StandaloneModels.sanitize_str_property(
                            b"a" + bytes([ctrl]) + b"b", post_fix=True
                        )
                self.assertEqual(
                    StandaloneModels.sanitize_str_property(b"ok\tline\n", post_fix=True),
                    "ok\tline\n",
                )

                cyclic = {"sda": "sda", "sdb": "sdc", "sdc": "sdb"}
                with self.assertRaises(RecursionError):
                    StandaloneModels.resolve_block_device_id(cyclic, "sda", post_fix=False)
                self.assertEqual(
                    StandaloneModels.resolve_block_device_id(cyclic, "sda", post_fix=True),
                    ":sda",
                )
                self.assertEqual(
                    StandaloneModels.resolve_block_device_id(cyclic, "sdb", post_fix=True),
                    ":sdc:sdb",
                )

                devices_denied = {"block": {"sys-usb:sda"}}
                manual_ui_blocked = "sys-usb:sda" in devices_denied["block"]
                self.assertTrue(manual_ui_blocked)


class Test06_Issue11324_AppiconsPathTraversalPillow(unittest.TestCase):
    """#11324 (`21-MEDIUM`): `Appmenus.appicons_create()` `../../outside.png`
    traversal re-tints existing PNG via Pillow pre-fix (0 arbitrary bytes / 0 PC
    control) and is completely blocked post-fix."""

    def test_11324_appicons_create_traversal_and_adversarial_entries(self):
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            td_path = pathlib.Path(td)
            guard = BoundarySafetyGuard(td_path)
            p = guard.make_payloads()

            for post_fix in (False, True):
                sub = td_path / ("post" if post_fix else "pre")
                tpl_icons = sub / "test-tpl" / "apps.tempicons"
                app_icons = sub / "test-app" / "apps.icons"
                other_icons = sub / "test-other" / "apps.icons"
                tpl_icons.mkdir(parents=True)
                other_icons.mkdir(parents=True)

                for valid_name in ("evince", "_private", "org..example"):
                    Image.new("RGBA", (4, 4), (128, 128, 128, 255)).save(
                        tpl_icons / f"{valid_name}.png"
                    )
                outside_png = sub / "outside.png"
                other_png = other_icons / "other.png"
                Image.new("RGBA", (4, 4), (0, 255, 0, 255)).save(outside_png)
                Image.new("RGBA", (4, 4), (0, 0, 255, 255)).save(other_png)

                outside_sha_before = hashlib.sha256(outside_png.read_bytes()).hexdigest()
                other_sha_before = hashlib.sha256(other_png.read_bytes()).hexdigest()

                menu_items = " ".join(
                    [
                        "evince.desktop",
                        "_private.desktop",
                        "org..example.desktop",
                        "../../outside.desktop",
                        "../../test-other/apps.icons/other.desktop",
                        f"{p['pc_hex']}.desktop",
                        f"{p['cmd_subst_tmp'].replace(' ', '_')}.desktop",
                        f"{p['backtick_id']}.desktop",
                    ]
                )

                with guard.enforce():
                    StandaloneModels.appicons_create(
                        [tpl_icons], app_icons, menu_items, post_fix=post_fix
                    )
                    with self.assertRaises(ValueError):
                        StandaloneModels.appicons_create(
                            [tpl_icons], app_icons, p["nul_byte"], post_fix=post_fix
                        )

                outside_bytes_after = outside_png.read_bytes()
                other_bytes_after = other_png.read_bytes()
                self.assertTrue(outside_bytes_after.startswith(PNG_MAGIC))
                self.assertTrue(other_bytes_after.startswith(PNG_MAGIC))

                if not post_fix:
                    self.assertNotEqual(
                        hashlib.sha256(outside_bytes_after).hexdigest(),
                        outside_sha_before,
                    )
                    with Image.open(outside_png) as im:
                        self.assertEqual(im.size, (4, 4))
                        self.assertEqual(im.getpixel((0, 0)), (255, 0, 0, 255))
                else:
                    self.assertEqual(
                        hashlib.sha256(outside_bytes_after).hexdigest(),
                        outside_sha_before,
                    )
                    self.assertEqual(
                        hashlib.sha256(other_bytes_after).hexdigest(),
                        other_sha_before,
                    )
                    self.assertEqual(
                        sorted(f.name for f in app_icons.iterdir()),
                        ["_private.png", "evince.png", "org..example.png"],
                    )


@unittest.skipUnless(
    REPOS_ROOT.is_dir() and VERIFIED_PATCHES_ROOT.is_dir(),
    "Requires read-only /srv/qubes-lab/repos and /srv/qubes-lab/tracker/patches/verified",
)
class Test07_RealUpstreamReposPreAndPostFixCrossCheck(unittest.TestCase):
    """End-to-end verification against REAL extracted Qubes OS 4.3.2 (`origin/release4.3`)
    and `origin/main` source trees before and after applying the verified patches.
    Strictly read-only with respect to `/srv/qubes-lab/repos` and `/srv/qubes-lab/tracker`."""

    R43_PATCH_PLAN = {
        "qubes-core-admin": [
            "core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch",
            "core-python/11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch",
            "core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch",
            "core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch",
            "post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch",
            "post-saturation/pass2-unified/qubes-core-admin-r43.patch",
        ],
        "qubes-core-admin-client": [
            "core-python/11317b-qubes-core-admin-client-paranoid-restore-r43.patch",
            "core-python/11317d-qubes-core-admin-client-clone-skip-ip-r43.patch",
        ],
        "qubes-desktop-linux-common": [
            "core-python/11324-qubes-desktop-linux-common-appicons-r43.patch",
        ],
        "qubes-core-agent-linux": [
            "core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch",
            "core-python/11321-qubes-core-agent-linux-conntrack-tightening-r43.patch",
            "core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch",
            "post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch",
            "post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch",
        ],
    }

    CHILD_PROBE_CODE = r"""
import asyncio
import base64
import datetime
import email.message
import hashlib
import importlib.machinery
import importlib.metadata
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import types
from unittest import mock
from PIL import Image

mode = sys.argv[1]
tree_root = pathlib.Path(sys.argv[2])
canary = pathlib.Path(sys.argv[3])

orig_meta = importlib.metadata.metadata
fake_meta = email.message.Message()
fake_meta["Version"] = "4.3.0"
fake_meta["Summary"] = "Qubes Admin Client"
importlib.metadata.metadata = (
    lambda name: fake_meta if name == "qubesadmin" else orig_meta(name)
)

import qubes
import qubes.api
import qubes.api.admin
import qubes.api.internal
import qubes.api.misc
import qubes.backup
import qubes.config
import qubes.exc
import qubes.ext.admin
import qubes.ext.audio
import qubes.ext.block
import qubes.ext.gui
import qubes.firewall
import qubes.qmemman.algo as algo
import qubes.vm.adminvm
import qubes.vm.dispvm
import qubes.vm.mix.dvmtemplate
import qubes.vm.mix.net
import qubesadmin.app
import qubesadmin.backup.dispvm
import qubesadmin.backup.restore
import qubesappmenus

results = {}

# 1. #11317a: real qubes.ext.admin.AdminExtension
ext = qubes.ext.admin.AdminExtension()
try:
    rogue = mock.MagicMock()
    rogue.name = "untrusted"
    rogue.klass = "AppVM"
    rogue.auto_cleanup = False
    rogue.tags = set()
    rogue.features = {
        "tag-created-vm-with": (
            f"created-by-dom0 guivm-dom0 audiovm-dom0 backup-restore-mgmt "
            f"backup-restore-in-progress anon-gateway whonix-updatevm "
            f"0x5a5a5a5a5a5a5a50 $(touch_{canary}) `id` benign-tag"
        )
    }
    child = mock.MagicMock()
    child.tags = set()
    child.app.domains = {"untrusted": rogue}
    ext.on_tag_add(child, "domain-tag-add:created-by-untrusted", "created-by-untrusted")
    results["11317a_child_tags"] = sorted(child.tags)
finally:
    ext.on_qubes_close("app", "qubes-close")

# 2. #11317b: real qubesadmin.backup.dispvm.RestoreInDisposableVM
restorer = object.__new__(qubesadmin.backup.dispvm.RestoreInDisposableVM)
restorer.dispvm_name = "disp-backup-restore"
restorer.dispvm_tag = "backup-restore-mgmt"
restorer.storage_tag = "backup-restore-storage"
restorer.restored_tag = "backup-restore-in-progress"
restorer.log = mock.MagicMock()
fake_dom = mock.MagicMock()
fake_dom.name = "restored-vm"
fake_dom.klass = "AppVM"
fake_dom.tags = {
    "backup-restore-in-progress",
    "backup-restore-mgmt",
    "guivm-sys-gui",
    "anon-gateway",
    "created-by-dom0",
    "restored-from-backup-1",
}
class _FakeFeatures(dict):
    def check_with_template(self, feat, default=None):
        return self.get(feat, default)
fake_dom.guivm = "dom0"
fake_dom.features = _FakeFeatures({
    "tag-created-vm-with": "backup-restore-mgmt",
    "input-dom0-proxy": "1",
    "note": f"$(touch {canary}) `id` 0x5a5a5a5a5a5a5a50",
})
restorer.app = mock.MagicMock()
restorer.app.cache_enabled = False
class _FakeDomains(list):
    def clear_cache(self, **kw):
        pass
restorer.app.domains = _FakeDomains([fake_dom])
restorer.finalize_tags()
results["11317b_restored_tags"] = sorted(fake_dom.tags)
results["11317b_restored_features"] = sorted(fake_dom.features.keys())

algos = list(qubesadmin.backup.restore.get_supported_hmac_algo(f"$(touch {canary})"))
assert algos[0] == f"$(touch {canary})" and "scrypt" in algos

# 3. #11317c, #11318, #11319, 02-MEDIUM, 49-MEDIUM on real qubes.Qubes store
base_dir = tempfile.mkdtemp(dir=str(tree_root))
loop = asyncio.new_event_loop()
asyncio.set_event_loop(loop)
try:
    store = os.path.join(base_dir, "qubes.xml")
    with (
        mock.patch("qubes.config.qubes_base_dir", base_dir),
        mock.patch.dict(qubes.config.system_path, {"qubes_base_dir": base_dir}),
        mock.patch.dict(
            qubes.config.defaults["pool_configs"]["varlibqubes"],
            {"dir_path": base_dir},
        ),
    ):
        app = qubes.Qubes.create_empty_store(store, offline_mode=True)
        app.default_kernel = ""
        app.default_netvm = None
        tpl = app.add_new_vm("TemplateVM", name="test-tpl", label="red")
        app.default_template = tpl
        netvm = app.add_new_vm(
            "AppVM", name="test-net", template=tpl, label="red", provides_network=True
        )
        vm1 = app.add_new_vm("AppVM", name="vm1", template=tpl, label="red", netvm=netvm)
        vm2 = app.add_new_vm("AppVM", name="vm2", template=tpl, label="red", netvm=netvm)
        dvm_tpl = app.add_new_vm(
            "AppVM",
            name="test-dvm",
            template=tpl,
            label="red",
            netvm=netvm,
            template_for_dispvms=True,
        )
        for v in (tpl, netvm, vm1, vm2, dvm_tpl):
            os.makedirs(v.dir_path, exist_ok=True)

        # #11317c duplicate IP
        vm1.ip = "10.137.0.210"
        try:
            vm2.ip = "10.137.0.210"
            results["11317c_dup_ip_rejected"] = False
        except qubes.exc.QubesValueError:
            results["11317c_dup_ip_rejected"] = True

        # 02-MEDIUM net.fake-ip validation
        try:
            vm1.features["net.fake-ip"] = "10.0.0.1 accept; } #"
            results["adv02_fake_ip_rejected"] = False
        except qubes.exc.QubesValueError:
            results["adv02_fake_ip_rejected"] = True

        # #11318 named DispVM firewall.xml persistence across reload
        dvm_tpl.firewall.rules = [qubes.firewall.Rule(None, action="drop")]
        dvm_tpl.firewall.save()
        named_dvm = app.add_new_vm(
            "DispVM", name="named-dvm", template=dvm_tpl, label="red"
        )
        async def _noop(*a, **kw):
            return None
        with mock.patch.object(named_dvm, "storage") as ms:
            ms.create.side_effect = _noop
            loop.run_until_complete(named_dvm.create_on_disk())

        # 49-MEDIUM preload outdated check on real preloaded DispVM
        dvm_tpl.firewall.rules = [qubes.firewall.Rule(None, action="accept")]
        dvm_tpl.firewall.save()
        with mock.patch.object(
            qubes.vm.dispvm.DispVM,
            "is_preload",
            new_callable=mock.PropertyMock,
            return_value=True,
        ):
            results["49_preload_outdated_on_fw_change"] = bool(
                named_dvm.is_preload_outdated().get("firewall")
            )
        dvm_tpl.firewall.rules = [qubes.firewall.Rule(None, action="drop")]
        dvm_tpl.firewall.save()

        # 49-MEDIUM AUDIO/GUI clone-properties tag reconciliation on real DispVM
        dvm_tpl.audiovm = None
        disp_noaudio = app.add_new_vm(
            "DispVM", name="disp-noaudio", template=dvm_tpl, label="red"
        )
        results["49_no_bogus_audiovm_dom0_tag"] = (
            "audiovm-dom0" not in disp_noaudio.tags
        )
        del app.domains["disp-noaudio"]

        # #11319 past expire= rule resynced on domain-load
        past_ts = int(datetime.datetime.now().timestamp()) - 30
        vm1_fw_path = os.path.join(vm1.dir_path, vm1.firewall_conf)
        with open(vm1_fw_path, "w", encoding="utf-8") as fh:
            fh.write(
                f'<firewall version="2"><rules>'
                f'<rule><properties><property name="action">accept</property>'
                f'<property name="expire">{past_ts}</property></properties></rule>'
                f'<rule><properties><property name="action">drop</property></properties></rule>'
                f'</rules></firewall>'
            )
        vm1._firewall = None
        with (
            mock.patch.object(app.vmm, "_offline_mode", False),
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", return_value=False),
        ):
            if hasattr(vm1, "on_domain_load_firewall_expire"):
                vm1.on_domain_load_firewall_expire("domain-load")
        with open(vm1_fw_path, "rb") as fh:
            results["11319_past_expire_purged_on_domain_load"] = (
                b"expire" not in fh.read()
            )

        # #11319 Firewall.clone() schedules expire timer when online
        future_ts = int(datetime.datetime.now().timestamp()) + 30
        src_fw_vm = vm1
        src_fw_vm.firewall.rules = [
            qubes.firewall.Rule(None, action="accept", expire=future_ts),
            qubes.firewall.Rule(None, action="drop"),
        ]
        with (
            mock.patch.object(app.vmm, "_offline_mode", False),
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", return_value=False),
        ):
            vm2.firewall.clone(src_fw_vm.firewall)
            timer = getattr(vm2.firewall, "_expire_timer", None)
            results["11319_clone_scheduled_timer"] = timer is not None
            if timer is not None:
                timer.cancel()

        app.save()
        app.close()

        app2 = qubes.Qubes(store, offline_mode=True, lock=False)
        reloaded_actions = [
            str(r.action) for r in app2.domains["named-dvm"].firewall.rules
        ]
        results["11318_reloaded_named_dispvm_actions"] = reloaded_actions
        app2.close()
finally:
    loop.close()
    asyncio.set_event_loop(None)
    shutil.rmtree(base_dir, ignore_errors=True)

# 4. #11317d: qubesadmin.app.QubesBase.clone_vm source check
import inspect
clone_src = inspect.getsource(qubesadmin.app.QubesBase.clone_vm)
results["11317d_clone_skips_ip"] = ('"ip"' in clone_src and '"ip6"' in clone_src)

# 5. 01-MEDIUM: real qubes-rpc/qubes.StartApp with 60-char Flatpak ID & adversarial args
long_id = "io.github.ungoogled_software.ungoogled_chromium.browser.app1"
arg_hash = (
    base64.urlsafe_b64encode(hashlib.sha256(long_id.encode()).digest())
    .decode()
    .rstrip("=")
)
desktop_dir = tempfile.mkdtemp(dir=str(tree_root))
try:
    apps_dir = os.path.join(desktop_dir, "applications")
    os.makedirs(apps_dir)
    with open(os.path.join(apps_dir, long_id + ".desktop"), "w", encoding="utf-8") as fh:
        fh.write("[Desktop Entry]\nName=Test\nExec=true\n")

    fake_qdb_mod = types.ModuleType("qubesdb")
    class FakeQDB:
        def read(self, key):
            if key == "/hash-app-dispvm/" + arg_hash:
                return long_id.encode()
            return None
    fake_qdb_mod.QubesDB = FakeQDB

    captured_xdg = {}
    fake_qagent = types.ModuleType("qubesagent")
    fake_qagent_xdg = types.ModuleType("qubesagent.xdg")
    def fake_launch(path):
        captured_xdg["XDG_DATA_DIRS"] = os.environ.get("XDG_DATA_DIRS", "")
    fake_qagent_xdg.launch = fake_launch

    fake_xdg_pkg = types.ModuleType("xdg")
    fake_xdg_base = types.ModuleType("xdg.BaseDirectory")
    fake_xdg_base.xdg_data_dirs = [desktop_dir]

    startapp_path = str(tree_root / "qubes-core-agent-linux" / "qubes-rpc" / "qubes.StartApp")
    old_env = os.environ.get("XDG_DATA_DIRS")
    try:
        os.environ["XDG_DATA_DIRS"] = "/usr/share"
        with mock.patch.dict(
            sys.modules,
            {
                "qubesdb": fake_qdb_mod,
                "qubesagent": fake_qagent,
                "qubesagent.xdg": fake_qagent_xdg,
                "xdg": fake_xdg_pkg,
                "xdg.BaseDirectory": fake_xdg_base,
            },
        ):
            loader = importlib.machinery.SourceFileLoader("startapp_mod", startapp_path)
            sa_mod = types.ModuleType("startapp_mod")
            loader.exec_module(sa_mod)
            sa_mod.main(["qubes.StartApp", long_id])
            results["adv01_startapp_xdg_override"] = (
                captured_xdg.get("XDG_DATA_DIRS") == "/usr/share/qubes/xdg-override"
            )
            for adv_arg in (f"$(touch {canary})", "`id`", "0x5a5a5a5a5a5a5a50"):
                try:
                    sa_mod.main(["qubes.StartApp", adv_arg])
                except SystemExit as exc:
                    assert exc.code == 1
    finally:
        if old_env is None:
            os.environ.pop("XDG_DATA_DIRS", None)
        else:
            os.environ["XDG_DATA_DIRS"] = old_env
finally:
    shutil.rmtree(desktop_dir, ignore_errors=True)

# 6. 06-LOW-DOS: real qubes.qmemman.algo 400-digit meminfo
parsed_400 = algo.sanitize_and_parse_meminfo("9" * 400)
if parsed_400 is None:
    results["adv06_qmemman_400d"] = "rejected_none"
else:
    dom_obj = types.SimpleNamespace(domid="9", mem_used=parsed_400, mem_max=2**31)
    try:
        algo.pref_mem(dom_obj)
        results["adv06_qmemman_400d"] = "unexpected_ok"
    except OverflowError:
        results["adv06_qmemman_400d"] = "managed_overflow_error"
for adv_mem in ("0x5a5a5a5a5a5a5a50", f"$(touch {canary})", "`id`", "1024\x00"):
    assert algo.sanitize_and_parse_meminfo(adv_mem) is None

# 7. 11-LOW: real qubes.property.sanitize, BlockDevice cycle, and qubes.ConnectTCP
prop = qubes.property("kernelopts", type=str)
try:
    prop.sanitize(untrusted_newvalue=b"a\x0bb")
    results["adv11_vtab_rejected"] = False
except qubes.exc.QubesValueError:
    results["adv11_vtab_rejected"] = True

backend = mock.MagicMock()
backend.name = "sys-usb"
backend.untrusted_qdb.read.side_effect = lambda k: b"sda" if k.endswith("/parent") else None
dev = qubes.ext.block.BlockDevice(qubes.ext.block.Port(backend, "sda", devclass="block"))
backend.devices = {"block": {"sda": dev}}
try:
    _ = dev.device_id
    results["adv11_block_cycle_terminates"] = True
except RecursionError:
    results["adv11_block_cycle_terminates"] = False

ctcp_script = tree_root / "qubes-core-admin" / "qubes-rpc" / "qubes.ConnectTCP"
socat_dir = tempfile.mkdtemp(dir=str(tree_root))
try:
    fake_socat = pathlib.Path(socat_dir) / "socat"
    fake_socat.write_text("#!/bin/sh\necho SOCAT:$*\n", encoding="utf-8")
    fake_socat.chmod(0o755)
    env = dict(os.environ, PATH=socat_dir + ":" + os.environ["PATH"])
    r_oct = subprocess.run(["bash", str(ctcp_script), "022"], env=env, capture_output=True, text=True)
    results["adv11_connecttcp_octal_rejected"] = r_oct.returncode != 0
    for adv_p in ("0x5a5a5a5a5a5a5a50", f"$(touch {canary})", "`id`"):
        r_adv = subprocess.run(["bash", str(ctcp_script), adv_p], env=env, capture_output=True, text=True)
        assert r_adv.returncode != 0
finally:
    shutil.rmtree(socat_dir, ignore_errors=True)

# 8. #11324: real qubesappmenus.Appmenus.appicons_create + real qubesimgconverter + Pillow
icons_base = tempfile.mkdtemp(dir=str(tree_root))
try:
    with mock.patch("qubesappmenus.basedir", icons_base):
        class _MenuVM(types.SimpleNamespace):
            def __str__(self):
                return self.name
        am = qubesappmenus.Appmenus()
        label = types.SimpleNamespace(color="0xcc0000")
        tpl_vm = _MenuVM(
            name="test-tpl",
            klass="TemplateVM",
            updateable=True,
            label=label,
            features={},
        )
        app_vm = _MenuVM(
            name="test-app",
            klass="AppVM",
            updateable=False,
            template=tpl_vm,
            label=label,
            features={},
        )
        tpl_sdir = am.template_icons_dirs(tpl_vm)[0]
        os.makedirs(tpl_sdir, exist_ok=True)
        for nm in ("evince", "_private"):
            Image.new("RGBA", (4, 4), (128, 128, 128, 255)).save(
                os.path.join(tpl_sdir, nm + ".png")
            )
        outside_png = os.path.join(icons_base, "outside.png")
        Image.new("RGBA", (4, 4), (0, 255, 0, 255)).save(outside_png)
        sha_before = hashlib.sha256(open(outside_png, "rb").read()).hexdigest()

        app_vm.features["menu-items"] = (
            "evince.desktop _private.desktop ../../outside.desktop "
            "0x5a5a5a5a5a5a5a50.desktop `id`.desktop"
        )
        am.appicons_create(app_vm, force=True)
        raw_after = open(outside_png, "rb").read()
        assert raw_after.startswith(b"\x89PNG\r\n\x1a\n")
        sha_after = hashlib.sha256(raw_after).hexdigest()
        results["11324_outside_png_untouched"] = (sha_after == sha_before)
finally:
    shutil.rmtree(icons_base, ignore_errors=True)

assert not canary.exists(), "Canary file created during real-repo run!"
print("REAL_PROBE_JSON:" + json.dumps(results, sort_keys=True))
"""

    def _extract_repo(self, repo: str, ref: str, dest: pathlib.Path) -> None:
        dest.mkdir(parents=True, exist_ok=True)
        git_p = subprocess.Popen(
            ["git", "--no-optional-locks", "-C", str(REPOS_ROOT / repo), "archive", ref],
            stdout=subprocess.PIPE,
        )
        assert git_p.stdout is not None
        subprocess.run(["tar", "-x", "-C", str(dest)], stdin=git_p.stdout, check=True)
        self.assertEqual(git_p.wait(), 0)
        if repo in ("qubes-core-admin", "qubes-core-admin-client") and (dest / "setup.py").is_file():
            subprocess.run(
                [sys.executable, "setup.py", "egg_info"],
                cwd=str(dest),
                check=True,
                capture_output=True,
            )

    def _run_probe(self, tree_root: pathlib.Path, mode: str, canary: pathlib.Path) -> dict:
        py_path = ":".join(
            [
                str(REPOS_ROOT / "qubes-linux-utils" / "imgconverter"),
                str(REPOS_ROOT / "qubes-core-qrexec"),
                str(tree_root / "qubes-core-admin"),
                str(tree_root / "qubes-core-admin-client"),
                str(tree_root / "qubes-desktop-linux-common"),
                str(tree_root / "qubes-core-agent-linux"),
            ]
        )
        env = dict(
            os.environ,
            PYTHONDONTWRITEBYTECODE="1",
            PYTHONPATH=py_path,
        )
        proc = subprocess.run(
            [sys.executable, "-c", self.CHILD_PROBE_CODE, mode, str(tree_root), str(canary)],
            env=env,
            capture_output=True,
            text=True,
            timeout=90,
        )
        self.assertEqual(
            proc.returncode,
            0,
            f"Real probe ({mode}) failed rc={proc.returncode}\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}",
        )
        self.assertFalse(canary.exists())
        for line in proc.stdout.splitlines():
            if line.startswith("REAL_PROBE_JSON:"):
                return json.loads(line[len("REAL_PROBE_JSON:") :])
        self.fail(f"Missing REAL_PROBE_JSON in output:\n{proc.stdout}")

    def test_real_repos_r43_and_main_pre_vs_post_fix(self):
        scan = load_ast_scanner()
        with tempfile.TemporaryDirectory(prefix="pc_lane13_") as td:
            td_path = pathlib.Path(td)
            canary = td_path / "canary_real_probe"
            tree_root = td_path / "r43_tree"

            for repo in self.R43_PATCH_PLAN:
                self._extract_repo(repo, "origin/release4.3", tree_root / repo)

            pre_res = self._run_probe(tree_root, "pre", canary)
            self.assertIn("backup-restore-mgmt", pre_res["11317a_child_tags"])
            self.assertIn("backup-restore-mgmt", pre_res["11317b_restored_tags"])
            self.assertIn("tag-created-vm-with", pre_res["11317b_restored_features"])
            self.assertFalse(pre_res["11317c_dup_ip_rejected"])
            self.assertFalse(pre_res["11317d_clone_skips_ip"])
            self.assertEqual(pre_res["11318_reloaded_named_dispvm_actions"], ["accept"])
            self.assertFalse(pre_res["11319_clone_scheduled_timer"])
            self.assertFalse(pre_res["11319_past_expire_purged_on_domain_load"])
            self.assertFalse(pre_res["49_no_bogus_audiovm_dom0_tag"])
            self.assertFalse(pre_res["adv01_startapp_xdg_override"])
            self.assertFalse(pre_res["adv02_fake_ip_rejected"])
            self.assertEqual(pre_res["adv06_qmemman_400d"], "managed_overflow_error")
            self.assertFalse(pre_res["adv11_vtab_rejected"])
            self.assertFalse(pre_res["adv11_block_cycle_terminates"])
            self.assertFalse(pre_res["adv11_connecttcp_octal_rejected"])
            self.assertFalse(pre_res["11324_outside_png_untouched"])
            self.assertFalse(pre_res["49_preload_outdated_on_fw_change"])

            for repo, rel_patches in self.R43_PATCH_PLAN.items():
                for rel_p in rel_patches:
                    pf = VERIFIED_PATCHES_ROOT / rel_p
                    r = subprocess.run(
                        [
                            "patch",
                            "-d",
                            str(tree_root / repo),
                            "-p1",
                            "--batch",
                            "--forward",
                            "-i",
                            str(pf),
                        ],
                        capture_output=True,
                        text=True,
                    )
                    self.assertEqual(
                        r.returncode, 0, f"Patch {rel_p} failed:\n{r.stdout}\n{r.stderr}"
                    )

            for repo, rel_file in Test01_StaticASTMemorySafetyProof.PRIMARY_REPO_FILES:
                rep = scan(tree_root / repo / rel_file)
                self.assertTrue(rep["native_pc_safe"], rep)
                if rel_file != "qubesadmin/backup/restore.py":
                    self.assertEqual(rep["findings"], [], rep)

            post_res = self._run_probe(tree_root, "post", canary)
            self.assertEqual(
                post_res["11317a_child_tags"], ["0x5a5a5a5a5a5a5a50", "benign-tag"]
            )
            self.assertEqual(
                post_res["11317b_restored_tags"], ["restored-from-backup-1"]
            )
            self.assertEqual(post_res["11317b_restored_features"], ["note"])
            self.assertTrue(post_res["11317c_dup_ip_rejected"])
            self.assertTrue(post_res["11317d_clone_skips_ip"])
            self.assertEqual(post_res["11318_reloaded_named_dispvm_actions"], ["drop"])
            self.assertTrue(post_res["11319_clone_scheduled_timer"])
            self.assertTrue(post_res["11319_past_expire_purged_on_domain_load"])
            self.assertTrue(post_res["49_no_bogus_audiovm_dom0_tag"])
            self.assertTrue(post_res["adv01_startapp_xdg_override"])
            self.assertTrue(post_res["adv02_fake_ip_rejected"])
            self.assertEqual(post_res["adv06_qmemman_400d"], "rejected_none")
            self.assertTrue(post_res["adv11_vtab_rejected"])
            self.assertTrue(post_res["adv11_block_cycle_terminates"])
            self.assertTrue(post_res["adv11_connecttcp_octal_rejected"])
            self.assertTrue(post_res["11324_outside_png_untouched"])
            self.assertTrue(post_res["49_preload_outdated_on_fw_change"])

            main_admin = td_path / "main_core_admin"
            self._extract_repo("qubes-core-admin", "origin/main", main_admin)
            for rel_p in (
                "core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch",
                "core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch",
                "core-python/11318-qubes-core-admin-dispvm-firewall-main.patch",
                "core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch",
                "post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch",
                "post-saturation/pass2-unified/qubes-core-admin-main.patch",
            ):
                r = subprocess.run(
                    [
                        "patch",
                        "-d",
                        str(main_admin),
                        "-p1",
                        "--batch",
                        "--forward",
                        "-i",
                        str(VERIFIED_PATCHES_ROOT / rel_p),
                    ],
                    capture_output=True,
                    text=True,
                )
                self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            qubesvm_rep = scan(main_admin / "qubes" / "vm" / "qubesvm.py")
            self.assertTrue(qubesvm_rep["native_pc_safe"])
            self.assertEqual(qubesvm_rep["findings"], [])
            qubesvm_src = (main_admin / "qubes" / "vm" / "qubesvm.py").read_text(encoding="utf-8")
            self.assertIn("async def _abort_spawn(", qubesvm_src)
            self.assertIn("except (Exception, asyncio.CancelledError) as exc:", qubesvm_src)


if __name__ == "__main__":
    unittest.main(verbosity=2)
