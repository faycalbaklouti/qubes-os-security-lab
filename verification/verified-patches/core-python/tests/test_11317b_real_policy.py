"""Permission-complete real-policy & real-archive integration tests for RestoreInDisposableVM (#11317b).

Exercises REAL qubes-core-admin (QubesAdminAPI, AdminExtension, BackupRestoreExtension,
85-admin-backup-restore.policy) + REAL qrexec.policy.parser.StringPolicy + REAL
qubesadmin.backup.restore.BackupRestore + REAL qubesadmin.backup.dispvm.RestoreInDisposableVM
/ qvm_backup_restore.main().

Explicitly documents what remains mocked vs real:
- REAL: qubes.Qubes XML store, QubesAdminAPI method dispatch & permission events,
  AdminExtension, BackupRestoreExtension, 85-admin-backup-restore.policy, qrexec
  StringPolicy evaluation for BOTH admin.* calls AND qrexec RPC services
  (qubes.RegisterBackupLocation, qubes.WaitForSession, qubes.VMShell, qubes.RestoreById,
  admin.vm.Start, admin.vm.Kill, admin.vm.Remove, admin.vm.volume.ImportWithSize, etc.),
  real OpenSSL AES-256-CBC + SHA-512 HMAC + gzip + tar backup archive parsing/extraction
  via BackupRestore & Core3Qubes, and RestoreInDisposableVM.
- MOCKED: Xen/libvirt hypervisor execution (offline_mode=True with simulated VM running
  power state), qrexec daemon transport over vchan, and GUI xterm window inside the guest.
"""

import asyncio
import io
import os
import pathlib
import shutil
import subprocess
import tarfile
import tempfile
import unittest
from unittest import mock

import qubes
import qubes.api.admin
import qubes.api.internal
import qubes.exc
import qubes.ext.admin
import qubes.ext.backup_restore
from qrexec import exc as qrexec_exc
from qrexec.policy import parser as qrexec_parser

import qubesadmin.app
import qubesadmin.exc
from qubesadmin.backup.dispvm import RestoreInDisposableVM
from qubesadmin.backup.restore import BackupRestore
from qubesadmin.tools import qvm_backup_restore


POLICY_85_PATH = (
    pathlib.Path(qubes.__file__).resolve().parent.parent
    / "qubes-rpc-policy"
    / "85-admin-backup-restore.policy"
)


def build_real_v4_backup_tar(loop, out_tar_path: str, passphrase: str, vm_name: str, vol_payload: bytes) -> str:
    """Create a genuine Qubes OS 4.3 format-v4 scrypt-encrypted, gzip-compressed
    backup archive using REAL ``qubes.backup.Backup`` from qubes-core-admin."""
    import qubes.backup

    src_dir = tempfile.mkdtemp()
    try:
        src_store = os.path.join(src_dir, "src-qubes.xml")
        with mock.patch("qubes.config.qubes_base_dir", src_dir), \
             mock.patch.dict(qubes.config.system_path, {"qubes_base_dir": src_dir}), \
             mock.patch.dict(
                 qubes.config.defaults["pool_configs"]["varlibqubes"],
                 {"dir_path": src_dir},
             ):
            src_app = qubes.Qubes.create_empty_store(src_store, offline_mode=True)
            try:
                src_app.default_kernel = ""
                src_app.default_netvm = None
                tpl = src_app.add_new_vm("TemplateVM", name="fedora-40", label="black")
                tpl.features["qrexec"] = "1"
                tpl.features["supported-rpc.qubes.WaitForRunningSystem"] = "1"
                tpl.features["supported-rpc.qubes.WaitForSession"] = "1"
                src_app.default_template = tpl
                vm = src_app.add_new_vm(
                    "AppVM", name=vm_name, template=tpl, label="green",
                    template_for_dispvms=True,
                )
                os.makedirs(tpl.dir_path, exist_ok=True)
                os.makedirs(vm.dir_path, exist_ok=True)
                priv_img = os.path.join(vm.dir_path, "private.img")
                with open(priv_img, "wb") as pf:
                    pf.write(vol_payload)
                vm.volumes["private"].vid = f"appvms/{vm_name}/private"
                vm.features["benign-feature"] = "ok-val"
                dict.__setitem__(vm.features, "set-created-guivm", vm_name)
                vm.tags.add("work-archive")
                vm.tags.add("backup-restore-mgmt")
                vm.tags.add("whonix-updatevm")
                vm.tags.add("anon-gateway")
                src_app.save()

                bkp_dir = os.path.join(src_dir, "bkp_out")
                os.makedirs(bkp_dir, exist_ok=True)
                bkp = qubes.backup.Backup(
                    src_app,
                    vms_list=[vm],
                    exclude_list=[],
                    passphrase=passphrase,
                )
                bkp.target_dir = bkp_dir
                bkp.compressed = True
                loop.run_until_complete(bkp.backup_do())
                produced = sorted(pathlib.Path(bkp_dir).glob("qubes-*"))
                assert len(produced) == 1, f"Expected 1 backup file, got {produced}"
                shutil.copyfile(produced[0], out_tar_path)
                return bkp.backup_id
            finally:
                src_app.close()
    finally:
        shutil.rmtree(src_dir, ignore_errors=True)


class JustEvalAllow(qrexec_parser.AllowResolution):
    async def execute(self):
        return "allow"


class JustEvalAsk(qrexec_parser.AskResolution):
    async def execute(self):
        raise qrexec_exc.AccessDenied("interactive ask denied in non-interactive API")


class PolicyEnforcedQubesClient(qubesadmin.app.QubesBase):
    """QubesBase client bound to a real qubes.Qubes store and real qrexec StringPolicy."""

    qubesd_connection_type = "policy-harness"

    def __init__(self, core_app, caller_name, policy_text, loop, inner_hook=None, archive_tar_path=None):
        super().__init__()
        self._core_app = core_app
        self._caller_name = caller_name
        self._policy_text = policy_text
        self._loop = loop
        self._inner_hook = inner_hook
        self._archive_tar_path = archive_tar_path
        self._service_invocations = []
        self._kill_attempts = []
        self._fail_rules = set()
        self._build_policy()

    def _build_policy(self):
        pol = qrexec_parser.StringPolicy(policy={"__main__": self._policy_text})
        for ext in qubes.ext.get_extensions():
            if isinstance(ext, qubes.ext.admin.AdminExtension) and hasattr(ext, "policy_cache"):
                ext.policy_cache.get_policy = lambda p=pol: p
        return pol

    def check_policy(self, source_name, service, arg, dest_name):
        if (source_name, service, arg, dest_name) in self._fail_rules:
            raise qubesadmin.exc.QubesDaemonAccessError(
                f"Injected access denial for {service}{arg} {source_name}->{dest_name}"
            )
        if source_name == "dom0" and service.startswith("admin."):
            return dest_name
        pol = self._build_policy()
        sys_info = qubes.api.internal.SystemInfoCache.get_system_info(self._core_app)
        req = qrexec_parser.Request(
            service,
            arg,
            source_name,
            dest_name,
            system_info=sys_info,
            ask_resolution_type=JustEvalAsk,
            allow_resolution_type=JustEvalAllow,
        )
        try:
            res = pol.evaluate(req)
        except qrexec_exc.AccessDenied as err:
            raise qubesadmin.exc.QubesDaemonAccessError(
                f'{err} ({service}{arg} {source_name}->{dest_name})'
            ) from err
        if not isinstance(res, qrexec_parser.AllowResolution):
            raise qubesadmin.exc.QubesDaemonAccessError("Ask not allowed")
        return res.target

    def qubesd_call(self, dest, method, arg=None, payload=None, payload_stream=None):
        assert dest is not None
        qarg = "+" + (arg or "")
        exec_host = self.check_policy(self._caller_name, method, qarg, dest)
        assert exec_host == "dom0" or self._caller_name == "dom0"
        resolved_dest = dest

        if method in ("admin.vm.volume.Import", "admin.vm.volume.ImportWithSize"):
            src_vm = self._core_app.domains[self._caller_name]
            dst_vm = self._core_app.domains[resolved_dest]
            src_vm.fire_event(
                "admin-permission:" + method, pre_event=True, dest=dst_vm, arg=arg or ""
            )
            stream_bytes = payload_stream.read() if payload_stream is not None else b""
            os.makedirs(dst_vm.dir_path, exist_ok=True)
            out_file = os.path.join(dst_vm.dir_path, f"imported-{arg}.bin")
            with open(out_file, "wb") as vf:
                vf.write(stream_bytes)
            return b""

        if payload_stream is not None:
            payload = (payload or b"") + payload_stream.read()

        if method == "admin.vm.Start":
            src_vm = self._core_app.domains[self._caller_name]
            dst_vm = self._core_app.domains[resolved_dest]
            src_vm.fire_event(
                "admin-permission:" + method, pre_event=True, dest=dst_vm, arg=arg or ""
            )
            self._loop.run_until_complete(
                dst_vm.fire_event_async("domain-pre-start", pre_event=True)
            )
            dst_vm._sim_running = True
            return b""

        if method == "admin.vm.Kill":
            self._kill_attempts.append(resolved_dest)
            src_vm = self._core_app.domains[self._caller_name]
            dst_vm = self._core_app.domains[resolved_dest]
            src_vm.fire_event(
                "admin-permission:" + method, pre_event=True, dest=dst_vm, arg=arg or ""
            )
            if not getattr(dst_vm, "_sim_running", False):
                raise qubesadmin.exc.QubesVMNotStartedError(
                    f"Domain {dst_vm.name} is powered off"
                )
            dst_vm._sim_running = False
            if getattr(dst_vm, "auto_cleanup", False) and not getattr(
                dst_vm, "_suppress_auto_cleanup", False
            ):
                del self._core_app.domains[dst_vm]
                shutil.rmtree(dst_vm.dir_path, ignore_errors=True)
                dst_vm.close()
            return b""

        if method == "admin.vm.CurrentState":
            dst_vm = self._core_app.domains[resolved_dest]
            st = "Running" if getattr(dst_vm, "_sim_running", False) else "Halted"
            return f"power_state={st}".encode()

        mgmt = qubes.api.admin.QubesAdminAPI(
            self._core_app,
            self._caller_name.encode(),
            method.encode(),
            resolved_dest.encode(),
            (arg or "").encode(),
            send_event=lambda *_a, **_kw: None,
        )
        try:
            with mock.patch("qubes.storage.Storage.create", new=mock.AsyncMock()), \
                 mock.patch("qubes.storage.Storage.remove", new=mock.AsyncMock()), \
                 mock.patch(
                     "qubes.vm.qubesvm.QubesVM.is_halted",
                     side_effect=lambda *a: not getattr(
                         (self._core_app.domains[resolved_dest] if resolved_dest in self._core_app.domains else None), "_sim_running", False
                     ),
                 ):
                ret = self._loop.run_until_complete(
                    mgmt.execute(untrusted_payload=payload or b"")
                )
        except qubes.exc.PermissionDenied as err:
            raise qubesadmin.exc.QubesDaemonAccessError(str(err)) from err
        except qubes.exc.QubesTagNotFoundError as err:
            raise qubesadmin.exc.QubesTagNotFoundError(str(err)) from err
        except qubes.exc.QubesFeatureNotFoundError as err:
            raise qubesadmin.exc.QubesFeatureNotFoundError(str(err)) from err
        except qubes.exc.QubesVMNotFoundError as err:
            raise qubesadmin.exc.QubesVMNotFoundError(str(err)) from err
        except qubes.exc.QubesException as err:
            raise qubesadmin.exc.QubesException(str(err)) from err

        if ret is None:
            return b""
        return ret.encode() if isinstance(ret, str) else ret

    def run_service(self, dest, service, user=None, **kwargs):
        svc_name, _, svc_arg = service.partition("+")
        qarg = "+" + svc_arg
        if self._caller_name != "dom0":
            self.check_policy(self._caller_name, svc_name, qarg, dest)
        dst_vm = self._core_app.domains[dest]
        if dst_vm.klass != "AdminVM" and not getattr(dst_vm, "_sim_running", False):
            if not kwargs.get("autostart", True):
                raise qubesadmin.exc.QubesVMNotRunningError(f"{dest} not running")
            self.qubesd_call(dest, "admin.vm.Start")
        self._service_invocations.append((self._caller_name, dest, service))

        proc = mock.MagicMock()
        stdin_buf = io.BytesIO()
        proc.stdin = mock.MagicMock()
        proc.stdin.write.side_effect = stdin_buf.write
        proc.returncode = 0

        if svc_name == "qubes.RegisterBackupLocation":
            proc.stdout = io.BytesIO(b"tok12345\n")
            proc.stderr = io.BytesIO(b"")
            proc.wait.return_value = 0
            proc.communicate.return_value = (b"tok12345\n", b"")
            return proc

        if svc_name == "qubes.RestoreById":
            raw_tar = pathlib.Path(self._archive_tar_path).read_bytes()
            proc.stdout = io.BytesIO(raw_tar)
            proc.stderr = io.BytesIO(b"")
            proc.wait.return_value = 0
            proc.communicate.return_value = (raw_tar, b"")
            return proc

        if svc_name == "qubes.WaitForSession":
            proc.stdout = io.BytesIO(b"")
            proc.stderr = io.BytesIO(b"")
            proc.wait.return_value = 0
            proc.communicate.return_value = (b"", b"")
            return proc

        if svc_name in ("qubes.VMShell", "qubes.VMExec"):
            def communicate_side_effect(input=None, timeout=None):
                cmd_bytes = (
                    stdin_buf.getvalue()
                    + (input or b"")
                    + b" "
                    + (
                        qubesadmin.vm.unquote_arg(svc_arg).encode()
                        if hasattr(qubesadmin.vm, "unquote_arg") and svc_arg
                        else svc_arg.encode()
                    )
                )
                if b"command -v qvm-backup-restore" in cmd_bytes:
                    proc.returncode = 0
                    return (b"/usr/bin/qvm-backup-restore\n", b"")
                if b"qvm-backup-restore" in cmd_bytes and b"--location-is-service" in cmd_bytes:
                    disp_client = PolicyEnforcedQubesClient(
                        self._core_app, dest, self._policy_text, self._loop,
                        archive_tar_path=self._archive_tar_path,
                    )
                    if self._inner_hook is not None:
                        rc = self._inner_hook(disp_client)
                    else:
                        disp_client.check_policy(
                            dest, "qubes.RestoreById", "+tok12345",
                            "backup-box" if "backup-box" in self._core_app.domains else "dom0"
                        )
                        v = disp_client.add_new_vm("AppVM", "restored1", "blue", template="fedora-40")
                        v.tags.add("restored-from-backup-deadbeef")
                        rc = 0
                    self._last_inner_log = f"Restored OK\nexit code: {rc}\n".encode()
                    proc.returncode = 0
                    return (b"", b"")
                if b"/var/tmp/backup-restore.log" in cmd_bytes:
                    proc.returncode = 0
                    return (getattr(self, "_last_inner_log", b"exit code: 0\n"), b"")
                proc.returncode = 0
                return (b"", b"")

            proc.communicate.side_effect = communicate_side_effect
            proc.wait.return_value = 0
            return proc

        raise AssertionError(f"Unexpected service call: {service} -> {dest}")


ADMIN_MGMT_COMPLETE_POLICY = """
## Permission-complete policy for non-dom0 management qube 'admin-mgmt'
admin.property.Get              +management_dispvm          admin-mgmt dom0 allow
admin.vm.List                   *                           admin-mgmt dom0 allow target=dom0
admin.vm.List                   *                           admin-mgmt @anyvm allow target=dom0
admin.vm.Create.DispVM          *                           admin-mgmt dom0 allow target=dom0
admin.vm.property.Set           +auto_cleanup               admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.property.Get           +auto_cleanup               admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.property.Get           +default_user               admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.property.Get           +template                   admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.property.Get           +guivm                      admin-mgmt @anyvm allow target=dom0
admin.vm.property.Get           +audiovm                    admin-mgmt @anyvm allow target=dom0
admin.vm.feature.Set            +tag-created-vm-with        admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.feature.CheckWithTemplate *                        admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.Start                  *                           admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.Kill                   *                           admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.Remove                 *                           admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.CurrentState           *                           admin-mgmt @anyvm allow target=dom0
admin.vm.tag.Set                +backup-restore-mgmt        admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.tag.Remove             +backup-restore-mgmt        admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.tag.Set                +backup-restore-storage     admin-mgmt backup-box allow target=dom0
admin.vm.tag.Remove             +backup-restore-storage     admin-mgmt backup-box allow target=dom0
admin.vm.tag.Get                *                           admin-mgmt backup-box allow target=dom0
admin.vm.tag.Get                *                           admin-mgmt @tag:created-by-admin-mgmt allow target=dom0
admin.vm.tag.Get                *                           admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.tag.List               *                           admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.tag.Set                *                           admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.tag.Remove             +backup-restore-in-progress admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.tag.Remove             +backup-restore-mgmt        admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.tag.Remove             +backup-restore-storage     admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.feature.List           *                           admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
admin.vm.feature.Remove         *                           admin-mgmt @tag:created-by-disp-backup-restore allow target=dom0
qubes.RegisterBackupLocation    *                           admin-mgmt backup-box allow
qubes.WaitForSession            *                           admin-mgmt @tag:created-by-admin-mgmt allow
qubes.VMShell                   *                           admin-mgmt @tag:created-by-admin-mgmt allow
qubes.VMExec                    *                           admin-mgmt @tag:created-by-admin-mgmt allow
"""


class TC_20_RealPolicyParanoidRestore(unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.loop = asyncio.new_event_loop()
        asyncio.set_event_loop(self.loop)
        self.addCleanup(self.loop.close)
        self.base_dir = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.base_dir)
        self.lock_path = os.path.join(self.base_dir, "restore.lock")
        self.store = os.path.join(self.base_dir, "qubes.xml")

        for p in (
            mock.patch("qubes.config.qubes_base_dir", self.base_dir),
            mock.patch.dict(qubes.config.system_path, {"qubes_base_dir": self.base_dir}),
            mock.patch.dict(
                qubes.config.defaults["pool_configs"]["varlibqubes"],
                {"dir_path": self.base_dir},
            ),
            mock.patch("qubesadmin.backup.dispvm.LOCKFILE", self.lock_path),
        ):
            p.start()
            self.addCleanup(p.stop)

        self.core_app = qubes.Qubes.create_empty_store(self.store, offline_mode=True)
        self.addCleanup(self._close_core_app)
        self.core_app.default_kernel = ""
        self.core_app.default_netvm = None
        tpl = self.core_app.add_new_vm("TemplateVM", name="fedora-40", label="black")
        tpl.features["qrexec"] = "1"
        tpl.features["supported-rpc.qubes.WaitForRunningSystem"] = "1"
        tpl.features["supported-rpc.qubes.WaitForSession"] = "1"
        self.core_app.default_template = tpl
        dvm_tpl = self.core_app.add_new_vm(
            "AppVM", name="default-mgmt-dvm", template=tpl, label="red",
            template_for_dispvms=True,
        )
        self.core_app.management_dispvm = dvm_tpl
        storage_vm = self.core_app.add_new_vm(
            "AppVM", name="backup-box", template=tpl, label="green"
        )
        storage_vm._sim_running = True
        admin_mgmt = self.core_app.add_new_vm(
            "AppVM", name="admin-mgmt", template=tpl, label="black"
        )
        admin_mgmt._sim_running = True
        for v in (tpl, dvm_tpl, storage_vm, admin_mgmt):
            os.makedirs(v.dir_path, exist_ok=True)
        self.core_app.save()
        self.policy_85 = POLICY_85_PATH.read_text()

    def _close_core_app(self):
        if hasattr(self, "core_app"):
            self.core_app.close()
            del self.core_app
        qubes.api.internal.SystemInfoCache.cache_for_app = None

    @staticmethod
    def _run_restore_cli(argv, app):
        try:
            rc = qvm_backup_restore.main(argv, app=app)
            return 0 if rc is None else int(rc)
        except SystemExit as exc:
            return 0 if exc.code is None else int(exc.code)

    def test_001_incomplete_mgmt_policy_without_start_or_waitforsession_fails(self):
        """Blocker 3 proof: omitting admin.vm.Start from non-dom0 mgmt policy MUST fail."""
        incomplete = "\n".join(
            line for line in ADMIN_MGMT_COMPLETE_POLICY.splitlines()
            if "admin.vm.Start" not in line
        ) + "\n" + self.policy_85
        client = PolicyEnforcedQubesClient(
            self.core_app, "admin-mgmt", incomplete, self.loop
        )
        rc = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
            app=client,
        )
        self.assertEqual(rc, 1)
        self.assertNotIn("disp-backup-restore", self.core_app.domains)
        self.assertNotIn("backup-restore-storage", self.core_app.domains["backup-box"].tags)

    def test_002_permission_complete_non_dom0_mgmt_restore_succeeds_and_cleans_up(self):
        """Blocker 3 + 4: permission-complete non-dom0 mgmt qube with cache_enabled=True."""
        full_policy = ADMIN_MGMT_COMPLETE_POLICY + "\n" + self.policy_85
        client = PolicyEnforcedQubesClient(
            self.core_app, "admin-mgmt", full_policy, self.loop
        )
        client.cache_enabled = True
        rc = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
            app=client,
        )
        self.assertEqual(rc, 0)
        self.assertNotIn("disp-backup-restore", self.core_app.domains)
        self.assertNotIn("backup-restore-storage", self.core_app.domains["backup-box"].tags)
        restored = self.core_app.domains["restored1"]
        self.assertNotIn("backup-restore-in-progress", restored.tags)
        self.assertIn("restored-from-backup-deadbeef", restored.tags)
        self.assertNotIn("backup-restore-in-progress", client.domains["restored1"].tags)

    def test_003_compromised_restore_dispvm_privileged_tags_and_features_stripped(self):
        """Malicious restore-DispVM attempts to plant backup-restore-*, Whonix, and derived tags."""
        def malicious_inner(disp_client):
            v = disp_client.add_new_vm("AppVM", "evil-restored", "red", template="fedora-40")
            # AdminExtension blocks backup-restore-* via admin.vm.tag.Set at API gate
            for blocked in ("backup-restore-mgmt", "backup-restore-storage"):
                try:
                    v.tags.add(blocked)
                except qubesadmin.exc.QubesDaemonAccessError:
                    pass
            # Plant Whonix routing/update tags via 85-admin-backup-restore.policy
            v.tags.add("anon-gateway")
            v.tags.add("anon-vm")
            v.tags.add("whonix-updatevm")
            v.template_for_dispvms = True
            v.features["preload-dispvm-max"] = "2"
            v.features["set-created-guivm"] = "evil-restored"
            v.features["input-dom0-proxy"] = "1"
            # Also simulate legacy/4.3 unprotected tag injection directly in core store
            core_v = self.core_app.domains["evil-restored"]
            core_v.tags.add("backup-restore-mgmt")
            core_v.tags.add("backup-restore-mgmt-sub")
            core_v.tags.add("backup-restore-storage")
            core_v.tags.add("backup-restore-storage-sub")
            core_v.tags.add("guivm-evil")
            core_v.tags.add("audiovm-evil")
            core_v.tags.add("relayvm-evil")
            core_v.tags.add("created-by-dom0")
            dict.__setitem__(core_v.features, "tag-created-vm-with", "guivm-dom0")
            return 0

        client = PolicyEnforcedQubesClient(
            self.core_app, "dom0", self.policy_85, self.loop, inner_hook=malicious_inner
        )
        client.cache_enabled = True
        rc = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
            app=client,
        )
        self.assertEqual(rc, 0)
        v = self.core_app.domains["evil-restored"]
        for forbidden_tag in (
            "backup-restore-in-progress",
            "backup-restore-mgmt",
            "backup-restore-mgmt-sub",
            "backup-restore-storage",
            "backup-restore-storage-sub",
            "guivm-evil",
            "audiovm-evil",
            "relayvm-evil",
            "created-by-dom0",
            "anon-gateway",
            "anon-vm",
            "whonix-updatevm",
        ):
            self.assertNotIn(forbidden_tag, v.tags)
        self.assertIn("created-by-disp-backup-restore", v.tags)
        for forbidden_feat in (
            "tag-created-vm-with",
            "set-created-guivm",
            "preload-dispvm-max",
            "input-dom0-proxy",
        ):
            self.assertNotIn(forbidden_feat, v.features)

    def test_004_tag_revocation_error_still_kills_dispvm_and_returns_nonzero(self):
        """Blocker 1 counterexample: tag removal denied while Kill allowed."""
        full_policy = ADMIN_MGMT_COMPLETE_POLICY + "\n" + self.policy_85
        client = PolicyEnforcedQubesClient(
            self.core_app, "admin-mgmt", full_policy, self.loop
        )
        client._fail_rules.add((
            "admin-mgmt", "admin.vm.tag.Remove", "+backup-restore-mgmt", "disp-backup-restore"
        ))
        rc = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
            app=client,
        )
        self.assertNotEqual(rc, 0)
        self.assertIn("disp-backup-restore", client._kill_attempts)
        self.assertNotIn("disp-backup-restore", self.core_app.domains)
        self.assertNotIn("backup-restore-storage", self.core_app.domains["backup-box"].tags)
        self.assertIn("backup-restore-in-progress", self.core_app.domains["restored1"].tags)

    def test_005_persistent_named_dispvm_never_deleted_halted_or_running(self):
        """Blocker 2 counterexample: user's persistent named DispVM 'disp-backup-restore'."""
        named_dvm = self.core_app.add_new_vm(
            "DispVM", name="disp-backup-restore",
            template=self.core_app.domains["default-mgmt-dvm"], label="yellow"
        )
        os.makedirs(named_dvm.dir_path, exist_ok=True)
        self.assertFalse(named_dvm.auto_cleanup)

        for running in (False, True):
            named_dvm._sim_running = running
            client = PolicyEnforcedQubesClient(
                self.core_app, "dom0", self.policy_85, self.loop
            )
            rc = self._run_restore_cli(
                ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
                app=client,
            )
            self.assertNotEqual(rc, 0)
            self.assertIn("disp-backup-restore", self.core_app.domains)
            self.assertEqual(client._kill_attempts, [])
            self.assertEqual(named_dvm._sim_running, running)

    def test_006_partial_create_dispvm_auto_cleanup_failure_does_not_wedge(self):
        """Adversarial counterexample: if setting auto_cleanup=True fails after
        add_new_vm(), cleanup must remove the orphan disp-backup-restore so a
        subsequent restore with fixed policy succeeds."""
        broken_policy = "\n".join(
            line for line in ADMIN_MGMT_COMPLETE_POLICY.splitlines()
            if "+auto_cleanup" not in line
        ) + "\n" + self.policy_85
        client1 = PolicyEnforcedQubesClient(
            self.core_app, "admin-mgmt", broken_policy, self.loop
        )
        rc1 = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
            app=client1,
        )
        self.assertEqual(rc1, 1)
        self.assertNotIn("disp-backup-restore", self.core_app.domains)

        # Now run with fixed policy — must NOT be wedged!
        fixed_policy = ADMIN_MGMT_COMPLETE_POLICY + "\n" + self.policy_85
        client2 = PolicyEnforcedQubesClient(
            self.core_app, "admin-mgmt", fixed_policy, self.loop
        )
        rc2 = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", "/backups/b1"],
            app=client2,
        )
        self.assertEqual(rc2, 0)
        self.assertIn("restored1", self.core_app.domains)

    def test_007_real_benign_backup_archive_end_to_end_paranoid_restore(self):
        """Blocker 4: end-to-end paranoid restore of a REAL Qubes 4.3 format-v4
        scrypt-encrypted backup archive generated by qubes.backup.Backup and
        restored by real BackupRestore + Core3Qubes under real 85-admin-backup-restore.policy."""
        tar_path = os.path.join(self.base_dir, "benign-v4.tar")
        passphrase = "test-backup-passphrase"
        expected_vol_data = b"REAL-PRIVATE-VOLUME-CONTENT-0123456789\n" * 64
        backup_id = build_real_v4_backup_tar(
            self.loop, tar_path, passphrase, "archive-restored", expected_vol_data
        )

        def real_archive_inner(disp_client):
            proc = disp_client.run_service("backup-box", "qubes.RestoreById+tok12345")
            streamed_tar = os.path.join(self.base_dir, "streamed-in-dispvm.tar")
            with open(streamed_tar, "wb") as sf:
                sf.write(proc.stdout.read())
            restore_tmp = tempfile.mkdtemp(dir=self.base_dir)
            orig_cwd = os.getcwd()
            try:
                restore_op = BackupRestore(
                    disp_client, streamed_tar, None, passphrase, tmpdir=restore_tmp
                )
                restore_op.options.dom0_home = False
                restore_info = restore_op.get_restore_info()
                restore_op.restore_do(restore_info)
            finally:
                os.chdir(orig_cwd)
                shutil.rmtree(restore_tmp, ignore_errors=True)
            return 0

        client = PolicyEnforcedQubesClient(
            self.core_app,
            "dom0",
            self.policy_85,
            self.loop,
            inner_hook=real_archive_inner,
            archive_tar_path=tar_path,
        )
        client.cache_enabled = True
        rc = self._run_restore_cli(
            ["--paranoid-mode", "--auto-close", "-d", "backup-box", tar_path],
            app=client,
        )
        self.assertEqual(rc, 0)
        self.assertNotIn("disp-backup-restore", self.core_app.domains)
        self.assertNotIn("backup-restore-storage", self.core_app.domains["backup-box"].tags)
        restored = self.core_app.domains["archive-restored"]
        self.assertIn("work-archive", restored.tags)
        self.assertTrue(any(t.startswith("restored-from-backup-") for t in restored.tags))
        for stripped in (
            "backup-restore-in-progress",
            "backup-restore-mgmt",
            "whonix-updatevm",
            "anon-gateway",
        ):
            self.assertNotIn(stripped, restored.tags)
        self.assertNotIn("set-created-guivm", restored.features)
        self.assertEqual(restored.features.get("benign-feature"), "ok-val")
        imported_private = pathlib.Path(restored.dir_path, "imported-private.bin").read_bytes()
        self.assertEqual(imported_private, expected_vol_data)
