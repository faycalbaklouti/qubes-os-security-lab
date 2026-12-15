# Context for council item RESUBMIT-CODE-core-admin-client-546

## PR state (read 15 Dec 13:08 UTC snapshot)

Open, one commit 1657a8a on base 9bd168a, mergeable. Comments: marmarek "PipelineRetry" (15 Dec 03:03 UTC) and the Codecov report; no review, no inline comment. Upstream main is now e0746d6; our #540 (same function, `rpm2archive -n` and `tar x`) was merged as 1d5b0d3. The commit carries a `Co-authored-by` trailer that the rules of 14 Dec no longer allow.

## Current PR head 1657a8a (diff against its base 9bd168a)

```diff
diff --git a/qubesadmin/tests/tools/qvm_template.py b/qubesadmin/tests/tools/qvm_template.py
index 449740a9..7bacec72 100644
--- a/qubesadmin/tests/tools/qvm_template.py
+++ b/qubesadmin/tests/tools/qvm_template.py
@@ -272,6 +272,38 @@ def test_010_extract_rpm_success(self, mock_symlink, mock_popen,
         ])
         self.assertAllCalled()
 
+    @mock.patch('subprocess.Popen')
+    def test_012_extract_rpm_symlink(self, mock_popen):
+        with tempfile.TemporaryDirectory() as outside, \
+                tempfile.NamedTemporaryFile() as fd, \
+                tempfile.TemporaryDirectory() as dirpath:
+            victim = os.path.join(outside, 'victim')
+            with open(victim, 'wb') as f_victim:
+                f_victim.write(b'x' * 2048)
+
+            def side_effect(cmd, **_):
+                if cmd[0] == 'tar':
+                    # what tar extracts from a package with a symlink
+                    tpl_dir = dirpath + '/var/lib/qubes/vm-templates/test-vm'
+                    os.makedirs(tpl_dir)
+                    os.symlink(victim, tpl_dir + '/root.img.part.00')
+                outcome = mock.MagicMock()
+                outcome.__enter__.return_value = outcome
+                outcome.returncode = 0
+                return outcome
+            mock_popen.side_effect = side_effect
+
+            with mock.patch('sys.stderr', new=io.StringIO()) as stderr:
+                ret = qubesadmin.tools.qvm_template.extract_rpm(
+                    'test-vm', fd.name, dirpath)
+            self.assertEqual(ret, False)
+            self.assertIn('root.img.part.00', stderr.getvalue())
+            # truncate was not called on the symlink target
+            self.assertEqual([c.args[0][0] for c in mock_popen.mock_calls
+                              if c.args], ['rpm2archive', 'tar'])
+            self.assertEqual(os.path.getsize(victim), 2048)
+        self.assertAllCalled()
+
     @mock.patch('os.path.exists')
     @mock.patch('subprocess.Popen')
     @mock.patch('os.symlink')
diff --git a/qubesadmin/tools/qvm_template.py b/qubesadmin/tools/qvm_template.py
index a31c91ab..0e02d603 100644
--- a/qubesadmin/tools/qvm_template.py
+++ b/qubesadmin/tools/qvm_template.py
@@ -35,6 +35,7 @@
 import os
 import re
 import shutil
+import stat
 import subprocess
 import sys
 import tempfile
@@ -854,6 +855,19 @@ def extract_rpm(name: str, path: str, target: str) -> bool:
     if rpm2archive.returncode != 0 or tar.returncode != 0:
         return False
 
+    # Files are used in dom0 as they are, so a template package may contain
+    # only regular files and directories. A symlink would make the steps
+    # below and qvm-template-postprocess act on a file outside the package.
+    for dirpath, dirnames, filenames in os.walk(target):
+        for entry in dirnames + filenames:
+            entry_path = os.path.join(dirpath, entry)
+            mode = os.lstat(entry_path).st_mode
+            if not (stat.S_ISDIR(mode) or stat.S_ISREG(mode)):
+                print(f"Package '{path}' contains '"
+                      f"{os.path.relpath(entry_path, target)}', which is "
+                      "not a regular file or directory.", file=sys.stderr)
+                return False
+
     part_00_path = f'{target}/{PATH_PREFIX}/{name}/root.img.part.00'
     if os.path.exists(part_00_path):
         # retain minimal data needed to interrogate root.img size
```

## extract_rpm() on upstream main e0746d6

```python
def extract_rpm(name: str, path: str, target: str) -> bool:
    """Extract a template RPM package.
       If the package contains root.img file split across multiple parts,
       only the first 512 bytes of the 00 part is retained (tar header) and
       a symlink to the rpm file is created in target directory.

    :param name: Name of the template
    :param path: Location of the RPM package
    :param target: Target path to extract to

    :return: Whether the extraction succeeded
    """
    with open(path, 'rb') as pkg_f:
        # -n: without it, rpm2archive compresses the whole payload with gzip,
        # only for tar to decompress it again
        with subprocess.Popen(['rpm2archive', '-n', '-'],
                stdin=pkg_f,
                stdout=subprocess.PIPE) as rpm2archive:
            # `-D` is GNUism
            with subprocess.Popen([
                'tar', 'x', '-C', target, f'.{PATH_PREFIX}/{name}/',
                '--exclude=root.img.part.?[!0]',
                '--exclude=root.img.part.[!0]0'
            ], stdin=rpm2archive.stdout, stdout=subprocess.DEVNULL) as tar:
                pass
    if rpm2archive.returncode != 0 or tar.returncode != 0:
        return False

    part_00_path = f'{target}/{PATH_PREFIX}/{name}/root.img.part.00'
    if os.path.exists(part_00_path):
        # retain minimal data needed to interrogate root.img size
        with subprocess.Popen([
            'truncate', f'--size={TAR_HEADER_BYTES}', part_00_path
        ]) as truncate:
            pass
        if truncate.returncode != 0:
            return False
        # and create rpm file symlink
        link_path = f'{target}/{PATH_PREFIX}/{name}/template.rpm'
        try:
            os.symlink(os.path.abspath(path),
                       f'{target}/{PATH_PREFIX}/{name}/template.rpm')
        except OSError as e:
            print(f"Failed to create {link_path} symlink: {e!s}",
                  file=sys.stderr)
            return False
    return True
```

## install() call site and main()'s handler on main e0746d6

```python

    # Unpack and install
    for rpmfile, reponame, name, vm_name, package_hdr in verified_rpm_list:
        if not args.skip_space_check:
            check_pool_space(args, app, vm_name, package_hdr,
                             override_existing)
        with tempfile.TemporaryDirectory(dir=TEMP_DIR) as target:
            print(f'Installing template \'{vm_name}\'...', file=sys.stderr)
            if not extract_rpm(name, rpmfile, target):
                raise qubesadmin.exc.QubesException(
                    f'Failed to extract {name} template')
            cmdline = [
                'qvm-template-postprocess',
                '--really',
                '--no-installed-by-rpm',
            ]
            if args.allow_pv:
                cmdline.append('--allow-pv')
            if args.skip_start:
                cmdline.append('--skip-start')
            if not override_existing and args.pool:
                cmdline += ['--pool', args.pool]
            try:
                subprocess.check_call(cmdline + [
                    'post-install',
                    vm_name,
                    target + PATH_PREFIX + '/' + name])
            except subprocess.CalledProcessError:
...
        else:
            parser.error(f'Command \'{p_args.command}\' not supported.')
    except Exception as e:  # pylint: disable=broad-except
        print('ERROR: ' + str(e), file=sys.stderr)
        app.log.debug(str(e), exc_info=sys.exc_info())
        return 1
```

## The neighbouring test whose loop idiom the revised test copies (test_011_extract_rpm_fail on main, 7f8da8a by Marek)

```python
    @mock.patch('os.path.exists')
    @mock.patch('subprocess.Popen')
    @mock.patch('os.symlink')
    def test_011_extract_rpm_fail(self, mock_symlink, mock_popen,
            mock_path_exists):
        for failing_call in range(1, 5):
            mock_popen.reset_mock()
            with self.subTest(failing_call=failing_call):
                pipe = mock.Mock()

                # pylint: disable=cell-var-from-loop
                def side_effect(_, **__):
                    side_effect.call_count += 1
                    outcome = mock_popen.return_value
                    outcome.__enter__.return_value = outcome
                    outcome.stdout = pipe
                    outcome.returncode = (
                        1 if side_effect.call_count >= failing_call else
                        0
                    )
                    return outcome

                side_effect.call_count = 0

                mock_popen.side_effect = side_effect
                mock_path_exists.return_value = True
```

## Probe of the PR head's walk (run as uid 65534 with the same rpm2archive | tar pipeline as extract_rpm; package with a 0300 template directory holding root.img.part.00 -> victim)

```text
### host <lab-host> boot_id f5499e3c-8777-430a-b19c-e05bdad32330 2026-12-14T21:50:01Z
### tar (GNU tar) 1.35; RPM version 4.18.2; python3 3.12.3
d-wx------    2 root     root                        0 Dec 14 21:50 /var/lib/qubes/vm-templates/hidden
lrwxrwxrwx    1 root     root                       30 Dec 14 21:50 /var/lib/qubes/vm-templates/hidden/root.img.part.00 -> /tmp/rcac-hidden.96EmN1/victim
victim before: 1984 bytes
uid 65534 rpm2archive rc 0 tar rc 0
template dir mode: d-wx------
entries the walk saw: ['var', 'var/lib', 'var/lib/qubes', 'var/lib/qubes/vm-templates', 'var/lib/qubes/vm-templates/hidden']
walk refused the package: False
os.path.exists(root.img.part.00): True
os.path.islink(root.img.part.00): True
truncate rc 0
victim after: 512 bytes
```

## Draft revision written to the plan (on main e0746d6; not pushed)

```diff
commit a67209157c1abecfb2d9abaa2374a1fb26d6a093
Author: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>

qvm-template: accept only regular files in template packages

extract_rpm() unpacks the package with tar, which recreates symlinks
from the payload, and truncate on root.img.part.00 and the reads in
qvm-template-postprocess follow them. So a package with
root.img.part.00 -> ~/somefile cuts that dom0 file to 512 bytes, and
one with root.img -> ~/somefile copies the file into the new
template's root volume.

Template packages built by qubes-builder contain only regular files
and directories, so refuse anything else after extraction. Refuse a
directory that can't be listed too: tar keeps directory modes from
the package, and os.walk() skips such a directory without an error.


diff --git a/qubesadmin/tests/tools/qvm_template.py b/qubesadmin/tests/tools/qvm_template.py
index 76971b4..c241e2e 100644
--- a/qubesadmin/tests/tools/qvm_template.py
+++ b/qubesadmin/tests/tools/qvm_template.py
@@ -272,6 +272,32 @@ class TC_00_qvm_template(qubesadmin.tests.QubesTestCase):
         ])
         self.assertAllCalled()
 
+    @mock.patch('subprocess.Popen')
+    def test_012_extract_rpm_symlink(self, mock_popen):
+        mock_popen.return_value.__enter__.return_value = mock_popen.return_value
+        mock_popen.return_value.returncode = 0
+        # a user, as in CI, can't list a template directory with mode 0o300
+        for dir_mode in (0o755, 0o300):
+            mock_popen.reset_mock()
+            with self.subTest(dir_mode=oct(dir_mode)), \
+                    tempfile.NamedTemporaryFile() as fd, \
+                    tempfile.TemporaryDirectory() as dirpath:
+                # what tar leaves for a package with a symlink to a file
+                # outside it
+                tpl_dir = dirpath + '/var/lib/qubes/vm-templates/test-vm'
+                os.makedirs(tpl_dir)
+                os.symlink(fd.name, tpl_dir + '/root.img.part.00')
+                os.chmod(tpl_dir, dir_mode)
+                with mock.patch('sys.stderr', new=io.StringIO()):
+                    ret = qubesadmin.tools.qvm_template.extract_rpm(
+                        'test-vm', fd.name, dirpath)
+                self.assertEqual(ret, False)
+                # truncate was not called on the symlink target
+                self.assertEqual([c.args[0][0]
+                                  for c in mock_popen.call_args_list],
+                                 ['rpm2archive', 'tar'])
+        self.assertAllCalled()
+
     @mock.patch('os.path.exists')
     @mock.patch('subprocess.Popen')
     @mock.patch('os.symlink')
diff --git a/qubesadmin/tools/qvm_template.py b/qubesadmin/tools/qvm_template.py
index f6f5558..04a9587 100644
--- a/qubesadmin/tools/qvm_template.py
+++ b/qubesadmin/tools/qvm_template.py
@@ -35,6 +35,7 @@ import operator
 import os
 import re
 import shutil
+import stat
 import subprocess
 import sys
 import tempfile
@@ -856,6 +857,25 @@ def extract_rpm(name: str, path: str, target: str) -> bool:
     if rpm2archive.returncode != 0 or tar.returncode != 0:
         return False
 
+    # Files are used in dom0 as they are, so a template package may contain
+    # only regular files and directories. A symlink would make the steps
+    # below and qvm-template-postprocess act on a file outside the package.
+    # os.walk() skips directories it can't list, so refuse those too.
+    errors = []
+    for dirpath, dirnames, filenames in os.walk(target, onerror=errors.append):
+        for entry in dirnames + filenames:
+            entry_path = os.path.join(dirpath, entry)
+            mode = os.lstat(entry_path).st_mode
+            if not (stat.S_ISDIR(mode) or stat.S_ISREG(mode)):
+                print(f"Package {path!r} contains "
+                      f"{os.path.relpath(entry_path, target)!r}, which is "
+                      "not a regular file or directory.", file=sys.stderr)
+                return False
+    if errors:
+        print(f"Failed to check package {path!r}: {errors[0]!s}",
+              file=sys.stderr)
+        return False
+
     part_00_path = f'{target}/{PATH_PREFIX}/{name}/root.img.part.00'
     if os.path.exists(part_00_path):
         # retain minimal data needed to interrogate root.img size
```

## CI (.gitlab-ci.yml on main)

checks:tests runs `python3 -m build --no-isolation` and `xvfb-run ./run-tests` in the qubesos-ci image with USER gitlab-runner (not root); checks:pylint runs `PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`, tests included.
