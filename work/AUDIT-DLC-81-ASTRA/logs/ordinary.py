"""Private offline checks. Run from the desktop checkout with unittest."""
import io
import os
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

import qubesappmenus as menus
from qubesappmenus import receive
from qubesappmenus.tests import TestApp, TestVM, qubesappmenusext


class OrdinaryMenus(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.store = self.root / 'qubes'
        self.cache = self.root / '.local/share/qubes-appmenus'
        self.enterContext(patch.object(menus, 'basedir', str(self.cache)))
        if hasattr(menus, 'qubes_base_dir'):
            self.enterContext(patch.object(menus, 'qubes_base_dir', str(self.store)))
        app = TestApp()
        app.local_name = 'gui'
        self.vm = TestVM('work', 'StandaloneVM', app=app, provides_network=False,
                         label=app.labels[1])
        self.source = self.store / 'appvms/work'
        self.source.mkdir(parents=True)
        self.local = self.cache / 'work'

        def fetch(dest, service, **kwargs):
            self.assertEqual((dest, service), ('dom0', 'qubes.GetAppMenuTemplates+work'))
            data = menus.templates_archive(self.source)
            return SimpleNamespace(communicate=lambda: (data, b''), returncode=0)

        app.run_service = fetch

    def test_start_survives_a_second_refresh(self):
        for directory in ('apps.templates', 'apps.tempicons'):
            (self.source / directory).mkdir()
        with patch('subprocess.call'), patch('subprocess.check_call'):
            for refresh in (1, 2):
                current = menus.Appmenus()
                current.appmenus_update(self.vm, force=True)
                entries = sorted(p.name for p in (self.local / 'apps').glob('*.desktop'))
                print('refresh', refresh, entries, flush=True)
                self.assertIn(current.desktop_name(self.vm, 'qubes-start.desktop'), entries)

    def test_existing_cache_survives_failed_install(self):
        old = self.local / 'apps.templates/editor.desktop'
        old.parent.mkdir(parents=True)
        old.write_text('previous')
        new = self.source / 'apps.templates/editor.desktop'
        new.parent.mkdir()
        new.write_text('current')
        rename = os.rename

        def failing_install(src, dst):
            if Path(dst) == old.parent:
                raise OSError('simulated interrupted rename')
            return rename(src, dst)

        with patch('os.rename', failing_install):
            menus.Appmenus().source_dir(self.vm)
        print('previous template still present:', old.exists(), flush=True)
        self.assertTrue(old.exists())

    def test_migration_recovers_after_one_copy_error(self):
        vm = self.vm
        vm.app.local_name = 'dom0'
        vm.dir_path = str(self.source)
        old = self.local / 'apps.templates/editor.desktop'
        old.parent.mkdir(parents=True)
        old.write_text('previous')
        ext = qubesappmenusext.AppmenusExtension()
        user = SimpleNamespace(pw_dir=str(self.root), pw_uid=os.getuid())
        group = SimpleNamespace(gr_gid=os.getgid())
        with patch.object(ext, 'default_user', return_value=(user, group)):
            with patch('shutil.copyfile', side_effect=OSError('transient copy error')):
                ext.on_domain_load(vm, 'domain-load')
            ext.on_domain_load(vm, 'domain-load')
        paths = list(menus.Appmenus().get_available_filenames(vm))
        print('old exists:', old.exists(), 'listed after retry:', paths, flush=True)
        self.assertEqual([Path(p).name for p in paths], [old.name])

    def test_icon_and_desktop_roundtrip(self):
        template = self.source / 'apps.templates/org.example.Editor.desktop'
        template.parent.mkdir()
        receive.create_template(str(template), 'org.example.Editor',
                                {'Name': 'Editor', 'Icon': 'editor'}, False)
        icon = self.source / 'apps.tempicons/org.example.Editor.png'
        icon.parent.mkdir()
        icon.write_bytes(Path('icons/qubes.png').read_bytes())
        entries = list(menus.Appmenus().get_available(self.vm, fields=['Icon']))
        self.assertEqual(entries, [[template.name, 'Editor',
                                    str(self.local / 'apps.tempicons' / icon.name)]])
        self.assertEqual(Path(entries[0][2]).read_bytes(), icon.read_bytes())
        self.assertEqual((self.local / 'apps.templates' / template.name).read_bytes(),
                         template.read_bytes())

    def test_documented_icon_field_without_custom_icon(self):
        template = self.source / 'apps.templates/editor.desktop'
        template.parent.mkdir()
        receive.create_template(str(template), 'editor', {'Name': 'Editor'}, False)
        entries = list(menus.Appmenus().get_available(self.vm, fields=['Icon']))
        print('no custom icon:', entries, flush=True)
        self.assertTrue(Path(entries[0][2]).is_file())

    def test_two_named_exports_read_by_receiver(self):
        app = TestApp()
        app.local_name = 'dom0'
        names = ['work', 'home']
        for name in names:
            app.domains[name] = TestVM(name, 'StandaloneVM', app=app)
            folder = self.store / 'appvms' / name / 'apps.templates'
            folder.mkdir(exist_ok=True, parents=True)
            (folder / (name + '.desktop')).write_text(name)
        with io.TextIOWrapper(io.BytesIO()) as stream, patch('sys.stdout', stream):
            menus.main(['--export-templates', *names], app=app)
            received = stream.buffer.getvalue()
        dest = self.root / 'unpacked'
        menus.extract_templates(io.BytesIO(received), str(dest))
        extracted = sorted(p.stem for p in (dest / 'apps.templates').iterdir())
        print('requested:', names, 'read:', extracted, flush=True)
        self.assertCountEqual(extracted, names)
