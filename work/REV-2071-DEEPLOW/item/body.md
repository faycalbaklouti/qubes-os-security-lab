Fixes #2070

Exporting the public key to USB fails when the selected path contains a space, as on a drive labeled "USB DISK". On `main`, the check runs on the `shlex.quote()` output. Its leading quote hides the `/media/` or `/run/media/` prefix. The check now runs on the unquoted path, and the shell commands still get the quoted one.

The export now rejects paths containing non-ASCII or control characters. On `main`, the decoding drops non-ASCII characters. A shortened path can then send the key to another folder in the vault qube while the export reports success. Refusing control characters also keeps them out of the dom0 terminal.

A successful unmount now prints "USB drive unmounted" instead of "Failed to unmount drive".

<details><summary><strong>Testing and verification</strong></summary>

I built both dom0 RPMs with `scripts/build-rpm.sh` from the base of this branch (`b7f8edbd553f`) and from this branch. I installed each in dom0 on bare-metal Qubes OS 4.3.2 with `rpm --nodeps`. This system doesn't have the SecureDrop keyring package or `grub2-xen-pvh`, which the RPMs require. For each case I ran `securedrop-submission-key export --target usb` and picked the folder in the folder dialog of the vault qube.

| Folder picked in vault | Base (`b7f8edbd553f`) | This branch |
|---|---|---|
| `/run/media/user/USB DISK` | Refused as not on a USB drive | Exported, drive unmounted |
| `/run/media/user/CLÉ` | Reported success, but wrote the key to `/run/media/user/CL` in vault | `Error: selected folder path is not ASCII`, nothing written |
| `/run/media/user/EXTDISK/a\033[1;31mRED` | Refused, and the name turned the dom0 terminal red | `Error: selected folder path has control characters`, nothing written |

The export still succeeds on `USBDISK` and unmounts the drive, and now prints "USB drive unmounted" instead of "Failed to unmount drive". Picking `/home/user/Documents` still asks for another folder. Every exported `SecureDrop.asc` matched the dom0 public key.

The drives were loop devices mounted with udisksctl inside the vault qube, not USB drives passed through from sys-usb. I didn't run the export to sd-admin.

The new tests fail on current `main` (`c114b6593600`) and pass on this branch. `make lint` and `make test-local` pass in a Fedora 41 container.

The proof folder has the full logs, the scripts and full-screen captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2354e66956ce9fe7770f576b1ccb7ade4e7b1967/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md

</details>

<details><summary>Before: base of this branch (b7f8edbd553f)</summary>

```text
dom0# rpm -ivh --nodeps rpms/base/securedrop-dom0-manager-*.rpm rpms/base/securedrop-workstation-dom0-config-*.rpm 2>&1 | grep -v -E "DeprecationWarning|HAS_|hasattr|^#|Verifying|Preparing"
Updating / installing...
securedrop-dom0-manager-1.10.0~rc1-1.f########################################
Created symlink '/etc/systemd/user/default.target.wants/sdw-notify.timer' → '/usr/lib/systemd/user/sdw-notify.timer'.
securedrop-workstation-dom0-config-1.1########################################
Created symlink '/etc/systemd/system/default.target.wants/securedrop-logind-override-disable.service' → '/usr/lib/systemd/system/securedrop-logind-override-disable.service'.
Created symlink '/etc/systemd/user/default.target.wants/securedrop-user-xfce-icon-size.service' → '/usr/lib/systemd/user/securedrop-user-xfce-icon-size.service'.
Created symlink '/etc/systemd/user/default.target.wants/securedrop-user-xfce-settings.service' → '/usr/lib/systemd/user/securedrop-user-xfce-settings.service'.
Created symlink '/etc/systemd/user/default.target.wants/securedrop-usb-attach.service' → '/usr/lib/systemd/user/securedrop-usb-attach.service'.

dom0# rpm -q securedrop-dom0-manager securedrop-workstation-dom0-config; sha256sum /usr/bin/securedrop-submission-key
securedrop-dom0-manager-1.10.0~rc1-1.fc41.noarch
securedrop-workstation-dom0-config-1.10.0~rc1-1.fc41.noarch
c41718c70fa9a815d05fafc9087da31227e1207469534e6c22b787777151c6dd  /usr/bin/securedrop-submission-key

dom0# sudo -u user securedrop-submission-key generate "Test Org"
Generating submission key...
Generated Submission Key with fingerprint: B5494815B9AF20D4DAE626C3D63376D81C7087C9
Secret key is saved to: /home/user/.config/securedrop-manage/sd-journalist.sec
Public key is saved to: /home/user/.config/securedrop-manage/sd-journalist.pub

dom0# echo "dom0 sd-journalist.pub sha256: $(sha256sum /home/user/.config/securedrop-manage/sd-journalist.pub | cut -d" " -f1)"
dom0 sd-journalist.pub sha256: 04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5

# Each case: securedrop-submission-key export --target usb in a dom0 terminal on :0,
# recorded with script(1), and the folder picked in the folder dialog of vault.
# vault-where.sh and vault-verify.sh are in harness/ of the proof folder.

# /run/media/user/USB DISK (picked in the sidebar, then OK; "n" at the prompt)
Script started on 2026-12-15 22:23:48+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/USB DISK'
Pick another folder? [Y/n] n
Error: export cancelled

Script done on 2026-12-15 22:28:24+00:00 [COMMAND_EXIT_CODE="1"]
EXIT_CODE=1
dom0# qvm-run -p vault "ls -la \"/run/media/user/USB DISK\"; findmnt -n -o TARGET --target \"/run/media/user/USB DISK\""
drwxr-xr-x. 2 user user 16384 Jan  1  1970 .
drwxr-x---+ 6 root root   120 Dec 15 22:11 ..
/run/media/user/USB DISK

# /run/media/user/CLÉ
Script started on 2026-12-15 22:32:13+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
^[[1m^[[31mWARNING:^[[0m failed to unmount drive
You can now remove the USB drive.

Script done on 2026-12-15 22:32:33+00:00 [COMMAND_EXIT_CODE="0"]
EXIT_CODE=0
dom0# qvm-run -p -u user vault "bash -s" < vault-where.sh
--- vault: where is SecureDrop.asc
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/CL/SecureDrop.asc
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/CL/SecureDrop.asc
CL
CLÉ
EXTDISK
USB\ DISK
USBDISK
/run/media/user/USB\x20DISK /dev/loop0
/run/media/user/USBDISK /dev/loop1
/run/media/user/CL\xc3\x89 /dev/loop2
/run/media/user/EXTDISK /dev/loop3

# /run/media/user/EXTDISK/a\033[1;31mRED (GTK completed the name; "n" at the prompt)
Script started on 2026-12-15 22:32:55+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/EXTDISK/a^[[1;31mRED'
Pick another folder? [Y/n] n
Error: export cancelled

Script done on 2026-12-15 22:33:47+00:00 [COMMAND_EXIT_CODE="1"]
EXIT_CODE=1
dom0# qvm-run -p -u user vault "bash -s" < vault-where.sh
--- vault: where is SecureDrop.asc
CLÉ
EXTDISK
USB\ DISK
USBDISK
/run/media/user/USB\x20DISK /dev/loop0
/run/media/user/USBDISK /dev/loop1
/run/media/user/CL\xc3\x89 /dev/loop2
/run/media/user/EXTDISK /dev/loop3

# /run/media/user/USBDISK
Script started on 2026-12-15 22:34:33+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
Failed to unmount drive
You can now remove the USB drive.

Script done on 2026-12-15 22:34:54+00:00 [COMMAND_EXIT_CODE="0"]
EXIT_CODE=0
dom0# qvm-run -p -u user vault "bash -s /dev/loop1 /run/media/user/USBDISK" < vault-verify.sh
/run/media/user/USBDISK: unmounted after the export
remounted /dev/loop1
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USBDISK/SecureDrop.asc

# /home/user/Documents ("n" at the prompt)
Script started on 2026-12-15 22:34:57+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: /home/user/Documents
Pick another folder? [Y/n] n
Error: export cancelled

Script done on 2026-12-15 22:35:20+00:00 [COMMAND_EXIT_CODE="1"]
EXIT_CODE=1
```

</details>

<details><summary>After: this branch</summary>

```text
dom0# rpm -Uvh --force --nodeps rpms/new/securedrop-dom0-manager-*.rpm rpms/new/securedrop-workstation-dom0-config-*.rpm 2>&1 | grep -v -E "DeprecationWarning|HAS_|hasattr|^#|Verifying|Preparing"
Updating / installing...
securedrop-dom0-manager-1.10.0~rc1-1.f########################################
securedrop-workstation-dom0-config-1.1########################################
Cleaning up / removing...
securedrop-workstation-dom0-config-1.1########################################
securedrop-dom0-manager-1.10.0~rc1-1.f########################################

dom0# rpm -q securedrop-dom0-manager securedrop-workstation-dom0-config; sha256sum /usr/bin/securedrop-submission-key
securedrop-dom0-manager-1.10.0~rc1-1.fc41.noarch
securedrop-workstation-dom0-config-1.10.0~rc1-1.fc41.noarch
1879d27e5bcaa450a8d90a62701107ec878c3c9cdcc97a2e51ddcb46aa2a0876  /usr/bin/securedrop-submission-key

# Each case: securedrop-submission-key export --target usb in a dom0 terminal on :0,
# recorded with script(1), and the folder picked in the folder dialog of vault.
# vault-where.sh and vault-verify.sh are in harness/ of the proof folder.

# /run/media/user/USB DISK
Script started on 2026-12-15 22:39:53+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
USB drive unmounted
You can now remove the USB drive.

Script done on 2026-12-15 22:40:13+00:00 [COMMAND_EXIT_CODE="0"]
EXIT_CODE=0
dom0# qvm-run -p -u user vault "bash -s /dev/loop0 \"/run/media/user/USB DISK\"" < vault-verify.sh
/run/media/user/USB DISK: unmounted after the export
remounted /dev/loop0
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USB DISK/SecureDrop.asc

# /run/media/user/CLÉ
Script started on 2026-12-15 22:40:17+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Error: selected folder path is not ASCII

Script done on 2026-12-15 22:40:37+00:00 [COMMAND_EXIT_CODE="1"]
EXIT_CODE=1
dom0# qvm-run -p -u user vault "bash -s" < vault-where.sh
--- vault: where is SecureDrop.asc
CLÉ
EXTDISK
USB\ DISK
USBDISK
/run/media/user/USBDISK /dev/loop1
/run/media/user/CL\xc3\x89 /dev/loop2
/run/media/user/EXTDISK /dev/loop3
/run/media/user/USB\x20DISK /dev/loop0

# /run/media/user/EXTDISK/a\033[1;31mRED (GTK completed the name)
Script started on 2026-12-15 22:40:41+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Error: selected folder path has control characters

Script done on 2026-12-15 22:41:03+00:00 [COMMAND_EXIT_CODE="1"]
EXIT_CODE=1
dom0# qvm-run -p -u user vault "bash -s" < vault-where.sh
--- vault: where is SecureDrop.asc
CLÉ
EXTDISK
USB\ DISK
USBDISK
/run/media/user/USBDISK /dev/loop1
/run/media/user/CL\xc3\x89 /dev/loop2
/run/media/user/EXTDISK /dev/loop3
/run/media/user/USB\x20DISK /dev/loop0

# /run/media/user/USBDISK
Script started on 2026-12-15 22:41:07+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
USB drive unmounted
You can now remove the USB drive.

Script done on 2026-12-15 22:41:27+00:00 [COMMAND_EXIT_CODE="0"]
EXIT_CODE=0
dom0# qvm-run -p -u user vault "bash -s /dev/loop1 /run/media/user/USBDISK" < vault-verify.sh
/run/media/user/USBDISK: unmounted after the export
remounted /dev/loop1
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USBDISK/SecureDrop.asc

# /home/user/Documents ("n" at the prompt)
Script started on 2026-12-15 22:41:31+00:00 [COMMAND="securedrop-submission-key export --target usb" TERM="xterm-256color" TTY="/dev/pts/4" COLUMNS="100" LINES="20"]
Please insert the USB drive, attach it to the "vault" qube and press Enter...
Opening 'vault'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: /home/user/Documents
Pick another folder? [Y/n] n
Error: export cancelled

Script done on 2026-12-15 22:41:53+00:00 [COMMAND_EXIT_CODE="1"]
EXIT_CODE=1
dom0# qvm-run -p -u user vault "bash -s" < vault-where.sh
--- vault: where is SecureDrop.asc
CLÉ
EXTDISK
USB\ DISK
USBDISK
/run/media/user/CL\xc3\x89 /dev/loop2
/run/media/user/EXTDISK /dev/loop3
/run/media/user/USB\x20DISK /dev/loop0
/run/media/user/USBDISK /dev/loop1
```

</details>

<details><summary>Unit tests on this branch</summary>

```text
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.6.0 -- /root/.cache/pypoetry/virtualenvs/securedrop-workstation-dom0-config-ghSawUPD-py3.13/bin/python
rootdir: /w/sdw
configfile: pyproject.toml
plugins: anyio-4.14.2, mock-3.15.1, cov-6.0.0
collecting ... collected 6 items

tests/test_submission_key.py::test_generates_key PASSED                  [ 16%]
tests/test_submission_key.py::test_updates_existing_config PASSED        [ 33%]
tests/test_submission_key.py::test_refuses_overwrite PASSED              [ 50%]
tests/test_submission_key.py::test_exports_to_usb_path_with_space PASSED [ 66%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii] PASSED [ 83%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character] PASSED [100%]

============================== 6 passed in 4.84s ===============================
```

</details>

<details><summary>Unit tests on this branch with the script from its base (b7f8edbd553f)</summary>

```text
$ git show b7f8edbd553f:files/securedrop-submission-key.py > files/securedrop-submission-key.py
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.6.0 -- /root/.cache/pypoetry/virtualenvs/securedrop-workstation-dom0-config-ghSawUPD-py3.13/bin/python
rootdir: /w/sdw
configfile: pyproject.toml
plugins: anyio-4.14.2, mock-3.15.1, cov-6.0.0
collecting ... collected 6 items

tests/test_submission_key.py::test_generates_key PASSED                  [ 16%]
tests/test_submission_key.py::test_updates_existing_config PASSED        [ 33%]
tests/test_submission_key.py::test_refuses_overwrite PASSED              [ 50%]
tests/test_submission_key.py::test_exports_to_usb_path_with_space FAILED [ 66%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii] FAILED [ 83%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character] FAILED [100%]

=================================== FAILURES ===================================
_____________________ test_exports_to_usb_path_with_space ______________________
tests/test_submission_key.py:96: in test_exports_to_usb_path_with_space
    script.copy_pub_key_to_usb(vault, overwrite=False)
files/securedrop-submission-key.py:227: in copy_pub_key_to_usb
    raise SubmissionKeyException("export cancelled")
E   securedrop_submission_key.SubmissionKeyException: export cancelled
----------------------------- Captured stdout call -----------------------------
Opening '<Mock name='mock.name' id='123991458909888'>'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/USB DISK'
___________ test_refuses_usb_path_outside_printable_ascii[non-ascii] ___________
tests/test_submission_key.py:112: in test_refuses_usb_path_outside_printable_ascii
    with pytest.raises(script.SubmissionKeyException):
E   Failed: DID NOT RAISE <class 'securedrop_submission_key.SubmissionKeyException'>
----------------------------- Captured stdout call -----------------------------
Opening '<Mock name='mock.name' id='123991458913920'>'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
Failed to unmount drive
_______ test_refuses_usb_path_outside_printable_ascii[control-character] _______
/usr/lib64/python3.13/unittest/mock.py:940: in assert_not_called
    raise AssertionError(msg)
E   AssertionError: Expected 'input' to not have been called. Called 1 times.
E   Calls: [call('Pick another folder? [Y/n] ')].

During handling of the above exception, another exception occurred:
tests/test_submission_key.py:114: in test_refuses_usb_path_outside_printable_ascii
    prompt.assert_not_called()
E   AssertionError: Expected 'input' to not have been called. Called 1 times.
E   Calls: [call('Pick another folder? [Y/n] ')].
E   
E   pytest introspection follows:
E   
E   Args:
E   assert ('Pick anothe...der? [Y/n] ',) == ()
E     
E     Left contains one more item: 'Pick another folder? [Y/n] '
E     
E     Full diff:
E     - ()
E     + (
E     +     'Pick another folder? [Y/n] ',
E     + )
----------------------------- Captured stdout call -----------------------------
Opening '<Mock name='mock.name' id='123991458917616'>'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/USB^[[2J'
=========================== short test summary info ============================
FAILED tests/test_submission_key.py::test_exports_to_usb_path_with_space - se...
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii]
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character]
========================= 3 failed, 3 passed in 3.25s ==========================
```

</details>

<details><summary>Unit tests on current main (c114b6593600) with the tests of this branch</summary>

```text
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.6.0 -- /root/.cache/pypoetry/virtualenvs/securedrop-workstation-dom0-config-ghSawUPD-py3.13/bin/python
rootdir: /w/wt-main
configfile: pyproject.toml
plugins: anyio-4.14.2, mock-3.15.1, cov-6.0.0
collecting ... collected 6 items

tests/test_submission_key.py::test_generates_key PASSED                  [ 16%]
tests/test_submission_key.py::test_updates_existing_config PASSED        [ 33%]
tests/test_submission_key.py::test_refuses_overwrite PASSED              [ 50%]
tests/test_submission_key.py::test_exports_to_usb_path_with_space FAILED [ 66%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii] FAILED [ 83%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character] FAILED [100%]

=================================== FAILURES ===================================
_____________________ test_exports_to_usb_path_with_space ______________________
tests/test_submission_key.py:96: in test_exports_to_usb_path_with_space
    script.copy_pub_key_to_usb(vault, overwrite=False)
files/securedrop-submission-key.py:227: in copy_pub_key_to_usb
    raise SubmissionKeyException("export cancelled")
E   securedrop_submission_key.SubmissionKeyException: export cancelled
----------------------------- Captured stdout call -----------------------------
Opening '<Mock name='mock.name' id='123131529481920'>'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/USB DISK'
___________ test_refuses_usb_path_outside_printable_ascii[non-ascii] ___________
tests/test_submission_key.py:112: in test_refuses_usb_path_outside_printable_ascii
    with pytest.raises(script.SubmissionKeyException):
E   Failed: DID NOT RAISE <class 'securedrop_submission_key.SubmissionKeyException'>
----------------------------- Captured stdout call -----------------------------
Opening '<Mock name='mock.name' id='123131529485616'>'... afterwards, please unlock the drive and choose a folder on it...
Public key successfully exported to USB device
Failed to unmount drive
_______ test_refuses_usb_path_outside_printable_ascii[control-character] _______
/usr/lib64/python3.13/unittest/mock.py:940: in assert_not_called
    raise AssertionError(msg)
E   AssertionError: Expected 'input' to not have been called. Called 1 times.
E   Calls: [call('Pick another folder? [Y/n] ')].

During handling of the above exception, another exception occurred:
tests/test_submission_key.py:114: in test_refuses_usb_path_outside_printable_ascii
    prompt.assert_not_called()
E   AssertionError: Expected 'input' to not have been called. Called 1 times.
E   Calls: [call('Pick another folder? [Y/n] ')].
E   
E   pytest introspection follows:
E   
E   Args:
E   assert ('Pick anothe...der? [Y/n] ',) == ()
E     
E     Left contains one more item: 'Pick another folder? [Y/n] '
E     
E     Full diff:
E     - ()
E     + (
E     +     'Pick another folder? [Y/n] ',
E     + )
----------------------------- Captured stdout call -----------------------------
Opening '<Mock name='mock.name' id='123131529489312'>'... afterwards, please unlock the drive and choose a folder on it...
Selected folder is not on a USB drive: '/run/media/user/USB^[[2J'
=========================== short test summary info ============================
FAILED tests/test_submission_key.py::test_exports_to_usb_path_with_space - se...
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii]
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character]
========================= 3 failed, 3 passed in 6.39s ==========================
```

</details>

<details><summary>make lint on this branch</summary>

```text
$ make lint
poetry run ruff format . --diff
80 files already formatted
poetry run ruff check . --output-format=full
All checks passed!
poetry run mypy .
Success: no issues found in 72 source files
./scripts/shellcheck.sh
poetry run zizmor .
2026-12-15T22:46:17.040601Z  WARN zizmor: skipping impostor-commit: can't run without a GitHub API token
2026-12-15T22:46:17.041121Z  WARN zizmor: skipping ref-confusion: can't run without a GitHub API token
2026-12-15T22:46:17.041132Z  WARN zizmor: skipping known-vulnerable-actions: can't run without a GitHub API token
2026-12-15T22:46:17.075366Z  INFO audit: zizmor: 🌈 completed /w/sdw/.github/workflows/openqa-pull-request.yml
2026-12-15T22:46:17.075806Z  INFO audit: zizmor: 🌈 completed /w/sdw/.github/workflows/openqa.yml
2026-12-15T22:46:17.075903Z  INFO audit: zizmor: 🌈 completed /w/sdw/.github/workflows/dependency-review.yml
2026-12-15T22:46:17.076072Z  INFO audit: zizmor: 🌈 completed /w/sdw/.github/workflows/ci.yml
2026-12-15T22:46:17.076247Z  INFO audit: zizmor: 🌈 completed /w/sdw/.github/workflows/nightlies.yml
No findings to report. Good job! (2 ignored, 13 suppressed)
running 3 rules from 1 config .semgrep/saltstack-rules.yml_0
Rules:
- semgrep.saltstack-cmd-script-args-qubes-4-3
- semgrep.saltstack-cmd-wait-discouraged
- semgrep.saltstack-watch-requires-mod-watch
               
               
┌─────────────┐
│ Scan Status │
└─────────────┘
  Scanning 166 files tracked by git with 3 Code rules:
  Scanning 35 files with 3 <multilang> rules.
SCA findings adjustment: No SCA rules to adjust

========================================
Files skipped:
========================================

  Always skipped by Semgrep:

   • <none>

  Skipped by .gitignore:
  (Disable by passing --no-git-ignore)

   • <all files not listed by `git ls-files` were skipped>

  Skipped by .semgrepignore:
  - https://semgrep.dev/docs/ignoring-files-folders-code/#understand-semgrep-defaults

   • tests/__init__.py
   • tests/base.py
   • tests/conftest.py
   • tests/dom0_stubs.py
   • tests/files/example_key.asc
   • tests/files/example_key.asc.malformed
   • tests/files/export_to_device.py
   • tests/files/testconfig.json
   • tests/files/testconfig.json.invalid_environment
   • tests/files/testconfig.json.malformed_onion_key
   • tests/files/testconfig.json.malformedfpr
   • tests/files/testconfig.json.malformedonion
   • tests/files/testconfig.json.mismatched_fpr
   • tests/files/testconfig.json.missing_environment
   • tests/files/testconfig.json.missing_hidserv
   • tests/files/testconfig.json.missing_hidserv_hostname
   • tests/files/testconfig.json.missing_hidserv_key
   • tests/files/testconfig.json.missing_submission_key_fpr
   • tests/files/testconfig.json.missing_vmsize_sd_app
   • tests/files/testconfig.json.missing_vmsize_sd_log
   • tests/files/testconfig.json.missing_vmsizes
   • tests/files/testconfig.json.vmsize_string
   • tests/launcher/__init__.py
   • tests/launcher/conftest.py
   • tests/launcher/fixtures/bad-os-release-file
   • tests/launcher/fixtures/os-release-qubes-4.1
   • tests/launcher/fixtures/os-release-ubuntu
   • tests/launcher/test_notify.py
   • tests/launcher/test_sdw_updater_cli.py
   • tests/launcher/test_sources.py
   • tests/launcher/test_updater.py
   • tests/launcher/test_updaterapp.py
   • tests/launcher/test_util.py
   • tests/markers.py
   • tests/mock_usb.py
   • tests/test_config_types.py
   • tests/test_dom0_rpm_repo.py
   • tests/test_dom0_salt_config.py
   • tests/test_dom0_uninstall.py
   • tests/test_dom0_validate.py
   • tests/test_qubes_vms.py
   • tests/test_rpc_policy.py
   • tests/test_rpc_service_getsecretkeys.py
   • tests/test_securedrop_manage.py
   • tests/test_securedrop_manage_products.py
   • tests/test_securedrop_manage_tails_import.py
   • tests/test_submission_key.py
   • tests/test_vm_sd_admin.py
   • tests/test_vm_sd_admin_usb.py
   • tests/test_vm_sd_app.py
   • tests/test_vm_sd_devices.py
   • tests/test_vm_sd_devices_usb_decryption.py
   • tests/test_vm_sd_gpg.py
   • tests/test_vm_sd_log.py
   • tests/test_vm_sd_proxy.py
   • tests/test_vm_sd_vault.py
   • tests/test_vm_sd_viewer.py
   • tests/test_vm_sys_usb.py
   • tests/test_vms_exist.py
   • tests/test_vms_platform.py
   • tests/vars/sd-app.mimeapps
   • tests/vars/sd-devices.mimeapps
   • tests/vars/sd-proxy.mimeapps
   • tests/vars/sd-viewer.mimeapps

  Skipped by --include patterns:

   • <none>

  Skipped by --exclude patterns:

   • <none>

  Files that couldn't be accessed:

   • <none>

  Skipped by limiting to files smaller than 1000000 bytes:
  (Adjust with the --max-target-bytes flag)

   • <none>

  Partially analyzed due to parsing or internal Semgrep errors

   • <none>

                
                
┌──────────────┐
│ Scan Summary │
└──────────────┘
✅ Scan completed successfully.
 • Findings: 0 (0 blocking)
 • Rules run: 3
 • Targets scanned: 35
 • Parsed lines: ~100.0%
 • Scan skipped: 
   ◦ Files matching .semgrepignore patterns: 64
 • Scan was limited to files tracked by git
Ran 3 rules on 35 files: 0 findings.

A new version of Semgrep is available. See https://semgrep.dev/docs/upgrading
If Semgrep missed a finding, please send us feedback to let us know!
See https://semgrep.dev/docs/reporting-false-negatives/
Not sending pseudonymous metrics since metrics are configured to OFF, registry usage is False, and login status is False
```

</details>

<details><summary>make test-local on this branch</summary>

```text
$ make test-local
xvfb-run poetry run python3 -m pytest --cov-report term-missing --cov=sdw_notify --cov=sdw_updater/ --cov=sdw_util --cov=securedrop_manage -v tests
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.6.0 -- /root/.cache/pypoetry/virtualenvs/securedrop-workstation-dom0-config-ghSawUPD-py3.13/bin/python3
cachedir: .pytest_cache
rootdir: /w/sdw
configfile: pyproject.toml
plugins: anyio-4.14.2, mock-3.15.1, cov-6.0.0
collecting ... collected 531 items
[... the other tests ...]
tests/test_submission_key.py::test_generates_key PASSED                  [ 64%]
tests/test_submission_key.py::test_updates_existing_config PASSED        [ 64%]
tests/test_submission_key.py::test_refuses_overwrite PASSED              [ 65%]
tests/test_submission_key.py::test_exports_to_usb_path_with_space PASSED [ 65%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii] PASSED [ 65%]
tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character] PASSED [ 65%]
[... 553 lines in all omitted here: the other tests and the coverage table; the full output is unit-tests/make-test-local.log in the proof folder ...]
======================= 293 passed, 238 skipped in 7.50s =======================
```

</details>

## Checklist

This change accounts for:
- [x] any necessary RPM packaging updates (no files added or removed)
- [ ] any required documentation (the whole selected folder path must now be printable ASCII)

Models used: finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
