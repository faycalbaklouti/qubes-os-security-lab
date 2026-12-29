#!/usr/bin/env python3
from __future__ import annotations

import base64
import collections
import errno
import importlib.machinery
import importlib.util
import io
import json
import os
import pathlib
import struct
import subprocess
import sys
import tempfile
import types
import unittest
from urllib.parse import urlparse
import yaml

REPOS = pathlib.Path("./repos")
TB_REPO = REPOS / "qubes-app-thunderbird"
CAC_REPO = REPOS / "qubes-core-admin-client"
SALT_CFG_REPO = REPOS / "qubes-mgmt-salt-base-config"
SALT_TOPD_REPO = REPOS / "qubes-mgmt-salt-base-topd"
SALT_BASE_REPO = REPOS / "qubes-mgmt-salt-base"

sys.path.insert(0, str(CAC_REPO / "test-packages"))
sys.path.insert(0, str(CAC_REPO))

import qubesadmin
import qubesadmin.app
import qubesadmin.base
import qubesadmin.device_protocol as dp
import qubesadmin.events
import qubesadmin.exc
import qubesadmin.firewall as fw
import qubesadmin.storage as qstorage
import qubesadmin.tools.qvm_start_daemon as qsd
import qubesadmin.tools.qvm_template as qtpl
import qubesadmin.tools.xcffibhelpers as xh


def load_file_module(name: str, path: pathlib.Path) -> types.ModuleType:
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class InMemoryQubesApp(qubesadmin.app.QubesBase):
    def __init__(self) -> None:
        super().__init__()
        self._responses: dict[tuple[str, str, str | None, bytes | None], bytes] = {}
        self._calls: list[tuple[str, str, str | None, bytes | None]] = []

    def qubesd_call(
        self,
        dest: str,
        method: str,
        arg: str | None = None,
        payload: bytes | None = None,
        payload_stream: io.IOBase | None = None,
    ) -> bytes:
        self._calls.append((dest, method, arg, payload))
        key = (dest, method, arg, payload)
        if key in self._responses:
            raw = self._responses[key]
        elif (dest, method, arg, None) in self._responses:
            raw = self._responses[(dest, method, arg, None)]
        else:
            raise AssertionError(f"Unexpected qubesd_call: {key!r}")
        return self._parse_qubesd_response(raw)


class TestQubesAppThunderbird(unittest.TestCase):
    def setUp(self) -> None:
        self.host_path = TB_REPO / "native/qubes-attachment-host"
        self.host_mod = load_file_module("qubes_attachment_host", self.host_path)

    def test_01_rpm_spec_noarch_libdir_mismatch(self) -> None:
        spec_txt = (TB_REPO / "rpm_spec/thunderbird-qubes.spec.in").read_text()
        self.assertIn("BuildArch:\tnoarch", spec_txt)
        self.assertIn(
            "%define extdir %{_libdir}/mozilla/extensions/{3550f703-e582-4d05-9a08-453d09bdfdc6}/qubes-attachment@qubes-os.org",
            spec_txt,
        )
        self.assertIn("NMHDIR=%{_libdir}/mozilla/native-messaging-hosts", spec_txt)
        noarch_libdir = subprocess.check_output(
            ["rpm", "--target=noarch", "--eval", "%{_libdir}"], text=True
        ).strip()
        x86_64_libdir = subprocess.check_output(
            ["rpm", "--target=x86_64", "--eval", "%{_libdir}"], text=True
        ).strip()
        self.assertEqual(noarch_libdir, "/usr/lib")
        self.assertEqual(x86_64_libdir, "/usr/lib64")

    def test_02_open_in_dvm_missing_view_only_and_silent_edit_loss(self) -> None:
        self.assertEqual(
            self.host_mod.COMMANDS["open-in-dvm"], ["/usr/bin/qvm-open-in-dvm"]
        )
        with tempfile.TemporaryDirectory() as td:
            td_path = pathlib.Path(td)
            log_json = td_path / "invoked.json"
            fake_dvm = td_path / "fake-qvm-open-in-dvm"
            fake_dvm.write_text(
                "#!/usr/bin/python3\n"
                "import json, pathlib, sys\n"
                "args = sys.argv[1:]\n"
                "target = pathlib.Path(args[-1])\n"
                "orig = target.read_bytes()\n"
                "target.write_bytes(b'USER_EDITED_CONTENT')\n"
                f"pathlib.Path({str(log_json)!r}).write_text(json.dumps({{'args': args, 'orig_len': len(orig)}}))\n"
            )
            fake_dvm.chmod(0o755)

            runner = (
                "import importlib.machinery, importlib.util\n"
                f"loader = importlib.machinery.SourceFileLoader('h', {str(self.host_path)!r})\n"
                "spec = importlib.util.spec_from_loader('h', loader)\n"
                "m = importlib.util.module_from_spec(spec)\n"
                "loader.exec_module(m)\n"
                f"m.COMMANDS['open-in-dvm'] = [{str(fake_dvm)!r}]\n"
                "m.main()\n"
            )
            msg = json.dumps(
                {
                    "action": "open-in-dvm",
                    "files": [
                        {
                            "name": "draft.odt",
                            "data": base64.b64encode(b"INITIAL").decode("ascii"),
                        }
                    ],
                }
            ).encode("utf-8")
            frame = struct.pack("<I", len(msg)) + msg
            proc = subprocess.run(
                [sys.executable, "-c", runner],
                input=frame,
                capture_output=True,
                check=True,
            )
            (resp_len,) = struct.unpack("<I", proc.stdout[:4])
            resp = json.loads(proc.stdout[4 : 4 + resp_len].decode("utf-8"))
            self.assertEqual(resp, {"ok": True})

            recorded = json.loads(log_json.read_text())
            self.assertNotIn("--view-only", recorded["args"])
            edited_path = pathlib.Path(recorded["args"][-1])
            self.assertFalse(edited_path.exists())

    def test_03_unredirected_child_stdout_corrupts_native_messaging_stream(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            fake_helper = pathlib.Path(td) / "noisy-helper"
            fake_helper.write_text("#!/bin/sh\nprintf '100\\n'\n")
            fake_helper.chmod(0o755)

            runner = (
                "import importlib.machinery, importlib.util\n"
                f"loader = importlib.machinery.SourceFileLoader('h', {str(self.host_path)!r})\n"
                "spec = importlib.util.spec_from_loader('h', loader)\n"
                "m = importlib.util.module_from_spec(spec)\n"
                "loader.exec_module(m)\n"
                f"m.COMMANDS['send-to-vm'] = [{str(fake_helper)!r}]\n"
                "m.main()\n"
            )
            msg = json.dumps(
                {
                    "action": "send-to-vm",
                    "files": [
                        {
                            "name": "a.txt",
                            "data": base64.b64encode(b"x").decode("ascii"),
                        }
                    ],
                }
            ).encode("utf-8")
            proc = subprocess.run(
                [sys.executable, "-c", runner],
                input=struct.pack("<I", len(msg)) + msg,
                capture_output=True,
                check=True,
            )
            (corrupted_len,) = struct.unpack("<I", proc.stdout[:4])
            self.assertEqual(proc.stdout[:4], b"100\n")
            self.assertGreater(corrupted_len, 1024 * 1024)

    def test_04_utf8_filename_over_255_bytes_raises_enametoolong(self) -> None:
        long_cjk_name = ("文" * 90) + ".pdf"
        self.assertEqual(len(long_cjk_name), 94)
        self.assertGreater(len(long_cjk_name.encode("utf-8")), 255)
        with tempfile.TemporaryDirectory() as td:
            with self.assertRaises(OSError) as ctx:
                self.host_mod.write_files(
                    td,
                    [
                        {
                            "name": long_cjk_name,
                            "data": base64.b64encode(b"pdf").decode("ascii"),
                        }
                    ],
                )
            self.assertEqual(ctx.exception.errno, errno.ENAMETOOLONG)

            n254 = ("a" * 250) + ".pdf"
            self.assertEqual(len(n254.encode("utf-8")), 254)
            with self.assertRaises(OSError) as ctx2:
                self.host_mod.write_files(
                    td,
                    [
                        {"name": n254, "data": base64.b64encode(b"1").decode("ascii")},
                        {"name": n254, "data": base64.b64encode(b"2").decode("ascii")},
                    ],
                )
            self.assertEqual(ctx2.exception.errno, errno.ENAMETOOLONG)

    def test_05_clean_traversal_invariants(self) -> None:
        self.assertEqual(self.host_mod.safe_name("../../.bashrc"), "bashrc")
        self.assertEqual(self.host_mod.safe_name("..\\..\\evil.sh"), "_.._evil.sh")
        self.assertEqual(self.host_mod.safe_name("..."), "attachment")


class TestQubesCoreAdminClient(unittest.TestCase):
    def test_01_device_protocol_seven_underscores_downgrades_to_unknown_device(self) -> None:
        app = InMemoryQubesApp()
        app._responses[("dom0", "admin.vm.List", None, None)] = (
            b"0\x00sys-usb class=AppVM state=Running\n"
        )
        sys_usb = app.domains["sys-usb"]

        port = dp.Port(sys_usb, "1-1", "usb")
        dev = dp.DeviceInfo(
            port,
            device_id="1234:5678:SN_______:u030101",
            vendor="ExampleCorp",
            product="USB Keyboard",
            interfaces=[dp.DeviceInterface("u030101")],
        )
        wire_line = f"{dev.port_id}:{dev.device_id} ".encode("ascii") + dev.serialize()
        deserialized = dp.DeviceInfo.deserialize(
            wire_line, expected_backend_domain=sys_usb, expected_devclass="usb"
        )
        self.assertIsInstance(deserialized, dp.UnknownDevice)
        self.assertEqual(deserialized.device_id, "1234:5678:SN?******:u030101")
        self.assertEqual(repr(deserialized.interfaces[0]), "?******")

        app._responses[("sys-usb", "admin.vm.device.usb.Available", None, None)] = (
            b"0\x00" + wire_line + b"\n"
        )
        dispatcher = qubesadmin.events.EventsDispatcher(app)
        captured: list[object] = []
        dispatcher.add_handler(
            "device-added:usb",
            lambda subj, ev, **kw: captured.append(kw.get("device")),
        )
        dispatcher.handle(
            "sys-usb",
            "device-added:usb",
            device="sys-usb:1-1:1234:5678:SN_______:u030101",
        )
        self.assertEqual(len(captured), 1)
        self.assertIs(type(captured[0]), dp.VirtualDevice)
        self.assertFalse(hasattr(captured[0], "interfaces"))

    def test_02_device_protocol_qarg_roundtrip_and_subdevices_crash(self) -> None:
        app = InMemoryQubesApp()
        app._responses[("dom0", "admin.vm.List", None, None)] = (
            b"0\x00sys-usb class=AppVM state=Running\n"
        )
        sys_usb = app.domains["sys-usb"]

        vdev_wc = dp.VirtualDevice(dp.Port(sys_usb, "1-1", "usb"), "1234:5678::u0301**")
        parsed_wc = dp.VirtualDevice.from_qarg(vdev_wc.repr_for_qarg, "usb", app.domains)
        self.assertEqual(parsed_wc.device_id, "1234:5678::u0301__")
        self.assertNotEqual(parsed_wc.device_id, vdev_wc.device_id)

        vdev_plus = dp.VirtualDevice(dp.Port(sys_usb, "1-1", "usb"), "1234:5678:A+B:u080650")
        parsed_plus = dp.VirtualDevice.from_qarg(vdev_plus.repr_for_qarg, "usb", app.domains)
        self.assertEqual(parsed_plus.device_id, "1234:5678:A:B:u080650")

        top_dev = dp.DeviceInfo(dp.Port(sys_usb, "1-1", "usb"), device_id="1234:5678::u080650")
        child_dev = dp.DeviceInfo(
            dp.Port(sys_usb, "sda", "block"),
            device_id="1234:5678::u080650:0",
            parent=dp.Port(sys_usb, "1-1", "usb"),
        )
        top_wire = f"{top_dev.port_id}:{top_dev.device_id} ".encode("ascii") + top_dev.serialize()
        child_wire = f"{child_dev.port_id}:{child_dev.device_id} ".encode("ascii") + child_dev.serialize()
        app._responses[("dom0", "admin.deviceclass.List", None, None)] = b"0\x00usb\nblock\n"
        app._responses[("sys-usb", "admin.vm.device.usb.Available", None, None)] = (
            b"0\x00" + top_wire + b"\n"
        )
        app._responses[("sys-usb", "admin.vm.device.block.Available", None, None)] = (
            b"0\x00" + child_wire + b"\n"
        )
        with self.assertRaises(AttributeError):
            _ = top_dev.subdevices

        app._responses[("dom0", "admin.deviceclass.List", None, None)] = b"0\x00block\n"
        with self.assertRaises(AttributeError) as ctx:
            _ = top_dev.subdevices
        self.assertIn("'Port' object has no attribute 'port'", str(ctx.exception))

    def test_03_qvm_template_remove_disassoc_and_purge_unfiltered_dependencies(self) -> None:
        class FakeVM:
            def __init__(self, name: str, klass: str = "AppVM", template: object = None):
                self.name = name
                self.klass = klass
                if klass != "StandaloneVM":
                    self.template = template
                self.guivm = None
                self.netvm = None
                self.features = {"template-version": "4.3.0"}

            def __eq__(self, other: object) -> bool:
                return isinstance(other, FakeVM) and self.name == other.name

            def kill(self) -> None:
                return None

            def property_is_default(self, prop: str) -> bool:
                return False

        class FakeDomains(dict):
            def __iter__(self):
                return iter(self.values())

            def __contains__(self, item: object) -> bool:
                key = item.name if hasattr(item, "name") else item
                return super().__contains__(key)

        tpl_remove = FakeVM("tpl-remove", klass="TemplateVM")
        tpl_keep = FakeVM("debian-12", klass="TemplateVM")
        dummy_vm = FakeVM("dummy", klass="TemplateVM")
        kept_appvm = FakeVM("kept-work", klass="AppVM", template=tpl_keep)
        kept_appvm.guivm = tpl_remove

        class FakeApp:
            default_template = None
            default_netvm = None
            default_dispvm = None
            clockvm = None
            updatevm = None
            default_guivm = None
            default_audiovm = None

            def __init__(self, doms: dict[str, FakeVM]) -> None:
                self.domains = FakeDomains(doms)
                self.deleted: list[str] = []

            def add_new_vm(self, cls_name: str, name: str, label: str) -> FakeVM:
                self.domains[name] = dummy_vm
                return dummy_vm

        fake_app = FakeApp(
            {
                "tpl-remove": tpl_remove,
                "debian-12": tpl_keep,
                "kept-work": kept_appvm,
            }
        )
        fake_args = types.SimpleNamespace(yes=True, refresh=False, templates=["tpl-remove"])
        qtpl.remove(fake_args, fake_app, disassoc=True)

        self.assertEqual(kept_appvm.template, dummy_vm)
        self.assertNotEqual(kept_appvm.template, tpl_keep)

        tpl_old = FakeVM("fedora-old", klass="TemplateVM")
        sys_fw = FakeVM("sys-fw-old", klass="AppVM", template=tpl_old)
        debian_vault = FakeVM("debian-app", klass="AppVM", template=tpl_keep)
        debian_vault.netvm = sys_fw
        purge_app = FakeApp(
            {
                "fedora-old": tpl_old,
                "debian-12": tpl_keep,
                "sys-fw-old": sys_fw,
                "debian-app": debian_vault,
            }
        )
        purge_args = types.SimpleNamespace(yes=True, refresh=False, templates=["fedora-old"])
        qtpl.remove(purge_args, purge_app, purge=True)
        self.assertNotIn("debian-app", purge_app.domains)

    def test_04_storage_pool_ephemeral_volatile_bool_of_false_string(self) -> None:
        app = InMemoryQubesApp()
        app._responses[("dom0", "admin.pool.Info", "varlibqubes", None)] = (
            b"0\x00driver=file\ndir_path=/var/lib/qubes\nephemeral_volatile=False\n"
        )
        pool = qstorage.Pool(app, "varlibqubes")
        self.assertEqual(pool.config["ephemeral_volatile"], "False")
        self.assertTrue(pool.ephemeral_volatile)

    def test_05_wrapper_objects_collection_refresh_cache_runtime_error(self) -> None:
        app = InMemoryQubesApp()
        app._responses[("dom0", "admin.pool.List", None, None)] = b"0\x00pool1\npool2\n"
        _ = list(app.pools.values())
        app._responses[("dom0", "admin.pool.List", None, None)] = b"0\x00pool1\n"
        with self.assertRaises(RuntimeError) as ctx:
            app.pools.refresh_cache(force=True)
        self.assertIn("dictionary changed size during iteration", str(ctx.exception))

    def test_06_firewall_port_65536_rule_eq_str_and_utf8_comment_save(self) -> None:
        dp_65536 = fw.DstPorts("65536")
        self.assertEqual(dp_65536.range, [65536, 65536])

        r = fw.Rule("action=accept")
        self.assertFalse(r == "action=accept")

        app = InMemoryQubesApp()
        app._responses[("dom0", "admin.vm.List", None, None)] = (
            b"0\x00work class=AppVM state=Running\n"
        )
        app._responses[("work", "admin.vm.firewall.Get", None, None)] = (
            "0\x00action=accept comment=café\n".encode("utf-8")
        )
        vm = app.domains["work"]
        self.assertEqual(vm.firewall.rules[0].comment, "café")
        with self.assertRaises(UnicodeEncodeError):
            vm.firewall.save_rules()

    def test_07_qvm_start_daemon_xkb_variants_color_unicode_and_xcffib_cookie(self) -> None:
        kl = qsd.KeyboardLayout(b"evdev\0pc105\0us,de\0\0")
        self.assertEqual(kl.get_property(0), "us++")
        with self.assertRaises(IndexError):
            _ = kl.get_property(1)

        bad_color = "0x123456\u00a0"
        self.assertTrue(qsd.validator_color(bad_color))
        escaped = qsd.escape_config_string(bad_color)
        with tempfile.TemporaryDirectory() as td:
            cfg_file = os.path.join(td, "guid.conf")
            with self.assertRaises(UnicodeEncodeError):
                qsd.DAEMONLauncher.write_guid_config(cfg_file, f"c = {escaped};\n")

        fake_vm = types.SimpleNamespace(
            name="work",
            debug=False,
            features={"gui-windows-count-limit": "not_an_int"},
        )
        fake_guivm = types.SimpleNamespace(
            features={},
        )
        with self.assertRaises(ValueError):
            qsd.retrieve_gui_daemon_options(fake_vm, fake_guivm)

        captured_cookies: list[object] = []

        class FakeExt(xh.XkbExtension):
            def __init__(self) -> None:
                pass

            def send_request(self, opcode, buf, cookie_cls, is_checked=True):
                captured_cookies.append(cookie_cls)
                return cookie_cls

        FakeExt().UseExtension()
        self.assertIs(captured_cookies[0], xh.XkbGetStateCookie)
        self.assertIsNot(captured_cookies[0], xh.XkbUseExtensionCookie)


class TestQubesMgmtSaltRepos(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        salt_pkg = types.ModuleType("salt")
        salt_exc = types.ModuleType("salt.exceptions")

        class SaltRenderError(Exception):
            pass

        salt_exc.SaltRenderError = SaltRenderError

        salt_ds = types.ModuleType("salt.utils.datastructures")
        salt_ds.OrderedDict = collections.OrderedDict

        class DefaultOrderedDict(collections.OrderedDict):
            def __init__(self, default_factory=None, *a, **kw):
                self.default_factory = default_factory
                super().__init__(*a, **kw)

            def __missing__(self, key):
                if self.default_factory is None:
                    raise KeyError(key)
                self[key] = val = self.default_factory()
                return val

        salt_ds.DefaultOrderedDict = DefaultOrderedDict

        salt_jinja = types.ModuleType("salt.utils.jinja")
        salt_jinja.PrintableDict = dict

        salt_url = types.ModuleType("salt.utils.url")
        salt_url.urlparse = urlparse
        salt_url.validate = lambda p, schemes: urlparse(p).scheme in schemes
        salt_url.create = lambda p: "salt://" + p.lstrip("/")
        salt_url.parse = lambda p: (p.replace("salt://", "", 1), None)

        salt_utils = types.ModuleType("salt.utils")
        salt_utils.datastructures = salt_ds
        salt_utils.jinja = salt_jinja
        salt_utils.url = salt_url
        salt_utils.path_join = os.path.join

        salt_fc = types.ModuleType("salt.fileclient")

        class DummyFileClient:
            def __init__(self, opts, pillar=False):
                self.opts = opts
                self.pillar = pillar

            def envs(self):
                return list(self.opts.get("file_roots", {"base": []}).keys())

            def list_states(self, env):
                return []

            def cache_file(self, path, saltenv):
                return path

        salt_fc.get_file_client = lambda opts, pillar=False: DummyFileClient(opts, pillar)

        salt_loader = types.ModuleType("salt.loader")
        salt_loader.minion_mods = lambda opts: {}
        salt_loader.render = lambda opts, mods, pillar=False: {"_pillar_flag": pillar}

        salt_tmpl = types.ModuleType("salt.template")
        salt_tmpl.compile_template = lambda template, *a, **kw: collections.OrderedDict(
            [("base", collections.OrderedDict([("dom0", ["qubes.user-dirs"])]))]
        )

        salt_ver = types.ModuleType("salt.version")
        salt_ver.__saltstack_version__ = types.SimpleNamespace(info=(3006, 9, 0, 0))

        salt_pkg.exceptions = salt_exc
        salt_pkg.utils = salt_utils
        salt_pkg.fileclient = salt_fc
        salt_pkg.loader = salt_loader
        salt_pkg.template = salt_tmpl
        salt_pkg.version = salt_ver

        for mname, mobj in [
            ("salt", salt_pkg),
            ("salt.exceptions", salt_exc),
            ("salt.utils", salt_utils),
            ("salt.utils.datastructures", salt_ds),
            ("salt.utils.jinja", salt_jinja),
            ("salt.utils.url", salt_url),
            ("salt.fileclient", salt_fc),
            ("salt.loader", salt_loader),
            ("salt.template", salt_tmpl),
            ("salt.version", salt_ver),
        ]:
            sys.modules[mname] = mobj

        sys.path.insert(0, str(SALT_TOPD_REPO / "_utils"))
        cls.matcher = load_file_module("matcher", SALT_TOPD_REPO / "_utils/matcher.py")
        sys.modules["matcher"] = cls.matcher
        cls.fileinfo = load_file_module("fileinfo", SALT_TOPD_REPO / "_utils/fileinfo.py")
        sys.modules["fileinfo"] = cls.fileinfo
        cls.pathinfo = load_file_module("pathinfo", SALT_TOPD_REPO / "_utils/pathinfo.py")
        sys.modules["pathinfo"] = cls.pathinfo
        cls.pathutils = load_file_module("pathutils", SALT_TOPD_REPO / "_utils/pathutils.py")
        sys.modules["pathutils"] = cls.pathutils
        cls.toputils = load_file_module("toputils", SALT_TOPD_REPO / "_utils/toputils.py")
        sys.modules["toputils"] = cls.toputils
        cls.topd = load_file_module("topd", SALT_TOPD_REPO / "_modules/topd.py")

    def test_01_topd_render_top_with_explicit_environment_crashes_merge_tops(self) -> None:
        opts = {
            "top_file_merging_strategy": "merge",
            "environment": "base",
            "pillarenv": None,
            "default_top": "base",
            "state_top": "salt://top.sls",
            "renderer": "jinja|yaml",
            "cachedir": "/var/cache/salt/minion",
            "file_roots": {"base": ["/srv/salt"]},
            "pillar_roots": {"base": ["/srv/pillar"]},
        }
        rendered = self.topd.render_top(opts, None, pillar=False)
        self.assertIsInstance(rendered["base"], collections.OrderedDict)
        with self.assertRaises(AttributeError) as ctx:
            self.topd.merge_tops([rendered])
        self.assertIn("'str' object has no attribute 'items'", str(ctx.exception))

    def test_02_topd_get_renderers_caches_across_pillar_flag_and_merge_tops_conflates_match(self) -> None:
        self.topd.__context__.clear()
        opts = {"renderer": "jinja|yaml"}
        r_state = self.topd.get_renderers(opts, pillar=False)
        r_pillar = self.topd.get_renderers(opts, pillar=True)
        self.assertEqual(r_state["_pillar_flag"], False)
        self.assertEqual(r_pillar["_pillar_flag"], False)

        t1 = collections.OrderedDict(
            [("base", [collections.OrderedDict([("base", collections.OrderedDict([("dom0", [{"match": "nodegroup"}, "state_a"])]))])])]
        )
        t2 = collections.OrderedDict(
            [("base", [collections.OrderedDict([("base", collections.OrderedDict([("dom0", ["state_b"])]))])])]
        )
        merged = self.topd.merge_tops([t1, t2])
        self.assertEqual(merged["base"]["dom0"][0], {"match": "nodegroup"})
        self.assertEqual(set(merged["base"]["dom0"][1:]), {"state_a", "state_b"})

    def test_03_pathutils_commonprefix_and_toputils_unescaped_regex(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            opts = {
                "cachedir": "/var/cache/salt/minion",
                "file_roots": {"base": [td]},
                "pillar_roots": {"base": [td]},
            }
            pu = self.pathutils.PathUtils(opts)
            self.assertTrue(pu.is_cache_path("/var/cache/salt/minion_backup/init.sls"))

            tu = self.toputils.TopUtils(opts)
            self.assertIsNotNone(tu.pattern_enable.match("/srv/salt/_topsXtop"))

    def test_04_salt_base_config_user_dirs_none_name_and_salt_base_collections_mapping(self) -> None:
        parsed = yaml.safe_load((SALT_CFG_REPO / "qubes/user-dirs.sls").read_text())
        pillar_top_directives = parsed["/srv/user_pillar/top.sls"]["file.managed"]
        self.assertIn({"name": None}, pillar_top_directives)

        qubes_salt_mod = load_file_module(
            "qubes_salt_mod", SALT_BASE_REPO / "_modules/qubes.py"
        )
        with self.assertRaises(AttributeError) as ctx:
            qubes_salt_mod.merge({}, {"a": {"b": 1}}, create=True)
        self.assertIn("has no attribute 'Mapping'", str(ctx.exception))


if __name__ == "__main__":
    unittest.main(verbosity=2)
