import asyncio
import datetime
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

SCRATCH_DIR = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/agents/h05a-admin-fw-api/scratch"
UPSTREAM_ADMIN = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-admin"
UPSTREAM_QREXEC = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-qrexec"
sys.path.insert(0, SCRATCH_DIR)
sys.path.insert(0, UPSTREAM_ADMIN)
sys.path.insert(0, UPSTREAM_QREXEC)

import qubes
import qubes.device_protocol


class USBDevice(qubes.device_protocol.DeviceInfo):
    SUPPORTED_ASSIGNMENT_MODES = frozenset({
        qubes.device_protocol.AssignmentMode.MANUAL,
        qubes.device_protocol.AssignmentMode.ASK,
        qubes.device_protocol.AssignmentMode.AUTO,
    })

    def __init__(self, port, **kwargs):
        if "interfaces" not in kwargs and port.port_id == "2-1":
            kwargs["interfaces"] = [
                qubes.device_protocol.DeviceInterface("030101", devclass="usb")
            ]
            kwargs.setdefault("device_id", "dead:beef::u030101")
        super().__init__(port, **kwargs)


import qubes.api.admin
import qubes.backup
import qubes.config
import qubes.devices
import qubes.exc
import qubes.ext.admin
import qubes.ext.gui
import qubes.ext.utils
import qubes.firewall
import qubes.storage
import qubes.vm.dispvm


class DummyUSBExt(qubes.ext.Extension):
    def __init__(self):
        super().__init__()
        self.auto_attached = []

    async def attach_and_notify(self, vm, assignment):
        self.auto_attached.append((vm.name, assignment.device.device_id))


class TestCoreAdminInvariants(unittest.TestCase):
    def setUp(self):
        self.tmpdir = tempfile.mkdtemp(dir=SCRATCH_DIR)
        self.xml_path = os.path.join(self.tmpdir, "qubes.xml")
        self.policy_dir = os.path.join(self.tmpdir, "policy.d")
        os.makedirs(self.policy_dir, exist_ok=True)
        self.patches = [
            mock.patch.dict(qubes.config.system_path, {"qubes_base_dir": self.tmpdir}),
            mock.patch("qubes.config.qubes_base_dir", self.tmpdir),
            mock.patch.dict(
                qubes.config.defaults["pool_configs"]["varlibqubes"],
                {"dir_path": self.tmpdir},
            ),
            mock.patch.dict(
                qubes.config.defaults["pool_configs"]["linux-kernel"],
                {"dir_path": os.path.join(self.tmpdir, "vm-kernels")},
            ),
            mock.patch("qubes.app.validate_kernel", lambda obj, key, value: None),
            mock.patch("qrexec.policy.utils.PolicyCache.initialize_watcher", lambda self: None),
        ]
        for p in self.patches:
            p.start()
        os.makedirs(os.path.join(self.tmpdir, "vm-kernels", "1.0"), exist_ok=True)
        with open(os.path.join(self.tmpdir, "vm-kernels", "1.0", "vmlinuz"), "wb") as f:
            f.write(b"kernel")

        self.loop = asyncio.new_event_loop()
        asyncio.set_event_loop(self.loop)

        self.app = qubes.Qubes(self.xml_path, load=False, offline_mode=True)
        self.app.load_initial_values()
        self.loop.run_until_complete(self.app.setup_pools())
        self.app.default_pool = "varlibqubes"
        self.app.default_kernel = "1.0"
        self.app.default_netvm = None

        self.tpl = self.app.add_new_vm("TemplateVM", name="fedora-44", label="black")
        self.loop.run_until_complete(self.tpl.create_on_disk())
        self.app.default_template = self.tpl
        self.app.save()

    def tearDown(self):
        self.app.close()
        self.loop.close()
        for p in reversed(self.patches):
            p.stop()
        shutil.rmtree(self.tmpdir, ignore_errors=True)

    def test_1_dispvm_firewall_persistence_backup_and_preload(self):
        """Verify Candidate 1: Named & unnamed DispVM firewall loss on reload + backup omission."""
        dvm = self.app.add_new_vm(
            "AppVM",
            name="k2-dvm",
            template=self.tpl,
            label="red",
            template_for_dispvms=True,
        )
        self.loop.run_until_complete(dvm.create_on_disk())
        dvm.firewall.rules = [qubes.firewall.Rule(None, action="drop")]
        dvm.firewall.save()
        self.app.default_dispvm = dvm
        self.app.save()

        # 1a. Create named disposable via real QubesAdminAPI (admin.vm.Create.DispVM)
        mgmt = qubes.api.admin.QubesAdminAPI(
            self.app,
            b"dom0",
            b"admin.vm.Create.DispVM",
            b"dom0",
            b"k2-dvm",
        )
        self.loop.run_until_complete(
            mgmt.execute(untrusted_payload=b"name=k2-named label=red")
        )
        k2_named = self.app.domains["k2-named"]

        # 1b. Create unnamed disposable via DispVM.gen_disposable()
        disp_unnamed = self.loop.run_until_complete(
            qubes.vm.dispvm.DispVM.gen_disposable(dvm)
        )
        disp_name = disp_unnamed.name

        # Before restart: both show 'drop' in memory, but neither has firewall.xml on disk!
        self.assertEqual([r.rule for r in k2_named.firewall.rules], ["action=drop"])
        self.assertEqual([r.rule for r in disp_unnamed.firewall.rules], ["action=drop"])
        self.assertFalse(k2_named.has_firewall())
        self.assertFalse(disp_unnamed.has_firewall())

        # 1c. Backup check BEFORE restart: k2-named is included in backups, yet firewall.xml is omitted!
        self.assertTrue(k2_named.include_in_backups)
        with mock.patch("os.path.exists", wraps=os.path.exists) as mock_exists:
            # Ensure /var/run/qubes/empty fallback isn't needed if we check firewall.xml presence
            empty_stub = os.path.join(self.tmpdir, "empty")
            open(empty_stub, "wb").close()
            orig_ftb = qubes.backup.Backup.FileToBackup
            def patched_ftb(path, *a, **kw):
                if path == "/var/run/qubes/empty":
                    path = empty_stub
                return orig_ftb(path, *a, **kw)
            with mock.patch.object(qubes.backup.Backup, "FileToBackup", side_effect=patched_ftb):
                backup = qubes.backup.Backup(
                    self.app,
                    vms_list=[dvm, k2_named],
                    passphrase="test",
                    target_dir=self.tmpdir,
                )
        dvm_files = [f.name for f in backup._files_to_backup[dvm.qid].files]
        named_files = [f.name for f in backup._files_to_backup[k2_named.qid].files]
        self.assertIn("firewall.xml", dvm_files)
        self.assertNotIn("firewall.xml", named_files)

        # 1d. Simulate qubesd restart / host reboot by loading fresh Qubes() from qubes.xml
        reloaded = qubes.Qubes(self.xml_path, offline_mode=True)
        try:
            self.assertEqual(
                [r.rule for r in reloaded.domains["k2-dvm"].firewall.rules],
                ["action=drop"],
            )
            # BOTH k2-named AND disp_unnamed silently revert to action=accept!
            self.assertEqual(
                [r.rule for r in reloaded.domains["k2-named"].firewall.rules],
                ["action=accept"],
            )
            self.assertEqual(
                [r.rule for r in reloaded.domains[disp_name].firewall.rules],
                ["action=accept"],
            )
            self.assertEqual(
                reloaded.domains["k2-named"].firewall.qdb_entries(addr_family=4),
                {"policy": "drop", "0000": "action=accept"},
            )
        finally:
            reloaded.close()

    def test_2_firewall_expire_timer_dropped_on_load_and_clone(self):
        """Verify Candidate 2: Expiring rules never fire _expire_rules after load() or clone()."""
        work = self.app.add_new_vm("AppVM", name="work", template=self.tpl, label="blue")
        self.loop.run_until_complete(work.create_on_disk())

        exp_ts = int(datetime.datetime.now().timestamp()) + 2
        work.firewall.rules = [
            qubes.firewall.Rule(None, action="accept", expire=str(exp_ts)),
            qubes.firewall.Rule(None, action="drop"),
        ]
        work.firewall.save()
        self.app.save()

        # Simulate fresh qubesd runtime (offline_mode=False) loading firewall.xml before exp_ts
        reloaded = qubes.Qubes(self.xml_path, offline_mode=True)
        try:
            reloaded.vmm._offline_mode = False
            rw = reloaded.domains["work"]
            events_fired = []
            rw.add_handler("firewall-changed", lambda *a, **kw: events_fired.append(True))

            # Initial NetVM QubesDB sync while rule is still unexpired:
            initial_qdb = rw.firewall.qdb_entries(addr_family=4)
            self.assertEqual(
                initial_qdb,
                {"policy": "drop", "0000": "action=accept", "0001": "action=drop"},
            )

            # Wait past expiration timestamp:
            self.loop.run_until_complete(asyncio.sleep(3.2))

            # _expire_rules() NEVER fired -> NetVM never received firewall-changed!
            self.assertEqual(events_fired, [])

            # Yet admin.vm.firewall.Get (qvm-firewall list) hides the expired rule and shows ONLY drop!
            mgmt_get = qubes.api.admin.QubesAdminAPI(
                reloaded, b"dom0", b"admin.vm.firewall.Get", b"work", b""
            )
            api_out = self.loop.run_until_complete(
                mgmt_get.execute(untrusted_payload=b"")
            )
            self.assertEqual(api_out, "action=drop\n")
        finally:
            reloaded.close()

    def test_3_device_api_missing_backend_auth_and_vm_leak(self):
        """Verify Candidate 3: admin.vm.device.* never checks backend_domain auth + leaks VM existence."""
        sys_gui = self.app.add_new_vm("AppVM", name="sys-gui", template=self.tpl, label="black")
        work = self.app.add_new_vm("AppVM", name="work", template=self.tpl, label="blue")
        sys_usb = self.app.add_new_vm("AppVM", name="sys-usb", template=self.tpl, label="red")
        secret_vault = self.app.add_new_vm("AppVM", name="secret-vault", template=self.tpl, label="black")
        for v in (sys_gui, work, sys_usb, secret_vault):
            self.loop.run_until_complete(v.create_on_disk())
        self.app.save()

        ext_admin = qubes.ext.admin.AdminExtension()
        usb_port = qubes.device_protocol.Port(sys_usb, "1-1", "usb")
        yubikey = USBDevice(usb_port, device_id="1050:0407::u0b0000")
        sys_usb.add_handler("device-list:usb", lambda vm, ev: [yubikey])
        sys_usb.add_handler(
            "device-get:usb",
            lambda vm, ev, port_id: [yubikey] if port_id == "1-1" else [],
        )

        with mock.patch.object(ext_admin, "policy_allows", return_value=False):
            api_assign = qubes.api.admin.QubesAdminAPI(
                self.app,
                b"sys-gui",
                b"admin.vm.device.usb.Assign",
                b"work",
                b"sys-usb+_+_",
            )
            self.loop.run_until_complete(
                api_assign.execute(untrusted_payload=b"mode='auto-attach'")
            )
            assigned = list(work.devices["usb"].get_assigned_devices())
            self.assertEqual(len(assigned), 1)
            self.assertEqual(assigned[0].devices, [yubikey])

            # Pre-permission KeyError oracle for nonexistent vs existing hidden VM:
            api_nonexist = qubes.api.admin.QubesAdminAPI(
                self.app,
                b"sys-gui",
                b"admin.vm.device.usb.Assign",
                b"work",
                b"no-such-vm+1-1+_",
            )
            with self.assertRaises(KeyError):
                self.loop.run_until_complete(
                    api_nonexist.execute(untrusted_payload=b"mode='auto-attach'")
                )

            api_secret = qubes.api.admin.QubesAdminAPI(
                self.app,
                b"sys-gui",
                b"admin.vm.device.usb.Assign",
                b"work",
                b"secret-vault+1-1+_",
            )
            self.loop.run_until_complete(
                api_secret.execute(untrusted_payload=b"mode='auto-attach'")
            )

    def test_4_devices_denied_bypass_via_attach_mode_and_auto_attach(self):
        """Verify Candidate 4: devices_denied bypassed by mode='auto-attach' in Attach AND by auto-attach."""
        sys_gui = self.app.add_new_vm("AppVM", name="sys-gui", template=self.tpl, label="black")
        work = self.app.add_new_vm("AppVM", name="work", template=self.tpl, label="blue")
        sys_usb = self.app.add_new_vm("AppVM", name="sys-usb", template=self.tpl, label="red")
        for v in (sys_gui, work, sys_usb):
            self.loop.run_until_complete(v.create_on_disk())

        # Block USB HID (u03****) on work
        work.devices_denied = "u03****"
        self.assertEqual(work.devices_denied, "u03****")

        kbd_dev = USBDevice(qubes.device_protocol.Port(sys_usb, "2-1", "usb"))
        attached_log = []

        with mock.patch.object(work, "is_halted", return_value=False), \
             mock.patch.object(work, "is_running", return_value=True), \
             mock.patch.object(sys_usb, "is_running", return_value=True):

            sys_usb.add_handler("device-list:usb", lambda vm, ev: [kbd_dev])
            sys_usb.add_handler("device-get:usb", lambda vm, ev, port_id: [kbd_dev])
            work.add_handler("device-list-attached:usb", lambda vm, ev: [])
            work.add_handler(
                "device-attach:usb",
                lambda vm, ev, device, options: attached_log.append(device),
            )

            # 4a. Normal Attach (empty payload -> mode='manual') is DENIED by devices_denied:
            api_manual = qubes.api.admin.QubesAdminAPI(
                self.app,
                b"sys-gui",
                b"admin.vm.device.usb.Attach",
                b"work",
                b"sys-usb+2-1",
            )
            with self.assertRaises(qubes.exc.PermissionDenied):
                self.loop.run_until_complete(api_manual.execute(untrusted_payload=b""))
            self.assertEqual(attached_log, [])

            # 4b. Attach with payload b"mode='auto-attach'" BYPASSES devices_denied completely!
            api_bypass = qubes.api.admin.QubesAdminAPI(
                self.app,
                b"sys-gui",
                b"admin.vm.device.usb.Attach",
                b"work",
                b"sys-usb+2-1",
            )
            self.loop.run_until_complete(
                api_bypass.execute(untrusted_payload=b"mode='auto-attach'")
            )
            self.assertEqual(attached_log, [kbd_dev])

            # 4c. Port auto-attach rule (sys-usb:2-1:*) ALSO auto-attaches banned u030101 keyboard!
            port_assign = qubes.device_protocol.DeviceAssignment.new(
                sys_usb, "2-1", "usb", "*", frontend_domain=work, mode="auto-attach"
            )
            self.loop.run_until_complete(work.devices["usb"].assign(port_assign))
            usb_ext = DummyUSBExt()
            usb_ext.devices_cache[sys_usb.name] = {}
            qubes.ext.utils.device_list_change(
                    usb_ext, {"2-1": None}, sys_usb, "/qubes-usb-devices/2_1", USBDevice
                )
            self.loop.run_until_complete(asyncio.sleep(0.1))
            self.assertEqual(usb_ext.auto_attached, [("work", "dead:beef::u030101")])

    def test_5_tag_created_vm_with_forges_protected_tags(self):
        """Verify Candidate 5: tag-created-vm-with not in PROHIBITED_FEATURES -> forges protected tags."""
        mgmt = self.app.add_new_vm("AppVM", name="mgmt", template=self.tpl, label="black")
        self.loop.run_until_complete(mgmt.create_on_disk())

        # Direct admin.vm.tag.Set of guivm-dom0 by mgmt is PermissionDenied:
        api_tag = qubes.api.admin.QubesAdminAPI(
            self.app, b"mgmt", b"admin.vm.tag.Set", b"mgmt", b"guivm-dom0"
        )
        with self.assertRaises(qubes.exc.PermissionDenied):
            self.loop.run_until_complete(api_tag.execute(untrusted_payload=b""))

        # Setting feature tag-created-vm-with on mgmt by mgmt is ALLOWED:
        api_feat = qubes.api.admin.QubesAdminAPI(
            self.app,
            b"mgmt",
            b"admin.vm.feature.Set",
            b"mgmt",
            b"tag-created-vm-with",
        )
        self.loop.run_until_complete(
            api_feat.execute(
                untrusted_payload=b"created-by-dom0 guivm-dom0 backup-restore-mgmt"
            )
        )

        # Creating a VM from mgmt automatically applies ALL those protected/privileged tags!
        api_create = qubes.api.admin.QubesAdminAPI(
            self.app,
            b"mgmt",
            b"admin.vm.Create.AppVM",
            b"dom0",
            b"fedora-44",
        )
        self.loop.run_until_complete(
            api_create.execute(untrusted_payload=b"name=forged-vm label=red")
        )
        forged_tags = self.app.domains["forged-vm"].tags
        self.assertIn("created-by-dom0", forged_tags)
        self.assertIn("guivm-dom0", forged_tags)
        self.assertIn("backup-restore-mgmt", forged_tags)


if __name__ == "__main__":
    unittest.main(verbosity=2)
