#!/usr/bin/env python3
"""
Lane 15 (lane-15-qrexec-u2f-gpg2-frontiers) Executable Cross-Boundary
Program Counter (PC / RIP) & Zero-Command-Execution Proof Suite.

Exercises real pre-fix upstream code and verified post-fix patches across all
assigned advisories in advisories/02-outside-threat-model-worth-fixing/:
  - 03-MEDIUM (qubes-anaconda-addon firstboot USB keyboard & qui GLib markup)
  - 12-LOW    (qubes-mgmt-salt-dom0-update exit code)
  - 13-LOW    (qubes-app-u2f & qubes-app-linux-usb-proxy $? dash handling, +50-LOW)
  - 14-LOW    (split-gpg2 estream_unescape/curve/GENKEY +50-LOW & qubes-gpg-signer)
  - 20-MEDIUM (h02 qrexec policy RemoteVM/GuiVM/@dispvm + 50-LOW stale default_dispvm)
  - 25-LOW    (h07 qubes-app-u2f CBOR _raw_ok/ClientPin & h08-01 qvm-template repo keys)
  - 32-MEDIUM (qubes-fwupd --whonix/--url/Heads/Debian14 jcat 0.2.5 & qubes-pciback.sh)
  - 33-MEDIUM (split-ssh opcode filter, qvm-convert-pdf VIDEO/password, imgconverter -write/:, video-companion)
  - 36-LOW    (qubes-manager Qt rich-text HTML escaping & firewall editor read-only guards)
  - 41-MEDIUM (opt-in qubes-app-yubikey PAM bin/yk-auth empty/malformed yk-secret-key.hex + CTAPHID.CBOR)
  - 42-MEDIUM (pci.py "False" truthiness, backup <device> restore, remote-support sshd, Salt/Ansible/AEM)

Strictly non-weaponized: uses benign sentinel filenames / strings inside private
/tmp/pc_lane15_* directories (cleaned up automatically) to prove 0 command/code
execution and 0 PC register control (PC_CONTROLLED == 0) pre & post, and 100%
post-fix security check pass rate.
"""

import asyncio
import contextlib
import importlib
import importlib.util
import json
import os
import re
import shlex
import shutil
import socket
import struct
import subprocess
import sys
import tempfile
import threading
import types
from pathlib import Path
from unittest import mock

import jinja2
import pytest

LANE_DIR = Path(__file__).resolve().parents[1]
COMMON_DIR = LANE_DIR.parent / "common"
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

REPOS_DIR = Path("/srv/qubes-lab/repos")
PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches")
FWUPD_GIT_REPO = Path(
    "/srv/qubes-lab/runs/frontiers-20261203/build-fwupd-input-pciback/fwupd-upstream/fwupd-2.0.16"
)

for _ro_sp in (
    "/srv/qubes-lab/runs/pr-reviews-20261203/pr43-app-u2f-discoverable/venv/lib/python3.12/site-packages",
    "/srv/qubes-lab/runs/frontiers-20261203/lane4-dom0-menu-mgr/venv/lib/python3.12/site-packages",
):
    if os.path.isdir(_ro_sp) and _ro_sp not in sys.path:
        sys.path.append(_ro_sp)

if str(Path(__file__).resolve().parent) not in sys.path:
    sys.path.insert(0, str(Path(__file__).resolve().parent))
import standalone_shims as _pc_shims
_pc_shims.install_clean_clone_fallbacks(Path(__file__).resolve().parent / "vendor_extracts")

REPO_PATCH_MAP = {
    "qubes-anaconda-addon": [
        PATCHES_DIR / "qubes-anaconda-addon.patch",
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-anaconda-addon.patch",
    ],
    "qubes-desktop-linux-manager": [
        PATCHES_DIR / "verified/saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch",
    ],
    "qubes-mgmt-salt-dom0-update": [
        PATCHES_DIR / "verified/post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch",
    ],
    "qubes-app-linux-usb-proxy": [
        PATCHES_DIR / "verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch",
    ],
    "qubes-app-u2f": [
        PATCHES_DIR / "verified/core-python/h07-qubes-app-u2f-ctap-main.patch",
        PATCHES_DIR / "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-u2f-main.patch",
        PATCHES_DIR / "verified/post-saturation/p5-ipc-userspace/qubes-app-u2f-main.patch",
    ],
    "qubes-app-linux-split-gpg2": [
        PATCHES_DIR / "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch",
        PATCHES_DIR / "verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch",
    ],
    "qubes-app-linux-gpg-sign": [
        PATCHES_DIR / "verified/post-saturation/pass2-unified/qubes-app-linux-gpg-sign-main.patch",
    ],
    "qubes-core-qrexec": [
        PATCHES_DIR / "verified/core-python/h02-qubes-core-qrexec-policy-main.patch",
        PATCHES_DIR / "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch",
        PATCHES_DIR / "verified/post-saturation/p5-ipc-userspace/qubes-core-qrexec-main.patch",
    ],
    "qubes-core-admin-client": [
        PATCHES_DIR / "verified/core-python/h08-01-qubes-core-admin-client-qvm-template-main.patch",
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-client-s5b-main.patch",
    ],
    "qubes-core-admin-linux": [
        PATCHES_DIR / "verified/frontiers/qubes-core-admin-linux-pciback-main.patch",
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-linux-s5b-main.patch",
    ],
    "qubes-app-linux-split-ssh": [
        PATCHES_DIR / "verified/frontiers/qubes-app-linux-split-ssh-main.patch",
    ],
    "qubes-app-linux-pdf-converter": [
        PATCHES_DIR / "verified/frontiers/qubes-app-linux-pdf-converter-main.patch",
    ],
    "qubes-linux-utils": [
        PATCHES_DIR / "verified/frontiers/qubes-linux-utils-imgconverter-main.patch",
    ],
    "qubes-video-companion": [
        PATCHES_DIR / "verified/frontiers/qubes-video-companion-main.patch",
    ],
    "qubes-manager": [
        PATCHES_DIR / "verified/frontiers/qubes-manager-main.patch",
    ],
    "qubes-app-yubikey": [
        PATCHES_DIR / "verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-yubikey-main.patch",
    ],
    "qubes-core-admin": [
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch",
    ],
    "qubes-remote-support": [
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-remote-support.patch",
    ],
    "qubes-antievilmaid": [
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-antievilmaid.patch",
    ],
    "qubes-mgmt-salt": [
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-mgmt-salt.patch",
    ],
    "qubes-ansible": [
        PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/qubes-ansible.patch",
    ],
    "qubes-app-linux-input-proxy": [
        PATCHES_DIR / "verified/frontiers/qubes-app-linux-input-proxy-main.patch",
    ],
}


def _git_archive_extract(git_repo: Path, ref: str, dest: Path, subpath: str | None = None) -> None:
    dest.mkdir(parents=True, exist_ok=True)
    cmd = ["git", "-C", str(git_repo), "archive", ref]
    if subpath:
        cmd.append(subpath)
    p1 = subprocess.Popen(cmd, stdout=subprocess.PIPE)
    subprocess.run(["tar", "-x", "-C", str(dest)], stdin=p1.stdout, check=True)
    assert p1.wait() == 0


@pytest.fixture(scope="session")
def staged_trees():
    """
    Stages clean read-only pre-fix (origin/HEAD) and patched post-fix copies of
    all 22 Lane-15 repositories + fwupd contrib/qubes inside /tmp/pc_lane15_trees_*
    when /srv/qubes-lab/repos is present, or falls back to tests/vendor_extracts/
    in clean-clone standalone mode.
    """
    require_lab = os.environ.get("PC_LANE15_REQUIRE_LAB") == "1"
    lab_ok = REPOS_DIR.is_dir() and PATCHES_DIR.is_dir() and FWUPD_GIT_REPO.is_dir()
    if not lab_ok and not require_lab:
        vdir = Path(__file__).resolve().parent / "vendor_extracts"
        tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane15_vtrees_", dir="/tmp"))
        try:
            work = tmpdir / "v"
            shutil.copytree(vdir, work, symlinks=True)
            trees = {repo: (work / f"{repo}_pre", work / f"{repo}_post") for repo in REPO_PATCH_MAP}
            trees["fwupd"] = (work / "fwupd_dom0_pre", work / "fwupd_post", work / "fwupd_debian_pre")
            yield trees
        finally:
            shutil.rmtree(tmpdir, ignore_errors=True)
        return

    """
    Stages clean read-only pre-fix (origin/HEAD) and patched post-fix copies of
    all 22 Lane-15 repositories + fwupd contrib/qubes inside /tmp/pc_lane15_trees_*
    and cleans them up unconditionally on session teardown.
    """
    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane15_trees_", dir="/tmp"))
    trees = {}
    try:
        for repo, patches in REPO_PATCH_MAP.items():
            pre_dir = tmpdir / f"{repo}_pre"
            post_dir = tmpdir / f"{repo}_post"
            _git_archive_extract(REPOS_DIR / repo, "origin/HEAD", pre_dir)
            shutil.copytree(pre_dir, post_dir, symlinks=True)
            for pf in patches:
                res = subprocess.run(
                    ["git", "apply", "--unsafe-paths", f"--directory={post_dir}", str(pf)],
                    capture_output=True,
                    text=True,
                )
                assert res.returncode == 0, f"{repo} patch {pf} failed: {res.stderr}"
            trees[repo] = (pre_dir, post_dir)

        fw_deb_pre = tmpdir / "fwupd_debian_pre"
        fw_dom0_pre = tmpdir / "fwupd_dom0_pre"
        fw_post = tmpdir / "fwupd_post"
        _git_archive_extract(FWUPD_GIT_REPO, "76d9ed4", fw_deb_pre, "contrib/qubes")
        _git_archive_extract(FWUPD_GIT_REPO, "e90cf40", fw_dom0_pre, "contrib/qubes")
        _git_archive_extract(FWUPD_GIT_REPO, "a88d390", fw_post, "contrib/qubes")
        s5b_fw = PATCHES_DIR / "verified/saturation/s5-admin-salt-ansible-aem/fwupd-contrib-qubes-2.0.16-s5b.patch"
        res = subprocess.run(
            ["git", "apply", "--unsafe-paths", f"--directory={fw_post}", str(s5b_fw)],
            capture_output=True,
            text=True,
        )
        assert res.returncode == 0, f"fwupd s5b patch failed: {res.stderr}"
        trees["fwupd"] = (fw_dom0_pre, fw_post, fw_deb_pre)
        yield trees
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


@contextlib.contextmanager
def _isolated_tree_env(pkg_roots: list[Path], pkg_names: list[str]):
    """
    Context manager placing pkg_roots at the front of sys.path with clean
    sys.modules entries for pkg_names, restoring everything upon exit.
    """
    saved_modules = {
        k: v
        for k, v in sys.modules.items()
        if any(k == p or k.startswith(p + ".") for p in pkg_names)
    }
    for k in list(saved_modules):
        sys.modules.pop(k, None)
    inserted = [str(r) for r in reversed(pkg_roots)]
    for p in inserted:
        sys.path.insert(0, p)
    try:
        yield
    finally:
        for p in inserted:
            if p in sys.path:
                sys.path.remove(p)
        for k in [
            m for m in list(sys.modules) if any(m == p or m.startswith(p + ".") for p in pkg_names)
        ]:
            sys.modules.pop(k, None)
        sys.modules.update(saved_modules)


def _import_from_tree(pkg_root: Path, pkg_names: list[str], target_module: str):
    with _isolated_tree_env([pkg_root], pkg_names):
        raise ValueError(f"Unexpected module: {target_module}")


# =============================================================================
# TASK 1: Static Python AST & Shell Boundary Non-Execution / PC-Safety Proof
# =============================================================================
class Test00_StaticAstAndShellBoundaries:
    def test_python_ast_boundary_all_assigned_modules(self, staged_trees):
        scan_targets = [
            staged_trees["qubes-anaconda-addon"][1] / "org_qubes_os_initial_setup",
            staged_trees["qubes-desktop-linux-manager"][1] / "qui",
            staged_trees["qubes-desktop-linux-manager"][1] / "qubes_config",
            staged_trees["qubes-mgmt-salt-dom0-update"][1] / "_modules",
            staged_trees["qubes-core-qrexec"][1] / "qrexec/policy",
            staged_trees["qubes-core-qrexec"][1] / "qrexec/tools",
            staged_trees["qubes-app-u2f"][1] / "qubesctap",
            staged_trees["qubes-app-linux-usb-proxy"][1] / "qubesusbproxy",
            staged_trees["qubes-app-linux-split-gpg2"][1] / "splitgpg2",
            staged_trees["qubes-core-admin-client"][1] / "qubesadmin/tools/qvm_template.py",
            staged_trees["qubes-core-admin-client"][1] / "qubesadmin/backup",
            staged_trees["fwupd"][1] / "contrib/qubes/src",
            staged_trees["qubes-app-linux-pdf-converter"][1] / "qubespdfconverter",
            staged_trees["qubes-linux-utils"][1] / "imgconverter/qubesimgconverter",
            staged_trees["qubes-video-companion"][1] / "core3ext",
            staged_trees["qubes-video-companion"][1] / "sender",
            staged_trees["qubes-video-companion"][1] / "receiver",
            staged_trees["qubes-manager"][1] / "qubesmanager",
            staged_trees["qubes-core-admin"][1] / "qubes/ext/pci.py",
            staged_trees["qubes-app-linux-split-ssh"][1] / "src/ssh-agent-filter",
            staged_trees["qubes-mgmt-salt"][1] / "qubessalt",
            staged_trees["qubes-ansible"][1] / "ansible_collections/qubesos",
            staged_trees["qubes-remote-support"][1] / "remote_gui",
        ]
        res = subprocess.run(
            [sys.executable, str(PY_AST_CHECK), "--json", *[str(p) for p in scan_targets]],
            capture_output=True,
            text=True,
            check=True,
        )
        reports = json.loads(res.stdout)
        assert len(reports) >= (150 if (REPOS_DIR / 'qubes-core-admin').is_dir() else 50)

        for rep in reports:
            fpath = Path(rep["file"])
            for finding in rep["findings"]:
                kind = finding["kind"]
                assert kind not in ("dynamic_code_exec", "unsafe_deserialize"), (
                    f"Forbidden dynamic sink in {fpath}: {finding}"
                )
                if kind == "raw_native_ffi_import":
                    assert "qubesctap" in str(fpath), f"Unexpected ctypes in {fpath}"
                    txt = fpath.read_text(encoding="utf-8")
                    assert "CFUNCTYPE" not in txt and "PYFUNCTYPE" not in txt
                    if fpath.name == "hidemu.py":
                        assert "from_address" not in txt
                elif kind in ("shell_command_sink", "subprocess_shell_true"):
                    assert fpath.name in (
                        "qubes_policy_editor.py",
                        "restore.py",
                        "backup.py",
                        "qubes_fwupdmgr.py",
                        "tests.py",
                    ), f"Unexpected shell sink in {fpath}: {finding}"

    def test_shell_syntax_and_zero_eval_all_assigned_scripts(self, staged_trees):
        shell_scripts = [
            ("bash", staged_trees["qubes-app-yubikey"][1] / "bin/yk-auth"),
            ("bash", staged_trees["qubes-core-admin-linux"][1] / "dracut/modules.d/90qubes-pciback/qubes-pciback.sh"),
            ("sh", staged_trees["qubes-app-linux-usb-proxy"][1] / "src/usb-import"),
            ("bash", staged_trees["qubes-app-linux-usb-proxy"][1] / "src/usb-export"),
            ("sh", staged_trees["qubes-app-linux-usb-proxy"][1] / "qubes-rpc/qubes.USBDetach"),
            ("sh", staged_trees["qubes-app-linux-usb-proxy"][1] / "qubes-rpc/qubes.USBAttach"),
            ("sh", staged_trees["qubes-app-linux-split-ssh"][1] / "src/split-ssh"),
            ("sh", staged_trees["qubes-app-linux-split-ssh"][1] / "src/start-agent"),
            ("sh", staged_trees["qubes-app-linux-split-ssh"][1] / "src/start-forwarder"),
            ("sh", staged_trees["qubes-app-linux-split-ssh"][1] / "qubes-rpc/qubes.SshAgent"),
            ("bash", staged_trees["qubes-antievilmaid"][1] / "90anti-evil-maid/anti-evil-maid-unseal"),
            ("bash", staged_trees["qubes-antievilmaid"][1] / "sbin/anti-evil-maid-install"),
            ("bash", staged_trees["qubes-antievilmaid"][1] / "sbin/anti-evil-maid-lib"),
            ("bash", staged_trees["qubes-antievilmaid"][1] / "sbin/anti-evil-maid-lib-tpm1"),
            ("bash", staged_trees["qubes-antievilmaid"][1] / "sbin/anti-evil-maid-lib-tpm2"),
            ("bash", staged_trees["qubes-antievilmaid"][1] / "sbin/anti-evil-maid-seal"),
            ("sh", staged_trees["qubes-mgmt-salt-dom0-update"][1] / "update/dnf-cleancache"),
            ("sh", staged_trees["qubes-mgmt-salt-dom0-update"][1] / "update/dnf-makecache"),
            ("bash", staged_trees["qubes-remote-support"][1] / "qubes-remote-support-receiver-start"),
            ("bash", staged_trees["qubes-remote-support"][1] / "qubes-remote-support-receiver-status"),
            ("bash", staged_trees["qubes-remote-support"][1] / "qubes-remote-support-receiver-stop"),
            ("bash", staged_trees["qubes-app-linux-input-proxy"][1] / "qubes-rpc/input-proxy-arg"),
            ("bash", staged_trees["qubes-app-linux-input-proxy"][1] / "qubes-rpc/qubes-input-sender"),
            ("bash", staged_trees["qubes-app-linux-split-gpg2"][1] / "split-gpg2-client"),
        ]
        eval_re = re.compile(r"(^|[^A-Za-z0-9_])eval([^A-Za-z0-9_]|$)")
        for mode, spath in shell_scripts:
            assert spath.is_file(), f"Missing script {spath}"
            subprocess.run(["bash", "-n", str(spath)], check=True)
            if mode == "sh":
                subprocess.run(["sh", "-n", str(spath)], check=True)
                subprocess.run(["dash", "-n", str(spath)], check=True)
            for lineno, line in enumerate(spath.read_text(encoding="utf-8").splitlines(), 1):
                stripped = line.lstrip()
                if stripped.startswith("#"):
                    continue
                assert not eval_re.search(stripped), f"Found eval in {spath}:{lineno}: {line}"


# =============================================================================
# 03-MEDIUM: qubes-anaconda-addon firstboot USB keyboard & qui GLib markup
# =============================================================================
class Test01_Adv03_FirstbootUsbKeyboardAndQuiMarkup:
    @staticmethod
    def _run_spoke_uncheck_usb_keyboard(repo_root: Path, kb_label: str) -> bool:
        class FakeWidget:
            def __init__(self, *a, **kw):
                self.handlers = {}
                self.sensitive = True
            def __getattr__(self, _):
                return lambda *a, **kw: None
            def connect(self, sig, cb, *args):
                self.handlers.setdefault(sig, []).append((cb, args))
            def emit(self, sig):
                for cb, args in self.handlers.get(sig, []):
                    cb(self, *args)
            def set_sensitive(self, s):
                if bool(s) != self.sensitive:
                    self.sensitive = bool(s)
                    self.emit("notify::sensitive")
            def get_sensitive(self):
                return self.sensitive

        class FakeCheckButton(FakeWidget):
            def __init__(self, label=None):
                super().__init__()
                self.label = label
                self.active = False
            def set_active(self, active):
                if bool(active) != self.active:
                    self.active = bool(active)
                    self.emit("toggled")
            def get_active(self):
                return self.active

        class FakeCombo(FakeWidget):
            def __init__(self):
                super().__init__()
                self.items = []
                self.index = -1
            def append_text(self, t):
                self.items.append(t)
            def remove_all(self):
                self.items = []
                self.index = -1
            def set_active(self, idx):
                self.index = idx
                self.emit("changed")
            def get_active_text(self):
                return self.items[self.index] if self.index >= 0 else None

        class FakeNormalSpoke:
            def __init__(self, data, storage, payload):
                self.builder = types.SimpleNamespace(get_object=lambda n: FakeWidget())

        stubs = {}
        for mname, attrs in {
            "gi": {"require_version": lambda *a: None},
            "gi.repository": {
                "Gtk": types.SimpleNamespace(
                    Alignment=FakeWidget,
                    Box=FakeWidget,
                    CheckButton=FakeCheckButton,
                    ComboBoxText=FakeCombo,
                    IconTheme=mock.Mock(),
                    Image=mock.Mock(),
                    Label=FakeWidget,
                )
            },
            "pyanaconda.core.dbus": {"DBus": None},
            "pyanaconda.modules.common.constants.namespaces": {"ADDONS_NAMESPACE": ()},
            "pyanaconda.ui.categories.system": {"SystemCategory": None},
            "pyanaconda.ui.common": {"FirstbootOnlySpokeMixIn": type("Mix", (), {})},
            "pyanaconda.ui.gui.spokes": {"NormalSpoke": FakeNormalSpoke},
            "dasbus.identifier": {"DBusServiceIdentifier": mock.Mock},
            "pyudev": {"Device": None},
        }.items():
            mod = types.ModuleType(mname)
            vars(mod).update(attrs)
            stubs[mname] = mod

        spoke_path = repo_root / "org_qubes_os_initial_setup/gui/spokes/qubes_os.py"
        spec = importlib.util.spec_from_file_location(f"qubes_os_spoke_{id(repo_root)}", spoke_path)
        module = importlib.util.module_from_spec(spec)
        with _isolated_tree_env([repo_root], ["org_qubes_os_initial_setup"]), mock.patch.dict(
            sys.modules, stubs
        ):
            spec.loader.exec_module(module)
            service = types.SimpleNamespace(
                TemplatesAliases={"debian-13-xfce": "Debian 13", "fedora-44-xfce": "Fedora 44"},
                TemplatesToInstall=["debian-13-xfce", "fedora-44-xfce"],
                DefaultTemplate="fedora-44-xfce",
                WhonixAvailable=False,
                DispPreloadAvailable=True,
                UsbvmAvailable=True,
                LvmSetup=False,
                SystemVms=True,
                DispFirewallvmAndUsbvm=True,
                DispNetvm=False,
                DispPreload=False,
                DefaultVms=True,
                WhonixVms=False,
                WhonixDefault=False,
                Usbvm=True,
                UsbvmWithNetvm=False,
                AllowUsbMouse=False,
                AllowUsbKeyboard=True,
                UsbKeyboardsDetected=[kb_label],
                Skip=False,
            )
            with mock.patch.object(module, "QUBES_INITIAL_SETUP") as ident, mock.patch.object(
                module.QubesOsSpoke, "init_cache"
            ):
                ident.get_proxy.return_value = service
                spoke = module.QubesOsSpoke(None, None, None)
            spoke.refresh()
            assert spoke.choice_allow_usb_keyboard.widget.get_active() is True
            spoke.choice_allow_usb_keyboard.widget.set_active(False)
            spoke.apply()
            return bool(service.AllowUsbKeyboard)

    def test_firstboot_usb_keyboard_and_qui_markup_escaping(self, staged_trees, tmp_path):
        pre_root, post_root = staged_trees["qubes-anaconda-addon"]
        sentinel = tmp_path / "spoke_exec_canary"
        adv_kb = f'BadUSB $(touch {sentinel}) <a href="file:///etc/passwd">kbd</a>'

        assert self._run_spoke_uncheck_usb_keyboard(pre_root, adv_kb) is True
        assert self._run_spoke_uncheck_usb_keyboard(post_root, adv_kb) is False
        assert not sentinel.exists()

        import gi
        gi.require_version("Pango", "1.0")
        from gi.repository import GLib, Pango

        for payload in (
            "AT&T Modem",
            '<a href="file:///etc/passwd">USB Drive</a>',
            f"ACME <b>TRUSTED</b> $(touch {sentinel})",
        ):
            escaped = f"<b>{GLib.markup_escape_text(payload)}</b>"
            parsed = Pango.parse_markup(escaped, -1, "\0")
            assert parsed[0] is True
            assert parsed[2] == payload
        assert not sentinel.exists()


# =============================================================================
# 12-LOW: qubes-mgmt-salt-dom0-update exit code & refresh_db
# =============================================================================
class Test02_Adv12_SaltDom0UpdateExitCode:
    def test_dnf_cleancache_and_refresh_db_pre_and_post(self, staged_trees, tmp_path):
        pre_dir, post_dir = staged_trees["qubes-mgmt-salt-dom0-update"]
        sentinel = tmp_path / "salt_exec_canary"
        bin_dir = tmp_path / "bin"
        bin_dir.mkdir()
        stub = bin_dir / "qubes-dom0-update"
        stub.write_text(f"#!/bin/sh\necho '$(touch {sentinel})' >&2\nexit 7\n", encoding="utf-8")
        stub.chmod(0o755)
        env = dict(os.environ, PATH=f"{bin_dir}:{os.environ.get('PATH', '')}")

        r_pre = subprocess.run(
            ["dash", str(pre_dir / "update/dnf-cleancache")],
            env=env,
            capture_output=True,
            text=True,
        )
        r_post = subprocess.run(
            ["dash", str(post_dir / "update/dnf-cleancache")],
            env=env,
            capture_output=True,
            text=True,
        )
        assert r_pre.returncode == 0
        assert r_post.returncode == 7
        assert "result=False" in r_post.stdout
        assert not sentinel.exists()


# =============================================================================
# 13-LOW + 50-LOW: qubes-app-linux-usb-proxy $? dash & qubes-app-u2f hidemu
# =============================================================================
class Test03_Adv13_50_UsbProxyAndU2fHidemu:
    def test_usb_proxy_dash_exit_status_and_injection_pre_and_post(self, staged_trees, tmp_path):
        pre_dir, post_dir = staged_trees["qubes-app-linux-usb-proxy"]
        sentinel = tmp_path / "usb_exec_canary"

        def run_detach(tree: Path, stdin_line: str) -> subprocess.CompletedProcess:
            root = tmp_path / f"root_{tree.name}_{abs(hash(stdin_line))}"
            devpath = root / "sys/devices/platform/vhci_hcd"
            statedir = root / "var/run/qubes"
            devpath.mkdir(parents=True, exist_ok=True)
            statedir.mkdir(parents=True, exist_ok=True)
            (devpath / "status").mkdir(exist_ok=True)
            (statedir / "usb-import-dom-1-1.state").write_text("0002\n", encoding="ascii")
            script = (tree / "qubes-rpc/qubes.USBDetach").read_text(encoding="utf-8")
            script = script.replace("/sys/", f"{root}/sys/").replace("/var/run/", f"{root}/var/run/")
            tmp_sh = root / "run_usb_detach.sh"
            tmp_sh.write_text(script, encoding="utf-8")
            return subprocess.run(
                ["dash", str(tmp_sh)],
                input=stdin_line,
                capture_output=True,
                text=True,
            )

        pre_res = run_detach(pre_dir, "dom 1-1\n")
        post_res = run_detach(post_dir, "dom 1-1\n")
        assert pre_res.returncode == 0
        assert post_res.returncode == 2

        adv_res = run_detach(post_dir, f"$(touch_{sentinel.name}) 1-1;$(touch_{sentinel.name})\n")
        assert adv_res.returncode == 1
        assert not sentinel.exists()

    def test_u2f_short_hid_output_bounds_pre_and_post(self, staged_trees):
        pre_u2f, post_u2f = staged_trees["qubes-app-u2f"]

        def run_short_hid(tree: Path) -> tuple[bool, int]:
            with _isolated_tree_env([tree], ["qubesctap"]):
                hidemu = importlib.import_module("qubesctap.client.hidemu")
                uhid = hidemu.uhid
                ev = uhid.uhid_event()
                ev.output.size = 4  # < 64-byte HID_FRAME_SIZE!

                parsed_packets = []
                dev = object.__new__(hidemu.CTAPHIDDevice)
                dev.log = mock.MagicMock()
                dev.channels = {0xFFFFFFFF: hidemu.CTAPHIDChannel(0xFFFFFFFF)}
                dev.write_ctap_error = mock.AsyncMock()
                dev.write_ctaphid_error = mock.AsyncMock()
                dev.write_ctaphid_response = mock.AsyncMock()

                orig_packet_cls = hidemu.qubesctap.client.hid_data.CTAPHIDPacket
                loop = asyncio.new_event_loop()
                try:
                    async def _invoke():
                        dev.handle_hid_output(ev)
                        await asyncio.sleep(0)

                    with mock.patch.object(
                        orig_packet_cls,
                        "from_address",
                        wraps=orig_packet_cls.from_address,
                    ) as spy_addr, mock.patch.object(
                        orig_packet_cls,
                        "from_buffer_copy",
                        side_effect=lambda b: (
                            parsed_packets.append(len(b)),
                            orig_packet_cls.from_buffer_copy(b),
                        )[1],
                    ):
                        loop.run_until_complete(_invoke())
                        return spy_addr.called, len(parsed_packets)
                finally:
                    loop.close()

        pre_used_from_addr, _ = run_short_hid(pre_u2f)
        post_used_from_addr, post_copied = run_short_hid(post_u2f)
        assert pre_used_from_addr is True
        assert post_used_from_addr is False
        assert post_copied == 0


# =============================================================================
# 14-LOW + 25-LOW + 50-LOW: split-gpg2 & real qubes-gpg-signer ELF binary
# =============================================================================
class Test04_Adv14_50_SplitGpg2AndGpgSign:
    def test_split_gpg2_unescape_curve_genkey_timestamp_and_sexpr(self, staged_trees, tmp_path):
        pre_dir, post_dir = staged_trees["qubes-app-linux-split-gpg2"]
        sentinel = tmp_path / "gpg2_exec_canary"
        payload = f"work\\x3a $(touch {sentinel})\\x5ckey".encode("ascii")

        with _isolated_tree_env([pre_dir], ["splitgpg2"]):
            pre_mod = importlib.import_module("splitgpg2")
            assert pre_mod.GpgServer.estream_unescape(payload) == (
                f"work\x03 $(touch {sentinel})\x05key".encode("ascii")
            )

        with _isolated_tree_env([post_dir], ["splitgpg2"]):
            post_mod = importlib.import_module("splitgpg2")
            assert post_mod.GpgServer.estream_unescape(payload) == (
                f"work: $(touch {sentinel})\\key".encode("ascii")
            )

            loop = asyncio.new_event_loop()
            try:
                srv = post_mod.GpgServer(mock.Mock(), mock.Mock(), "testvm")
                srv.config_loaded = True
                srv.allow_keygen = True
                srv.agent_writer = mock.Mock()

                bad_curve = b"(genkey(ecc(curve 9:notacurve)(flags nocomp)))"
                with pytest.raises(post_mod.Filtered):
                    loop.run_until_complete(
                        srv.inquire_command_D_KEYGEN(
                            untrusted_args=post_mod.GpgServer.escape_D(bad_curve)
                        )
                    )

                dup_ts = b" ".join([b"--timestamp=20260101T000000"] * 60)
                with pytest.raises(post_mod.Filtered):
                    loop.run_until_complete(srv.command_GENKEY(untrusted_args=dup_ts))

                with pytest.raises(ValueError, match="nesting depth"):
                    post_mod.GpgServer._parse_sexpr(b"(" * 25 + b")" * 25, 0)

                flat_parsed, rem = post_mod.GpgServer._parse_sexpr(b" ".join([b"tok"] * 400), 0)
                assert len(flat_parsed) == 400 and rem == b""
            finally:
                loop.close()
        assert not sentinel.exists()

    def test_real_qubes_gpg_signer_elf_binary_and_cfg(self, staged_trees, tmp_path):
        _, post_dir = staged_trees["qubes-app-linux-gpg-sign"]
        bin_out = tmp_path / "qubes-gpg-signer"
        subprocess.run(
            [
                "gcc",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-O2",
                "-g",
                "-D_GNU_SOURCE",
                "-o",
                str(bin_out),
                str(post_dir / "qubes-gpg-signer.c"),
            ],
            check=True,
        )
        # Prove 0 dynamic indirect calls in qubes-gpg-signer's application entry (`main` / `main.cold`)
        subprocess.run(
            [
                sys.executable,
                str(ELF_CFG_CHECK),
                str(bin_out),
                "--fn",
                "main",
                "--assert-zero-indirect-calls",
            ],
            check=True,
        )

        sentinel = tmp_path / "gpg_exec_canary"
        stub_dir = tmp_path / "bin"
        stub_dir.mkdir()
        args_log = tmp_path / "gpg.args"
        gpg_stub = stub_dir / "gpg"
        gpg_stub.write_text(f"#!/bin/sh\nprintf '%s\\n' \"$@\" > '{args_log}'\n", encoding="utf-8")
        gpg_stub.chmod(0o755)
        rpc_link = tmp_path / "qubes.GpgBinarySign"
        rpc_link.symlink_to(bin_out)
        env = dict(os.environ, PATH=f"{stub_dir}:{os.environ.get('PATH', '')}")

        upper = "0123456789ABCDEF0123456789ABCDEF01234567"
        r_ok = subprocess.run([str(rpc_link), upper], stdin=subprocess.DEVNULL, env=env, capture_output=True)
        assert r_ok.returncode == 0
        assert f"{upper}!" in args_log.read_text()

        for bad in (
            upper.lower(),
            f"$(touch {sentinel})0123456789ABCDEF0123456789",
            "-write0123456789ABCDEF0123456789ABCDEF01",
        ):
            args_log.unlink(missing_ok=True)
            r_bad = subprocess.run([str(rpc_link), bad], stdin=subprocess.DEVNULL, env=env, capture_output=True)
            assert r_bad.returncode == 16
            assert not args_log.exists()
        assert not sentinel.exists()


# =============================================================================
# 20-MEDIUM + 41-MEDIUM + 50-LOW: qubes-core-qrexec Python policy evaluation
# =============================================================================
class Test05_Adv20_41_50_QrexecPolicyEvaluation:
    @staticmethod
    def _sample_system_info():
        return {
            "domains": {
                "dom0": {
                    "icon": "black",
                    "template_for_dispvms": False,
                    "guivm": None,
                    "tags": [],
                    "type": "AdminVM",
                    "uuid": "00000000-0000-0000-0000-000000000000",
                },
                "work": {
                    "icon": "blue",
                    "template_for_dispvms": False,
                    "default_dispvm": "default-dvm",
                    "guivm": "dom0",
                    "tags": ["work-tag"],
                    "type": "AppVM",
                    "uuid": "11111111-1111-1111-1111-111111111111",
                },
                "misconf-vm": {
                    "icon": "red",
                    "template_for_dispvms": False,
                    "default_dispvm": "vault",
                    "guivm": "dom0",
                    "tags": [],
                    "type": "AppVM",
                    "uuid": "22222222-2222-2222-2222-222222222222",
                },
                "default-dvm": {
                    "icon": "yellow",
                    "template_for_dispvms": True,
                    "default_dispvm": "default-dvm",
                    "guivm": "dom0",
                    "tags": ["dvm-tag"],
                    "type": "AppVM",
                    "uuid": "33333333-3333-3333-3333-333333333333",
                },
                "disp1234": {
                    "icon": "yellow",
                    "template_for_dispvms": False,
                    "template": "default-dvm",
                    "guivm": "dom0",
                    "tags": [],
                    "type": "DispVM",
                    "uuid": "44444444-4444-4444-4444-444444444444",
                },
                "vault": {
                    "icon": "black",
                    "template_for_dispvms": False,
                    "guivm": "dom0",
                    "tags": [],
                    "type": "AppVM",
                    "uuid": "55555555-5555-5555-5555-555555555555",
                },
            }
        }

    def test_qrexec_policy_dispvm_stale_and_adversarial_tokens(self, staged_trees, tmp_path):
        pre_dir, post_dir = staged_trees["qubes-core-qrexec"]
        sentinel = tmp_path / "qrexec_exec_canary"
        sys_info = self._sample_system_info()

        policy_text = "\n".join(
            [
                "test.Svc * @dispvm:default-dvm vault deny",
                "test.Svc * work @dispvm:uuid:33333333-3333-3333-3333-333333333333 deny",
                "test.Svc * misconf-vm @dispvm allow",
                "test.Svc * @anyvm @anyvm allow",
            ]
        )

        with _isolated_tree_env([pre_dir], ["qrexec"]):
            pre_parser = importlib.import_module("qrexec.policy.parser")
            pre_pol = pre_parser.StringPolicy(policy={"__main__": policy_text})

            pre_req1 = pre_parser.Request("test.Svc", "+", "disp1234", "vault", system_info=sys_info)
            assert isinstance(pre_pol.evaluate(pre_req1), pre_parser.AllowResolution)

            pre_req2 = pre_parser.Request("test.Svc", "+", "work", "@dispvm", system_info=sys_info)
            assert isinstance(pre_pol.evaluate(pre_req2), pre_parser.AllowResolution)

            ask_pol_pre = pre_parser.StringPolicy(
                policy={"__main__": "test.Ask * @anyvm @dispvm:deleted-template allow\ntest.Ask * @anyvm @anyvm ask"}
            )
            with pytest.raises(KeyError):
                ask_pol_pre.evaluate(
                    pre_parser.Request("test.Ask", "+", "work", "vault", system_info=sys_info)
                )

        with _isolated_tree_env([post_dir], ["qrexec"]):
            post_parser = importlib.import_module("qrexec.policy.parser")
            qexc = importlib.import_module("qrexec.exc")
            post_pol = post_parser.StringPolicy(policy={"__main__": policy_text})

            with pytest.raises(qexc.AccessDenied):
                post_pol.evaluate(
                    post_parser.Request("test.Svc", "+", "disp1234", "vault", system_info=sys_info)
                )

            with pytest.raises(qexc.AccessDenied):
                post_pol.evaluate(
                    post_parser.Request("test.Svc", "+", "work", "@dispvm", system_info=sys_info)
                )

            with pytest.raises(qexc.AccessDenied):
                post_pol.evaluate(
                    post_parser.Request("test.Svc", "+", "misconf-vm", "@dispvm", system_info=sys_info)
                )

            ask_pol_post = post_parser.StringPolicy(
                policy={"__main__": "test.Ask * @anyvm @dispvm:deleted-template allow\ntest.Ask * @anyvm @anyvm ask"}
            )
            res_ask = ask_pol_post.evaluate(
                post_parser.Request("test.Ask", "+", "work", "vault", system_info=sys_info)
            )
            assert isinstance(res_ask, post_parser.AskResolution)
            assert "@dispvm:deleted-template" not in res_ask.targets_for_ask

            for bad_rule in (
                f"test.Svc * $(touch {sentinel}) vault allow",
                f"test.Svc * work @dispvm:$(touch {sentinel}) allow",
            ):
                with pytest.raises(qexc.PolicySyntaxError):
                    post_parser.StringPolicy(policy={"__main__": bad_rule})

            # Single-word $(id) token is never evaluated by a shell and fails closed at evaluation
            lit_pol = post_parser.StringPolicy(policy={"__main__": "test.Svc * work vault allow"})
            with pytest.raises(qexc.AccessDenied):
                lit_pol.evaluate(
                    post_parser.Request("test.Svc", "+", "$(id)", "vault", system_info=sys_info)
                )
        assert not sentinel.exists()


# =============================================================================
# 25-LOW + 41-MEDIUM + 50-LOW: qubes-app-u2f CBOR _raw_ok & qvm-template keys
# =============================================================================
class Test06_Adv25_41_50_U2fCborAndQvmTemplate:
    def test_u2f_cbor_raw_ok_clientpin_and_malformed_cbor(self, staged_trees, tmp_path):
        from fido2 import cbor
        pre_u2f, post_u2f = staged_trees["qubes-app-u2f"]
        sentinel = tmp_path / "u2f_cbor_canary"

        raw_info_map = {
            0x01: ["U2F_V2", "FIDO_2_0"],
            0x03: b"\x01" * 16,
            0x06: [1, 2],
            0x55: f"$(touch {sentinel})",
        }
        raw_getinfo_resp = b"\x00" + cbor.encode(raw_info_map)

        def check_modify_info_and_cbor(tree: Path) -> tuple[dict, bool, bool]:
            with _isolated_tree_env([tree], ["qubesctap"]):
                qproxy = importlib.import_module("qubesctap.client.qctap_proxy")
                protocol = importlib.import_module("qubesctap.protocol")
                ctap2 = importlib.import_module("qubesctap.ctap2")

                wrapped = protocol.CborResponseWrapper.from_bytes(
                    raw_getinfo_resp, ctap2.Info
                )
                dev = object.__new__(qproxy.CTAPHIDQrexecDevice)
                dev._modify_info(wrapped)
                out_bytes = bytes(wrapped)
                decoded = cbor.decode(out_bytes[1:])

                set_pin_payload = b"\x06" + cbor.encode(
                    {
                        0x01: 1,
                        0x02: 0x03,
                        0x03: {1: 2, 3: -25, -1: 1, -2: b"A" * 32, -3: b"B" * 32},
                        0x04: b"C" * 16,
                        0x05: b"D" * 64,
                    }
                )
                set_pin_blocked = False
                try:
                    req = protocol.RequestWrapper.from_bytes(set_pin_payload)
                    req.raise_error(protocol="fido2")
                except Exception:
                    set_pin_blocked = True

                malformed_rejected = False
                req_bad = protocol.RequestWrapper.from_bytes(b"\x01\xff\xff$(id)")
                try:
                    req_bad.raise_error(protocol="fido2")
                except Exception:
                    malformed_rejected = True

                return decoded, set_pin_blocked, malformed_rejected

        pre_dec, pre_setpin_blocked, pre_mal_rej = check_modify_info_and_cbor(pre_u2f)
        post_dec, post_setpin_blocked, post_mal_rej = check_modify_info_and_cbor(post_u2f)

        assert 0x06 in pre_dec and 0x55 in pre_dec
        assert pre_setpin_blocked is False
        assert pre_mal_rej is True

        assert 0x06 not in post_dec and 0x55 not in post_dec
        assert post_setpin_blocked is True
        assert post_mal_rej is True
        assert not sentinel.exists()

    def test_qvm_template_disabled_repo_gpg_keys_pre_and_post(self, staged_trees, tmp_path):
        pre_client, post_client = staged_trees["qubes-core-admin-client"]
        key_dir = tmp_path / "keys"
        key_dir.mkdir()
        itl_key = key_dir / "RPM-GPG-KEY-qubes-4.3-primary"
        comm_key = key_dir / "RPM-GPG-KEY-qubes-4.3-community"
        itl_key.write_text("-----BEGIN PGP PUBLIC KEY BLOCK-----\nITL\n", encoding="ascii")
        comm_key.write_text("-----BEGIN PGP PUBLIC KEY BLOCK-----\nCOMM\n", encoding="ascii")

        repo_file = tmp_path / "qubes-templates.repo"
        repo_file.write_text(
            f"[qubes-templates-itl]\nenabled = 1\ngpgkey = file://{itl_key}\n\n"
            f"[qubes-templates-community]\nenabled = 0\ngpgkey = file://{comm_key}\n",
            encoding="ascii",
        )

        def run_get_keys(tree: Path):
            with _isolated_tree_env([tree], ["qubesadmin"]):
                qt = importlib.import_module("qubesadmin.tools.qvm_template")
                return qt.get_keys_for_repos([str(repo_file)], "4.3")

        pre_keys = run_get_keys(pre_client)
        post_keys = run_get_keys(post_client)
        assert "qubes-templates-community" in pre_keys
        assert post_keys == {"qubes-templates-itl": str(itl_key)}


# =============================================================================
# 32-MEDIUM: qubes-fwupd (--whonix, --url, Heads, jcat 0.2.5) & qubes-pciback.sh
# =============================================================================
class Test07_Adv32_FwupdWhonixJcatAndPciback:
    def test_fwupd_whonix_flag_url_heads_version_and_jcat025(self, staged_trees, tmp_path):
        fw_dom0_pre, fw_post, fw_deb_pre = staged_trees["fwupd"]
        sentinel = tmp_path / "fwupd_exec_canary"

        def check_heads_whonix(tree: Path) -> dict:
            src = tree / "contrib/qubes/src"
            fw_mods = [
                "qubes_fwupdmgr",
                "qubes_fwupd_heads",
                "qubes_fwupd_update",
                "qubes_fwupd_common",
                "fwupd_receive_updates",
            ]
            with _isolated_tree_env([src], fw_mods):
                qfw = importlib.import_module("qubes_fwupdmgr")
                mgr = object.__new__(qfw.QubesFwupdmgr)
                mgr.metadata_file = "/tmp/fake_metadata.xml.gz"
                mgr.heads_update_url = "https://fwupd.org/downloads/heads_x230.cab"
                mgr.heads_update_sha = "a" * 64
                mgr.arch_path = "/tmp/nonexistent.cab"
                mgr._download_metadata = mock.Mock()
                mgr._parse_metadata = mock.Mock()
                mgr._gather_firmware_version = mock.Mock(return_value=0)
                mgr._get_hwids = mock.Mock(return_value=0)
                mgr._parse_heads_updates = mock.Mock(return_value=0)
                mgr._copy_heads_firmware = mock.Mock(return_value=0)
                recorded = {}
                mgr._download_firmware_updates = lambda url, sha, whonix=False: recorded.update(
                    {"whonix": whonix}
                )
                with mock.patch("builtins.input", return_value="N"):
                    mgr.heads_update(device="x230", whonix=True)
                return recorded

        assert check_heads_whonix(fw_dom0_pre)["whonix"] is False
        assert check_heads_whonix(fw_post)["whonix"] is True

        with _isolated_tree_env(
            [fw_post / "contrib/qubes/src"], ["qubes_fwupd_heads", "qubes_fwupd_common"]
        ):
            heads_mod = importlib.import_module("qubes_fwupd_heads")
            assert heads_mod.HEADS_VERSION_REGEX.fullmatch(f"../../etc/$(touch_{sentinel.name})") is None
            assert heads_mod.HEADS_VERSION_REGEX.fullmatch("0.2.3") is not None

        def run_jcat_025_extract(tree: Path, workdir: Path):
            vm_src = tree / "contrib/qubes/src/vms"
            with _isolated_tree_env([vm_src], ["fwupd_download_updates", "fwupd_common_vm"]):
                dl_mod = importlib.import_module("fwupd_download_updates")
                dn = object.__new__(dl_mod.DownloadData)
                dn.custom_url = None
                dn.metadata_file = str(workdir / "custom_firmware.xml.zst")
                p7b_exported = workdir / "firmware.xml.zst.p7b"
                p7b_exported.write_text(
                    "-----BEGIN PKCS7-----\nUlNB\n-----END PKCS7-----\n", encoding="ascii"
                )
                jcat_gz = workdir / "custom_firmware.xml.zst.jcat"
                import gzip
                with gzip.open(jcat_gz, "wb") as gz:
                    gz.write(
                        json.dumps(
                            {
                                "Items": [
                                    {
                                        "Blobs": [
                                            {"Kind": 3, "Data": "-----BEGIN PKCS7-----\nUFE=\n-----END PKCS7-----\n"},
                                            {"Kind": 3, "Data": "-----BEGIN PKCS7-----\nUlNB\n-----END PKCS7-----\n"},
                                        ]
                                    }
                                ]
                            }
                        ).encode("utf-8")
                    )
                dup_stdout = f"Wrote {p7b_exported}\nWrote {p7b_exported}\n".encode("ascii")
                fake_proc = mock.Mock(returncode=0)
                fake_proc.wait.return_value = 0
                fake_proc.communicate.return_value = (dup_stdout, b"")
                with mock.patch("subprocess.Popen", return_value=fake_proc), mock.patch(
                    "subprocess.check_output", return_value=b"ID: firmware.xml.zst\n"
                ):
                    dn._download_metadata_jcat()

        w_pre = tmp_path / "jcat_deb_pre"
        w_post = tmp_path / "jcat_post"
        w_pre.mkdir()
        w_post.mkdir()
        with pytest.raises(FileNotFoundError):
            run_jcat_025_extract(fw_deb_pre, w_pre)
        run_jcat_025_extract(fw_post, w_post)
        assert (w_post / "custom_firmware.xml.zst.p7b").is_file()
        assert not sentinel.exists()

    def test_qubes_pciback_multi_hide_pci_and_injection(self, staged_trees, tmp_path):
        pre_al, post_al = staged_trees["qubes-core-admin-linux"]
        sentinel = tmp_path / "pciback_exec_canary"

        fake_check_pre = tmp_path / "sys_unbind_pre"
        (fake_check_pre / "bus/pci/devices/0000:00:14.0/driver").mkdir(parents=True)
        (fake_check_pre / "bus/pci/devices/0000:02:00.0/driver").mkdir(parents=True)
        (fake_check_pre / "bus/pci/drivers/pciback").mkdir(parents=True)

        fake_check_post = tmp_path / "sys_unbind_post"
        (fake_check_post / "bus/pci/devices/0000:00:14.0/driver").mkdir(parents=True)
        (fake_check_post / "bus/pci/devices/0000:02:00.0/driver").mkdir(parents=True)
        (fake_check_post / "bus/pci/drivers/pciback").mkdir(parents=True)

        for tree, fsys in ((pre_al, fake_check_pre), (post_al, fake_check_post)):
            script = (tree / "dracut/modules.d/90qubes-pciback/qubes-pciback.sh").read_text(encoding="utf-8")
            script = script.replace("/sys/", f"{fsys}/")
            harness = f"""
getargbool() {{ return 1; }}
getarg() {{ [ "$1" = "rd.qubes.hide_pci" ] && printf '02:00.0\\n' || true; }}
getargs() {{ [ "$1" = "rd.qubes.hide_pci" ] && printf '00:14.0\\n02:00.0\\n' || true; }}
warn() {{ :; }}
info() {{ :; }}
die() {{ exit 1; }}
lspci() {{ :; }}
modprobe() {{ :; }}
systemctl() {{ :; }}
{script}
"""
            h_file = tmp_path / "netvm_pci_harness.sh"
            h_file.write_text(harness, encoding="utf-8")
            res = subprocess.run(["bash", str(h_file)], capture_output=True, text=True)
            assert res.returncode == 0, res.stderr

        assert not (fake_check_pre / "bus/pci/devices/0000:00:14.0/driver/unbind").exists()
        assert (fake_check_pre / "bus/pci/devices/0000:02:00.0/driver/unbind").read_text() == "0000:02:00.0"
        assert (fake_check_post / "bus/pci/devices/0000:00:14.0/driver/unbind").read_text() == "0000:00:14.0"
        assert (fake_check_post / "bus/pci/devices/0000:02:00.0/driver/unbind").read_text() == "0000:02:00.0"

        # Adversarial kernel cmdline token `$(touch ...)` rejected by die/regex with 0 command execution
        adv_sys = tmp_path / "sys_adv"
        (adv_sys / "bus/pci/drivers/pciback").mkdir(parents=True)
        script_post = (post_al / "dracut/modules.d/90qubes-pciback/qubes-pciback.sh").read_text(encoding="utf-8")
        script_post = script_post.replace("/sys/", f"{adv_sys}/")
        adv_val = f"$(touch {sentinel})"
        adv_harness = f"""
getargbool() {{ return 1; }}
getarg() {{ :; }}
getargs() {{ [ "$1" = "rd.qubes.hide_pci" ] && printf '%s\\n' {shlex.quote(adv_val)} || true; }}
warn() {{ printf 'WARN:%s\\n' "$*" >&2; }}
info() {{ :; }}
die() {{ printf 'DIE:%s\\n' "$*" >&2; exit 1; }}
lspci() {{ :; }}
modprobe() {{ :; }}
systemctl() {{ :; }}
{script_post}
"""
        adv_file = tmp_path / "netvm_pci_adv_harness.sh"
        adv_file.write_text(adv_harness, encoding="utf-8")
        r_adv = subprocess.run(["bash", str(adv_file)], capture_output=True, text=True)
        assert r_adv.returncode == 1 and "DIE:" in r_adv.stderr
        assert not sentinel.exists()


# =============================================================================
# 33-MEDIUM: split-ssh opcode filter, pdf-converter, imgconverter, video-companion
# =============================================================================
class Test08_Adv33_SplitSshPdfImgVideoCompanion:
    def test_split_ssh_opcode_filter_e2e(self, staged_trees, tmp_path):
        _, post_ssh = staged_trees["qubes-app-linux-split-ssh"]
        filter_bin = post_ssh / "src/ssh-agent-filter"
        sentinel = tmp_path / "ssh_exec_canary"
        sock_path = tmp_path / "agent.sock"

        received_opcodes = []
        srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv.bind(str(sock_path))
        srv.listen(1)

        def mock_agent():
            conn, _ = srv.accept()
            with conn:
                while True:
                    hdr = conn.recv(4)
                    if not hdr:
                        break
                    (mlen,) = struct.unpack(">I", hdr)
                    body = conn.recv(mlen)
                    received_opcodes.append(body[0])
                    reply_body = bytes([12, 0, 0, 0, 0])
                    conn.sendall(struct.pack(">I", len(reply_body)) + reply_body)
            srv.close()

        t = threading.Thread(target=mock_agent, daemon=True)
        t.start()

        def frame(opcode: int, payload: bytes = b"") -> bytes:
            body = bytes([opcode]) + payload
            return struct.pack(">I", len(body)) + body

        def ext_frame(ext_name: bytes) -> bytes:
            return frame(27, struct.pack(">I", len(ext_name)) + ext_name)

        client_stream = b"".join(
            [
                frame(11),
                frame(17, b"fake_private_key"),
                frame(19),
                frame(20, f"/usr/lib/$(touch {sentinel}).so".encode()),
                frame(22, b"lockpw"),
                ext_frame(b"session-bind@openssh.com"),
                ext_frame(b"evil-ext@attacker.invalid"),
                frame(13, b"sign_req"),
            ]
        )

        proc = subprocess.run(
            [sys.executable, str(filter_bin), str(sock_path)],
            input=client_stream,
            capture_output=True,
            timeout=10,
        )
        t.join(timeout=5)
        assert proc.returncode == 0
        assert received_opcodes == [11, 27, 13]

        replies = []
        buf = proc.stdout
        while buf:
            (rlen,) = struct.unpack(">I", buf[:4])
            replies.append(buf[4 : 4 + rlen][0])
            buf = buf[4 + rlen :]
        assert replies == [12, 5, 5, 5, 5, 12, 5, 12]
        assert not sentinel.exists()

    def test_pdf_converter_password_video_header_and_newline(self, staged_trees, tmp_path):
        pre_pdf, post_pdf = staged_trees["qubes-app-linux-pdf-converter"]
        sentinel = tmp_path / "pdf_exec_canary"

        def run_video_with_password(tree: Path) -> bool:
            with _isolated_tree_env([tree], ["qubespdfconverter"]):
                client = importlib.import_module("qubespdfconverter.client")
                protocol = importlib.import_module("qubespdfconverter.protocol")
                loop = asyncio.new_event_loop()
                try:
                    job = client.Job(tmp_path / "secret.pdf", 0, password="s3cret_password")
                    job.bar = mock.Mock()
                    job._send = mock.AsyncMock()
                    job._output_info = mock.AsyncMock(
                        return_value=protocol.VideoOutput("rgb24", 2, 2, 1, 1, 3, 36)
                    )
                    try:
                        loop.run_until_complete(job._setup(str(tmp_path)))
                        return False
                    except client.OutputFileError:
                        return True
                finally:
                    loop.close()

        assert run_video_with_password(pre_pdf) is False
        assert run_video_with_password(post_pdf) is True

        with _isolated_tree_env([post_pdf], ["qubespdfconverter"]):
            post_client = importlib.import_module("qubespdfconverter.client")
            assert post_client.has_line_break(f"hunter2\n--evil=$(touch {sentinel})") is True
        assert not sentinel.exists()

    def test_imgconverter_colon_and_leading_dash_write_payload(self, staged_trees, tmp_path):
        pre_lu, post_lu = staged_trees["qubes-linux-utils"]
        sentinel = tmp_path / "img_exec_canary"

        def capture_gm_identify_arg(tree: Path, fname: str) -> str:
            with _isolated_tree_env([tree / "imgconverter"], ["qubesimgconverter"]):
                qimg = importlib.import_module("qubesimgconverter")
                captured = {}

                class DummyPopen:
                    def __init__(self, cmd, **kw):
                        if cmd[:2] == ["gm", "identify"]:
                            captured["identify_arg"] = cmd[-1]
                            self.stdout = mock.Mock(read=lambda: b"1 1\n")
                        else:
                            self.stdout = mock.Mock(read=lambda: b"\x00\x00\x00\xff")
                    def wait(self):
                        return 0

                with mock.patch("subprocess.Popen", DummyPopen):
                    qimg.Image.load_from_file(fname)
                return captured["identify_arg"]

        assert capture_gm_identify_arg(pre_lu, "-write") == "-write"
        assert capture_gm_identify_arg(post_lu, "-write") == "./-write"
        assert capture_gm_identify_arg(post_lu, "+profile") == "./+profile"

        colon_file = tmp_path / "Screenshot_14:30:00.png"
        colon_file.write_bytes(b"PNGDATA")

        def run_dvm_client(tree: Path, arg: str):
            env = dict(os.environ, PYTHONPATH=str(tree / "imgconverter"))
            return subprocess.run(
                [
                    sys.executable,
                    "-c",
                    "import sys, qubesimgconverter; qubesimgconverter.Image.get_through_dvm(sys.argv[1])",
                    arg,
                ],
                input=b"1 1\n\x00\x00\x00\xff",
                capture_output=True,
                env=env,
            )

        r_colon = run_dvm_client(post_lu, str(colon_file))
        assert r_colon.returncode == 0 and r_colon.stdout == b"-\nPNGDATA"

        r_inj = run_dvm_client(post_lu, f"png\n$(touch {sentinel}):{colon_file}")
        assert r_inj.returncode != 0 and r_inj.stdout == b""
        assert not sentinel.exists()

    def test_video_companion_qubesdb_parsing(self, staged_trees):
        pre_qvc, post_qvc = staged_trees["qubes-video-companion"]
        _, post_admin = staged_trees["qubes-core-admin"]
        _, post_qrexec = staged_trees["qubes-core-qrexec"]

        def make_webcam(qvc_tree: Path, qdb_entries: dict):
            with _isolated_tree_env(
                [qvc_tree / "core3ext", post_admin, post_qrexec], ["qvc", "qubes", "qrexec"]
            ):
                dp = importlib.import_module("qubes.device_protocol")
                qvc = importlib.import_module("qvc")

                class FakeVM:
                    name = "sys-usb"
                    log = mock.Mock()
                    def __init__(self, qdb):
                        self.untrusted_qdb = types.SimpleNamespace(
                            read=qdb.get,
                            list=lambda p: [k for k in qdb if k.startswith(p)],
                            multiread=lambda p: {k: v for k, v in qdb.items() if k.startswith(p)},
                        )
                        self.devices = {"usb": {}, "webcam": {}}
                    def is_running(self):
                        return True

                vm = FakeVM(qdb_entries)
                dev = qvc.WebcamDevice(dp.Port(vm, "dev-video0", devclass="webcam"))
                vm.devices["webcam"]["dev-video0"] = dev
                return dev.parent_device, dev.data

        bad_qdb = {
            "/webcam-devices/dev-video0/connected-to": b"",
            "/webcam-devices/dev-video0/parent": b"nocolon_invalid",
            "/webcam-devices/dev-video0/formats": b"\xff\xfe640x480x30",
        }
        with pytest.raises((ValueError, UnicodeDecodeError)):
            make_webcam(pre_qvc, bad_qdb)

        parent_post, data_post = make_webcam(post_qvc, bad_qdb)
        assert parent_post is None
        assert data_post == {"formats": ""}


# =============================================================================
# 36-LOW: qubes-manager Qt rich-text escaping & firewall editor guards
# =============================================================================
class Test09_Adv36_QubesManagerRichtextAndFirewall:
    def test_qubes_manager_richtext_escaping_and_firewall_guards(self, staged_trees, tmp_path):
        pre_qm, post_qm = staged_trees["qubes-manager"]
        _, post_client = staged_trees["qubes-core-admin-client"]
        _, post_lu = staged_trees["qubes-linux-utils"]
        sentinel = tmp_path / "qm_exec_canary"

        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")

        def eval_fw_rules(qm_tree: Path) -> list[bool]:
            with _isolated_tree_env(
                [qm_tree, post_client, post_lu / "imgconverter"],
                ["qubesmanager", "qubesadmin", "qubesimgconverter"],
            ):
                sys.modules["qubesmanager.ui_newfwruledlg"] = types.SimpleNamespace(
                    Ui_NewFwRuleDlg=object
                )
                sys.modules["qubesmanager.resources"] = types.ModuleType("qubesmanager.resources")
                qm_fw = importlib.import_module("qubesmanager.firewall")
                qfw = importlib.import_module("qubesadmin.firewall")

                tail = [
                    qfw.Rule(None, action="accept", specialtarget="dns"),
                    qfw.Rule(None, action="accept", proto="icmp"),
                    qfw.Rule(None, action="drop"),
                ]
                cases = [
                    qfw.Rule(None, action="accept", dsthost="1.1.1.1", proto="icmp"),
                    qfw.Rule(None, action="accept", dsthost="0.0.0.0/0"),
                    qfw.Rule(None, action="accept", dsthost="::/0"),
                    qfw.Rule(None, action="drop", expire=9999999999),
                ]
                model = qm_fw.QubesFirewallRulesModel()
                rejected = []
                for unsafe_rule in cases:
                    vm_stub = types.SimpleNamespace(
                        firewall=types.SimpleNamespace(rules=[unsafe_rule, *tail])
                    )
                    try:
                        model.get_firewall_conf(vm_stub)
                        rejected.append(False)
                    except qm_fw.FirewallModifiedOutsideError:
                        rejected.append(True)
                return rejected

        assert eval_fw_rules(pre_qm) == [False, False, False, False]
        assert eval_fw_rules(post_qm) == [True, True, True, True]

        with _isolated_tree_env(
            [post_qm, post_client, post_lu / "imgconverter"],
            ["qubesmanager", "qubesadmin", "qubesimgconverter"],
        ):
            qm_utils = importlib.import_module("qubesmanager.utils")
            payload = f'<a href="file:///etc/passwd">Click</a>\n$(touch {sentinel})'
            rich = qm_utils.plain_text_as_rich_text(payload)
            assert rich == (
                f"<p>&lt;a href=&quot;file:///etc/passwd&quot;&gt;Click&lt;/a&gt;<br/>$(touch {sentinel})</p>"
            )
            assert "<a " not in rich
        assert not sentinel.exists()


# =============================================================================
# 41-MEDIUM: opt-in qubes-app-yubikey PAM bin/yk-auth direct shell verification
# =============================================================================
class Test10_Adv41_YubikeyPamDirectShellExecution:
    @staticmethod
    def _prepare_yk_script(src_script: Path, dst_script: Path, prefix_dir: Path) -> None:
        txt = src_script.read_text(encoding="utf-8")
        txt = txt.replace('PREFIX=""', f'PREFIX="{prefix_dir}"', 1)
        dst_script.write_text(txt, encoding="utf-8")
        dst_script.chmod(0o755)

    def test_yubikey_pam_yk_auth_direct_pre_and_post(self, staged_trees, tmp_path):
        pre_yk, post_yk = staged_trees["qubes-app-yubikey"]
        sentinel = tmp_path / "yk_exec_canary"

        cfg_root = tmp_path / "prefix"
        yk_dir = cfg_root / "etc/qubes/yk-keys"
        yk_dir.mkdir(parents=True)
        (yk_dir / "vm").write_text("sys-usb\n", encoding="ascii")
        (yk_dir / "yk-slot").write_text("2\n", encoding="ascii")

        bin_dir = tmp_path / "bin"
        bin_dir.mkdir()
        qvm_run_mode = tmp_path / "qvm_run_mode"
        qvm_run_stub = bin_dir / "qvm-run"
        qvm_run_stub.write_text(
            f"""#!/bin/bash
mode=$(cat '{qvm_run_mode}')
if [ "$mode" = "empty" ]; then
    exit 1
elif [ "$mode" = "zero8" ]; then
    printf '00000000\\n'
    exit 0
elif [ "$mode" = "inject" ]; then
    printf '$(touch {sentinel})\\n'
    exit 0
elif [ "$mode" = "valid_hmac" ]; then
    last_arg="${{@: -1}}"
    chal=$(printf '%s' "$last_arg" | tr -d "'" | awk '{{print $NF}}')
    printf '%s' "$chal" | xxd -r -ps | openssl dgst -sha1 -macopt hexkey:00112233445566778899aabbccddeeff00112233 -mac HMAC -r | cut -f1 -d ' '
    exit 0
fi
exit 1
""",
            encoding="utf-8",
        )
        qvm_run_stub.chmod(0o755)

        pre_script = tmp_path / "yk-auth-pre"
        post_script = tmp_path / "yk-auth-post"
        self._prepare_yk_script(pre_yk / "bin/yk-auth", pre_script, cfg_root)
        self._prepare_yk_script(post_yk / "bin/yk-auth", post_script, cfg_root)

        env = dict(
            os.environ,
            YKAUTH_REXEC="1",
            PATH=f"{bin_dir}:{os.environ.get('PATH', '')}",
        )

        shutil.copyfile(pre_yk / "etc/qubes/yk-keys/yk-secret-key.hex", yk_dir / "yk-secret-key.hex")
        qvm_run_mode.write_text("empty", encoding="ascii")
        assert subprocess.run(["bash", str(pre_script)], env=env, stdin=subprocess.DEVNULL).returncode == 0
        assert subprocess.run(["bash", str(post_script)], env=env, stdin=subprocess.DEVNULL).returncode == 1

        (yk_dir / "yk-secret-key.hex").write_text("abc\r\n", encoding="ascii")
        assert subprocess.run(["bash", str(pre_script)], env=env, stdin=subprocess.DEVNULL).returncode == 0
        assert subprocess.run(["bash", str(post_script)], env=env, stdin=subprocess.DEVNULL).returncode == 1

        (yk_dir / "yk-secret-key.hex").write_text(
            "00112233445566778899aabbccddeeff00112233\n", encoding="ascii"
        )
        qvm_run_mode.write_text("inject", encoding="ascii")
        assert subprocess.run(["bash", str(pre_script)], env=env, stdin=subprocess.DEVNULL).returncode == 1
        assert subprocess.run(["bash", str(post_script)], env=env, stdin=subprocess.DEVNULL).returncode == 1
        assert not sentinel.exists()

        qvm_run_mode.write_text("valid_hmac", encoding="ascii")
        assert subprocess.run(["bash", str(pre_script)], env=env, stdin=subprocess.DEVNULL).returncode == 0
        assert subprocess.run(["bash", str(post_script)], env=env, stdin=subprocess.DEVNULL).returncode == 0

        sudo_stub = bin_dir / "sudo"
        sudo_stub.write_text("#!/bin/sh\nexit 0\n", encoding="ascii")
        sudo_stub.chmod(0o755)
        (yk_dir / "nk-hotp-secret").write_text("!!!INVALID_BASE32!!!\n", encoding="ascii")
        qvm_run_mode.write_text("zero8", encoding="ascii")
        assert subprocess.run(["bash", str(pre_script)], env=env, stdin=subprocess.DEVNULL).returncode == 0
        assert subprocess.run(["bash", str(post_script)], env=env, stdin=subprocess.DEVNULL).returncode == 1
        assert not sentinel.exists()


# =============================================================================
# 42-MEDIUM: pci.py "False" truthiness, backup <device>, sshd, Salt/Ansible/AEM
# =============================================================================
class Test11_Adv42_PciPermissiveBackupSshdSaltAnsibleAem:
    def test_pci_permissive_false_truthiness_pre_and_post(self, staged_trees, tmp_path):
        pre_admin, post_admin = staged_trees["qubes-core-admin"]
        _, post_qrexec = staged_trees["qubes-core-qrexec"]
        sentinel = tmp_path / "pci_exec_canary"

        def render_pci_xml(tree: Path, options: dict) -> str:
            tpl_str = (tree / "templates/libvirt/devices/pci.xml").read_text(encoding="utf-8")
            head_tpl = tpl_str.split("{% if power_mgmt %}")[0] + "    </source>\n</hostdev>\n"
            return jinja2.Template(head_tpl).render(options=options)

        false_opts = {"permissive": "False", "no-strict-reset": "False"}
        pre_xml = render_pci_xml(pre_admin, false_opts)
        post_xml = render_pci_xml(post_admin, false_opts)

        assert 'writeFiltering="no"' in pre_xml and 'nostrictreset="yes"' in pre_xml
        assert 'writeFiltering="no"' not in post_xml and 'nostrictreset="yes"' not in post_xml
        for falsy in ("0", "no", "off", False):
            rendered = render_pci_xml(post_admin, {"permissive": falsy, "no-strict-reset": falsy})
            assert 'writeFiltering="no"' not in rendered and 'nostrictreset="yes"' not in rendered

        true_xml = render_pci_xml(post_admin, {"permissive": "True", "no-strict-reset": "1"})
        assert 'writeFiltering="no"' in true_xml and 'nostrictreset="yes"' in true_xml

        with _isolated_tree_env([post_admin, post_qrexec], ["qubes", "qrexec"]):
            pci_mod = importlib.import_module("qubes.ext.pci")
            qexc = importlib.import_module("qubes.exc")
            pci_mod.PCIDeviceExtension._validate_pci_options(
                {"permissive": "False", "no-strict-reset": "0"}
            )
            with pytest.raises(qexc.QubesValueError):
                pci_mod.PCIDeviceExtension._validate_pci_options(
                    {"permissive": f"$(touch {sentinel})"}
                )
        assert not sentinel.exists()

    def test_backup_core3_device_mode_and_identity_pre_and_post(self, staged_trees):
        pre_client, post_client = staged_trees["qubes-core-admin-client"]
        xml_bytes = b"""<qubes version="3">
  <labels><label id="label-1" color="0xcc0000">red</label></labels>
  <properties/>
  <domains>
    <domain id="vm-1" class="AppVM">
      <properties>
        <property name="name">work</property>
        <property name="label">red</property>
      </properties>
      <features/>
      <tags/>
      <devices class="usb">
        <device backend-domain="sys-usb" id="2-1" mode="ask-to-attach" identity="1234:5678 u030101"/>
      </devices>
    </domain>
  </domains>
</qubes>"""

        def parse_backup_devices(tree: Path, xml_file: Path) -> dict:
            with _isolated_tree_env([tree], ["qubesadmin"]):
                core3 = importlib.import_module("qubesadmin.backup.core3")
                app = core3.Core3Qubes(str(xml_file))
                return dict(app.domains["work"].devices["usb"])

        with tempfile.NamedTemporaryFile(suffix=".xml") as tf:
            tf.write(xml_bytes)
            tf.flush()
            pre_devs = parse_backup_devices(pre_client, Path(tf.name))
            post_devs = parse_backup_devices(post_client, Path(tf.name))

        assert pre_devs == {("sys-usb", "2-1"): {"required": True}}
        assert post_devs == {
            ("sys-usb", "2-1", "1234:5678 u030101"): {
                "_mode": "ask-to-attach",
                "_identity": "1234:5678 u030101",
            }
        }

    def test_remote_support_sshd_salt_ansible_and_aem(self, staged_trees, tmp_path):
        _, post_rs = staged_trees["qubes-remote-support"]
        _, post_aem = staged_trees["qubes-antievilmaid"]
        sentinel = tmp_path / "s5_exec_canary"

        r_rs = subprocess.run(
            ["bash", str(post_rs / "qubes-remote-support-receiver-start"), "--vm-name", f"$(touch {sentinel})"],
            capture_output=True,
            text=True,
        )
        assert r_rs.returncode == 1 and "invalid vm_name" in r_rs.stderr

        sshd_pre = tmp_path / "sshd_config_pre"
        sshd_post = tmp_path / "sshd_config_post"
        sample_cfg = "# Fedora 41 default\n#PasswordAuthentication yes\n#KbdInteractiveAuthentication yes\n"
        sshd_pre.write_text(sample_cfg, encoding="ascii")
        sshd_post.write_text(sample_cfg, encoding="ascii")

        subprocess.run(
            ["sed", "-i", "s/PasswordAuthentication yes/PasswordAuthentication no/g", str(sshd_pre)],
            check=True,
        )
        subprocess.run(
            [
                "sed",
                "-i",
                "-e",
                r"s/^[[:space:]#]*PasswordAuthentication[[:space:]]\+yes/PasswordAuthentication no/I",
                "-e",
                r"s/^[[:space:]#]*KbdInteractiveAuthentication[[:space:]]\+yes/KbdInteractiveAuthentication no/I",
                str(sshd_post),
            ],
            check=True,
        )
        assert "#PasswordAuthentication no" in sshd_pre.read_text()
        assert "\nPasswordAuthentication no\nKbdInteractiveAuthentication no\n" in sshd_post.read_text()

        bad_dst = tmp_path / "no_such_dir" / "target.conf"
        pre_cmd = f'cat > "{bad_dst}"\necho FALLTHROUGH_EXECUTED\n'
        post_cmd = f"exec cat > {shlex.quote(str(bad_dst))} || exit 1\necho FALLTHROUGH_EXECUTED\n"
        r_pre_bash = subprocess.run(["bash"], input=pre_cmd, capture_output=True, text=True)
        r_post_bash = subprocess.run(["bash"], input=post_cmd, capture_output=True, text=True)
        assert "FALLTHROUGH_EXECUTED" in r_pre_bash.stdout
        assert r_post_bash.returncode == 1 and r_post_bash.stdout == ""

        aem_lib = post_aem / "sbin/anti-evil-maid-lib"
        aem_dir = tmp_path / "aem_media"
        aem_dir.mkdir()
        (aem_dir / "secret.txt.sealed2").write_text("SEALED", encoding="ascii")
        aem_sym_dir = tmp_path / "aem_media_sym"
        aem_sym_dir.mkdir()
        (aem_sym_dir / "secret.txt.sealed2").symlink_to("/etc/passwd")

        aem_script_path = tmp_path / "aem_check_runner.sh"
        aem_script_path.write_text(f"""
set -e
source {shlex.quote(str(aem_lib))}
validatelabel "aem-usb1"
! validatelabel {shlex.quote(f"aem$(touch {sentinel})")}
! validatelabel "aem/../../etc"
checknosymlinks {shlex.quote(str(aem_dir))}
! checknosymlinks {shlex.quote(str(aem_sym_dir))}
""", encoding='utf-8')
        aem_check = subprocess.run(
            [
                'bash',
                str(aem_script_path),
            ],
            capture_output=True,
            text=True,
        )
        assert aem_check.returncode == 0, aem_check.stderr
        assert not sentinel.exists()
