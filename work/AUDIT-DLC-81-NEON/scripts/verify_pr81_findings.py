#!/usr/bin/env python3
import asyncio
import io
import os
import stat
import subprocess
import tarfile
import tempfile
import threading
import types
import unittest
import unittest.mock

import qubesadmin.exc
import qubesadmin.vm
import qubesappmenus
import qubesappmenus.receive
import qubesappmenusext
from qrexec.policy import parser as policy_parser


class DummyVM:
    def __init__(self, name, klass='AppVM', app=None, template=None,
                 guivm=None, dir_path=None, running=True, appvms=()):
        self.name = name
        self.klass = klass
        self.app = app
        if template is not None:
            self.template = template
        if klass != 'AdminVM':
            self.guivm = guivm
        self.dir_path = dir_path
        self._running = running
        self.appvms = list(appvms)
        self.features = {}
        self.label = types.SimpleNamespace(name='red', color='0xcc0000')
        self.icon = 'appvm-red'
        self.provides_network = False
        self.template_for_dispvms = False
        self.auto_cleanup = False
        self.log = unittest.mock.MagicMock()

    def is_running(self):
        return self._running

    def __str__(self):
        return self.name


class DummyDomains(dict):
    def __iter__(self):
        return iter(self.values())


class PR81AuditVerificationTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.basedir = os.path.join(self.tmp.name, 'appmenus')
        self.store = os.path.join(self.tmp.name, 'var-lib-qubes')
        os.makedirs(self.basedir)
        os.makedirs(self.store)
        self.p1 = unittest.mock.patch('qubesappmenus.basedir', self.basedir)
        self.p2 = unittest.mock.patch('qubesappmenus.qubes_base_dir', self.store)
        self.p1.start()
        self.p2.start()

    def tearDown(self):
        self.p2.stop()
        self.p1.stop()
        self.tmp.cleanup()

    def _make_store(self, vm, templates=None, icons=None):
        store = qubesappmenus.Appmenus.store_dir(vm)
        os.makedirs(os.path.join(store, 'apps.templates'), exist_ok=True)
        os.makedirs(os.path.join(store, 'apps.tempicons'), exist_ok=True)
        for name, data in (templates or {}).items():
            with open(os.path.join(store, 'apps.templates', name), 'wb') as f:
                f.write(data)
        for name, data in (icons or {}).items():
            with open(os.path.join(store, 'apps.tempicons', name), 'wb') as f:
                f.write(data)
        return store

    def test_F1a_policy_allows_anyvm_to_dom0(self):
        policy_path = os.path.join(
            os.path.dirname(qubesappmenus.__file__),
            '90-default-appmenus.policy',
        )
        with open(policy_path, encoding='utf-8') as f:
            policy_text = f.read()
        policy = policy_parser.StringPolicy(policy=policy_text)
        sys_info = {
            'domains': {
                'dom0': {'tags': [], 'type': 'AdminVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': None},
                'untrusted': {'tags': ['guivm-dom0'], 'type': 'AppVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': 'dom0'},
                'disp1234': {'tags': ['guivm-dom0'], 'type': 'DispVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': 'dom0'},
                'vault': {'tags': ['guivm-dom0'], 'type': 'AppVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': 'dom0'},
            }
        }
        for src in ('untrusted', 'disp1234'):
            for arg in ('+vault', '+fedora-42', '+nonexistent', '+--all', '+'):
                req = policy_parser.Request(
                    'qubes.GetAppMenuTemplates', arg, src, 'dom0',
                    system_info=sys_info,
                )
                res = policy.evaluate(req)
                self.assertIsInstance(res, policy_parser.AllowResolution,
                                      f'Expected AllowResolution for {src} -> dom0 ({arg})')

    def test_F1b_non_guivm_appvm_and_dispvm_can_fetch_templates(self):
        app = types.SimpleNamespace(local_name='dom0', domains=DummyDomains())
        dom0 = DummyVM('dom0', klass='AdminVM', app=app)
        base_tpl = DummyVM('fedora-42-work', klass='TemplateVM', app=app, guivm=dom0)
        dvm_tpl = DummyVM('secret-dvm', klass='AppVM', app=app, template=base_tpl, guivm=dom0)
        disp = DummyVM('disp1234', klass='DispVM', app=app, template=dvm_tpl, guivm=dom0)
        appvm = DummyVM('untrusted', klass='AppVM', app=app, template=base_tpl, guivm=dom0)
        vault = DummyVM('vault', klass='AppVM', app=app, template=base_tpl, guivm=dom0)
        for v in (dom0, base_tpl, dvm_tpl, disp, appvm, vault):
            app.domains[v.name] = v

        self.assertTrue(qubesappmenus.templates_allowed(base_tpl, 'untrusted'))
        self.assertTrue(qubesappmenus.templates_allowed(appvm, 'untrusted'))
        self.assertTrue(qubesappmenus.templates_allowed(dvm_tpl, 'disp1234'))
        self.assertTrue(qubesappmenus.templates_allowed(base_tpl, 'disp1234'))
        self.assertTrue(qubesappmenus.templates_allowed(disp, 'disp1234'))
        self.assertFalse(qubesappmenus.templates_allowed(vault, 'untrusted'))
        self.assertFalse(qubesappmenus.templates_allowed(vault, 'disp1234'))

        self._make_store(base_tpl, templates={'secret-app.desktop': b'[Desktop Entry]\nName=%VMNAME%: SecretApp\n'})
        buf = io.BytesIO()
        stdout = io.TextIOWrapper(buf)
        with unittest.mock.patch('sys.stdout', stdout), \
                unittest.mock.patch.dict(os.environ, {'QREXEC_REMOTE_DOMAIN': 'disp1234'}):
            qubesappmenus.main(['--force-root', '--export-templates', 'fedora-42-work'], app=app)
            stdout.flush()
        with tarfile.open(fileobj=io.BytesIO(buf.getvalue()), mode='r|') as tar:
            names = [m.name for m in tar]
        self.assertEqual(names, ['apps.templates/secret-app.desktop'])

    def test_F1c_existence_oracle_query_asymmetry(self):
        guivm_reads = []

        class TrackedVM(DummyVM):
            @property
            def guivm(self):
                guivm_reads.append(self.name)
                return self._guivm

            @guivm.setter
            def guivm(self, v):
                self._guivm = v

        app = types.SimpleNamespace(local_name='dom0', domains=DummyDomains())
        dom0 = DummyVM('dom0', klass='AdminVM', app=app)
        app.domains['dom0'] = dom0
        for i in range(25):
            vm = TrackedVM(f'vm-{i:02d}', app=app, guivm=dom0)
            app.domains[vm.name] = vm
        vault = TrackedVM('vault', app=app, guivm=dom0)
        attacker = TrackedVM('untrusted', app=app, guivm=dom0)
        app.domains['vault'] = vault
        app.domains['untrusted'] = attacker

        guivm_reads.clear()
        with unittest.mock.patch.dict(os.environ, {'QREXEC_REMOTE_DOMAIN': 'untrusted'}), \
                unittest.mock.patch('sys.stderr', io.StringIO()):
            with self.assertRaises(SystemExit) as cm1:
                qubesappmenus.main(['--force-root', '--export-templates', 'no-such-qube'], app=app)
        reads_nonexistent = len(guivm_reads)

        guivm_reads.clear()
        with unittest.mock.patch.dict(os.environ, {'QREXEC_REMOTE_DOMAIN': 'untrusted'}), \
                unittest.mock.patch('sys.stderr', io.StringIO()):
            with self.assertRaises(SystemExit) as cm2:
                qubesappmenus.main(['--force-root', '--export-templates', 'vault'], app=app)
        reads_existing = len(guivm_reads)

        self.assertEqual(cm1.exception.code, 2)
        self.assertEqual(cm2.exception.code, 2)
        self.assertEqual(reads_nonexistent, 0)
        self.assertEqual(reads_existing, 27)

    def test_F2a_compromised_guivm_triggers_dom0_and_other_guivm_updates(self):
        app = types.SimpleNamespace(
            vmm=types.SimpleNamespace(offline_mode=False),
            domains=DummyDomains(),
        )
        dom0 = DummyVM('dom0', klass='AdminVM', app=app, running=True)
        sys_gui_a = DummyVM('sys-gui-a', klass='AppVM', app=app, guivm=dom0, running=True)
        sys_gui_b = DummyVM('sys-gui-b', klass='AppVM', app=app, guivm=dom0, running=False)
        vault_dom0 = DummyVM('vault', klass='AppVM', app=app, guivm=dom0, running=False)
        vm_in_b = DummyVM('secret-b', klass='AppVM', app=app, guivm=sys_gui_b, running=False)
        for v in (dom0, sys_gui_a, sys_gui_b, vault_dom0, vm_in_b):
            app.domains[v.name] = v

        rpc_calls = []

        async def fake_run_service(service):
            rpc_calls.append(('dom0', service))

        dom0.run_service_for_stdio = fake_run_service
        ext = qubesappmenusext.AppmenusExtension()

        async def run():
            sys_gui_a.features['menu-update-pending-for'] = 'vault secret-b vault'
            ext.on_feature_set_menu_update_pending(
                sys_gui_a, 'domain-feature-set:menu-update-pending-for',
                'menu-update-pending-for', sys_gui_a.features['menu-update-pending-for'],
            )
            await ext.collect_pending_tasks(sys_gui_a)

        asyncio.run(run())

        self.assertEqual(rpc_calls, [
            ('dom0', 'qubes.UpdateAppMenusFor+vault'),
            ('dom0', 'qubes.UpdateAppMenusFor+vault'),
        ])
        self.assertEqual(sys_gui_b.features.get('menu-update-pending-for'), 'secret-b')

    def test_F2b_menu_update_pending_for_dom0_crashes_on_domain_start(self):
        app = types.SimpleNamespace(
            vmm=types.SimpleNamespace(offline_mode=False),
            domains=DummyDomains(),
        )
        dom0 = DummyVM('dom0', klass='AdminVM', app=app, running=True)
        work = DummyVM('work', klass='AppVM', app=app, guivm=dom0, running=True)
        app.domains['dom0'] = dom0
        app.domains['work'] = work
        work.features['menu-update-pending-for'] = 'dom0'

        ext = qubesappmenusext.AppmenusExtension()
        with self.assertRaises(AttributeError) as cm:
            asyncio.run(ext.on_domain_start(work, 'domain-start'))
        self.assertIn('guivm', str(cm.exception))

    def test_F2c_prohibited_features_missing_menu_pending(self):
        import qubes.ext.admin as ext_admin
        self.assertNotIn('menu-update-pending-for', ext_admin.PROHIBITED_FEATURES)
        self.assertNotIn('menu-remove-pending-for', ext_admin.PROHIBITED_FEATURES)

    def test_F3_guivm_standalone_sync_and_init_wiped_by_empty_dom0_store(self):
        empty_tar_buf = io.BytesIO()
        with tarfile.open(fileobj=empty_tar_buf, mode='w'):
            pass
        empty_tar = empty_tar_buf.getvalue()

        def make_guivm_app():
            app = types.SimpleNamespace(local_name='sys-gui', domains=DummyDomains())
            app.run_service = lambda dest, service, **kw: types.SimpleNamespace(
                communicate=lambda: (empty_tar, b''),
                returncode=0,
            )
            return app

        app1 = make_guivm_app()
        sa1 = DummyVM('my-standalone', klass='StandaloneVM', app=app1)
        am1 = qubesappmenus.Appmenus()
        am1.appmenus_init(sa1)
        tpl_dir = os.path.join(self.basedir, 'my-standalone', 'apps.templates')
        icon_dir = os.path.join(self.basedir, 'my-standalone', 'apps.tempicons')
        with open(os.path.join(tpl_dir, 'myapp.desktop'), 'wb') as f:
            f.write(b'[Desktop Entry]\nName=%VMNAME%: MyApp\n')
        with open(os.path.join(icon_dir, 'myapp.png'), 'wb') as f:
            f.write(b'PNGDATA')
        self.assertEqual(sorted(os.listdir(tpl_dir)), ['myapp.desktop', 'qubes-start.desktop'])
        self.assertEqual(os.listdir(icon_dir), ['myapp.png'])

        app2 = make_guivm_app()
        sa2 = DummyVM('my-standalone', klass='StandaloneVM', app=app2)
        am2 = qubesappmenus.Appmenus()
        dirs = am2.templates_dirs(sa2)

        self.assertEqual(os.listdir(dirs[0]), [])
        self.assertEqual(os.listdir(icon_dir), [])

    def test_F4_named_dispvm_in_guivm_misses_base_template(self):
        class MockGuiVMApp:
            local_name = 'sys-gui'
            cache_enabled = False
            blind_mode = True

            def __init__(self):
                self.domains = DummyDomains()
                self.fetched = []

            def get_blind(self, name):
                if name not in self.domains:
                    self.domains[name] = qubesadmin.vm.QubesVM(self, name)
                return self.domains[name]

            def qubesd_call(self, dest, method, arg=None, payload=None, payload_stream=None):
                if dest == 'disp1' and method == 'admin.vm.property.Get' and arg == 'template':
                    return b'default=False type=vm dvm-tpl'
                raise qubesadmin.exc.QubesDaemonAccessError('Refused by policy')

            def run_service(self, dest, service, **kw):
                vm_name = service.split('+', 1)[1]
                self.fetched.append(vm_name)
                buf = io.BytesIO()
                with tarfile.open(fileobj=buf, mode='w') as tar:
                    if vm_name == 'base-tpl':
                        data = b'[Desktop Entry]\nName=%VMNAME%: Firefox\n'
                        info = tarfile.TarInfo('apps.templates/firefox.desktop')
                        info.size = len(data)
                        tar.addfile(info, io.BytesIO(data))
                return types.SimpleNamespace(
                    communicate=lambda: (buf.getvalue(), b''),
                    returncode=0,
                )

        app = MockGuiVMApp()
        app.domains.get_blind = app.get_blind
        disp1 = app.get_blind('disp1')

        am = qubesappmenus.Appmenus()
        dirs = am.templates_dirs(disp1)

        self.assertEqual(app.fetched, ['disp1', 'dvm-tpl'])
        self.assertEqual(len(dirs), 2)
        self.assertEqual(list(am.get_available_filenames(disp1)), [])

    def test_F5_fetch_templates_non_atomic_swap_race(self):
        tar_buf = io.BytesIO()
        with tarfile.open(fileobj=tar_buf, mode='w') as tar:
            data = b'[Desktop Entry]\nName=%VMNAME%: App\n'
            info = tarfile.TarInfo('apps.templates/app.desktop')
            info.size = len(data)
            tar.addfile(info, io.BytesIO(data))
        archive = tar_buf.getvalue()

        def make_app():
            a = types.SimpleNamespace(local_name='sys-gui', domains=DummyDomains())
            a.run_service = lambda dest, svc, **kw: types.SimpleNamespace(
                communicate=lambda: (archive, b''),
                returncode=0,
            )
            return a

        tpl_path = os.path.join(self.basedir, 'fedora-42', 'apps.templates')
        qubesappmenus.Appmenus().fetch_templates(DummyVM('fedora-42', klass='TemplateVM', app=make_app()))
        self.assertTrue(os.path.isdir(tpl_path))

        real_rename = os.rename
        entered_gap = threading.Event()
        release_gap = threading.Event()
        errors = []
        observed_missing_during_gap = []

        def hooked_rename(src, dst):
            res = real_rename(src, dst)
            if dst.endswith('apps.templates.old') and not entered_gap.is_set():
                entered_gap.set()
                release_gap.wait(timeout=5)
            return res

        def writer1():
            am = qubesappmenus.Appmenus()
            vm = DummyVM('fedora-42', klass='TemplateVM', app=make_app())
            vm.log.debug.side_effect = lambda fmt, *a: errors.append(fmt % a)
            am.fetch_templates(vm)

        with unittest.mock.patch('os.rename', side_effect=hooked_rename):
            t1 = threading.Thread(target=writer1)
            t1.start()
            self.assertTrue(entered_gap.wait(timeout=5))
            observed_missing_during_gap.append(os.path.isdir(tpl_path))
            am2 = qubesappmenus.Appmenus()
            vm2 = DummyVM('fedora-42', klass='TemplateVM', app=make_app())
            am2.fetch_templates(vm2)
            release_gap.set()
            t1.join(timeout=5)

        self.assertEqual(observed_missing_during_gap, [False],
                         'apps.templates disappeared during non-atomic rename swap')
        self.assertTrue(any('Directory not empty' in e or 'File exists' in e for e in errors),
                        f'Expected ENOTEMPTY/EEXIST from concurrent swap, got: {errors}')

    def test_F6a_create_on_disk_migrates_stale_old_dir(self):
        home = os.path.join(self.tmp.name, 'home-user')
        stale_dir = os.path.join(home, '.local', 'share', 'qubes-appmenus',
                                 'reused-name', 'apps.templates')
        os.makedirs(stale_dir)
        with open(os.path.join(stale_dir, 'stale.desktop'), 'wb') as f:
            f.write(b'[Desktop Entry]\nName=%VMNAME%: StaleOldApp\n')

        new_dir_path = os.path.join(self.store, 'appvms', 'reused-name')
        os.makedirs(new_dir_path)
        new_vm = DummyVM('reused-name', klass='AppVM', dir_path=new_dir_path)

        ext = qubesappmenusext.AppmenusExtension()
        group = types.SimpleNamespace(gr_mem=['user'], gr_gid=os.getgid())
        user = types.SimpleNamespace(pw_name='user', pw_dir=home, pw_uid=os.getuid())
        with unittest.mock.patch('grp.getgrnam', return_value=group), \
                unittest.mock.patch('pwd.getpwnam', return_value=user), \
                unittest.mock.patch.object(ext, 'update_appmenus',
                                           unittest.mock.AsyncMock()):
            asyncio.run(ext.create_on_disk(new_vm, 'domain-create-on-disk'))

        migrated = os.path.join(new_dir_path, 'apps.templates', 'stale.desktop')
        self.assertTrue(os.path.exists(migrated))

    def test_F6b_prepare_store_follows_symlink_on_dir_and_old_dir(self):
        home = os.path.join(self.tmp.name, 'home-user2')
        secret_dir = os.path.join(self.tmp.name, 'target-dir')
        os.makedirs(secret_dir)
        os.chmod(secret_dir, 0o700)
        with open(os.path.join(secret_dir, 'secret.txt'), 'wb') as f:
            f.write(b'SECRET_CONTENT')

        vm_dir = os.path.join(self.store, 'appvms', 'sym-vm')
        os.makedirs(vm_dir)
        os.symlink(secret_dir, os.path.join(vm_dir, 'apps.templates'))

        old_parent = os.path.join(home, '.local', 'share', 'qubes-appmenus', 'sym-vm')
        os.makedirs(old_parent)
        os.symlink(secret_dir, os.path.join(old_parent, 'apps.tempicons'))

        vm = DummyVM('sym-vm', klass='AppVM', dir_path=vm_dir)
        ext = qubesappmenusext.AppmenusExtension()
        group = types.SimpleNamespace(gr_mem=['user'], gr_gid=os.getgid())
        user = types.SimpleNamespace(pw_name='user', pw_dir=home, pw_uid=os.getuid())
        with unittest.mock.patch('grp.getgrnam', return_value=group), \
                unittest.mock.patch('pwd.getpwnam', return_value=user):
            ext.prepare_store(vm)

        self.assertEqual(stat.S_IMODE(os.stat(secret_dir).st_mode), 0o2775)
        copied = os.path.join(vm_dir, 'apps.tempicons', 'secret.txt')
        self.assertTrue(os.path.exists(copied))
        with open(copied, 'rb') as f:
            self.assertEqual(f.read(), b'SECRET_CONTENT')

    def test_CLEAN_extract_templates_rejects_all_malicious_tar_members(self):
        cases = []
        ti = tarfile.TarInfo('apps.templates/hard.desktop')
        ti.type = tarfile.LNKTYPE
        ti.linkname = '/etc/passwd'
        cases.append(('hardlink', ti, None))

        ti = tarfile.TarInfo('apps.templates/fifo.desktop')
        ti.type = tarfile.FIFOTYPE
        cases.append(('fifo', ti, None))

        ti = tarfile.TarInfo('apps.templates/nl.desktop\n')
        ti.size = 0
        cases.append(('trailing_newline', ti, b''))

        ti = tarfile.TarInfo('apps.templates//dbl.desktop')
        ti.size = 0
        cases.append(('double_slash', ti, b''))

        for bad in ('apps.templates/.', 'apps.templates/..', './apps.templates/a.desktop'):
            ti = tarfile.TarInfo(bad)
            ti.size = 0
            cases.append((bad, ti, b''))

        for label, ti, payload in cases:
            with self.subTest(case=label):
                buf = io.BytesIO()
                with tarfile.open(fileobj=buf, mode='w') as tar:
                    if payload is not None:
                        tar.addfile(ti, io.BytesIO(payload))
                    else:
                        tar.addfile(ti)
                with tempfile.TemporaryDirectory() as dest:
                    with self.assertRaises(qubesadmin.exc.QubesException):
                        qubesappmenus.extract_templates(io.BytesIO(buf.getvalue()), dest)

        gz_buf = io.BytesIO()
        with tarfile.open(fileobj=gz_buf, mode='w:gz') as tar:
            ti = tarfile.TarInfo('apps.templates/ok.desktop')
            ti.size = 2
            tar.addfile(ti, io.BytesIO(b'hi'))
        with tempfile.TemporaryDirectory() as dest:
            with self.assertRaises(tarfile.ReadError):
                qubesappmenus.extract_templates(io.BytesIO(gz_buf.getvalue()), dest)

    def test_CLEAN_tar_framing_isolates_special_content(self):
        app = types.SimpleNamespace(local_name='dom0', domains=DummyDomains())
        tpl = DummyVM('tpl', klass='TemplateVM', app=app)
        weird = b'[Desktop Entry]\nName=%VMNAME%: A\n\x00apps.templates/evil.desktop\n'
        store = self._make_store(tpl, templates={'a.desktop': weird})
        raw = qubesappmenus.templates_archive(store)
        with tempfile.TemporaryDirectory() as dest:
            qubesappmenus.extract_templates(io.BytesIO(raw), dest)
            self.assertEqual(os.listdir(os.path.join(dest, 'apps.templates')), ['a.desktop'])
            with open(os.path.join(dest, 'apps.templates', 'a.desktop'), 'rb') as f:
                self.assertEqual(f.read(), weird)

    def test_CLEAN_get_appmenu_templates_script_arg_injection(self):
        script = os.path.join(
            os.path.dirname(qubesappmenus.__file__),
            'qubes.GetAppMenuTemplates',
        )
        r_sh = subprocess.run(['sh', '-n', script], capture_output=True, text=True)
        self.assertEqual(r_sh.returncode, 0, r_sh.stderr)
        r_empty = subprocess.run(['sh', script], capture_output=True, text=True)
        self.assertEqual(r_empty.returncode, 2)
        self.assertIn('Missing argument', r_empty.stderr)
        app = types.SimpleNamespace(local_name='dom0', domains=DummyDomains())
        with unittest.mock.patch('sys.stderr', io.StringIO()):
            with self.assertRaises(SystemExit) as cm:
                qubesappmenus.main(['--force-root', '--export-templates', '--', '--all'], app=app)
        self.assertEqual(cm.exception.code, 2)


if __name__ == '__main__':
    unittest.main(verbosity=2)
