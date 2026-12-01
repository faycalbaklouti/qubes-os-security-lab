import collections
import io
import logging
import os
import sys
import tempfile
import unittest
from unittest import mock

UPSTREAM = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src"
sys.path.insert(0, os.path.join(UPSTREAM, "qubes-core-admin"))
sys.path.insert(0, os.path.join(UPSTREAM, "qubes-core-admin-client"))
sys.path.insert(0, os.path.join(UPSTREAM, "qubes-core-qrexec"))
sys.path.insert(0, os.path.join(UPSTREAM, "qubes-desktop-linux-common"))
sys.path.insert(0, os.path.join(UPSTREAM, "qubes-linux-utils/imgconverter"))

import lxml.etree
import PIL.Image

import qubes
import qubes.exc
import qubes.ext.admin
import qubes.ext.backup_restore
import qubes.vm
import qubes.vm.mix.dvmtemplate
import qubes.vm.mix.net
import qubes.vm.dispvm
import qubesadmin.backup.dispvm
import qubesadmin.backup.restore

with mock.patch("importlib.metadata.metadata", return_value=collections.defaultdict(lambda: "4.3.2")):
    import qubesappmenus


class DummyVM:
    def __init__(self, app, name, klass="AppVM"):
        self.app = app
        self.name = name
        self.klass = klass
        self.features = {}
        self.tags = qubes.vm.Tags(self)
        self.log = mock.MagicMock()

    def fire_event(self, event, **kwargs):
        if event.startswith("domain-tag-add:created-by-"):
            self.app.admin_ext.on_tag_add(self, event, **kwargs)


class DummyApp:
    def __init__(self, admin_ext):
        self.admin_ext = admin_ext
        self.domains = {}
        self.domains["dom0"] = DummyVM(self, "dom0", klass="AdminVM")

    def clear_cache(self):
        pass


class BackupRestoreInvariantTests(unittest.TestCase):
    def test_01_tag_created_vm_with_bypasses_protected_tags_and_re_enables_restore_tag(self):
        with mock.patch("qrexec.policy.utils.PolicyCache.initialize_watcher"):
            ext = qubes.ext.admin.AdminExtension()
        for feat in ("tag-created-vm-with", "set-created-guivm", "preload-dispvm-max", "menu-items"):
            ext.on_feature_set_or_remove(None, "admin-permission:admin.vm.feature.Set", arg=feat)
        for prop in ("autostart", "installed_by_rpm", "ip", "template_for_dispvms", "qrexec_timeout"):
            ext.on_property_set_or_remove(None, "admin-permission:admin.vm.property.Set", arg=prop)

        app = DummyApp(ext)
        restored = DummyVM(app, "restored-vm")
        app.domains["restored-vm"] = restored

        with self.assertRaises(qubes.exc.PermissionDenied):
            ext.on_tag_set_or_remove(restored, "admin-permission:admin.vm.tag.Set", arg="guivm-sys-gui")
        with self.assertRaises(qubes.exc.PermissionDenied):
            ext.on_tag_set_or_remove(restored, "admin-permission:admin.vm.tag.Set", arg="created-by-dom0")

        ext.on_tag_set_or_remove(restored, "admin-permission:admin.vm.tag.Set", arg="backup-restore-mgmt")
        restored.tags.add("backup-restore-mgmt")
        restored.tags.add("backup-restore-in-progress")
        restored.features["tag-created-vm-with"] = (
            "backup-restore-in-progress guivm-sys-gui audiovm-sys-audio created-by-dom0 anon-gateway"
        )

        mock_disp_restore = object.__new__(qubesadmin.backup.dispvm.RestoreInDisposableVM)
        mock_disp_restore.log = mock.MagicMock()
        mock_app = mock.MagicMock()
        mock_app.domains = mock.MagicMock()
        mock_app.domains.__iter__.return_value = iter([restored])
        mock_disp_restore.app = mock_app
        mock_disp_restore.finalize_tags()

        self.assertNotIn("backup-restore-in-progress", restored.tags)
        self.assertIn("backup-restore-mgmt", restored.tags)

        child = DummyVM(app, "child-vm")
        app.domains["child-vm"] = child
        child.tags.add("created-by-restored-vm")

        self.assertIn("backup-restore-in-progress", child.tags)
        self.assertIn("guivm-sys-gui", child.tags)
        self.assertIn("audiovm-sys-audio", child.tags)
        self.assertIn("created-by-dom0", child.tags)
        self.assertIn("anon-gateway", child.tags)

    def test_02_preload_dispvm_property_change_schedules_delayed_start_and_ip_clone(self):
        self.assertTrue(qubes.vm.mix.net.NetVMMixin.ip.clone)
        self.assertNotIn("memory", qubes.vm.dispvm.PRELOAD_OUTDATED_IGNORED_PROPERTIES)
        self.assertNotIn("netvm", qubes.vm.dispvm.PRELOAD_OUTDATED_IGNORED_PROPERTIES)

        dummy = mock.MagicMock()
        dummy.template_for_dispvms = True
        qubes.vm.mix.dvmtemplate.DVMTemplateMixin.on_dvmtemplate_property_changed(
            dummy, "property-set:netvm", "netvm"
        )
        dummy.refresh_outdated_preload.assert_called_once_with(delay=30)

    def test_03_appmenus_icon_whitelist_path_traversal(self):
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.object(qubesappmenus, "basedir", tmp):
                sibling_icons = os.path.join(tmp, "sibling-vm", "apps.icons")
                os.makedirs(sibling_icons)
                sibling_png = os.path.join(sibling_icons, "term.png")
                PIL.Image.frombytes("RGBA", (2, 2), b"\x00\xff\x00\xff" * 4).save(sibling_png)
                with open(sibling_png, "rb") as f:
                    orig_bytes = f.read()

                os.makedirs(os.path.join(tmp, "restored-vm", "apps.tempicons"))

                vm = mock.MagicMock()
                vm.name = "restored-vm"
                vm.__str__.return_value = "restored-vm"
                vm.klass = "StandaloneVM"
                vm.label.color = "0xcc0000"
                vm.features = {"menu-items": "../../sibling-vm/apps.icons/term.desktop"}
                del vm.template

                am = qubesappmenus.Appmenus()
                am.appicons_create(vm, force=True)

                with open(sibling_png, "rb") as f:
                    new_bytes = f.read()
                self.assertNotEqual(orig_bytes, new_bytes)
                with PIL.Image.open(sibling_png) as raw_img:
                    img = raw_img.convert("RGBA")
                    r, g, b, a = img.getpixel((0, 0))
                self.assertGreater(r, g)

    def test_04_restore_verify_and_decrypt_unlinks_existing_fulloutput(self):
        with tempfile.TemporaryDirectory() as tmp:
            br = object.__new__(qubesadmin.backup.restore.BackupRestore)
            br.tmpdir = tmp
            br.log = logging.getLogger("test_restore")
            br.passphrase = "correct-pass"
            br.header_data = qubesadmin.backup.restore.BackupHeader(
                version=4, encrypted=True, compressed=True,
                compression_filter="gzip", hmac_algorithm="scrypt",
                backup_id="20261201T000000-1"
            )
            os.makedirs(os.path.join(tmp, "vm1"))
            verified_chunk = os.path.join(tmp, "vm1", "private.img.000")
            with open(verified_chunk, "wb") as f:
                f.write(b"VERIFIED_CHUNK_DATA")
            dup_enc = os.path.join(tmp, "vm1", "private.img.000.enc")
            with open(dup_enc, "wb") as f:
                f.write(b"INVALID_CIPHERTEXT")

            fake_proc = mock.MagicMock()
            fake_proc.communicate.return_value = (b"", b"scrypt: invalid block")
            fake_proc.returncode = 1
            fake_proc.pty = None
            with mock.patch("qubesadmin.backup.restore.launch_scrypt", return_value=fake_proc):
                with self.assertRaises(qubesadmin.exc.QubesException):
                    br._verify_and_decrypt("vm1/private.img.000.enc")

            self.assertFalse(os.path.exists(verified_chunk))

    def test_05_lxml_default_rejects_xxe_and_header_rejects_null_hmac(self):
        with tempfile.TemporaryDirectory() as tmp:
            secret = os.path.join(tmp, "secret.txt")
            with open(secret, "w", encoding="utf-8") as f:
                f.write("SECRET")
            xml_bytes = (
                f'<?xml version="1.0"?><!DOCTYPE r [<!ENTITY e SYSTEM "file://{secret}">]><r>&e;</r>'
            ).encode()
            with self.assertRaises(lxml.etree.XMLSyntaxError):
                lxml.etree.parse(io.BytesIO(xml_bytes))

        with self.assertRaises(qubesadmin.exc.QubesException):
            qubesadmin.backup.restore.BackupHeader(
                b"version=3\nencrypted=True\ncompressed=True\ncrypto-algorithm=aes-256-cbc\nhmac-algorithm=null\n"
            )


if __name__ == "__main__":
    unittest.main(verbosity=2)
