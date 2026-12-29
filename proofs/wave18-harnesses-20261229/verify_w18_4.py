#!/usr/bin/env python3
import asyncio
import math
import os
import subprocess
import sys
import tempfile
import types
import unittest
from unittest.mock import AsyncMock, MagicMock, patch

REPOS_ROOT = "./repos"
CORE_ADMIN_ROOT = os.path.join(REPOS_ROOT, "qubes-core-admin")
CORE_ADMIN_LINUX_ROOT = os.path.join(REPOS_ROOT, "qubes-core-admin-linux")
FWUPD_SRC_ROOT = (
    "./w18-4-storage-fwupd-admin/"
    "fwupd-2.0.16/contrib/qubes/src"
)


def _install_qubes_stubs():
    if CORE_ADMIN_ROOT not in sys.path:
        sys.path.insert(0, CORE_ADMIN_ROOT)

    for mod_name in (
        "libvirt",
        "qubesdb",
        "xen",
        "xen.lowlevel",
        "xen.lowlevel.xs",
        "qrexec",
        "qrexec.policy",
        "qrexec.policy.utils",
        "qrexec.policy.parser",
        "qrexec.server",
        "qubesadmin",
    ):
        if mod_name not in sys.modules:
            sys.modules[mod_name] = types.ModuleType(mod_name)

    lv = sys.modules["libvirt"]
    lv.libvirtError = type("libvirtError", (Exception,), {})
    for idx, ev in enumerate(
        (
            "DEFINED",
            "UNDEFINED",
            "STARTED",
            "SUSPENDED",
            "RESUMED",
            "STOPPED",
            "SHUTDOWN",
            "PMSUSPENDED",
            "CRASHED",
        )
    ):
        setattr(lv, f"VIR_DOMAIN_EVENT_{ev}", idx)
    lv.VIR_DOMAIN_NOSTATE = 0
    lv.VIR_DOMAIN_RUNNING = 1
    lv.VIR_DOMAIN_BLOCKED = 2
    lv.VIR_DOMAIN_PAUSED = 3
    lv.VIR_DOMAIN_SHUTDOWN = 4
    lv.VIR_DOMAIN_SHUTOFF = 5
    lv.VIR_DOMAIN_CRASHED = 6
    lv.VIR_DOMAIN_PMSUSPENDED = 7
    lv.VIR_ERR_NO_DOMAIN = 42
    lv.VIR_ERR_NO_NODE_DEVICE = 60
    lv.VIR_ERR_INTERNAL_ERROR = 1
    sys.modules["qrexec.server"].call_socket_service = AsyncMock()
    sys.modules["qrexec.policy.parser"].AskResolution = type(
        "AskResolution", (), {}
    )
    sys.modules["qrexec.policy.parser"].AllowResolution = type(
        "AllowResolution", (), {}
    )
    sys.modules["qrexec.policy.parser"].AccessDenied = type(
        "AccessDenied", (Exception,), {}
    )


_install_qubes_stubs()

import qubes.events
import qubes.exc
import qubes.features
import qubes.ext.custom_persist as custom_persist_mod
import qubes.ext.services as services_mod
import qubes.ext.vm_config as vm_config_mod


class _DummyQDB:
    def __init__(self):
        self.writes = []
        self.rms = []

    def write(self, path, value):
        self.writes.append((path, value))

    def rm(self, path):
        self.rms.append(path)


class _DummyVM(qubes.events.Emitter):
    def __init__(self, name="testvm", running=False, template=None):
        super().__init__()
        self.name = name
        self._running = running
        self.template = template
        self.active_template = template
        self.features = qubes.features.Features(self)
        self.untrusted_qdb = _DummyQDB()
        self.events_enabled = True
        self.maxmem = 4000
        self.volumes = {}
        self.log = MagicMock()

    def is_running(self):
        return self._running


class TestW18_4_01_PostEventFeatureValidation(unittest.TestCase):
    def test_custom_persist_retains_rejected_feature_and_breaks_qdb_create(self):
        vm = _DummyVM("app1", running=False)
        ext = custom_persist_mod.CustomPersist()
        vm.add_handler("domain-feature-set:*", ext.on_domain_feature_set)
        vm.add_handler("domain-qdb-create", ext.on_domain_qdb_create)

        with self.assertRaises(qubes.exc.QubesValueError):
            vm.features["custom-persist.bad"] = "relative/path"

        self.assertIn("custom-persist.bad", vm.features)
        self.assertEqual(vm.features["custom-persist.bad"], "relative/path")

        with self.assertRaises(qubes.exc.QubesValueError):
            vm.fire_event("domain-qdb-create")

    def test_vm_config_retains_rejected_feature_and_exports_on_qdb_create(self):
        vm = _DummyVM("app2", running=False)
        ext = vm_config_mod.VMConfig()
        vm.add_handler("domain-feature-set:*", ext.on_domain_feature_set)
        vm.add_handler("domain-qdb-create", ext.on_domain_qdb_create)

        with self.assertRaises(qubes.exc.QubesValueError):
            vm.features["vm-config.-leading-dash"] = "val"

        self.assertIn("vm-config.-leading-dash", vm.features)

        vm.fire_event("domain-qdb-create")
        self.assertIn(
            ("/vm-config/-leading-dash", "val"), vm.untrusted_qdb.writes
        )

    def test_services_extension_pre_set_does_not_retain_rejected_feature(self):
        vm = _DummyVM("app3", running=False)
        ext = services_mod.ServicesExtension()
        vm.add_handler(
            "domain-feature-pre-set:*", ext.on_domain_feature_pre_set
        )

        with self.assertRaises(qubes.exc.QubesValueError):
            vm.features["service."] = "1"
        self.assertNotIn("service.", vm.features)


class TestW18_4_02_EphemeralStoragePreloadMismatch(unittest.TestCase):
    def test_is_preload_outdated_ignores_templatevm_ephemeral_storage(self):
        import qubes.vm.dispvm as dispvm_mod

        tpl = _DummyVM("fedora-41", template=None)
        dvm_tpl = _DummyVM("fedora-41-dvm", template=tpl)
        disp = _DummyVM("disp1234", template=dvm_tpl)
        priv_vol = MagicMock(size=2048)
        priv_vol.is_outdated.return_value = False
        dvm_tpl.volumes = {"private": priv_vol}
        disp.volumes = {"private": priv_vol}
        dvm_tpl.property_dict = lambda: {}
        disp.property_dict = lambda: {}
        disp.is_preload = True

        with patch.object(qubes.features._vm, "BaseVM", _DummyVM):
            tpl.features["ephemeral-storage"] = "1"
            effective_on_start = bool(
                disp.features.check_with_template("ephemeral-storage", False)
            )
            self.assertTrue(effective_on_start)

            disp.has_ephemeral_storage = False
            stale_non_ephemeral = dispvm_mod.DispVM.is_preload_outdated(disp)
            self.assertEqual(stale_non_ephemeral, {})

            disp.has_ephemeral_storage = True
            valid_ephemeral = dispvm_mod.DispVM.is_preload_outdated(disp)
            self.assertEqual(valid_ephemeral, {"features": ["ephemeral-storage"]})


class TestW18_4_03_BlockSystemDisksMissingXvde(unittest.TestCase):
    def test_on_device_list_attached_exposes_xvde_private_changes(self):
        import qubes.ext.block as block_mod

        with open(
            os.path.join(CORE_ADMIN_ROOT, "templates/libvirt/xen.xml"),
            encoding="utf-8",
        ) as fh:
            xen_xml = fh.read()
        self.assertIn("device.name == 'private-changes'", xen_xml)
        self.assertIn('<target dev="xvde" />', xen_xml)

        self.assertNotIn("xvde", block_mod.SYSTEM_DISKS)
        self.assertNotIn("xvde", block_mod.SYSTEM_DISKS_DOM0_KERNEL)

        dom0 = MagicMock()
        dom0.name = "dom0"
        vm = MagicMock()
        vm.is_running.return_value = True
        vm.kernel = "6.12"
        vm.app.domains = {0: dom0, "dom0": dom0}
        vm.libvirt_domain.XMLDesc.return_value = (
            '<domain type="xen"><devices>'
            '<disk type="block" device="disk">'
            '<source dev="/dev/mapper/qubes_dom0-vm--disp1--root--snap" />'
            '<target dev="xvda" /></disk>'
            '<disk type="block" device="disk">'
            '<source dev="/dev/mapper/qubes_dom0-vm--disp1--private--snap" />'
            '<target dev="xvdb" /></disk>'
            '<disk type="block" device="disk">'
            '<source dev="/dev/mapper/qubes_dom0-vm--disp1--volatile@crypt" />'
            '<target dev="xvdc" /></disk>'
            '<disk type="block" device="disk">'
            '<source dev="/var/lib/qubes/vm-kernels/6.12/modules.img" />'
            '<target dev="xvdd" /></disk>'
            '<disk type="block" device="disk">'
            '<source dev="/dev/mapper/qubes_dom0-vm--disp1--private--changes@crypt" />'
            '<target dev="xvde" /></disk>'
            "</devices></domain>"
        )
        ext = block_mod.BlockDeviceExtension()
        attached = list(
            ext.on_device_list_attached(vm, "device-list-attached:block")
        )
        self.assertEqual(len(attached), 1)
        dev, opts = attached[0]
        self.assertEqual(opts["frontend-dev"], "xvde")
        self.assertEqual(
            dev.port_id, "mapper_qubes_dom0-vm--disp1--private--changes@crypt"
        )


class TestW18_4_04_LVMImportCrossVGAndDeadAssert(unittest.TestCase):
    def test_lvm_import_volume_cross_vg_same_thin_pool_name(self):
        with patch("subprocess.Popen") as mock_popen:
            proc = MagicMock()
            proc.communicate.return_value = (b'{"report": [{"lv": []}]}', b"")
            proc.returncode = 0
            mock_popen.return_value.__enter__.return_value = proc
            import qubes.storage.lvm as lvm_mod

        pool1 = lvm_mod.ThinPool(
            name="p1", volume_group="vg_disk1", thin_pool="vm-pool"
        )
        pool2 = lvm_mod.ThinPool(
            name="p2", volume_group="vg_disk2", thin_pool="vm-pool"
        )
        src_vol = pool1.init_volume(
            MagicMock(name="src"),
            {"name": "private", "save_on_stop": True, "rw": True, "size": 1024},
        )
        dst_vol = pool2.init_volume(
            MagicMock(name="dst"),
            {"name": "private", "save_on_stop": True, "rw": True, "size": 1024},
        )

        dst_vol._commit = AsyncMock(return_value=True)
        with patch.object(lvm_mod, "reset_cache_coro", new=AsyncMock()):
            asyncio.run(dst_vol.import_volume(src_vol))

        dst_vol._commit.assert_awaited_once_with(
            src_vol._vid_current, keep=True
        )
        self.assertNotEqual(src_vol.volume_group, dst_vol.volume_group)

        lvm_mod.size_cache = {
            f"{dst_vol.vid}-1700000000-back": {
                "size": 1024,
                "usage": 0,
                "pool_lv": "vm-pool",
                "attr": "Vwi---tz--",
                "origin": "",
                "metadata_size": None,
                "metadata_usage": None,
            }
        }
        rev_id = "1700000000-back"
        self.assertEqual(dst_vol._vid_current, f"{dst_vol.vid}-{rev_id}")
        self.assertNotEqual(rev_id, dst_vol._vid_current)


class TestW18_4_05_PreloadDispvmDelayNonFinite(unittest.TestCase):
    def test_preload_dispvm_delay_accepts_non_finite_floats(self):
        import qubes.vm.mix.dvmtemplate as dvm_mod

        class _MixinHost(dvm_mod.DVMTemplateMixin):
            pass

        host = _MixinHost()
        for bad in ("inf", "-inf", "nan"):
            host.on_feature_pre_set_preload_dispvm_delay(
                "domain-feature-pre-set:preload-dispvm-delay",
                "preload-dispvm-delay",
                bad,
            )
            self.assertFalse(math.isfinite(float(bad)))


class TestW18_4_06_QubesFwupdDefectsAndPKCS7Guard(unittest.TestCase):
    def test_qubes_fwupd_inverted_refresh_check_and_shallow_filecmp(self):
        with open(
            os.path.join(FWUPD_SRC_ROOT, "qubes_fwupdmgr.py"),
            encoding="utf-8",
        ) as fh:
            fwupdmgr_src = fh.read()
        with open(
            os.path.join(FWUPD_SRC_ROOT, "fwupd_receive_updates.py"),
            encoding="utf-8",
        ) as fh:
            recv_src = fh.read()

        self.assertIn(
            'if not output != "Successfully refreshed metadata manually":',
            fwupdmgr_src,
        )
        output_unexpected = "Some unexpected output\n"
        self.assertFalse(
            not output_unexpected != "Successfully refreshed metadata manually"
        )
        output_exact = "Successfully refreshed metadata manually"
        self.assertTrue(
            not output_exact != "Successfully refreshed metadata manually"
        )

        self.assertIn("filecmp.cmp(file_path, verify_output)", recv_src)
        self.assertNotIn("shallow=False", recv_src)

    def test_openssl_cms_verify_rejects_attached_mismatch_and_zero_signers(
        self,
    ):
        with tempfile.TemporaryDirectory() as td:
            ca_key = os.path.join(td, "ca.key")
            ca_crt = os.path.join(td, "ca.pem")
            ee_key = os.path.join(td, "ee.key")
            ee_csr = os.path.join(td, "ee.csr")
            ee_crt = os.path.join(td, "ee.pem")
            ext_cfg = os.path.join(td, "ext.cnf")
            signed_data = os.path.join(td, "good.xml")
            other_data = os.path.join(td, "other.xml")
            detached_sig = os.path.join(td, "detached.p7b")
            attached_sig = os.path.join(td, "attached.p7b")
            zerosig_p7b = os.path.join(td, "zerosig.p7b")
            out_file = os.path.join(td, "verified.out")

            with open(signed_data, "wb") as fh:
                fh.write(b"<components>legit</components>\n")
            with open(other_data, "wb") as fh:
                fh.write(b"<components>tampr</components>\n")
            with open(ext_cfg, "w", encoding="utf-8") as fh:
                fh.write(
                    "[v3_ca]\nbasicConstraints=critical,CA:TRUE\n"
                    "keyUsage=critical,keyCertSign,cRLSign\n"
                    "[v3_cs]\nbasicConstraints=CA:FALSE\n"
                    "keyUsage=digitalSignature\nextendedKeyUsage=codeSigning\n"
                )

            subprocess.check_call(
                [
                    "openssl",
                    "req",
                    "-x509",
                    "-newkey",
                    "rsa:2048",
                    "-nodes",
                    "-keyout",
                    ca_key,
                    "-out",
                    ca_crt,
                    "-days",
                    "2",
                    "-subj",
                    "/CN=TestLVFSCA",
                    "-config",
                    ext_cfg,
                    "-extensions",
                    "v3_ca",
                    "-addext",
                    "basicConstraints=critical,CA:TRUE",
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            subprocess.check_call(
                [
                    "openssl",
                    "req",
                    "-newkey",
                    "rsa:2048",
                    "-nodes",
                    "-keyout",
                    ee_key,
                    "-out",
                    ee_csr,
                    "-subj",
                    "/CN=TestSigner",
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            subprocess.check_call(
                [
                    "openssl",
                    "x509",
                    "-req",
                    "-in",
                    ee_csr,
                    "-CA",
                    ca_crt,
                    "-CAkey",
                    ca_key,
                    "-CAcreateserial",
                    "-out",
                    ee_crt,
                    "-days",
                    "2",
                    "-extfile",
                    ext_cfg,
                    "-extensions",
                    "v3_cs",
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            subprocess.check_call(
                [
                    "openssl",
                    "cms",
                    "-sign",
                    "-in",
                    signed_data,
                    "-signer",
                    ee_crt,
                    "-inkey",
                    ee_key,
                    "-binary",
                    "-outform",
                    "PEM",
                    "-out",
                    detached_sig,
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            subprocess.check_call(
                [
                    "openssl",
                    "cms",
                    "-sign",
                    "-nodetach",
                    "-in",
                    signed_data,
                    "-signer",
                    ee_crt,
                    "-inkey",
                    ee_key,
                    "-binary",
                    "-outform",
                    "PEM",
                    "-out",
                    attached_sig,
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            subprocess.check_call(
                [
                    "openssl",
                    "crl2pkcs7",
                    "-nocrl",
                    "-certfile",
                    ee_crt,
                    "-outform",
                    "PEM",
                    "-out",
                    zerosig_p7b,
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )

            def run_verify(sig_path, content_path):
                cmd = [
                    "openssl",
                    "cms",
                    "-verify",
                    "-inform",
                    "PEM",
                    "-in",
                    sig_path,
                    "-content",
                    content_path,
                    "-out",
                    out_file,
                    "-binary",
                    "-CAfile",
                    ca_crt,
                    "-no-CApath",
                    "-no-CAstore",
                    "-purpose",
                    "any",
                ]
                return subprocess.run(cmd, capture_output=True)

            r_ok = run_verify(detached_sig, signed_data)
            self.assertEqual(r_ok.returncode, 0, msg=r_ok.stderr.decode())
            self.assertEqual(r_ok.stderr, b"CMS Verification successful\n")

            r_bad = run_verify(detached_sig, other_data)
            self.assertNotEqual(r_bad.returncode, 0)

            r_att = run_verify(attached_sig, other_data)
            self.assertNotEqual(r_att.returncode, 0, msg=r_att.stderr.decode())

            r_zero = run_verify(zerosig_p7b, other_data)
            self.assertNotEqual(r_zero.returncode, 0)


class TestW18_4_07_AdminLinuxMinorDefects(unittest.TestCase):
    def test_zvol_partition_regex_and_vmupdate_mkdtemp_leak(self):
        with open(
            os.path.join(
                CORE_ADMIN_LINUX_ROOT, "system-config/zvol_is_qubes_volume"
            ),
            encoding="utf-8",
        ) as fh:
            zvol_script = fh.read()
        self.assertIn('[[ "$1" =~ p[0-9]$ ]]', zvol_script)

        with open(
            os.path.join(CORE_ADMIN_LINUX_ROOT, "vmupdate/qube_connection.py"),
            encoding="utf-8",
        ) as fh:
            qconn_src = fh.read()
        self.assertIn("arch_dir = tempfile.mkdtemp()", qconn_src)
        self.assertNotIn("shutil.rmtree(arch_dir", qconn_src)


if __name__ == "__main__":
    unittest.main(verbosity=2)
