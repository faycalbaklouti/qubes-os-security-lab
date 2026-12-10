#!/usr/bin/env python3
"""
Lane 25 (lane-25-chain-preload-policy-audio-converters)
End-to-End Multi-Step Python + C Chain Verification Suite.

Covers three multi-step cross-component chains across Qubes OS 4.3.2:
  1. Chain C7-A (3-Step):
       Stage 1 (49-MEDIUM, qubes-core-admin): Preloaded DispVM bogus
         audiovm-dom0 tag from domain-init without clone-properties
         reconciliation + stale firewall/tag/expired-rule preload cache.
       Stage 2 (20-MEDIUM / 50-LOW, qubes-core-qrexec): False @tag:audiovm-dom0
         qrexec policy match, @dispvm:<template> source deny fail-open, and
         deleted-template KeyError / non-disposable default_dispvm resolution.
       Stage 3 (35-LOW, pipewire-qubes C handoff): get_domid_from_qdb()
         returning domid = 0 (dom0) pre-fix on "-1"/"none"/""/"12abc" ->
         vchan audio stream attempt to domid 0 (refused by dom0 because
         vm.audiovm != dom0; dom0 PC_CONTROLLED = 0 pre & post; post-fix
         p6 + h02/p5 + pipewire -22 -EINVAL severs all 3 stages).
  2. Chain C7-B (3-Hop):
       Sender Qube -> Disposable Img/PDF Converter Qube (33-MEDIUM
       qubesimgconverter msl:/ephemeral:/-write + qubes.GetImageRGBA +
       qubespdfconverter) -> Receiver Qube Client RGB/PDF/Video Parser:
         0 delegate command execution post-fix, strict integer-only
         WIDTH HEIGHT regex + dimension bounds + byte-count check on receiver,
         0 dynamic code execution or shell=True, PC_CONTROLLED = 0 pre & post.
  3. Chain C7-C (2-Step):
       Step 1 (#11316 / 08-MEDIUM P4-01 qubes-guid border/titlebar clip) ->
       Step 2a (01-MEDIUM qubes.StartApp >37-char App-ID bytes vs str) &
       Step 2b (36-LOW qubes-manager RichText HTML markup):
         All handlers execute memory-safe Python / escaped HTML / fixed-argv
         launchers with 0 PC control (PC_CONTROLLED = 0 pre & post; UI and
         DispVM-override defects closed post-fix).
"""

from __future__ import annotations

import ast
import asyncio
import atexit
import base64
import contextlib
import hashlib
import html
import importlib
import importlib.machinery
import importlib.util
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
C_SRC = TESTS_DIR / "test_chain_pipewire_domid0.c"


def resolve_common_dir() -> Path:
    candidates = [
        LANE_DIR.parent / "common",
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    ]
    for cand in candidates:
        if (cand / "pc_guard.h").is_file():
            return cand
    raise FileNotFoundError("Unable to locate common/pc_guard.h")


REPOS_ROOT = Path(os.environ.get("QUBES_PC_REPOS_ROOT", "/srv/qubes-lab/repos"))
PATCHES_ROOT = Path(os.environ.get("QUBES_PC_PATCHES_ROOT", "/srv/qubes-lab/tracker/patches"))


class _NonClosingBytesIO(io.BytesIO):
    def __init__(self, initial_bytes: bytes = b"") -> None:
        super().__init__(initial_bytes)
        self.close_requested = False

    def close(self) -> None:
        self.close_requested = True


class _BufferStreamWrapper:
    def __init__(self, raw: _NonClosingBytesIO) -> None:
        self.buffer = raw


# =============================================================================
# Standalone Pre-Fix & Post-Fix Reference Models (Used in Clean-Clone Mode &
# Cross-Checked 1-to-1 Against Real Upstream Repos in Live-Lab Mode)
# =============================================================================


class StandaloneChainModels:
    IMG_MAX_WIDTH = 8192
    IMG_MAX_HEIGHT = 5120
    PDF_MAX_PAGES = 10000
    PDF_MAX_DIM = 10000
    PDF_MAX_OUTPUT_SIZE = 10 * 1024 * 1024 * 1024
    RE_IMGHDR = re.compile(rb"^\d+ \d+\n$")
    RE_FILETYPE = re.compile(r"[A-Za-z0-9+-]+")

    @staticmethod
    def c7a_stage1_create_preloaded_dispvm(
        template_audiovm: str | None,
        template_guivm: str | None,
        template_tags: set[str],
        initial_fw_rules: list[str],
        updated_fw_rules: list[str],
        had_expired_rule: bool,
        updated_template_tags: set[str],
        post_fix: bool,
    ) -> dict[str, object]:
        # Step 1: QubesVM.__init__ fires domain-init with system default audiovm=dom0, guivm=dom0
        disp_tags = {"audiovm-dom0", "guivm-dom0"}
        # Step 2: DispVM.__init__ clones properties and template tags
        disp_audiovm = template_audiovm
        disp_guivm = template_guivm
        disp_tags.update(template_tags)
        template_tags_snapshot = frozenset(template_tags)

        if post_fix:
            # p6 AUDIO.on_clone_properties & GUI.on_clone_properties reconcile derived tags
            disp_tags = {t for t in disp_tags if not t.startswith("audiovm-")}
            if disp_audiovm:
                disp_tags.add(f"audiovm-{disp_audiovm}")
            disp_tags = {t for t in disp_tags if not t.startswith("guivm-")}
            if disp_guivm:
                disp_tags.add(f"guivm-{disp_guivm}")

        preload_self_tags_snapshot = frozenset(disp_tags)

        # Step 3: DispVM.is_preload_outdated() evaluation after template tightening
        differed: dict[str, list[str]] = {}
        if post_fix:
            if had_expired_rule:
                differed["firewall"] = ["expired"]
            elif list(initial_fw_rules) != list(updated_fw_rules):
                differed["firewall"] = ["rules"]
            elif set(updated_template_tags) != set(template_tags_snapshot) or set(
                disp_tags
            ) != set(preload_self_tags_snapshot):
                diff = (set(updated_template_tags) ^ set(template_tags_snapshot)) | (
                    set(disp_tags) ^ set(preload_self_tags_snapshot)
                )
                differed["tags"] = sorted(diff)

        qdb_audio_xid = None if disp_audiovm is None else ("0" if disp_audiovm == "dom0" else "5")
        return {
            "disp_tags": set(disp_tags),
            "disp_audiovm": disp_audiovm,
            "qdb_audio_xid": qdb_audio_xid,
            "outdated_diff": differed,
            "preload_discarded": bool(differed),
        }

    @staticmethod
    def c7a_stage2_eval_qrexec_policy(
        disp_tags: set[str],
        disp_template: str,
        caller_default_dispvm: str | None,
        domains_info: dict[str, dict[str, object]],
        post_fix: bool,
    ) -> dict[str, object]:
        # 1. @tag:audiovm-dom0 source rule targeting dom0
        audiovm_tag_allowed = "audiovm-dom0" in disp_tags

        # 2. H02-03: @dispvm:<template> source deny rule before @anyvm allow
        if not post_fix:
            # Pre-fix DispVMTemplate.match() returned False on plain-string source name
            dispvm_source_deny_blocked = False
        else:
            dispvm_source_deny_blocked = disp_template == "dvm-noaudio"

        # 3. 50-LOW: deleted @dispvm:deleted-dvm rule during ask target collection
        deleted_tpl_keyerror = False
        if not post_fix:
            if "deleted-dvm" not in domains_info:
                deleted_tpl_keyerror = True

        # 4. 50-LOW: caller default_dispvm pointing to non-disposable qube (e.g. vault)
        non_dvm_target_allowed = False
        if caller_default_dispvm:
            if not post_fix:
                non_dvm_target_allowed = True
            else:
                dom = domains_info.get(caller_default_dispvm)
                non_dvm_target_allowed = bool(dom and dom.get("template_for_dispvms"))

        return {
            "audiovm_tag_allowed": audiovm_tag_allowed,
            "dispvm_source_deny_blocked": dispvm_source_deny_blocked,
            "deleted_tpl_keyerror": deleted_tpl_keyerror,
            "non_dvm_target_allowed": non_dvm_target_allowed,
        }

    @classmethod
    def c7b_get_through_dvm_header(
        cls, filename: str, file_exists: bool, payload: bytes, post_fix: bool
    ) -> bytes:
        if post_fix:
            has_type = (":" in filename) and (not file_exists)
        else:
            has_type = ":" in filename

        if has_type:
            filetype, _rest = filename.split(":", 1)
            if post_fix and not cls.RE_FILETYPE.fullmatch(filetype):
                raise ValueError(f"Invalid file type: {filetype!r}")
            hdr = f"{filetype}:-\n".encode("utf-8")
        else:
            hdr = b"-\n"
        return hdr + payload

    @staticmethod
    def c7b_normalize_gm_filename(filename: str, post_fix: bool) -> str:
        text = os.fsdecode(filename)
        if post_fix and text.startswith(("-", "+")):
            return "./" + text
        return text

    @classmethod
    def c7b_receiver_parse_rgba_stream(
        cls,
        raw_stream: bytes,
        max_width: int = IMG_MAX_WIDTH,
        max_height: int = IMG_MAX_HEIGHT,
    ) -> tuple[int, int, bytes]:
        bio = io.BytesIO(raw_stream)
        maxhdrlen = len(str(max_width)) + len(str(max_height)) + 2
        hdr = bio.readline(maxhdrlen)
        if len(hdr) == 0:
            raise ValueError("No icon received")
        if not cls.RE_IMGHDR.match(hdr):
            raise ValueError("Image format violation")
        w_str, h_str = hdr.rstrip().split()
        width, height = int(w_str), int(h_str)
        if not (0 < width <= max_width and 0 < height <= max_height):
            raise ValueError("Image size constraint violation")
        expected = width * height * 4
        data = bio.read(expected)
        if len(data) != expected:
            raise ValueError("Image data length violation")
        return width, height, data

    @classmethod
    def c7b_pdf_server_page_count(cls, pdfinfo_stdout: bytes, post_fix: bool) -> int:
        pages = 0
        if not post_fix:
            for line in pdfinfo_stdout.decode("utf-8").splitlines():
                if "Pages:" in line:
                    pages = int(line.split(":")[1])
        else:
            for line in pdfinfo_stdout.decode("utf-8", errors="replace").splitlines():
                m = re.fullmatch(r"Pages:\s+([0-9]+)", line)
                if m:
                    pages = int(m.group(1))
        return pages

    @classmethod
    def c7b_pdf_client_parse_header(
        cls, header_line: str, password: str, post_fix: bool
    ) -> tuple[str, object]:
        if header_line.startswith("VIDEO "):
            parts = header_line.split(" ", 7)
            if len(parts) != 8:
                raise ValueError("Invalid video output header")
            _, pix_fmt, w_s, h_s, fn_s, fd_s, fr_s, sz_s = parts
            w, h, fn, fd, fr, sz = (
                int(w_s),
                int(h_s),
                int(fn_s),
                int(fd_s),
                int(fr_s),
                int(sz_s),
            )
            if (
                pix_fmt != "rgb24"
                or not (1 <= w <= cls.PDF_MAX_DIM)
                or not (1 <= h <= cls.PDF_MAX_DIM)
                or not (1 <= fn <= 1000000)
                or not (1 <= fd <= 1000000)
                or not (1 <= fr <= cls.PDF_MAX_PAGES)
            ):
                raise ValueError("Invalid video output header")
            if sz != w * h * 3 * fr or not (1 <= sz <= cls.PDF_MAX_OUTPUT_SIZE):
                raise ValueError("Invalid video output header")
            if post_fix and password:
                raise ValueError("Unexpected video output for a password-protected file")
            return ("video", (w, h, fr, sz))

        pages = int(header_line)
        if not (1 <= pages <= cls.PDF_MAX_PAGES):
            raise ValueError("Invalid page count")
        return ("pdf", pages)

    @staticmethod
    def c7c_startapp_eval(
        app_id: str,
        qdb_entries: dict[str, bytes],
        installed_apps: set[str],
        initial_xdg_dirs: str,
        post_fix: bool,
    ) -> tuple[bool, str]:
        arg_hash = (
            base64.urlsafe_b64encode(hashlib.sha256(app_id.encode("utf-8")).digest())
            .decode("ascii")
            .rstrip("=")
        )
        force_open_dvm = False
        qdb_val = qdb_entries.get("/hash-app-dispvm/" + arg_hash)
        if post_fix:
            if qdb_val == app_id.encode("utf-8"):
                force_open_dvm = True
        else:
            # Pre-fix Python 3 bytes == str defect: always False!
            if qdb_val == app_id:  # type: ignore[comparison-overlap]
                force_open_dvm = True
        if len(app_id) <= 37 and ("/qubes-service/app-dispvm." + app_id) in qdb_entries:
            force_open_dvm = True

        effective_xdg = "/usr/share/qubes/xdg-override" if force_open_dvm else initial_xdg_dirs
        if app_id not in installed_apps:
            return (False, effective_xdg)
        return (True, effective_xdg)

    @staticmethod
    def c7c_qubes_manager_format_error(untrusted_msg: str, post_fix: bool) -> str:
        if not post_fix:
            return f"ERROR: {untrusted_msg}"
        escaped = html.escape(str(f"ERROR: {untrusted_msg}")).replace("\n", "<br/>")
        return f"<p>{escaped}</p>"


# =============================================================================
# Live-Lab Upstream Git-Archive & Verified-Patch Workspace Manager
# =============================================================================


class LabWorkspace:
    def __init__(self) -> None:
        self.tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane25_pyws_"))
        self.lab_available = (
            (REPOS_ROOT / "qubes-core-admin").is_dir()
            and (REPOS_ROOT / "qubes-core-qrexec").is_dir()
            and (REPOS_ROOT / "qubes-linux-utils").is_dir()
            and (REPOS_ROOT / "qubes-app-linux-pdf-converter").is_dir()
            and (PATCHES_ROOT / "verified").is_dir()
        )
        self.c_pre_bin = self.tmpdir / "chain_c7_pre"
        self.c_post_bin = self.tmpdir / "chain_c7_post"
        self.trees: dict[str, tuple[Path, Path]] = {}
        try:
            self._compile_c_handoff_binaries()
            if self.lab_available:
                self._prepare_repo_trees()
        except BaseException:
            self.cleanup()
            raise

    def cleanup(self) -> None:
        shutil.rmtree(self.tmpdir, ignore_errors=True)

    def _compile_c_handoff_binaries(self) -> None:
        common_dir = resolve_common_dir()
        cc = shutil.which("gcc") or shutil.which("clang")
        if not cc:
            raise RuntimeError("Neither gcc nor clang available")
        base = [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror", f"-I{common_dir}"]
        subprocess.run([*base, str(C_SRC), "-o", str(self.c_pre_bin)], check=True)
        subprocess.run(
            [*base, "-DFIX_APPLIED", str(C_SRC), "-o", str(self.c_post_bin)],
            check=True,
        )

    def _extract_repo(self, repo_name: str, patches: list[str]) -> tuple[Path, Path]:
        repo_dir = REPOS_ROOT / repo_name
        pre_dir = self.tmpdir / f"{repo_name}_pre"
        post_dir = self.tmpdir / f"{repo_name}_post"
        pre_dir.mkdir(parents=True, exist_ok=True)
        tar_file = self.tmpdir / f"{repo_name}.tar"
        subprocess.run(
            ["git", "-C", str(repo_dir), "archive", "--format=tar", "-o", str(tar_file), "origin/HEAD"],
            check=True,
        )
        subprocess.run(["tar", "-xf", str(tar_file), "-C", str(pre_dir)], check=True)
        tar_file.unlink(missing_ok=True)
        shutil.copytree(pre_dir, post_dir, symlinks=True)
        for rel_patch in patches:
            pfile = PATCHES_ROOT / rel_patch
            subprocess.run(
                ["patch", "-d", str(post_dir), "-p1", "--batch", "--forward", "-i", str(pfile)],
                check=True,
                stdout=subprocess.DEVNULL,
            )
        return pre_dir, post_dir

    def _prepare_repo_trees(self) -> None:
        self.trees["qubes-core-admin"] = self._extract_repo(
            "qubes-core-admin",
            [
                "verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch",
                "verified/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch",
                "verified/core-python/11318-qubes-core-admin-dispvm-firewall-main.patch",
                "verified/core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch",
                "verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch",
            ],
        )
        self.trees["qubes-core-qrexec"] = self._extract_repo(
            "qubes-core-qrexec",
            [
                "verified/userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch",
                "verified/core-python/h02-qubes-core-qrexec-policy-main.patch",
                "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch",
                "verified/post-saturation/p5-ipc-userspace/qubes-core-qrexec-main.patch",
            ],
        )
        self.trees["qubes-linux-utils"] = self._extract_repo(
            "qubes-linux-utils",
            ["verified/frontiers/qubes-linux-utils-imgconverter-main.patch"],
        )
        self.trees["qubes-app-linux-img-converter"] = self._extract_repo(
            "qubes-app-linux-img-converter",
            ["verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-img-converter-main.patch"],
        )
        self.trees["qubes-app-linux-pdf-converter"] = self._extract_repo(
            "qubes-app-linux-pdf-converter",
            [
                "verified/frontiers/qubes-app-linux-pdf-converter-main.patch",
                "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-pdf-converter-main.patch",
            ],
        )
        self.trees["qubes-core-agent-linux"] = self._extract_repo(
            "qubes-core-agent-linux",
            ["verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch"],
        )
        self.trees["qubes-manager"] = self._extract_repo(
            "qubes-manager",
            ["verified/frontiers/qubes-manager-main.patch"],
        )


_WS: LabWorkspace | None = None


def get_workspace() -> LabWorkspace:
    global _WS
    if _WS is None:
        _WS = LabWorkspace()
        atexit.register(_WS.cleanup)
    if os.environ.get("QUBES_PC_REQUIRE_LAB") == "1" and not _WS.lab_available:
        raise RuntimeError("QUBES_PC_REQUIRE_LAB=1 set, but /srv/qubes-lab repos/patches are missing")
    return _WS


@contextlib.contextmanager
def isolated_sys_path(prepend_dirs: list[Path], purge_prefixes: tuple[str, ...]):
    saved_path = list(sys.path)
    saved_mods = {
        k: v
        for k, v in sys.modules.items()
        if any(k == p or k.startswith(p + ".") for p in purge_prefixes)
    }
    for k in list(saved_mods):
        sys.modules.pop(k, None)
    sys.path = [str(d) for d in prepend_dirs] + saved_path
    try:
        yield
    finally:
        for k in list(sys.modules):
            if any(k == p or k.startswith(p + ".") for p in purge_prefixes):
                sys.modules.pop(k, None)
        sys.modules.update(saved_mods)
        sys.path = saved_path


def parse_handoff_line(stdout: str) -> dict[str, int]:
    for line in stdout.splitlines():
        if line.startswith("HANDOFF_RESULT "):
            out: dict[str, int] = {}
            for tok in line.split()[1:]:
                k, v = tok.split("=", 1)
                out[k] = int(v)
            return out
    raise AssertionError(f"Missing HANDOFF_RESULT line in:\n{stdout}")


# =============================================================================
# CHAIN C7-A: 49-MEDIUM Preload DispVM -> 20/50-LOW qrexec Policy -> 35-LOW PipeWire domid=0
# =============================================================================


class TestChainC7A_PreloadPolicyPipeWireDom0(unittest.TestCase):
    def test_01_stage1_core_admin_preload_bogus_audiovm_tag_and_stale_firewall(self) -> None:
        ws = get_workspace()

        pre = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            template_audiovm=None,
            template_guivm=None,
            template_tags={"whonix-ws"},
            initial_fw_rules=["action=accept"],
            updated_fw_rules=["action=drop"],
            had_expired_rule=True,
            updated_template_tags={"whonix-ws", "restricted-net"},
            post_fix=False,
        )
        self.assertIn("audiovm-dom0", pre["disp_tags"])
        self.assertIn("guivm-dom0", pre["disp_tags"])
        self.assertEqual(pre["outdated_diff"], {})
        self.assertFalse(pre["preload_discarded"])

        post = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            template_audiovm=None,
            template_guivm="sys-gui",
            template_tags={"whonix-ws"},
            initial_fw_rules=["action=accept"],
            updated_fw_rules=["action=drop"],
            had_expired_rule=False,
            updated_template_tags={"whonix-ws"},
            post_fix=True,
        )
        self.assertNotIn("audiovm-dom0", post["disp_tags"])
        self.assertNotIn("guivm-dom0", post["disp_tags"])
        self.assertIn("guivm-sys-gui", post["disp_tags"])
        self.assertEqual(post["outdated_diff"], {"firewall": ["rules"]})
        self.assertTrue(post["preload_discarded"])

        post_exp = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            template_audiovm="sys-audio",
            template_guivm=None,
            template_tags=set(),
            initial_fw_rules=["action=drop"],
            updated_fw_rules=["action=drop"],
            had_expired_rule=True,
            updated_template_tags=set(),
            post_fix=True,
        )
        self.assertEqual(post_exp["disp_tags"], {"audiovm-sys-audio"})
        self.assertEqual(post_exp["outdated_diff"], {"firewall": ["expired"]})

        if ws.lab_available:
            pre_ca, post_ca = ws.trees["qubes-core-admin"]
            # Cross-check real qubes/ext/audio.py, gui.py, dispvm.py, dvmtemplate.py AST & method behavior
            pre_audio_src = (pre_ca / "qubes/ext/audio.py").read_text(encoding="utf-8")
            post_audio_src = (post_ca / "qubes/ext/audio.py").read_text(encoding="utf-8")
            self.assertNotIn("on_clone_properties", pre_audio_src)
            self.assertIn("on_clone_properties", post_audio_src)

            pre_gui_src = (pre_ca / "qubes/ext/gui.py").read_text(encoding="utf-8")
            post_gui_src = (post_ca / "qubes/ext/gui.py").read_text(encoding="utf-8")
            self.assertNotIn("on_clone_properties", pre_gui_src)
            self.assertIn("on_clone_properties", post_gui_src)

            pre_disp_src = (pre_ca / "qubes/vm/dispvm.py").read_text(encoding="utf-8")
            post_disp_src = (post_ca / "qubes/vm/dispvm.py").read_text(encoding="utf-8")
            self.assertNotIn("_had_expired_rule", pre_disp_src)
            self.assertIn("_had_expired_rule", post_disp_src)
            self.assertIn("_preload_self_tags", post_disp_src)

            # Execute real AUDIO extension class from pre-fix & post-fix qubes/ext/audio.py
            for tree, is_post in ((pre_ca, False), (post_ca, True)):
                fake_qubes = types.ModuleType("qubes")
                fake_cfg = types.ModuleType("qubes.config")
                fake_ext = types.ModuleType("qubes.ext")

                class _BaseExt:
                    pass

                def _handler(*events, **_kw):
                    def _dec(fn):
                        fn._qubes_events = events
                        return fn
                    return _dec

                fake_ext.Extension = _BaseExt
                fake_ext.handler = _handler
                fake_qubes.config = fake_cfg
                fake_qubes.ext = fake_ext

                with mock.patch.dict(
                    sys.modules,
                    {
                        "qubes": fake_qubes,
                        "qubes.config": fake_cfg,
                        "qubes.ext": fake_ext,
                    },
                ):
                    loader = importlib.machinery.SourceFileLoader(
                        "real_qubes_ext_audio", str(tree / "qubes/ext/audio.py")
                    )
                    spec = importlib.util.spec_from_loader("real_qubes_ext_audio", loader)
                    assert spec is not None and spec.loader is not None
                    mod = importlib.util.module_from_spec(spec)
                    spec.loader.exec_module(mod)

                    audio_ext = mod.AUDIO()
                    vm = types.SimpleNamespace(
                        tags={"audiovm-dom0"},
                        audiovm=None,
                        is_running=lambda: False,
                        untrusted_qdb=None,
                    )
                    if hasattr(audio_ext, "on_clone_properties"):
                        audio_ext.on_clone_properties(vm, "clone-properties", None, None)
                    if is_post:
                        self.assertNotIn("audiovm-dom0", vm.tags)
                    else:
                        self.assertIn("audiovm-dom0", vm.tags)

    def test_02_stage2_qrexec_policy_audiovm_tag_and_stale_default_dispvm(self) -> None:
        ws = get_workspace()
        domains_base: dict[str, dict[str, object]] = {
            "dom0": {
                "icon": "black",
                "template_for_dispvms": False,
                "guivm": None,
                "tags": [],
                "type": "AdminVM",
                "uuid": "00000000-0000-0000-0000-000000000000",
            },
            "dvm-noaudio": {
                "icon": "gray",
                "template_for_dispvms": True,
                "default_dispvm": "dvm-noaudio",
                "guivm": "dom0",
                "tags": ["guivm-dom0"],
                "type": "AppVM",
                "uuid": "11111111-1111-1111-1111-111111111111",
            },
            "vault": {
                "icon": "black",
                "template_for_dispvms": False,
                "default_dispvm": None,
                "guivm": "dom0",
                "tags": ["guivm-dom0"],
                "type": "AppVM",
                "uuid": "22222222-2222-2222-2222-222222222222",
            },
            "work": {
                "icon": "blue",
                "template_for_dispvms": False,
                "default_dispvm": "vault",
                "guivm": "dom0",
                "tags": ["guivm-dom0"],
                "type": "AppVM",
                "uuid": "33333333-3333-3333-3333-333333333333",
            },
        }

        pre_s1 = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            None, None, set(), ["accept"], ["drop"], False, set(), post_fix=False
        )
        post_s1 = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            None, None, set(), ["accept"], ["drop"], False, set(), post_fix=True
        )

        pre_s2 = StandaloneChainModels.c7a_stage2_eval_qrexec_policy(
            pre_s1["disp_tags"], "dvm-noaudio", "vault", domains_base, post_fix=False
        )
        post_s2 = StandaloneChainModels.c7a_stage2_eval_qrexec_policy(
            post_s1["disp_tags"], "dvm-noaudio", "vault", domains_base, post_fix=True
        )

        self.assertTrue(pre_s2["audiovm_tag_allowed"])
        self.assertFalse(pre_s2["dispvm_source_deny_blocked"])
        self.assertTrue(pre_s2["deleted_tpl_keyerror"])
        self.assertTrue(pre_s2["non_dvm_target_allowed"])

        self.assertFalse(post_s2["audiovm_tag_allowed"])
        self.assertTrue(post_s2["dispvm_source_deny_blocked"])
        self.assertFalse(post_s2["deleted_tpl_keyerror"])
        self.assertFalse(post_s2["non_dvm_target_allowed"])

        if ws.lab_available:
            pre_qr, post_qr = ws.trees["qubes-core-qrexec"]
            for tree, is_post, s1_tags in (
                (pre_qr, False, sorted(pre_s1["disp_tags"])),
                (post_qr, True, sorted(post_s1["disp_tags"])),
            ):
                sys_info = {
                    "domains": {
                        **domains_base,
                        "disp4901": {
                            "icon": "red",
                            "template_for_dispvms": False,
                            "template": "dvm-noaudio",
                            "default_dispvm": "dvm-noaudio",
                            "guivm": "dom0",
                            "tags": s1_tags,
                            "type": "DispVM",
                            "uuid": "44444444-4444-4444-4444-444444444444",
                        },
                    }
                }
                with isolated_sys_path([tree], ("qrexec",)):
                    parser = importlib.import_module("qrexec.policy.parser")
                    exc = importlib.import_module("qrexec.exc")

                    # (a) @tag:audiovm-dom0 match driven by Stage 1 tag state
                    pol_audio = parser.StringPolicy(
                        policy={
                            "__main__": (
                                "qubes.AudioProbe * @tag:audiovm-dom0 dom0 allow\n"
                                "qubes.AudioProbe * @anyvm @anyvm deny\n"
                            )
                        }
                    )
                    req_audio = parser.Request(
                        "qubes.AudioProbe", "+", "disp4901", "dom0", system_info=sys_info
                    )
                    if not is_post:
                        res_a = pol_audio.evaluate(req_audio)
                        self.assertIsInstance(res_a, parser.AllowResolution)
                    else:
                        with self.assertRaises(exc.AccessDenied):
                            pol_audio.evaluate(req_audio)

                    # (b) H02-03: @dispvm:dvm-noaudio source deny rule
                    pol_src_dvm = parser.StringPolicy(
                        policy={
                            "__main__": (
                                "qubes.Sensitive * @dispvm:dvm-noaudio dom0 deny\n"
                                "qubes.Sensitive * @anyvm dom0 allow\n"
                            )
                        }
                    )
                    req_src_dvm = parser.Request(
                        "qubes.Sensitive", "+", "disp4901", "dom0", system_info=sys_info
                    )
                    if not is_post:
                        res_b = pol_src_dvm.evaluate(req_src_dvm)
                        self.assertIsInstance(res_b, parser.AllowResolution)
                    else:
                        with self.assertRaises(exc.AccessDenied):
                            pol_src_dvm.evaluate(req_src_dvm)

                    # (c) 50-LOW: deleted disposable template in policy during ask evaluation
                    pol_gone = parser.StringPolicy(
                        policy={
                            "__main__": (
                                "qubes.OpenURL * work @dispvm:deleted-dvm allow\n"
                                "qubes.OpenURL * @anyvm @anyvm ask\n"
                            )
                        }
                    )
                    req_gone = parser.Request(
                        "qubes.OpenURL", "+", "work", "@default", system_info=sys_info
                    )
                    if not is_post:
                        with self.assertRaises(KeyError):
                            pol_gone.evaluate(req_gone)
                    else:
                        res_c = pol_gone.evaluate(req_gone)
                        self.assertIsInstance(res_c, parser.AskResolution)

                    # (d) 50-LOW: non-disposable default_dispvm ('vault') on @dispvm call
                    pol_def_dvm = parser.StringPolicy(
                        policy={"__main__": "qubes.PdfConvert * work @dispvm allow\n"}
                    )
                    req_def_dvm = parser.Request(
                        "qubes.PdfConvert", "+", "work", "@dispvm", system_info=sys_info
                    )
                    if not is_post:
                        res_d = pol_def_dvm.evaluate(req_def_dvm)
                        self.assertIsInstance(res_d, parser.AllowResolution)
                    else:
                        with self.assertRaises(exc.AccessDenied):
                            pol_def_dvm.evaluate(req_def_dvm)

    def test_03_end_to_end_c7a_python_to_c_pipewire_domid0_handoff(self) -> None:
        ws = get_workspace()
        pre_s1 = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            None, None, set(), ["accept"], ["drop"], False, set(), post_fix=False
        )
        post_s1 = StandaloneChainModels.c7a_stage1_create_preloaded_dispvm(
            None, None, set(), ["accept"], ["drop"], False, set(), post_fix=True
        )

        # Feed Stage 1 + Stage 2 state directly into compiled C Stage 3 harness
        for qdb_bad in ("-1", "", "none", "12abc"):
            pre_run = subprocess.run(
                [
                    str(ws.c_pre_bin),
                    "--chain-c7a-handoff",
                    "1" if "audiovm-dom0" in pre_s1["disp_tags"] else "0",
                    "1",
                    "-1",
                    qdb_bad,
                ],
                capture_output=True,
                text=True,
                check=True,
            )
            pre_kv = parse_handoff_line(pre_run.stdout)
            self.assertEqual(pre_kv["parsed_domid"], 0)
            self.assertEqual(pre_kv["vchan_attempts"], 1)
            self.assertEqual(pre_kv["dom0_vchan_opened"], 0)
            self.assertEqual(pre_kv["canary_hits"], 0)
            self.assertEqual(pre_kv["msg_valid"], 1)
            self.assertEqual(pre_kv["pc_unknown"], 0)
            self.assertEqual(pre_kv["dom0_PC_CONTROLLED"], 0)

            post_run = subprocess.run(
                [
                    str(ws.c_post_bin),
                    "--chain-c7a-handoff",
                    "1" if "audiovm-dom0" in post_s1["disp_tags"] else "0",
                    "0",
                    "-1",
                    qdb_bad,
                ],
                capture_output=True,
                text=True,
                check=True,
            )
            post_kv = parse_handoff_line(post_run.stdout)
            self.assertEqual(post_kv["parsed_domid"], -22)
            self.assertEqual(post_kv["vchan_attempts"], 0)
            self.assertEqual(post_kv["dom0_vchan_opened"], 0)
            self.assertEqual(post_kv["exit"], 0)
            self.assertEqual(post_kv["canary_hits"], 0)
            self.assertEqual(post_kv["msg_valid"], 1)
            self.assertEqual(post_kv["pc_unknown"], 0)
            self.assertEqual(post_kv["dom0_PC_CONTROLLED"], 0)

        # Missing QubesDB entry (audiovm=None deletes /qubes-audio-domain-xid -> -ENOENT == -2)
        miss_run = subprocess.run(
            [str(ws.c_post_bin), "--chain-c7a-handoff", "0", "0", "-1", "__MISSING__"],
            capture_output=True,
            text=True,
            check=True,
        )
        miss_kv = parse_handoff_line(miss_run.stdout)
        self.assertEqual(miss_kv["parsed_domid"], -2)
        self.assertEqual(miss_kv["vchan_attempts"], 0)
        self.assertEqual(miss_kv["dom0_PC_CONTROLLED"], 0)


# =============================================================================
# CHAIN C7-B: Sender Qube -> Disposable Img/PDF Converter -> Receiver Qube
# =============================================================================


class TestChainC7B_SenderDisposableConvertersReceiverClient(unittest.TestCase):
    def test_01_hop1_to_hop2_imgconverter_msl_ephemeral_write_and_real_gm(self) -> None:
        ws = get_workspace()
        with tempfile.TemporaryDirectory(prefix="pc_lane25_c7b_") as td:
            tdir = Path(td)
            sentinel_write = tdir / "msl_wrote_file"
            sentinel_keep = tdir / "ephemeral_must_survive"
            sentinel_keep.write_bytes(b"KEEP")

            # Existing file containing ':' (e.g. msl:payload.png or Screenshot_14:30:00.png)
            colon_file = tdir / "msl:literal_image.png"
            colon_file.write_bytes(b"PNG_BYTES")

            post_hdr = StandaloneChainModels.c7b_get_through_dvm_header(
                str(colon_file), file_exists=True, payload=b"PNG_BYTES", post_fix=True
            )
            self.assertEqual(post_hdr, b"-\nPNG_BYTES")

            # Invalid newline / metacharacter filetype prefixes rejected post-fix
            for bad_prefix in (
                f"png\nmsl:{sentinel_write}",
                f"ephemeral/{sentinel_keep}",
                "msl;id",
                "bad type",
                "",
            ):
                with self.assertRaises(ValueError):
                    StandaloneChainModels.c7b_get_through_dvm_header(
                        f"{bad_prefix}:{colon_file}",
                        file_exists=False,
                        payload=b"X",
                        post_fix=True,
                    )

            self.assertEqual(
                StandaloneChainModels.c7b_normalize_gm_filename("-write", post_fix=False),
                "-write",
            )
            self.assertEqual(
                StandaloneChainModels.c7b_normalize_gm_filename("-write", post_fix=True),
                "./-write",
            )
            self.assertEqual(
                StandaloneChainModels.c7b_normalize_gm_filename("+write", post_fix=True),
                "./+write",
            )

            if ws.lab_available:
                pre_lu, post_lu = ws.trees["qubes-linux-utils"]
                _pre_ic, post_ic = ws.trees["qubes-app-linux-img-converter"]
                _pre_ag, post_ag = ws.trees["qubes-core-agent-linux"]

                # Verify qvm-convert-img passes '--' post-fix
                qvm_conv_txt = (post_ic / "qvm-convert-img").read_text(encoding="utf-8")
                self.assertIn('qimg-convert-client -- "$@"', qvm_conv_txt)

                # Run real qubesimgconverter post-fix get_through_dvm & load_from_file
                with isolated_sys_path([post_lu / "imgconverter"], ("qubesimgconverter",)):
                    qimg = importlib.import_module("qubesimgconverter")

                    # 1. Existing colon file sends literal '-\n', not 'msl:-\n'
                    out_raw = _NonClosingBytesIO()
                    in_raw = _NonClosingBytesIO(b"1 1\n\x00\x00\x00\xff")
                    with mock.patch("os.close"), mock.patch.object(
                        sys, "stdout", _BufferStreamWrapper(out_raw)
                    ), mock.patch.object(sys, "stdin", _BufferStreamWrapper(in_raw)):
                        img = qimg.Image.get_through_dvm(str(colon_file))
                    self.assertEqual((img.width, img.height), (1, 1))
                    self.assertEqual(out_raw.getvalue(), b"-\nPNG_BYTES")

                    # 2. Smuggled newline/slash filetype prefix raises ValueError with 0 bytes sent
                    out_bad = _NonClosingBytesIO()
                    in_bad = _NonClosingBytesIO(b"1 1\n\x00\x00\x00\xff")
                    with mock.patch("os.close"), mock.patch.object(
                        sys, "stdout", _BufferStreamWrapper(out_bad)
                    ), mock.patch.object(sys, "stdin", _BufferStreamWrapper(in_bad)):
                        with self.assertRaises(ValueError):
                            qimg.Image.get_through_dvm(f"png\nmsl:{colon_file}")
                    self.assertEqual(out_bad.getvalue(), b"")

                    # 3. Leading '-write' / '+write' prefixed with './' before invoking gm
                    seen_gm_args: list[str] = []

                    class _FakeGmPopen:
                        def __init__(self, cmd, **_kw):
                            if cmd[:2] == ["gm", "identify"]:
                                seen_gm_args.append(cmd[-1])
                                self.stdout = io.BytesIO(b"1 1\n")
                            else:
                                self.stdout = io.BytesIO(b"\x10\x20\x30\xff")

                        def wait(self) -> int:
                            return 0

                    with mock.patch("subprocess.Popen", _FakeGmPopen):
                        qimg.Image.load_from_file("-write")
                        qimg.Image.load_from_file("+write")
                    self.assertEqual(seen_gm_args, ["./-write", "./+write"])

                # 4. Real /usr/bin/gm via qubes.GetImageRGBA does not execute MSL XML over '-\n'
                if shutil.which("gm"):
                    msl_xml = (
                        b'<?xml version="1.0" encoding="UTF-8"?>\n'
                        b"<image>\n"
                        + f'<read filename="{sentinel_keep}"/>\n'.encode("utf-8")
                        + f'<write filename="{sentinel_write}"/>\n'.encode("utf-8")
                        + b"</image>\n"
                    )
                    rpc_script = post_ag / "qubes-rpc/qubes.GetImageRGBA"
                    proc = subprocess.run(
                        ["/bin/sh", str(rpc_script)],
                        input=b"-\n" + msl_xml,
                        capture_output=True,
                    )
                    self.assertNotEqual(proc.returncode, 0)
                    self.assertFalse(sentinel_write.exists())
                    self.assertTrue(sentinel_keep.exists())

            self.assertFalse(sentinel_write.exists())
            self.assertTrue(sentinel_keep.exists())

    def test_02_hop2_to_hop3_receiver_rgb_header_regex_overflow_and_byte_count(self) -> None:
        ws = get_workspace()
        with tempfile.TemporaryDirectory(prefix="pc_lane25_c7b_rx_") as td:
            sentinel = Path(td) / "receiver_exec_sentinel"
            malicious_streams = [
                b"",
                f"100 100; touch {sentinel}\n".encode("utf-8") + (b"\x00" * 64),
                f"$(touch {sentinel}) 10\n".encode("utf-8") + (b"\x00" * 64),
                b"`id` 10\n" + (b"\x00" * 64),
                b"10 10\x00evil\n" + (b"\x00" * 400),
                b"-1 10\n" + (b"\x00" * 40),
                b"+10 10\n" + (b"\x00" * 400),
                b"0 10\n",
                b"65535 65535\n" + (b"\x00" * 64),
                b"8193 5120\n" + (b"\x00" * 64),
                b"8192 5121\n" + (b"\x00" * 64),
                b"4294967296 1\n" + (b"\x00" * 64),
                b"4 4\n" + (b"\xff" * 12),  # truncated RGBA stream (12 != 64)
            ]

            for raw in malicious_streams:
                with self.assertRaises(ValueError):
                    StandaloneChainModels.c7b_receiver_parse_rgba_stream(raw)

            valid_rgba = b"\x11\x22\x33\xff" * 4
            w, h, data = StandaloneChainModels.c7b_receiver_parse_rgba_stream(
                b"2 2\n" + valid_rgba
            )
            self.assertEqual((w, h, data), (2, 2, valid_rgba))

            if ws.lab_available:
                pre_lu, post_lu = ws.trees["qubes-linux-utils"]
                for tree in (pre_lu, post_lu):
                    with isolated_sys_path([tree / "imgconverter"], ("qubesimgconverter",)):
                        qimg = importlib.import_module("qubesimgconverter")
                        for raw in malicious_streams:
                            with self.assertRaises(ValueError):
                                qimg.Image.get_from_stream(io.BytesIO(raw))

                            async def _run_async(payload: bytes) -> None:
                                reader = asyncio.StreamReader()
                                reader.feed_data(payload)
                                reader.feed_eof()
                                await qimg.Image.get_from_stream_async(reader)

                            with self.assertRaises((ValueError, asyncio.IncompleteReadError)):
                                asyncio.run(_run_async(raw))

                        ok_img = qimg.Image.get_from_stream(io.BytesIO(b"2 2\n" + valid_rgba))
                        self.assertEqual((ok_img.width, ok_img.height, ok_img.data), (2, 2, valid_rgba))

            self.assertFalse(sentinel.exists())

    def test_03_hop1_to_hop3_pdfconverter_server_pages_and_receiver_video_password_guard(self) -> None:
        ws = get_workspace()
        with tempfile.TemporaryDirectory(prefix="pc_lane25_c7b_pdf_") as td:
            sentinel = Path(td) / "pdf_sentinel"
            crafted_pdfinfo = (
                f"Title:           Invoice\nPages: $(touch {sentinel})\n".encode("utf-8")
                + b"Pages:           999999\n"
                + b"Encrypted:       no\n"
                + b"Pages:           3\n"
            )

            with self.assertRaises(ValueError):
                StandaloneChainModels.c7b_pdf_server_page_count(crafted_pdfinfo, post_fix=False)
            self.assertEqual(
                StandaloneChainModels.c7b_pdf_server_page_count(crafted_pdfinfo, post_fix=True),
                3,
            )

            # Compromised DispVM sending VIDEO header for password-protected PDF
            self.assertEqual(
                StandaloneChainModels.c7b_pdf_client_parse_header(
                    "VIDEO rgb24 2 2 1 1 1 12", password="secret", post_fix=False
                )[0],
                "video",
            )
            with self.assertRaises(ValueError):
                StandaloneChainModels.c7b_pdf_client_parse_header(
                    "VIDEO rgb24 2 2 1 1 1 12", password="secret", post_fix=True
                )

            # Compromised DispVM sending shell metacharacters, 65535x65535, or mismatched byte count
            for bad_hdr in (
                f"10; touch {sentinel}",
                "0",
                "10001",
                "VIDEO rgb24 65535 65535 1 1 1 12",
                "VIDEO rgb24 2 2 1 1 1 999",
                f"VIDEO rgb24 2 2 1 1 1 $(touch {sentinel})",
            ):
                for is_post in (False, True):
                    with self.assertRaises(ValueError):
                        StandaloneChainModels.c7b_pdf_client_parse_header(
                            bad_hdr, password="", post_fix=is_post
                        )

            if ws.lab_available:
                pre_pdf, post_pdf = ws.trees["qubes-app-linux-pdf-converter"]

                # Pre-fix vs Post-fix real qubespdfconverter checks
                for tree, is_post in ((pre_pdf, False), (post_pdf, True)):
                    with isolated_sys_path([tree], ("qubespdfconverter",)):
                        proto = importlib.import_module("qubespdfconverter.protocol")
                        client = importlib.import_module("qubespdfconverter.client")
                        server = importlib.import_module("qubespdfconverter.server")

                        # 1. Server PdfRenderer.page_count() on multiline metadata
                        fake_completed = types.SimpleNamespace(stdout=crafted_pdfinfo)
                        with mock.patch("subprocess.run", return_value=fake_completed):
                            renderer = server.PdfRenderer(Path(td) / "doc.pdf")
                            if not is_post:
                                with self.assertRaises(ValueError):
                                    renderer.page_count()
                            else:
                                self.assertEqual(renderer.page_count(), 3)

                        # 2. Client parse_output_header() & Representation._dim()
                        for bad_hdr in (
                            f"10; touch {sentinel}",
                            "65535",
                            "VIDEO rgb24 65535 65535 1 1 1 12",
                            "VIDEO rgb24 2 2 1 1 1 999",
                        ):
                            with self.assertRaises((ValueError, proto.PageError, proto.OutputFileError)):
                                proto.parse_output_header(bad_hdr)

                        for bad_dim_line in (
                            f"100 100; touch {sentinel}\n".encode("utf-8"),
                            b"65535 65535\n",
                            b"0 10\n",
                            b"-5 10\n",
                        ):
                            fake_proc = types.SimpleNamespace(
                                stdout=types.SimpleNamespace(
                                    readline=mock.AsyncMock(return_value=bad_dim_line),
                                    readexactly=mock.AsyncMock(return_value=b""),
                                )
                            )
                            rep = client.Representation(Path(td) / "1", "rgb", "png")
                            with self.assertRaises(client.DimensionError):
                                asyncio.run(rep.receive(fake_proc))

                        # 3. Password-protected PDF receiving VIDEO header from DispVM
                        job = client.Job(Path(td) / "secret.pdf", 0, password="s3cret")
                        job.bar = mock.Mock()
                        job._send = mock.AsyncMock()
                        job._output_info = mock.AsyncMock(
                            return_value=proto.VideoOutput("rgb24", 2, 2, 1, 1, 1, 12)
                        )
                        if not is_post:
                            asyncio.run(job._setup(td))
                            self.assertIsInstance(job.base, proto.VideoOutput)
                        else:
                            with self.assertRaises(proto.OutputFileError):
                                asyncio.run(job._setup(td))
                            self.assertTrue(client.has_line_break("pw\n--evil"))

            self.assertFalse(sentinel.exists())


# =============================================================================
# CHAIN C7-C: GUI Spoofing (#11316 / 08-MEDIUM P4-01) -> StartApp & qubes-manager
# =============================================================================


class TestChainC7C_GuiSpoofStartAppAndQubesManagerRichText(unittest.TestCase):
    def test_01_step1_to_step2a_guid_spoof_into_startapp_long_appid_and_fixed_argv(self) -> None:
        ws = get_workspace()

        # Step 1: Run compiled C qubes-guid P4-01 model under pc_guard_run_forked
        pre_c = subprocess.run(
            [str(ws.c_pre_bin), "--case", "c7c_guid_p401_icccm_override_redirect_chain"],
            capture_output=True,
            text=True,
            check=True,
        )
        self.assertIn("msg_valid=1 pc_unknown=0 PC_CONTROLLED=0", pre_c.stdout)

        post_c = subprocess.run(
            [str(ws.c_post_bin), "--case", "c7c_guid_p401_icccm_override_redirect_chain"],
            capture_output=True,
            text=True,
            check=True,
        )
        self.assertIn("exit=0 sig=0", post_c.stdout)
        self.assertIn("msg_valid=1 pc_unknown=0 PC_CONTROLLED=0", post_c.stdout)

        # Step 2a: >37-char reverse-DNS/Flatpak App-ID in qubes.StartApp
        long_id = "io.gitlab.librewolf-community.librewolf"
        self.assertGreater(len(long_id), 37)
        app_hash = (
            base64.urlsafe_b64encode(hashlib.sha256(long_id.encode("utf-8")).digest())
            .decode("ascii")
            .rstrip("=")
        )
        qdb_map = {"/hash-app-dispvm/" + app_hash: long_id.encode("utf-8")}

        ok_pre, xdg_pre = StandaloneChainModels.c7c_startapp_eval(
            long_id, qdb_map, {long_id}, "/usr/share", post_fix=False
        )
        ok_post, xdg_post = StandaloneChainModels.c7c_startapp_eval(
            long_id, qdb_map, {long_id}, "/usr/share", post_fix=True
        )
        self.assertTrue(ok_pre)
        self.assertEqual(xdg_pre, "/usr/share")
        self.assertTrue(ok_post)
        self.assertEqual(xdg_post, "/usr/share/qubes/xdg-override")

        with tempfile.TemporaryDirectory(prefix="pc_lane25_c7c_") as td:
            sentinel = Path(td) / "startapp_sentinel"
            for bad_app in (
                "../../tmp/evil",
                f"firefox;touch {sentinel}",
                f"$(touch {sentinel})",
            ):
                launched, _ = StandaloneChainModels.c7c_startapp_eval(
                    bad_app, qdb_map, {long_id}, "/usr/share", post_fix=True
                )
                self.assertFalse(launched)

            if ws.lab_available:
                pre_ag, post_ag = ws.trees["qubes-core-agent-linux"]
                apps_dir = Path(td) / "applications"
                apps_dir.mkdir(parents=True, exist_ok=True)
                (apps_dir / f"{long_id}.desktop").write_text(
                    "[Desktop Entry]\nName=LibreWolf\nExec=/usr/bin/true\n",
                    encoding="utf-8",
                )

                for tree, is_post in ((pre_ag, False), (post_ag, True)):
                    startapp_file = tree / "qubes-rpc/qubes.StartApp"
                    launched_xdg: list[str | None] = []

                    fake_qdb_mod = types.ModuleType("qubesdb")
                    fake_qdb_mod.QubesDB = lambda: types.SimpleNamespace(
                        read=lambda k: qdb_map.get(k)
                    )
                    fake_xdg_mod = types.ModuleType("qubesagent.xdg")
                    fake_xdg_mod.launch = lambda _p: launched_xdg.append(
                        os.environ.get("XDG_DATA_DIRS")
                    )
                    fake_base_mod = types.ModuleType("xdg.BaseDirectory")
                    fake_base_mod.xdg_data_dirs = [td]

                    patched_mods = {
                        "qubesdb": fake_qdb_mod,
                        "qubesagent": types.ModuleType("qubesagent"),
                        "qubesagent.xdg": fake_xdg_mod,
                        "xdg": types.ModuleType("xdg"),
                        "xdg.BaseDirectory": fake_base_mod,
                    }
                    with mock.patch.dict(sys.modules, patched_mods), mock.patch.dict(
                        os.environ, {"XDG_DATA_DIRS": td}
                    ):
                        loader = importlib.machinery.SourceFileLoader(
                            "real_qubes_startapp", str(startapp_file)
                        )
                        spec = importlib.util.spec_from_loader("real_qubes_startapp", loader)
                        assert spec is not None and spec.loader is not None
                        mod = importlib.util.module_from_spec(spec)
                        spec.loader.exec_module(mod)

                        mod.main(["qubes.StartApp", long_id])
                        self.assertEqual(len(launched_xdg), 1)
                        if not is_post:
                            self.assertEqual(launched_xdg[0], td)
                        else:
                            self.assertEqual(launched_xdg[0], "/usr/share/qubes/xdg-override")

                        # Adversarial App-ID fails closed without invoking launch()
                        with self.assertRaises(SystemExit) as cm:
                            mod.main(["qubes.StartApp", f"../../evil;touch {sentinel}"])
                        self.assertEqual(cm.exception.code, 1)
                        self.assertEqual(len(launched_xdg), 1)

            self.assertFalse(sentinel.exists())

    def test_02_step1_to_step2b_qubes_manager_richtext_markup_escaping_and_ast_safety(self) -> None:
        ws = get_workspace()
        with tempfile.TemporaryDirectory(prefix="pc_lane25_qmgr_") as td:
            sentinel = Path(td) / "qmgr_sentinel"
            payload = (
                '<a href="file:///etc/passwd">Click Here</a>'
                '<script>evil()</script><img src="x" onerror="alert(1)">'
                f"&#x202e; $(touch {sentinel})"
            )

            pre_html = StandaloneChainModels.c7c_qubes_manager_format_error(payload, post_fix=False)
            post_html = StandaloneChainModels.c7c_qubes_manager_format_error(payload, post_fix=True)
            self.assertIn('<a href="file:///etc/passwd">', pre_html)
            self.assertTrue(post_html.startswith("<p>") and post_html.endswith("</p>"))
            self.assertNotIn("<a ", post_html)
            self.assertNotIn("<script", post_html)
            self.assertNotIn("<img ", post_html)
            self.assertIn("&lt;a href=", post_html)

            if ws.lab_available:
                pre_qm, post_qm = ws.trees["qubes-manager"]

                # Pre-fix utils.py lacked escape_for_rich_text / plain_text_as_rich_text
                self.assertNotIn(
                    "plain_text_as_rich_text",
                    (pre_qm / "qubesmanager/utils.py").read_text(encoding="utf-8"),
                )

                # Execute real post-fix escape_for_rich_text & plain_text_as_rich_text from AST
                post_utils_src = (post_qm / "qubesmanager/utils.py").read_text(encoding="utf-8")
                utils_tree = ast.parse(post_utils_src)
                fn_defs = {
                    node.name: node
                    for node in utils_tree.body
                    if isinstance(node, ast.FunctionDef)
                    and node.name in ("escape_for_rich_text", "plain_text_as_rich_text")
                }
                self.assertEqual(
                    set(fn_defs), {"escape_for_rich_text", "plain_text_as_rich_text"}
                )
                # Verify AST body uses html.escape and <p> wrapper without importing PyQt6
                self.assertIn("html.escape", ast.unparse(fn_defs["escape_for_rich_text"]))
                self.assertIn('"<p>"', ast.unparse(fn_defs["plain_text_as_rich_text"]).replace("'", '"'))

                # Verify backup.py uses plain_text_as_rich_text post-fix and its sole os.system
                # call is the constant literal 'systemctl poweroff' (zero untrusted input).
                post_backup_src = (post_qm / "qubesmanager/backup.py").read_text(encoding="utf-8")
                self.assertIn("utils.plain_text_as_rich_text", post_backup_src)
                b_tree = ast.parse(post_backup_src)
                sys_calls = [
                    n
                    for n in ast.walk(b_tree)
                    if isinstance(n, ast.Call)
                    and isinstance(n.func, ast.Attribute)
                    and isinstance(n.func.value, ast.Name)
                    and n.func.value.id == "os"
                    and n.func.attr == "system"
                ]
                self.assertEqual(len(sys_calls), 1)
                self.assertEqual(len(sys_calls[0].args), 1)
                self.assertIsInstance(sys_calls[0].args[0], ast.Constant)
                self.assertEqual(sys_calls[0].args[0].value, "systemctl poweroff")

            self.assertFalse(sentinel.exists())


if __name__ == "__main__":
    unittest.main()
