import re
p = 'qubesadmin/tools/qvm_template.py'
s = open(p).read()
s = s.replace("import shutil\nimport subprocess\n", "import shutil\nimport stat\nimport subprocess\n", 1)
old = """    if rpm2archive.returncode != 0 or tar.returncode != 0:
        return False

    part_00_path"""
new = """    if rpm2archive.returncode != 0 or tar.returncode != 0:
        return False

    # Files are used in dom0 as they are, so a template package may contain
    # only regular files and directories. A symlink would make the steps
    # below and qvm-template-postprocess act on a file outside the package.
    for dirpath, dirnames, filenames in os.walk(target):
        for entry in dirnames + filenames:
            entry_path = os.path.join(dirpath, entry)
            mode = os.lstat(entry_path).st_mode
            if not (stat.S_ISDIR(mode) or stat.S_ISREG(mode)):
                print(f"Package '{path}' contains '"
                      f"{os.path.relpath(entry_path, target)}', which is "
                      "not a regular file or directory.", file=sys.stderr)
                return False

    part_00_path"""
assert s.count(old) == 1
s = s.replace(old, new)
open(p, 'w').write(s)

t = 'qubesadmin/tests/tools/qvm_template.py'
s = open(t).read()
anchor = "    @mock.patch('os.path.exists')\n    @mock.patch('subprocess.Popen')\n    @mock.patch('os.symlink')\n    def test_011_extract_rpm_fail("
assert s.count(anchor) == 1
test = '''    @mock.patch('subprocess.Popen')
    def test_012_extract_rpm_symlink(self, mock_popen):
        with tempfile.TemporaryDirectory() as outside, \\
                tempfile.NamedTemporaryFile() as fd, \\
                tempfile.TemporaryDirectory() as dirpath:
            victim = os.path.join(outside, 'victim')
            with open(victim, 'wb') as f_victim:
                f_victim.write(b'x' * 2048)

            def side_effect(cmd, **_):
                if cmd[0] == 'tar':
                    # what tar extracts from a package with a symlink
                    tpl_dir = dirpath + '/var/lib/qubes/vm-templates/test-vm'
                    os.makedirs(tpl_dir)
                    os.symlink(victim, tpl_dir + '/root.img.part.00')
                outcome = mock.MagicMock()
                outcome.__enter__.return_value = outcome
                outcome.returncode = 0
                return outcome
            mock_popen.side_effect = side_effect

            with mock.patch('sys.stderr', new=io.StringIO()) as stderr:
                ret = qubesadmin.tools.qvm_template.extract_rpm(
                    'test-vm', fd.name, dirpath)
            self.assertEqual(ret, False)
            self.assertIn('root.img.part.00', stderr.getvalue())
            # truncate was not called on the symlink target
            self.assertEqual([c.args[0][0] for c in mock_popen.mock_calls
                              if c.args], ['rpm2archive', 'tar'])
            self.assertEqual(os.path.getsize(victim), 2048)
        self.assertAllCalled()

'''
s = s.replace(anchor, test + anchor)
open(t, 'w').write(s)
