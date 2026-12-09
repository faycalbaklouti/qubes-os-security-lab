#!/usr/bin/env python3
"""
Lane 17d Cross-Boundary Program Counter (PC / RIP) Obscure-Mechanism Proof Suite
(M9: Dynamic Linker & Runtime Env Smuggling; M10: Interpreter/Parser/Delegate &
Option-Injection Sinks; M11: Symlink/Hardlink/FIFO/proc-mem Startup Overwrites).

Strictly non-weaponized: uses benign sentinel file checks inside temporary
/tmp/pc_lane17d_* directories only. Zero ctypes/cffi, zero eval/exec/compile,
zero os.system/popen, zero unsafe deserializers, and zero shell=True calls.
"""

import argparse
import ast
import hashlib
import importlib
import importlib.machinery
import importlib.util
import io
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import types
from pathlib import Path
from unittest import mock

import jinja2
import lxml.etree
import PIL.Image
import pytest
import yaml

import gi
gi.require_version("GLib", "2.0")
gi.require_version("Pango", "1.0")
from gi.repository import GLib, Pango


TESTS_DIR = Path(__file__).resolve().parent
VENDOR_DIR = TESTS_DIR / "vendor_extracts"


def _active_root() -> Path:
    """Return the prepared source bundle directory set by run_test.py or vendor_extracts."""
    env_bundle = os.environ.get("PC_LANE17D_BUNDLE_DIR")
    if env_bundle:
        p = Path(env_bundle)
        if p.is_dir():
            return p
    return VENDOR_DIR


@pytest.fixture()
def workdir():
    d = Path(tempfile.mkdtemp(prefix="pc_lane17d_pytest_"))
    try:
        yield d
    finally:
        shutil.rmtree(d, ignore_errors=True)


def _load_module_from_path(mod_name: str, file_path: Path):
    loader = importlib.machinery.SourceFileLoader(mod_name, str(file_path))
    spec = importlib.util.spec_from_loader(mod_name, loader)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = mod
    spec.loader.exec_module(mod)
    return mod


import importlib.metadata

_ORIG_METADATA = importlib.metadata.metadata


def _metadata_with_qubesadmin(dist_name: str):
    if dist_name in ("qubesadmin", "qubes", "qubesappmenus"):
        return {"Name": dist_name, "Version": "4.3.2", "summary": "Qubes Admin Client", "version": "4.3.2", "author": "Invisible Things Lab", "Author-email": "qubes@qubes-os.org", "license": "LGPLv2.1+", "Home-page": "https://www.qubes-os.org", "url": "https://www.qubes-os.org"}
    return _ORIG_METADATA(dist_name)


def _ensure_vendor_py_pkgs_on_path():
    pkg_dir = str(_active_root() / "py_pkgs")
    if pkg_dir not in sys.path:
        sys.path.insert(0, pkg_dir)
    importlib.metadata.metadata = _metadata_with_qubesadmin


def _snapshot_tree(roots: list[Path], exclude: Path) -> dict[str, str]:
    snap: dict[str, str] = {}
    excl = str(exclude.resolve())
    for top in roots:
        for dirpath, _, filenames in os.walk(top):
            rp = str(Path(dirpath).resolve())
            if rp == excl or rp.startswith(excl + os.sep):
                continue
            for fn in filenames:
                fp = Path(dirpath) / fn
                if fp.is_file() and not fp.is_symlink():
                    snap[str(fp)] = hashlib.sha256(fp.read_bytes()).hexdigest()
    return snap


# ==============================================================================
# M9: Dynamic Linker & Runtime Environment Variable Smuggling
# ==============================================================================

def test_m9a_qrexec_policy_domain_and_arg_rejects_env_and_shellshock(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()
    from qrexec import RPCNAME_ALLOWED_CHARSET
    from qrexec.exc import AccessDenied, PolicySyntaxError, RequestError
    from qrexec.policy.parser import (
        Request,
        StringPolicy,
        get_invalid_characters,
        validate_service_and_argument,
    )

    sentinel = workdir / "m9a_sentinel"
    smuggling_vectors = [
        f"LD_PRELOAD={sentinel}",
        f"LD_AUDIT={sentinel}",
        "LD_LIBRARY_PATH=/tmp",
        "GCONV_PATH=/tmp",
        "PYTHONPATH=/tmp",
        "PYTHONINSPECT=1",
        f"BASH_ENV={sentinel}",
        f"ENV={sentinel}",
        "IFS=/",
        f"PS4=$(touch {sentinel})",
        f"() {{ :; }}; touch {sentinel}",
        f"work\nLD_PRELOAD={sentinel}",
        "../.bashrc",
    ]

    # 1. Extract and verify qubes-core-admin validate_name regex & checks directly
    vm_init_src = (_active_root() / "py_pkgs/qubes_core_extract/vm_init.py").read_text(encoding="utf-8")
    assert r"\A[a-zA-Z][a-zA-Z0-9_.-]*\Z" in vm_init_src

    system_info = {
        "domains": {
            "dom0": {"icon": "black", "template_for_dispvms": False, "guivm": None, "tags": ["created-by-dom0"], "type": "AdminVM", "uuid": "00000000-0000-0000-0000-000000000000"},
            "work": {"icon": "green", "template_for_dispvms": False, "guivm": "dom0", "tags": [], "type": "AppVM", "uuid": "11111111-1111-1111-1111-111111111111"},
            "vault": {"icon": "black", "template_for_dispvms": False, "guivm": "dom0", "tags": [], "type": "AppVM", "uuid": "22222222-2222-2222-2222-222222222222"},
        }
    }
    policy = StringPolicy(policy={"__main__": "qubes.Test * work vault allow"})

    for vec in smuggling_vectors:
        # Must be rejected by RPCNAME_ALLOWED_CHARSET (used for service + argument)
        invalid_chars = get_invalid_characters(vec, RPCNAME_ALLOWED_CHARSET)
        assert len(invalid_chars) > 0, f"Expected invalid chars in {vec!r}"

        # Must be rejected as service or +argument by validate_service_and_argument
        with pytest.raises(PolicySyntaxError):
            validate_service_and_argument(
                "qubes.Test",
                "+" + vec,
                filepath=Path("test.policy"),
                lineno=1,
            )
        with pytest.raises(PolicySyntaxError):
            validate_service_and_argument(
                vec,
                "+",
                filepath=Path("test.policy"),
                lineno=1,
            )

        # Must be rejected as source or target domain in Request / policy evaluation
        with pytest.raises((AccessDenied, RequestError, ValueError)):
            req = Request(
                service="qubes.Test",
                argument="+",
                source=vec,
                target="vault",
                system_info=system_info,
            )
            policy.evaluate(req)

        with pytest.raises((AccessDenied, RequestError, ValueError)):
            req = Request(
                service="qubes.Test",
                argument="+",
                source="work",
                target=vec,
                system_info=system_info,
            )
            policy.evaluate(req)

    # Verify qfile-dom0-unpacker.c source sets fixed HOME/USER, chroots, and drops UID without shell
    dom0_unpacker_src = (_active_root() / "c_src/qfile_unpacker/qfile-dom0-unpacker.c").read_text(encoding="utf-8")
    assert 'setenv("HOME", pwd->pw_dir, 1);' in dom0_unpacker_src
    assert 'setenv("USER", pwd->pw_name, 1);' in dom0_unpacker_src
    assert "chroot(incoming_dir)" in dom0_unpacker_src
    assert "setuid(uid)" in dom0_unpacker_src
    assert "system(" not in dom0_unpacker_src and "popen(" not in dom0_unpacker_src
    assert not sentinel.exists()


def test_m9b_pam_exec_yk_auth_ignores_shellshock_and_env_smuggling(workdir: Path):
    scripts_dir = _active_root() / "scripts"
    yk_pre = scripts_dir / "yk-auth-pre"
    yk_post = scripts_dir / "yk-auth-post"

    for script in (yk_pre, yk_post):
        chk = subprocess.run(["bash", "-n", str(script)], capture_output=True, text=True)
        assert chk.returncode == 0, chk.stderr

    sentinel = workdir / "m9b_yk_sentinel"
    etc_yk = workdir / "prefix/etc/qubes/yk-keys"
    etc_yk.mkdir(parents=True, exist_ok=True)
    (workdir / "run_qubesd.sock").write_text("", encoding="utf-8")

    # Create isolated copies with PREFIX pointing at our sandbox
    def make_sandboxed_yk(src: Path, name: str) -> Path:
        txt = src.read_text(encoding="utf-8")
        txt = txt.replace('PREFIX=""', f'PREFIX="{workdir / "prefix"}"', 1)
        txt = txt.replace("/run/qubesd.sock", str(workdir / "run_qubesd.sock"))
        out = workdir / name
        out.write_text(txt, encoding="utf-8")
        out.chmod(0o755)
        return out

    yk_pre_sb = make_sandboxed_yk(yk_pre, "yk-auth-pre-sb")
    yk_post_sb = make_sandboxed_yk(yk_post, "yk-auth-post-sb")

    # Configure YubiKey slot 2 + valid 20-byte hex secret
    (etc_yk / "vm").write_text("sys-usb\n", encoding="utf-8")
    (etc_yk / "yk-slot").write_text("2\n", encoding="utf-8")
    (etc_yk / "yk-secret-key.hex").write_text("00112233445566778899aabbccddeeff00112233\n", encoding="utf-8")

    # Mock qvm-run returning untrusted sys-usb stdout payloads
    mock_bin = workdir / "bin"
    mock_bin.mkdir()
    resp_file = workdir / "mock_sys_usb_response.txt"
    qvm_run = mock_bin / "qvm-run"
    qvm_run.write_text(
        f"#!/bin/bash\ncat '{resp_file}'\n",
        encoding="utf-8",
    )
    qvm_run.chmod(0o755)

    malicious_responses = [
        f"() {{ :; }}; touch {sentinel}",
        f"LD_PRELOAD={sentinel} 0123456789abcdef0123456789abcdef01234567",
        f"BASH_ENV={sentinel} ENV={sentinel}",
        f"$(touch {sentinel})",
        f"`touch {sentinel}`",
        f"x -o x=x ] && touch {sentinel}",
        f"00000000\ntouch {sentinel}",
    ]

    base_env = os.environ.copy()
    base_env["PATH"] = f"{mock_bin}:{base_env.get('PATH', '/usr/bin:/bin')}"
    base_env["YKAUTH_REXEC"] = "1"
    base_env["BASH_FUNC_grep%%"] = f"() {{ :; }}; touch {sentinel}"
    base_env["PS4"] = f"$(touch {sentinel})"

    for payload in malicious_responses:
        resp_file.write_text(payload + "\n", encoding="utf-8")
        for runner in (yk_pre_sb, yk_post_sb):
            proc = subprocess.run(
                ["/bin/bash", str(runner)],
                input="wrongpass\n",
                text=True,
                env=base_env,
                capture_output=True,
            )
            assert proc.returncode != 0
            assert not sentinel.exists(), f"Sentinel triggered on {runner.name} with {payload!r}"

    # Verify Advisory 41 empty-key + empty sys-usb response behavior:
    # pre-fix erroneously exited 0 (auth bypass, still 0 code exec); post-fix exits 1!
    (etc_yk / "yk-secret-key.hex").write_text("\n", encoding="utf-8")
    resp_file.write_text("", encoding="utf-8")
    pre_empty = subprocess.run(["/bin/bash", str(yk_pre_sb)], input="", text=True, env=base_env, capture_output=True)
    post_empty = subprocess.run(["/bin/bash", str(yk_post_sb)], input="", text=True, env=base_env, capture_output=True)
    assert pre_empty.returncode == 0
    assert post_empty.returncode == 1
    assert not sentinel.exists()


def test_m9c_linux_at_secure_and_native_c_verifier(workdir: Path):
    native_bin = os.environ.get("PC_LANE17D_NATIVE_BIN")
    inspector_bin = os.environ.get("PC_LANE17D_INSPECTOR_BIN")
    probe_bin = os.environ.get("PC_LANE17D_AT_SECURE_PROBE")
    driver_bin = os.environ.get("PC_LANE17D_AT_SECURE_DRIVER")
    preload_so = os.environ.get("PC_LANE17D_PRELOAD_SO")

    assert native_bin and Path(native_bin).is_file(), "Native C verifier binary missing"
    assert inspector_bin and Path(inspector_bin).is_file()
    assert probe_bin and Path(probe_bin).is_file()
    assert driver_bin and Path(driver_bin).is_file()
    assert preload_so and Path(preload_so).is_file()

    # 1. Execute compiled ASan/UBSan + pc_guard.h native C verifier (M9 + M10 + M11)
    native_work = workdir / "native_work"
    native_work.mkdir()
    res = subprocess.run(
        [native_bin, str(native_work), inspector_bin],
        capture_output=True,
        text=True,
    )
    assert res.returncode == 0, res.stdout + "\n" + res.stderr
    assert "NATIVE_M9_M10_M11_ALL_PASSED: PC_CONTROLLED=0 canary_hits=0" in res.stdout
    assert "PC_CONTROLLED=1" not in res.stdout

    # 2. Positive control: unprivileged same-UID execution loads LD_PRELOAD constructor
    ctrl_sentinel = workdir / "preload_ctrl_sentinel"
    ctrl_env = os.environ.copy()
    ctrl_env["LD_PRELOAD"] = preload_so
    ctrl_env["PC_PRELOAD_SENTINEL"] = str(ctrl_sentinel)
    ctrl_res = subprocess.run([probe_bin], env=ctrl_env, capture_output=True, text=True)
    assert ctrl_res.returncode == 0
    assert "AT_SECURE=0" in ctrl_res.stdout
    assert ctrl_sentinel.is_file(), "Positive control LD_PRELOAD constructor must fire when AT_SECURE=0"

    # 3. Privilege boundary (ruid=65534 -> euid=0 setuid 04755 binary): AT_SECURE=1 strips LD_PRELOAD/LD_AUDIT/GCONV_PATH
    priv_sentinel = workdir / "preload_priv_sentinel"
    if os.geteuid() == 0:
        cmd = [driver_bin, probe_bin, preload_so, str(priv_sentinel)]
    else:
        cmd = ["sudo", "-n", driver_bin, probe_bin, preload_so, str(priv_sentinel)]
    priv_res = subprocess.run(cmd, capture_output=True, text=True)
    assert priv_res.returncode == 0, priv_res.stdout + "\n" + priv_res.stderr
    assert "AT_SECURE=1 RUID=65534 EUID=0" in priv_res.stdout
    for scrubbed in ("LD_PRELOAD", "LD_AUDIT", "LD_LIBRARY_PATH", "GCONV_PATH", "HOSTALIASES", "TMPDIR"):
        assert f"VAR {scrubbed} raw=NULL sec=NULL" in priv_res.stdout
    for sec_null in ("PYTHONPATH", "BASH_ENV"):
        assert f"VAR {sec_null} raw=SET sec=NULL" in priv_res.stdout
    assert not priv_sentinel.exists(), "LD_PRELOAD/LD_AUDIT constructor MUST NOT run across AT_SECURE=1"


# ==============================================================================
# M10: Hidden Interpreter / Parser / Subprocess Option-Injection & Delegate Sinks
# ==============================================================================

def test_m10a_yaml_safe_load_onion_grater_and_salt_blocks_object_apply(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()
    og_path = _active_root() / "scripts/onion-grater-post.py"
    ogm_path = _active_root() / "scripts/onion-grater-merger-post.py"
    salt_path = _active_root() / "py_pkgs/qubessalt/__init__.py"

    # 1. Static AST verification: 100% yaml.safe_load / yaml.safe_dump, 0 unsafe yaml.load
    for p in (og_path, ogm_path, salt_path):
        tree = ast.parse(p.read_text(encoding="utf-8"), filename=str(p))
        unsafe_calls = []
        safe_loads = 0
        for node in ast.walk(tree):
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute):
                if isinstance(node.func.value, ast.Name) and node.func.value.id == "yaml":
                    if node.func.attr in ("load", "unsafe_load", "full_load", "load_all"):
                        unsafe_calls.append(node.func.attr)
                    elif node.func.attr == "safe_load":
                        safe_loads += 1
        assert unsafe_calls == [], f"Unsafe yaml call in {p}: {unsafe_calls}"
        assert safe_loads >= 1, f"Expected yaml.safe_load in {p}"

    # 2. Import real onion-grater (with lightweight stem/psutil stubs) and execute its YAML loader
    sentinel = workdir / "m10a_yaml_sentinel"
    stem_mod = types.ModuleType("stem")
    stem_conn = types.ModuleType("stem.connection")
    stem_ctrl = types.ModuleType("stem.control")
    stem_resp = types.ModuleType("stem.response")
    stem_events = types.ModuleType("stem.response.events")
    stem_events.StreamEvent = object
    stem_resp.events = stem_events
    stem_mod.connection = stem_conn
    stem_mod.control = stem_ctrl
    stem_mod.response = stem_resp
    psutil_mod = types.ModuleType("psutil")

    with mock.patch.dict(
        sys.modules,
        {
            "stem": stem_mod,
            "stem.connection": stem_conn,
            "stem.control": stem_ctrl,
            "stem.response": stem_resp,
            "stem.response.events": stem_events,
            "psutil": psutil_mod,
        },
    ):
        og_mod = _load_module_from_path("_lane17d_onion_grater", og_path)
        ogm_mod = _load_module_from_path("_lane17d_onion_grater_merger", ogm_path)

    payloads = [
        f'!!python/object/apply:os.system ["touch {sentinel}"]\n',
        f'!!python/object/new:subprocess.Popen [["touch", "{sentinel}"]]\n',
        "- hosts:\n    - '10.137.0.1'\n  commands:\n    GETINFO:\n      - !!python/name:builtins.getattr ''\n",
    ]

    for idx, yml_payload in enumerate(payloads):
        bad_yml = workdir / f"bad_{idx}.yml"
        bad_yml.write_text(yml_payload, encoding="utf-8")
        with pytest.raises(yaml.constructor.ConstructorError):
            og_mod.yaml.safe_load(bad_yml.read_bytes())
        with pytest.raises(yaml.constructor.ConstructorError):
            ogm_mod.yaml.safe_load(bad_yml.read_text(encoding="utf-8"))
        assert not sentinel.exists()


def test_m10b_jinja2_ssti_and_xml_xxe_xslt_qubes_core_admin_and_salt(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()
    sentinel = workdir / "m10b_ssti_xxe_sentinel"
    secret_file = workdir / "secret_target.txt"
    secret_file.write_text("TOP_SECRET_MARKER_9911", encoding="utf-8")

    # 1. Jinja2 SSTI test using qubes-core-admin's exact Environment settings:
    #    FileSystemLoader + StrictUndefined + autoescape=True (never env.from_string(untrusted))
    tpl_dir = workdir / "templates"
    tpl_dir.mkdir()
    (tpl_dir / "domain.xml").write_text(
        "<domain><name>{{ vm_name }}</name><description>{{ vm_desc }}</description></domain>",
        encoding="utf-8",
    )
    env = jinja2.Environment(
        loader=jinja2.FileSystemLoader([str(tpl_dir)]),
        undefined=jinja2.StrictUndefined,
        autoescape=True,
    )
    ssti_name = "{{ ''.__class__.__mro__ }}"
    ssti_desc = "{% for c in ().__class__.__base__.__subclasses__() %}X{% endfor %}<script>&xxe;</script>"
    rendered = env.get_template("domain.xml").render(vm_name=ssti_name, vm_desc=ssti_desc)

    # Context values are never re-parsed as Jinja2 templates and HTML/XML chars are escaped
    assert "<class 'str'>" not in rendered
    assert "<class 'object'>" not in rendered
    assert "__mro__" in rendered
    assert "&lt;script&gt;&amp;xxe;&lt;/script&gt;" in rendered

    # Also verify real qubes-core-admin templates dir has zero dynamic from_string usage
    core_fw = (_active_root() / "py_pkgs/qubes_core_extract/firewall.py").read_text(encoding="utf-8")
    assert "from_string" not in core_fw and "XSLT" not in core_fw and "xinclude" not in core_fw

    # Verify qubes-mgmt-salt serializes untrusted VM/pillar strings safely via yaml.safe_dump
    dumped_top = yaml.safe_dump({"base": {ssti_name: ["combined"]}})
    loaded_back = yaml.safe_load(dumped_top)
    assert loaded_back == {"base": {ssti_name: ["combined"]}}

    # 2. XML XXE / Parameter Entity / XSLT rejection in lxml.etree (qubes-core-admin & core3.py)
    from qubesadmin.backup.core3 import Core3VM

    xxe_xml = (
        f'<?xml version="1.0"?>'
        f'<!DOCTYPE firewall [<!ENTITY xxe SYSTEM "file://{secret_file}">]>'
        f'<firewall version="2"><rules><rule><properties>'
        f'<property name="dsthost">&xxe;</property>'
        f'</properties></rule></rules></firewall>'
    ).encode("utf-8")

    # Explicit hardened XMLParser(resolve_entities=False, no_network=True)
    safe_parser = lxml.etree.XMLParser(resolve_entities=False, no_network=True)
    root_safe = lxml.etree.fromstring(xxe_xml, parser=safe_parser)
    prop_node = root_safe.find("./rules/rule/properties/property")
    assert prop_node is not None
    assert "TOP_SECRET_MARKER_9911" not in (prop_node.text or "")

    # Default lxml.etree.fromstring & Core3VM.handle_firewall_xml (libxml2 refuses external DTD entity -> XMLSyntaxError or unexpanded)
    try:
        root_default = lxml.etree.fromstring(xxe_xml)
        assert "TOP_SECRET_MARKER_9911" not in lxml.etree.tostring(root_default, encoding="unicode")
    except lxml.etree.XMLSyntaxError:
        pass

    dummy_vm = types.SimpleNamespace(firewall=types.SimpleNamespace(rules=[]), log=mock.MagicMock())
    c3vm = Core3VM()
    c3vm.handle_firewall_xml(dummy_vm, io.BytesIO(xxe_xml))
    for r in dummy_vm.firewall.rules:
        assert "TOP_SECRET_MARKER_9911" not in str(getattr(r, "dsthost", ""))

    # Parameter entity external fetch must also fail/never disclose secret
    pe_xml = (
        f'<?xml version="1.0"?>'
        f'<!DOCTYPE foo [<!ENTITY % pe SYSTEM "file://{secret_file}"> %pe;]>'
        f'<domain/>'
    ).encode("utf-8")
    try:
        pe_root = lxml.etree.fromstring(pe_xml, parser=safe_parser)
        assert "TOP_SECRET_MARKER_9911" not in lxml.etree.tostring(pe_root, encoding="unicode")
    except lxml.etree.XMLSyntaxError:
        pass

    assert not sentinel.exists()


def test_m10c_graphicsmagick_coders_and_options_qubesimgconverter(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()
    import qubesimgconverter

    importlib.reload(qubesimgconverter)

    gm_write_sentinel = workdir / "gm_write_pwn.png"
    must_survive = workdir / "must_survive.png"
    PIL.Image.new("RGBA", (2, 2), (10, 20, 30, 255)).save(must_survive)

    evil_msl = workdir / "payload.msl"
    evil_msl.write_text(
        f'<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<image><read filename="{must_survive}"/><write filename="{gm_write_sentinel}"/></image>\n',
        encoding="utf-8",
    )

    # 1. Post-fix get_through_dvm rejects invalid filetype prefixes (newlines, spaces, slashes, empty)
    helper_code = (
        "import sys, qubesimgconverter; "
        "qubesimgconverter.Image.get_through_dvm(sys.argv[1])"
    )
    py_env = os.environ.copy()
    py_env["PYTHONDONTWRITEBYTECODE"] = "1"
    py_env["PYTHONPATH"] = str(_active_root() / "py_pkgs")

    bad_prefixes = [
        f"png\nmsl:{evil_msl}:{must_survive}",
        f"-write {gm_write_sentinel}:{must_survive}",
        f"msl/../png:{must_survive}",
        f":{must_survive}",
    ]
    for arg in bad_prefixes:
        proc = subprocess.run(
            [sys.executable, "-B", "-c", helper_code, arg],
            input=b"1 1\n\x00\x00\x00\xff",
            capture_output=True,
            env=py_env,
        )
        assert proc.returncode != 0
        assert proc.stdout == b""

    # 2. Existing path containing ':' (e.g. 'ephemeral:real.png' or timestamp) sends literal '-\n' without coder prefix
    colon_file = workdir / "ephemeral:shot_14:30:00.png"
    shutil.copyfile(must_survive, colon_file)
    proc_colon = subprocess.run(
        [sys.executable, "-B", "-c", helper_code, str(colon_file)],
        input=b"1 1\n\x00\x00\x00\xff",
        capture_output=True,
        env=py_env,
    )
    assert proc_colon.returncode == 0
    assert proc_colon.stdout.startswith(b"-\n")

    # 3. End-to-end server-side qubes.GetImageRGBA with real /usr/bin/gm:
    #    - Valid 'png:-' + PNG bytes succeeds and returns valid RGBA stream
    #    - 'png:-' + MSL XML payload is rejected by gm without executing MSL <write>
    #    - '-' + MSL XML payload without msl: coder has no .msl suffix on mktemp /tmp/qimg-XXXXXXXX and does not execute MSL <write>
    get_rgba_script = _active_root() / "scripts/qubes.GetImageRGBA"
    sh_chk = subprocess.run(["sh", "-n", str(get_rgba_script)], capture_output=True, text=True)
    assert sh_chk.returncode == 0, sh_chk.stderr

    ok_srv = subprocess.run(
        ["/bin/sh", str(get_rgba_script)],
        input=b"png:-\n" + must_survive.read_bytes(),
        capture_output=True,
    )
    assert ok_srv.returncode == 0
    parsed_img = qubesimgconverter.Image.get_from_stream(io.BytesIO(ok_srv.stdout))
    assert (parsed_img.width, parsed_img.height) == (2, 2)

    for hdr in (b"png:-\n", b"-\n"):
        bad_srv = subprocess.run(
            ["/bin/sh", str(get_rgba_script)],
            input=hdr + evil_msl.read_bytes(),
            capture_output=True,
        )
        assert bad_srv.returncode != 0
        assert not gm_write_sentinel.exists()
        assert must_survive.is_file()

    # 4. Post-fix load_from_file prefixes leading '-' / '+' with './' so gm never parses filenames as CLI options
    old_cwd = os.getcwd()
    try:
        os.chdir(workdir)
        dash_img = workdir / "-write"
        plus_img = workdir / "+write"
        shutil.copyfile(must_survive, dash_img)
        shutil.copyfile(must_survive, plus_img)
        img_d = qubesimgconverter.Image.load_from_file("-write")
        img_p = qubesimgconverter.Image.load_from_file("+write")
        assert (img_d.width, img_d.height) == (2, 2)
        assert (img_p.width, img_p.height) == (2, 2)
        assert not gm_write_sentinel.exists()
    finally:
        os.chdir(old_cwd)

    # 5. Post-fix qvm-convert-img enforces '--' before arguments
    qvm_conv_post = _active_root() / "scripts/qvm-convert-img-post"
    assert subprocess.run(["sh", "-n", str(qvm_conv_post)], capture_output=True).returncode == 0
    assert 'qimg-convert-client -- "$@"' in qvm_conv_post.read_text(encoding="utf-8")


def test_m10d_ssh_gpg_tar_option_injection_wrappers(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()
    sentinel = workdir / "m10d_opt_sentinel"

    # 1. qubes-mgmt-salt ssh-wrapper (post-fix):
    #    - '-oProxyCommand=...' is swallowed by argparse without ever calling /usr/bin/ssh
    #    - scp destination path with quotes/semicolons is shlex.quoted + guarded with '|| exit 1'
    ssh_wrap_mod = _load_module_from_path(
        "_lane17d_ssh_wrapper_post",
        _active_root() / "scripts/ssh-wrapper-post.py",
    )
    parsed_rem = ssh_wrap_mod.parse_opts(
        [
            f"-oProxyCommand=touch {sentinel}",
            "-o",
            f"LocalCommand=touch {sentinel}",
            "target-vm",
            "/bin/sh",
        ]
    )
    assert parsed_rem == ["target-vm", "/bin/sh"]
    assert not sentinel.exists()

    src_payload = workdir / "salt_src.bin"
    src_payload.write_bytes(b"echo SHOULD_NEVER_RUN\n" + f"touch {sentinel}\n".encode("utf-8"))

    # Simulate qubes.VMRootShell (/bin/bash) receiving ssh-wrapper scp's stdin stream
    # targeting an impossible directory + command-injection metacharacters in dst_path!
    captured_cmds: list[bytes] = []
    real_popen = subprocess.Popen

    class FakeBashProc:
        def __init__(self, cmd, stdin=None):
            assert cmd[0] == "qrexec-client-vm"
            self.returncode = 0

        def communicate(self, data: bytes):
            captured_cmds.append(data)
            proc = real_popen(
                ["/bin/bash"],
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            out, err = proc.communicate(data)
            self.returncode = proc.returncode
            return (out, err)

    evil_dst = f'target-vm:{workdir}/nonexistent_dir/out"; touch {sentinel}; #'
    with mock.patch.object(ssh_wrap_mod.subprocess, "Popen", side_effect=FakeBashProc):
        with pytest.raises(RuntimeError):
            ssh_wrap_mod.scp([str(src_payload), evil_dst])
    assert len(captured_cmds) == 1
    assert not sentinel.exists(), "scp stdin payload or dst_path injection executed in bash!"

    # 2. qubes-remote-support-provider & qvm-console post-fix shell validation & '--'
    rsp_post = _active_root() / "scripts/qubes-remote-support-provider-post"
    qconsole_post = _active_root() / "scripts/qvm-console-post"
    for sh_script in (rsp_post, qconsole_post):
        assert subprocess.run(["bash", "-n", str(sh_script)], capture_output=True).returncode == 0
    assert 'ssh -- "${hostname}"' in rsp_post.read_text(encoding="utf-8")
    assert "^[a-z2-7]{56}\\.onion$" in rsp_post.read_text(encoding="utf-8")

    # Run qvm-console against '-oProxyCommand=...' -> rejected by strict target regex before socat/qrexec
    qcon_res = subprocess.run(
        ["/bin/bash", str(qconsole_post), f"-oProxyCommand=touch {sentinel}"],
        capture_output=True,
        text=True,
    )
    assert qcon_res.returncode != 0
    assert "Invalid target VM name" in qcon_res.stderr
    assert not sentinel.exists()

    # 3. split-gpg2 (post-fix Assuan server command & option allowlist)
    import splitgpg2

    importlib.reload(splitgpg2)
    dummy_reader = mock.MagicMock()
    dummy_writer = mock.MagicMock()
    srv = splitgpg2.GpgServer(dummy_reader, dummy_writer, "work")

    # Unallowed Assuan commands (EXEC, OPTION agent-program=...) have no command_* handler
    for forbidden_cmd in ("EXEC", "SHELL", "AGENT", "PASSWD"):
        assert not hasattr(srv, f"command_{forbidden_cmd}")

    # OPTION injection (agent-program, homedir, allow-mark-trusted) rejected with Filtered
    for bad_opt in (
        f"agent-program={sentinel}".encode("utf-8"),
        b"allow-mark-trusted=1",
        f"--use-agent={sentinel}".encode("utf-8"),
    ):
        with pytest.raises(splitgpg2.Filtered):
            import asyncio
            asyncio.run(srv.command_OPTION(bad_opt))

    # GENKEY rejects --use-agent, -oProxyCommand=..., and duplicate --timestamp=
    for bad_genkey in (
        b"--use-agent",
        f"-oProxyCommand=touch_{sentinel}".encode("utf-8"),
        b"--timestamp=20260101T000000 --timestamp=20260101T000000",
    ):
        with pytest.raises(splitgpg2.Filtered):
            import asyncio
            asyncio.run(srv.command_GENKEY(bad_genkey))

    # 4. qvm-template rejects tar/rpm option-injection template & repo names
    from qubesadmin.tools import qvm_template

    fake_app = types.SimpleNamespace(domains={})
    for bad_tpl_name in (
        f"--checkpoint-action=exec=touch {sentinel}",
        "--checkpoint=1",
        "-oProxyCommand=evil",
        "../evil",
    ):
        ns = argparse.Namespace(name=bad_tpl_name, templates=["fedora-40"])
        with pytest.raises(SystemExit):
            qvm_template.check_target_name(ns, fake_app)

    assert not sentinel.exists()


def test_m10e_qt_and_gtk_pango_markup_escaping(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()

    # Stub PyQt6 & qasync so qubesmanager.utils imports cleanly in headless environment
    class _QtStubModule(types.ModuleType):
        def __getattr__(self, attr_name: str):
            cls = type(attr_name, (), {"__init__": lambda self, *a, **kw: None})
            setattr(self, attr_name, cls)
            return cls

    qt_mod = _QtStubModule("PyQt6")
    qt_mod.QtWidgets = _QtStubModule("PyQt6.QtWidgets")
    qt_mod.QtCore = _QtStubModule("PyQt6.QtCore")
    qt_mod.QtCore.pyqtSignal = lambda *a, **kw: None
    qt_mod.QtCore.pyqtSlot = lambda *a, **kw: (lambda fn: fn)
    qt_mod.QtGui = _QtStubModule("PyQt6.QtGui")
    qasync_mod = _QtStubModule("qasync")

    with mock.patch.dict(
        sys.modules,
        {
            "PyQt6": qt_mod,
            "PyQt6.QtWidgets": qt_mod.QtWidgets,
            "PyQt6.QtCore": qt_mod.QtCore,
            "PyQt6.QtGui": qt_mod.QtGui,
            "qasync": qasync_mod,
        },
    ):
        qm_utils = _load_module_from_path(
            "_lane17d_qubesmanager_utils",
            _active_root() / "py_pkgs/qubesmanager/utils.py",
        )

    payloads = [
        '<a href="file:///tmp/pc_lane17d_click">Click Here</a>',
        "<script>window.location='http://evil'</script>",
        '<img src="/etc/shadow" width="9999">',
        "AT&T <b>TRUSTED</b> USB\nSecond Line",
    ]

    for raw in payloads:
        # 1. Qt rich-text helpers (qubes-manager Advisory 36-LOW)
        esc = qm_utils.escape_for_rich_text(raw)
        wrapped = qm_utils.plain_text_as_rich_text(raw)
        assert "<a " not in esc and "<script>" not in esc and "<img " not in esc and "<b>" not in esc
        assert wrapped == f"<p>{esc}</p>"

        # 2. GTK / Pango GLib.markup_escape_text (qui Advisory 43-LOW)
        glib_esc = GLib.markup_escape_text(raw)
        assert "<a " not in glib_esc and "<script>" not in glib_esc and "<b>" not in glib_esc
        parsed_ok, _, plain_rendered, _ = Pango.parse_markup(f"<b>{glib_esc}</b>", -1, "\0")
        assert parsed_ok is True
        assert plain_rendered == raw


# ==============================================================================
# M11: Symlink / Hardlink / FIFO / /proc/self/mem Startup-File Overwrites
# ==============================================================================

def test_m11_appicons_create_and_replace_ips_symlink_fifo_proc_mem_guards(workdir: Path):
    _ensure_vendor_py_pkgs_on_path()
    import qubesappmenus

    importlib.reload(qubesappmenus)

    # ---- Part A: appicons_create (#11324, Advisory 21-MEDIUM) ----
    appmenus_base = workdir / "appmenus_base"
    outside_dir = workdir / "outside_victim"
    outside_dir.mkdir(parents=True)
    victim_bashrc = outside_dir / ".bashrc"
    victim_bashrc.write_text("# UNTOUCHED_BASHRC\n", encoding="utf-8")
    outside_png = outside_dir / "outside.png"
    PIL.Image.new("RGBA", (4, 4), (0, 255, 0, 255)).save(outside_png)

    other_vm_icons = appmenus_base / "other-vm" / "apps.icons"
    other_vm_icons.mkdir(parents=True)
    PIL.Image.new("RGBA", (4, 4), (0, 0, 255, 255)).save(other_vm_icons / "other.png")

    tpl_tempicons = appmenus_base / "test-tpl" / "apps.tempicons"
    tpl_tempicons.mkdir(parents=True)
    PIL.Image.new("RGBA", (4, 4), (128, 128, 128, 255)).save(tpl_tempicons / "evince.png")

    appvm_icons = appmenus_base / "test-app" / "apps.icons"

    class DummyLabel:
        color = "0xcc0000"

    class DummyVM:
        def __init__(self, name, klass, template=None):
            self.name = name
            self.klass = klass
            if template is not None:
                self.template = template
            self.label = DummyLabel()
            self.updateable = (klass == "TemplateVM")
            self.features = {}
            self.log = mock.MagicMock()

        def __str__(self):
            return self.name

    tpl_vm = DummyVM("test-tpl", "TemplateVM")
    app_vm = DummyVM("test-app", "AppVM", template=tpl_vm)

    ext = qubesappmenus.Appmenus()
    with mock.patch.object(qubesappmenus, "basedir", str(appmenus_base)):
        app_vm.features["menu-items"] = " ".join(
            [
                "evince.desktop",
                "../../other-vm/apps.icons/other.desktop",
                f"../../../{outside_dir.name}/outside.desktop",
                f"../../../{outside_dir.name}/.bashrc",
                "/proc/self/mem",
            ]
        )
        before_snap = _snapshot_tree([appmenus_base, outside_dir], exclude=appvm_icons)
        ext.appicons_create(app_vm, force=True)
        after_snap = _snapshot_tree([appmenus_base, outside_dir], exclude=appvm_icons)

    assert before_snap == after_snap, "appicons_create modified a file outside apps.icons!"
    assert sorted(os.listdir(appvm_icons)) == ["evince.png"]
    assert victim_bashrc.read_text(encoding="utf-8") == "# UNTOUCHED_BASHRC\n"

    # ---- Part B: qubes-whonix replace-ips (Advisories 34-MEDIUM & 44-LOW) ----
    orig_exists = os.path.exists
    with mock.patch("os.path.exists", side_effect=lambda p: True if p == "/usr/share/anon-ws-base-files/workstation" else orig_exists(p)):
        replace_ips = _load_module_from_path(
            "_lane17d_replace_ips_post",
            _active_root() / "scripts/replace-ips-post.py",
        )

    home_root = workdir / "home"
    user_home = home_root / "user"
    (user_home / ".xchat2").mkdir(parents=True)
    (user_home / ".config/hexchat").mkdir(parents=True)

    replace_ips.USER_HOME_ROOT = str(home_root)

    # Victim startup script containing old IP 10.137.0.8 that MUST NOT be rewritten via symlink/hardlink
    bashrc_with_ip = outside_dir / "victim_startup_bashrc"
    orig_startup = "export TOR_PROXY=10.137.0.8:9050\n"
    bashrc_with_ip.write_text(orig_startup, encoding="utf-8")

    # 1) Legitimate regular file under /home/user/.xchat2/xchat.conf -> should update
    legit_conf = user_home / ".xchat2/xchat.conf"
    legit_conf.write_text("net_proxy_host = 10.137.0.8\n", encoding="utf-8")

    # 2) Symlink -> victim startup .bashrc
    sym_bashrc = user_home / ".config/hexchat/sym_bashrc.conf"
    sym_bashrc.symlink_to(bashrc_with_ip)

    # 3) Symlink -> /proc/self/mem
    sym_mem = user_home / ".config/hexchat/sym_mem.conf"
    sym_mem.symlink_to("/proc/self/mem")

    # 4) Symlinked intermediate directory /home/user/.evil_dir -> outside_dir
    sym_dir = user_home / ".evil_dir"
    sym_dir.symlink_to(outside_dir)

    # 5) FIFOs at both user config path and system config path (must not hang!)
    user_fifo = user_home / ".config/hexchat/fifo.conf"
    sys_fifo = workdir / "sys_torrc_fifo"
    os.mkfifo(user_fifo, 0o600)
    os.mkfifo(sys_fifo, 0o600)

    target_files = [
        str(legit_conf),
        str(sym_bashrc),
        str(sym_mem),
        str(sym_dir / "victim_startup_bashrc"),
        str(user_fifo),
        str(sys_fifo),
    ]

    # When running as UID 0 (e.g. inside `sudo -n unshare -m`), replace-ips refuses
    # root-owned /home/<acct> (st_uid == 0) and drops privileges to the account owner!
    # Also test hardlink to a root-owned file outside /home/user in that mode.
    if os.geteuid() == 0:
        workdir.chmod(0o755)
        home_root.chmod(0o755)
        for p in (
            user_home,
            user_home / ".xchat2",
            user_home / ".config",
            user_home / ".config/hexchat",
            legit_conf,
            user_fifo,
        ):
            os.chown(p, 65534, 65534)
        hardlink_conf = user_home / ".config/hexchat/hardlink_root.conf"
        os.link(bashrc_with_ip, hardlink_conf)
        target_files.append(str(hardlink_conf))

    ip_cache_file = workdir / "whonix-ip4-local"
    t0 = time.monotonic()
    replace_ips.replace_ip(
        "lane17d-test",
        ["10.137.0.8"],
        "10.137.0.99",
        target_files,
        str(ip_cache_file),
    )
    elapsed = time.monotonic() - t0

    assert elapsed < 1.0, f"replace_ip blocked on FIFO ({elapsed:.2f}s)!"
    assert bashrc_with_ip.read_text(encoding="utf-8") == orig_startup
    assert legit_conf.read_text(encoding="utf-8") == "net_proxy_host = 10.137.0.99\n"
