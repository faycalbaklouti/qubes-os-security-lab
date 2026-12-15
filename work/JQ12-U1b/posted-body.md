`qvm-template install` follows symlinks that come from inside a template package. If `root.img` in the package is a symlink to a dom0 file, that file is copied into the new template's root volume. If `root.img.part.00` is the symlink, its target is cut to 512 bytes. Both happen with the rights of the dom0 user running `qvm-template`.

`qvm-template` installs template packages without running their scripts, so a package shouldn't be able to read or change dom0 files. The attacker still needs the user to install the package: it has to be signed by an enabled template repo key, or be a local RPM installed with `--nogpgcheck`. A compromised UpdateVM alone can't do it, because the signature check comes first.

`extract_rpm()` unpacks the payload with `tar`, which recreates the symlinks, and `truncate` and the reads in `qvm-template-postprocess` then follow them. `tar` itself doesn't write outside the target directory (it defers absolute and `..` symlinks and strips such hardlink targets), so a check right after extraction is enough. The commit refuses anything that isn't a regular file or directory, which also covers FIFOs. Template packages from qubes-builder contain only regular files and directories (checked on the current debian-13-xfce, debian-13-minimal, fedora-44-xfce, whonix-gateway-18 and kicksecure-18 packages).

Tested on Qubes OS 4.3.2 (python3-qubesadmin 4.3.36, rpm 4.20.1, tar 1.35), running `qvm-template install --nogpgcheck` as the dom0 user with test packages that point at scratch files in the user's home. The patched code ran from a source tree through `PYTHONPATH`; the installed package wasn't changed.

| Package | 4.3.36 and main | With this commit |
|---|---|---|
| `root.img.part.00` -> 1984-byte file | file cut to 512 bytes | refused, file unchanged |
| `root.img` -> 1 MiB file | template created, root volume starts with the file | refused, no qube created |
| normal split-image package | installed, root volume checksum matches | same |

```text
# 4.3.36 and main: root.img.part.00 -> canary-a (1984 bytes before the install)
canary-a: 512 bytes, sha256 47589e5cae393d91
# 4.3.36 and main: root.img -> canary-b
qube u1bver-b: EXISTS (TemplateVM)
  root volume first 1 MiB == dom0 file canary-b: YES
# with this commit
Package '/home/user/u1bver/qubes-template-u1bver-a-1.0-1.noarch.rpm' contains 'var/lib/qubes/vm-templates/u1bver-a/root.img.part.00', which is not a regular file or directory.
ERROR: Failed to extract u1bver-a template
```

The new unit test fails on main and passes with the fix. The commit cherry-picks cleanly onto `release4.3`. It changes `extract_rpm()` a few lines below #540, and the two branches merge without conflicts.

Raw logs and the test package build scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9887ef4908fbe99a6cdfe25eaf3edaa8e15a0dcf/proofs/QubesOS__qubes-core-admin-client__qvm-template-regular-files/README.md

<details><summary>Live dom0 runs: before (4.3.36 and main 9bd168a), then after (main + this commit)</summary>

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:29:30Z
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb  /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
(v4.3.36 qvm_template.py sha256: 86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6

=== [installed 4.3.36, case A] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-a-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
$ runuser -u user -- env QVMT_INSTALLED=1 qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-a-1.0-1.noarch.rpm
    root_size = get_root_img_size(source_dir)
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template_postprocess.py", line 82, in get_root_img_size
    root_size = int(stdout.split()[2])
                    ~~~~~~~~~~~~~~^^^
IndexError: list index out of range
ERROR: Command '['qvm-template-postprocess', '--really', '--no-installed-by-rpm', '--skip-start', 'post-install', 'u1bver-a', '/var/tmp/tmpuv59_r5x/var/lib/qubes/vm-templates/u1bver-a']' returned non-zero exit status 1.
exit status: 1
canary-a: 512 bytes, sha256 47589e5cae393d91
qube u1bver-a: not created

=== [installed 4.3.36, case B] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-b-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
$ runuser -u user -- env QVMT_INSTALLED=1 qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-b-1.0-1.noarch.rpm
    whitelist = retrieve_list(args.set_default_whitelist)
  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 791, in retrieve_list
    with open(path, 'r', encoding='utf-8') as file:
         ~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
FileNotFoundError: [Errno 2] No such file or directory: '/var/tmp/tmpul13hg2l/var/lib/qubes/vm-templates/u1bver-b/vm-whitelisted-appmenus.list'
u1bver-b: Failed to set default application list: Command '['qvm-appmenus', '--set-default-whitelist=/var/tmp/tmpul13hg2l/var/lib/qubes/vm-templates/u1bver-b/vm-whitelisted-appmenus.list', 'u1bver-b']' returned non-zero exit status 1.
exit status: 0
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-b: EXISTS (TemplateVM)
  root volume: 4194304 bytes, first line: U1BVER-CANARY-B dom0 user file, must not leave dom0
  root volume first 1 MiB == dom0 file canary-b: YES

=== [main 9bd168a, case A] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-a-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/main qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-a-1.0-1.noarch.rpm
    root_size = get_root_img_size(source_dir)
  File "/home/user/u1bver/trees/main/qubesadmin/tools/qvm_template_postprocess.py", line 76, in get_root_img_size
    root_size = int(stdout.split()[2])
                    ~~~~~~~~~~~~~~^^^
IndexError: list index out of range
ERROR: Command '['qvm-template-postprocess', '--really', '--no-installed-by-rpm', '--skip-start', 'post-install', 'u1bver-a', '/var/tmp/tmp7u394vmz/var/lib/qubes/vm-templates/u1bver-a']' returned non-zero exit status 1.
exit status: 1
canary-a: 512 bytes, sha256 47589e5cae393d91
qube u1bver-a: not created

=== [main 9bd168a, case B] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-b-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/main qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-b-1.0-1.noarch.rpm
    whitelist = retrieve_list(args.set_default_whitelist)
  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 791, in retrieve_list
    with open(path, 'r', encoding='utf-8') as file:
         ~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
FileNotFoundError: [Errno 2] No such file or directory: '/var/tmp/tmp3ukk2dao/var/lib/qubes/vm-templates/u1bver-b/vm-whitelisted-appmenus.list'
u1bver-b: Failed to set default application list: Command '['qvm-appmenus', '--set-default-whitelist=/var/tmp/tmp3ukk2dao/var/lib/qubes/vm-templates/u1bver-b/vm-whitelisted-appmenus.list', 'u1bver-b']' returned non-zero exit status 1.
exit status: 0
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-b: EXISTS (TemplateVM)
  root volume: 4194304 bytes, first line: U1BVER-CANARY-B dom0 user file, must not leave dom0
  root volume first 1 MiB == dom0 file canary-b: YES

### leftover: 0 /var/tmp/tmp* dirs, qubes: 0

### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:30:18Z
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb  /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
(v4.3.36 qvm_template.py sha256: 86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6

=== [main 9bd168a + fix, case A] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-a-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/fixed qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-a-1.0-1.noarch.rpm
Installing template 'u1bver-a'...
Package '/home/user/u1bver/qubes-template-u1bver-a-1.0-1.noarch.rpm' contains 'var/lib/qubes/vm-templates/u1bver-a/root.img.part.00', which is not a regular file or directory.
ERROR: Failed to extract u1bver-a template
exit status: 1
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-a: not created

=== [main 9bd168a + fix, case B] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-b-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/fixed qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-b-1.0-1.noarch.rpm
Installing template 'u1bver-b'...
Package '/home/user/u1bver/qubes-template-u1bver-b-1.0-1.noarch.rpm' contains 'var/lib/qubes/vm-templates/u1bver-b/root.img', which is not a regular file or directory.
ERROR: Failed to extract u1bver-b template
exit status: 1
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-b: not created

### leftover: 0 /var/tmp/tmp* dirs, qubes: 0
```

</details>

<details><summary>Regression run (normal template package) and unit tests (2d45db8 is this commit before signing, same tree)</summary>

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:30:19Z
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb  /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
(v4.3.36 qvm_template.py sha256: 86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6

=== [installed 4.3.36] normal template package (split root.img, template.conf, appmenus)
$ runuser -u user -- env QVMT_INSTALLED=1 qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-legit-1.0-1.noarch.rpm
Installing template 'u1bver-legit'...
u1bver-legit: Importing data
exit status: 0
klass: TemplateVM, virt_mode: pvh, template-name: u1bver-legit, menu-items: xterm.desktop
root volume size: 16777216
root volume sha256 (16 MiB): c6156fde2f476905812f602e6fda85a0716d80453094c56668640478cae6323d
expected root.img sha256:     c6156fde2f476905812f602e6fda85a0716d80453094c56668640478cae6323d

=== [main 9bd168a + fix] normal template package (split root.img, template.conf, appmenus)
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/fixed qvm-template install --nogpgcheck --skip-start /home/user/u1bver/qubes-template-u1bver-legit-1.0-1.noarch.rpm
Installing template 'u1bver-legit'...
u1bver-legit: Importing data
exit status: 0
klass: TemplateVM, virt_mode: pvh, template-name: u1bver-legit, menu-items: xterm.desktop
root volume size: 16777216
root volume sha256 (16 MiB): c6156fde2f476905812f602e6fda85a0716d80453094c56668640478cae6323d
expected root.img sha256:     c6156fde2f476905812f602e6fda85a0716d80453094c56668640478cae6323d

### leftover: 0 /var/tmp/tmp* dirs, qubes: 0

### qubes-core-admin-client 2d45db8 qvm-template: accept only regular files from template packages
$ git checkout 9bd168a -- qubesadmin/tools/qvm_template.py   # main code, new test
$ PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink
Traceback (most recent call last):
  File "/usr/lib64/python3.13/unittest/mock.py", line 1426, in patched
    return func(*newargs, **newkeywargs)
  File "/src/qubesadmin/tests/tools/qvm_template.py", line 299, in test_012_extract_rpm_symlink
    self.assertEqual(ret, False)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^
AssertionError: True != False

----------------------------------------------------------------------
Ran 1 test in 0.009s

FAILED (failures=1)

$ git checkout HEAD -- qubesadmin/tools/qvm_template.py   # with the fix
$ PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template qubesadmin.tests.tools.qvm_template_postprocess
FAIL: test_010_import_appmenus (qubesadmin.tests.tools.qvm_template_postprocess.TC_00_qvm_template_postprocess.test_010_import_appmenus)
Ran 144 tests in 1.250s
FAILED (failures=1, skipped=2)

### same suites on main 9bd168a (baseline)
FAIL: test_010_import_appmenus (qubesadmin.tests.tools.qvm_template_postprocess.TC_00_qvm_template_postprocess.test_010_import_appmenus)
Ran 143 tests in 0.771s
FAILED (failures=1, skipped=2)

$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin/tools/qvm_template.py qubesadmin/tests/tools/qvm_template.py
------------------------------------
Your code has been rated at 10.00/10
```

</details>

Written with AI assistance.
