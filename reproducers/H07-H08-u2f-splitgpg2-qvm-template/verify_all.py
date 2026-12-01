#!/usr/bin/env python3
import configparser
import importlib.metadata
import io
import os
import random
import shlex
import string
import subprocess
import sys
import tempfile
from unittest import mock

import collections
_orig_metadata = importlib.metadata.metadata
importlib.metadata.metadata = lambda name: collections.defaultdict(lambda: '4.3.2') if name == 'qubesadmin' else _orig_metadata(name)

UPSTREAM = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src"
SCRATCH = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/agents/h08-dom0-desktop-upd/scratch"

for repo in (
    "qubes-core-admin-client",
    "qubes-desktop-linux-common",
    "qubes-desktop-linux-menu",
    "qubes-desktop-linux-manager",
    "qubes-manager",
    "qubes-core-qrexec",
):
    sys.path.insert(0, os.path.join(UPSTREAM, repo))


def test_qvm_template_disabled_repo_key_bypass():
    sys.modules.setdefault("rpm", mock.MagicMock())
    sys.modules.setdefault("tqdm", mock.MagicMock())
    if "xdg.BaseDirectory" not in sys.modules:
        xdg_mod = mock.MagicMock()
        xdg_mod.BaseDirectory.xdg_cache_home = "/tmp"
        xdg_mod.BaseDirectory.xdg_data_home = "/tmp"
        xdg_mod.BaseDirectory.xdg_config_home = "/tmp"
        sys.modules.setdefault("xdg", xdg_mod)
        sys.modules.setdefault("xdg.BaseDirectory", xdg_mod.BaseDirectory)
    import qubesadmin.tools.qvm_template as qt

    with tempfile.TemporaryDirectory(dir=SCRATCH) as tmp:
        keys_dir = os.path.join(tmp, "keys")
        os.makedirs(keys_dir)
        itl_key = os.path.join(keys_dir, "RPM-GPG-KEY-qubes-4.3-primary")
        comm_key = os.path.join(keys_dir, "RPM-GPG-KEY-qubes-4.3-templates-community")
        third_party_disabled_key = os.path.join(keys_dir, "RPM-GPG-KEY-disabled-vendor")
        for p in (itl_key, comm_key, third_party_disabled_key):
            with open(p, "w") as f:
                f.write("DUMMY KEY " + os.path.basename(p) + "\n")

        repo_file = os.path.join(tmp, "qubes-templates.repo")
        with open(repo_file, "w") as f:
            f.write(
                "[qubes-templates-itl]\n"
                "name = Qubes Templates repository\n"
                "enabled = 1\n"
                "gpgcheck = 1\n"
                f"gpgkey = file://{itl_key.replace('4.3', '$releasever')}\n\n"
                "[qubes-templates-itl-testing]\n"
                "name = Qubes Templates repository\n"
                "enabled = 0\n"
                "gpgcheck = 1\n"
                f"gpgkey = file://{itl_key.replace('4.3', '$releasever')}\n\n"
                "[qubes-templates-community]\n"
                "name = Qubes Community Templates repository\n"
                "enabled = 0\n"
                "gpgcheck = 1\n"
                f"gpgkey = file://{comm_key.replace('4.3', '$releasever')}\n\n"
                "[qubes-templates-community-testing]\n"
                "name = Qubes Community Templates repository\n"
                "enabled = 0\n"
                "gpgcheck = 1\n"
                f"gpgkey = file://{comm_key.replace('4.3', '$releasever')}\n\n"
                "[disabled-third-party]\n"
                "name = Disabled Third Party Repo\n"
                "enabled = 0\n"
                "gpgcheck = 1\n"
                f"gpgkey = file://{third_party_disabled_key}\n"
            )

        keys = qt.get_keys_for_repos([repo_file], "4.3")
        assert keys["qubes-templates-itl"] == itl_key
        assert keys["qubes-templates-community"] == comm_key
        assert keys["qubes-templates-community-testing"] == comm_key
        assert keys["disabled-third-party"] == third_party_disabled_key

        p_args, rest = qt.parser.parse_known_args([
            "--repo-files", repo_file,
            "--keyring", itl_key,
            "--releasever", "4.3",
            "--disablerepo", "*",
            "--enablerepo", "qubes-templates-itl",
            "download", "--downloaddir", tmp, "fedora-41-xfce",
        ])
        p_args = qt.parser.parse_args(rest, p_args)
        p_args.repo_files = [repo_file]
        p_args.updatevm = "sys-firewall"

        fake_search_stdout = (
            "qubes-template-fedora-41-xfce|0|4.3.0|20261101|qubes-templates-community-testing|"
            "1024|2026-11-01 12:00|GPLv2|https://www.qubes-os.org|Summary|Desc|\n"
        ).encode("ascii")

        fake_proc = mock.MagicMock()
        fake_proc.stdin = io.BytesIO()
        fake_proc.stdout = io.BytesIO(fake_search_stdout)
        fake_proc.stderr = io.BytesIO(b"")
        fake_proc.wait.return_value = 0

        captured_keys = []

        def fake_qrexec_download(args, app, spec, path, key, dlsize=None, refresh=False):
            captured_keys.append(("qrexec_download", spec, key))
            with open(path, "wb") as f:
                f.write(b"FAKE_RPM")

        def fake_verify_rpm(path, key, *, nogpgcheck=False, template_name=None):
            captured_keys.append(("verify_rpm", template_name, key))
            return {"name": "qubes-template-" + (template_name or "fedora-41-xfce")}

        mock_app = mock.MagicMock()
        with mock.patch.object(qt, "qrexec_popen", return_value=fake_proc), \
             mock.patch.object(qt, "qrexec_download", side_effect=fake_qrexec_download), \
             mock.patch.object(qt, "verify_rpm", side_effect=fake_verify_rpm):
            qt.download(p_args, mock_app)

        assert captured_keys == [
            ("qrexec_download", "qubes-template-fedora-41-xfce-0:4.3.0-20261101", comm_key),
            ("verify_rpm", "fedora-41-xfce", comm_key),
        ], f"Unexpected captured_keys: {captured_keys}"
        print("[PASS] qvm-template disabled-repo GPG key bypass reproduced deterministically:", captured_keys)


def fuzz_appmenus_receive_and_exec_parse(iterations=5000):
    sys.modules.setdefault("qubesimgconverter", mock.MagicMock())
    import qubesappmenus.receive as rx

    try:
        import xdg.DesktopEntry as xdg_de
    except ImportError:
        xdg_de = None

    rng = random.Random(20261201)
    weird_chars = [
        "\n", "\r", "\x00", "\x1b", "\x85", "\u2028", "\u2029", "\v", "\f",
        "\\", "'", '"', "`", "$", ";", "|", "&", "%f", "%u", "%c", "%i", "%k",
        "../", "..", ".", " ", "\t",
    ]
    alphabet = list(string.ascii_letters + string.digits + "._+-/:=") + weird_chars

    with tempfile.TemporaryDirectory(dir=SCRATCH) as td:
        for i in range(iterations):
            name_part = "".join(rng.choice(alphabet) for _ in range(rng.randint(1, 16)))
            key_part = rng.choice(["Name", "GenericName", "Comment", "Exec", "Icon", "Categories", "StartupWMClass", "Name[fr]", "Type", "X-Qubes-VmName"])
            val_part = "".join(rng.choice(alphabet) for _ in range(rng.randint(0, 40)))
            line = f"{name_part}.desktop:{key_part}={val_part}\n"
            if i % 10 == 0:
                line = f"..:{key_part}={val_part}\n"
            with mock.patch.object(sys, "stderr", io.StringIO()), mock.patch.object(sys, "stdin", io.StringIO(line + "legit.desktop:Name=Safe App\n")):
                menus = rx.get_appmenus(None)
                for app_name, fields in menus.items():
                    assert "/" not in app_name and "\x00" not in app_name
                    out_path = os.path.join(td, app_name) + ".desktop"
                    assert os.path.dirname(os.path.abspath(out_path)) == os.path.abspath(td)
                    rx.create_template(out_path, app_name, dict(fields), legacy=False)
                    if os.path.exists(out_path):
                        content = open(out_path, encoding="utf-8").read()
                        for raw_line in content.splitlines()[1:]:
                            assert not raw_line.startswith("["), f"Group header injected: {content!r}"
                        cp = configparser.RawConfigParser(interpolation=None)
                        cp.read_string(content)
                        exec_val = cp.get("Desktop Entry", "Exec")
                        assert shlex.split(exec_val) == [
                            "qvm-run", "-q", "-a", "--service", "--", "%VMNAME%", f"qubes.StartApp+{app_name}"
                        ]
                        if xdg_de is not None and hasattr(xdg_de, "DesktopEntry"):
                            de = xdg_de.DesktopEntry(out_path)
                            assert de.getExec() == f"qvm-run -q -a --service -- %VMNAME% qubes.StartApp+{app_name}"
                        os.unlink(out_path)
    print(f"[PASS] Fuzzing qubesappmenus.receive ({iterations} cases): 0 escapes or injections")


def test_drive_assignment_colon_and_dash_paths():
    import qubesadmin.utils as qutils

    mock_app = mock.MagicMock()
    mock_app.qubesd_connection_type = "socket"
    vm_backend = mock.MagicMock()
    vm_backend.name = "untrusted-vm"
    vm_backend.klass = "AppVM"
    vm_backend.run_with_args.return_value = (b"/dev/loop0\n", b"")
    vm_backend.devices = {"block": {"loop0": object()}}
    mock_app.domains = {"untrusted-vm": vm_backend, "dom0": mock.MagicMock(klass="AdminVM")}

    for crafted_path in ("dom0:/etc/shadow", "--help", "/home/user/a:b.iso"):
        drive_str = "cdrom:untrusted-vm:" + crafted_path
        ass = qutils.get_drive_assignment(mock_app, drive_str)
        assert ass.backend_domain is vm_backend, "Backend domain escaped untrusted-vm!"
    print("[PASS] qubesadmin.utils.get_drive_assignment keeps backend_domain pinned to fileVM on colon/dash paths")


def test_fwupd_openssl_cms_edge_cases():
    with tempfile.TemporaryDirectory(dir=SCRATCH) as td:
        ca_key = os.path.join(td, "ca.key")
        ca_pem = os.path.join(td, "ca.pem")
        subprocess.check_call([
            "openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
            "-keyout", ca_key, "-out", ca_pem, "-days", "2",
            "-subj", "/CN=Test FWUPD CA",
            "-addext", "basicConstraints=critical,CA:TRUE",
            "-addext", "keyUsage=critical,keyCertSign,cRLSign",
            "-addext", "extendedKeyUsage=codeSigning",
        ], stderr=subprocess.DEVNULL)
        leaf_key = os.path.join(td, "leaf.key")
        leaf_csr = os.path.join(td, "leaf.csr")
        leaf_pem = os.path.join(td, "leaf.pem")
        ext_cfg = os.path.join(td, "ext.cnf")
        open(ext_cfg, "w").write("basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=codeSigning\n")
        subprocess.check_call([
            "openssl", "req", "-newkey", "rsa:2048", "-nodes",
            "-keyout", leaf_key, "-out", leaf_csr, "-subj", "/CN=Leaf Signer",
        ], stderr=subprocess.DEVNULL)
        subprocess.check_call([
            "openssl", "x509", "-req", "-in", leaf_csr, "-CA", ca_pem, "-CAkey", ca_key,
            "-CAcreateserial", "-out", leaf_pem, "-days", "2", "-extfile", ext_cfg,
        ], stderr=subprocess.DEVNULL)

        good_data = os.path.join(td, "good.bin")
        evil_data = os.path.join(td, "evil.bin")
        open(good_data, "wb").write(b"GOOD_METADATA")
        open(evil_data, "wb").write(b"EVIL_METADATA")

        emb_p7b = os.path.join(td, "embedded.p7b")
        subprocess.check_call([
            "openssl", "cms", "-sign", "-binary", "-nodetach",
            "-signer", leaf_pem, "-inkey", leaf_key,
            "-in", good_data, "-out", emb_p7b, "-outform", "PEM",
        ], stderr=subprocess.DEVNULL)
        res = subprocess.run([
            "openssl", "cms", "-verify", "-inform", "PEM", "-in", emb_p7b,
            "-content", evil_data, "-out", evil_data + ".verified", "-binary",
            "-CAfile", ca_pem, "-no-CApath", "-no-CAstore", "-purpose", "any",
        ], capture_output=True)
        assert res.returncode != 0

        det_p7b = os.path.join(td, "detached.p7b")
        subprocess.check_call([
            "openssl", "cms", "-sign", "-binary",
            "-signer", leaf_pem, "-inkey", leaf_key,
            "-in", good_data, "-out", det_p7b, "-outform", "PEM",
        ], stderr=subprocess.DEVNULL)
        with open(det_p7b, "ab") as f:
            f.write(b"\nTRAILING_UNAUTHENTICATED_BYTES_PASSED_TO_JCAT_TOOL\n")
        res2 = subprocess.run([
            "openssl", "cms", "-verify", "-inform", "PEM", "-in", det_p7b,
            "-content", good_data, "-out", good_data + ".verified", "-binary",
            "-CAfile", ca_pem, "-no-CApath", "-no-CAstore", "-purpose", "any",
        ], capture_output=True)
        assert res2.returncode == 0 and b"Verification successful" in res2.stderr, res2.stderr
        print("[PASS] OpenSSL CMS edge cases verified: embedded+detached rejected; trailing PEM bytes accepted by openssl cms -verify")


if __name__ == "__main__":
    test_qvm_template_disabled_repo_key_bypass()
    fuzz_appmenus_receive_and_exec_parse(5000)
    test_drive_assignment_colon_and_dash_paths()
    test_fwupd_openssl_cms_edge_cases()
