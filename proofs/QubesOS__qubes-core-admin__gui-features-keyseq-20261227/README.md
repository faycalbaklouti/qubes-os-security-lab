# A qube restored from an untrusted backup can turn off dom0's GUI protections [sec:mid]

This record covers the fixes for [QubesOS/qubes-issues#11501](https://github.com/QubesOS/qubes-issues/issues/11501) and the PRs [QubesOS/qubes-core-admin#1071](https://github.com/QubesOS/qubes-core-admin/pull/1071) and [QubesOS/qubes-core-admin-client#578](https://github.com/QubesOS/qubes-core-admin-client/pull/578). The author of an untrusted backup restored in paranoid mode, or a ManagementVM with delegated Admin API rights, controls the GUI daemon features and the guivm property of the qube it manages. Nothing in dom0 checks them. Those settings relax dom0's protections for the qube, and a key sequence with no modifier makes an ordinary keypress run the clipboard copy or paste shortcut. Live Qubes OS 4.3.2 dom0 checks, unit tests and a virtual X display run confirmed both missing checks. The dom0 change restricts who can set the features and guivm. The client change makes the key sequence validator require a modifier.

## Setup

### QubesOS/qubes-core-admin

| Item | Value |
|---|---|
| Base | `origin/main` at `8e45f31d198d5e70a991e77ab38395ea60424ada`, tree `b02de1a9186028ebc5aa2548dac1b26e0ff15b00` |
| Commit 1 (production fix) | `daa7d352f40f06b14efeb0cba892b91dacc44ca4`, tree `b6af8f2c1cab16246782825875df6705f3dbaa0e` |
| Commit 2 (tests) | `68e56019c624cdef77911c5354a78c484d4abe22`, tree `76818c3f0e8c14f3730132d7dd4c5509501c3923` |
| Branch | `fix/protect-gui-daemon-features` |
| Release branch | `origin/release4.3` at `315b21a3a51e7ff2333a7ccccf533ffcb069d481` |

### QubesOS/qubes-core-admin-client

| Item | Value |
|---|---|
| Base | `origin/main` at `e25f8150ed9631953c43d79fd1939bcd8ce3d510`, tree `ededa56114dba30594aa56cba25cf0c890939c7d` |
| Commit 1 (production fix) | `33f8e1ec5a2a82bbbd98fe2d6252733956653e59`, tree `051fe09b93fed34a6e97a91c34d088e730704495` |
| Commit 2 (tests) | `4d29d31f99e0b52c4071d5f65b4835a58cb823d1`, tree `c36a62dcb41696082ea3f07ddfa1fa85ea89688c` |
| Branch | `fix/require-key-sequence-modifier` |
| Release branch | `origin/release4.3` at `57a4b6c6baff05217abf071452da141e5a800f33` |

All four commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no trailers. In qubes-core-admin, Commit 1 adds 48 lines to `qubes/ext/gui.py` and Commit 2 adds 94 lines to `qubes/tests/ext_gui.py`. In qubes-core-admin-client, Commit 1 adds 19 lines to `qubesadmin/tools/qvm_start_daemon.py` and removes 4. Commit 2 adds 47 lines to `qubesadmin/tests/tools/qvm_start_daemon.py`.

<details><summary>Files</summary>

- `patches-admin/0001-gui-restrict-GUI-daemon-overrides-to-AdminVM-and-Gui.patch`
- `patches-admin/0002-tests-cover-GUI-feature-and-guivm-permission-handler.patch`
- `patches-client/0001-qvm-start-daemon-require-modifier-for-key-sequences.patch`
- `patches-client/0002-tests-cover-key-sequence-modifier-and-invalid-int-fe.patch`
- `live-admin-4.3.2.log`
- `live-client-4.3.2.log`
- `review-r2-gemini-neon.md`
- `review-r3-gemini-neon.md`

</details>

## What breaks

The restore policy in qubes-core-admin lets the restore helper set any feature and any property on the restored qube:

https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes-rpc-policy/85-admin-backup-restore.policy#L18-L20

```text
admin.vm.feature.Set            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
admin.vm.firewall.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
admin.vm.property.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
```

Nothing in dom0 checks the 13 GUI daemon features below or the guivm property. The feature denylist in the admin extension refuses every caller including dom0 and names none of them:

https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes/ext/admin.py#L30-L35

```python
PROHIBITED_FEATURES = [
    "deferred-netvm-original",
    "preload-dispvm",
    "preload-dispvm-completed",
    "preload-dispvm-in-progress",
]
```

These are the 13 features that `qvm-start-daemon` passes to `qubes-guid`:

```text
gui-allow-fullscreen
gui-override-redirect-protection
gui-override-redirect
gui-secure-copy-sequence
gui-secure-paste-sequence
gui-allow-utf8-titles
gui-max-clipboard-size
gui-max-clipboard-image-size
gui-events-max-delay
gui-windows-count-limit
gui-startup-timeout
gui-trayicon-mode
gui-window-background-color
```

In qubes-core-admin-client, the key sequence validator checks only the modifiers that are present, so a bare key, a Shift-only sequence and a bare modifier key all pass:

https://github.com/QubesOS/qubes-core-admin-client/blob/e25f8150ed9631953c43d79fd1939bcd8ce3d510/qubesadmin/tools/qvm_start_daemon.py#L59-L77

```python
    while "-" in sequence:
        modifier, sequence = sequence.split("-", 1)
        if not modifier.lower() in [
            "shift",
            "ctrl",
            "alt",
            "mod1",
            "mod2",
            "mod3",
            "mod4",
        ]:
            return False
    try:
        display = Display()
        result = display.keysym_to_keycode(XK.string_to_keysym(sequence))
        display.close()
        return result != X.NoSymbol
    except DisplayConnectionError:
        return False
```

A non-integer value for a numeric feature raises `ValueError` instead of being ignored with a warning:

https://github.com/QubesOS/qubes-core-admin-client/blob/e25f8150ed9631953c43d79fd1939bcd8ce3d510/qubesadmin/tools/qvm_start_daemon.py#L224-L225

```python
        elif kind == "int":
            value = int(feature_value)
```

The guid accepts a sequence with no modifier too, because its parse function starts the modifier mask at 0. The function is `parse_key_sequence()` in `gui-daemon/xside.c`. Its default shortcuts are `Ctrl-Shift-c` and `Ctrl-Shift-v`.

Qubes OS 4.3 has the same code. On `origin/release4.3` the client Commit 1 applies as is. The dom0 Commit 1 does not, because `qubes/ext/gui.py` orders its methods differently there. Its second hunk needs another insertion point.

<details><summary>Release branch check</summary>

```text
$ cd release-branch && git apply --check ../patches-admin/0001-gui-restrict-GUI-daemon-overrides-to-AdminVM-and-Gui.patch 2>&1
error: patch failed: qubes/ext/gui.py:233
error: qubes/ext/gui.py: patch does not apply
```

```text
$ cd release-branch && git apply --check ../patches-client/0001-qvm-start-daemon-require-modifier-for-key-sequences.patch 2>&1 && echo applies
applies
```

</details>

## The fix

The dom0 change adds two handlers to the GUI extension.

| Handler | Admin API calls | Refuses unless the caller is |
|---|---|---|
| `on_feature_set_or_remove` | `admin.vm.feature.Set` and `Remove` for the 13 features | dom0 or the target's own GuiVM |
| `on_property_set_or_reset` | `admin.vm.property.Set` and `Reset` for `guivm` | dom0 |

Without the second handler, a caller could make itself the target's GuiVM and then pass the feature check. The `gui` and `gui-emulated` features are not in the list, so headless and HVM restores keep working. The denylist in `qubes/ext/admin.py` refuses every caller. The check lives in the GUI extension instead, which owns these settings and still lets dom0 set them.

The client change requires at least one of Ctrl, Alt, Mod1, Mod3 or Mod4 in a key sequence, the modifiers `qubes-guid` checks besides Shift. It rejects the standard modifier keysyms as the trigger key, which are `0xFFE1` to `0xFFEE`. The key name stays case-sensitive, like in `qubes-guid`. A failing sequence and a non-integer numeric feature take the existing path. That path logs the invalid feature and leaves the option out of the daemon configuration.

After the dom0 change, a paranoid-mode restore will log an error for each refused feature or guivm value and carry on, because `qvm-backup-restore` catches the error and logs it. The restored qube keeps its default GUI settings.

## Verification

All commands ran on Linux 6.8.0 x86_64 with Python 3.12.3, pytest 7.4.4, pylint 4.2.1, black 26.12.0, mypy 2.5.0 and python-xlib 0.33, with bytecode writing disabled. The client tests ran under `xvfb-run`. In each trace, the directory name tells which tree was tested.

| Directory | Contents |
|---|---|
| `base-with-tests` | the base commit with the new test file |
| `commit1-only` | the production commit alone |
| `branch-head` | the branch tip |
| `patch-replay` | a fresh clone of the base commit with both patches applied by `git am` |
| `release-branch` | a checkout of `release4.3` |

### qubes-core-admin

<details><summary>Before the fix: base commit with the new tests</summary>

```text
$ cd base-with-tests && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -q --tb=line -p no:cacheprovider -W ignore::DeprecationWarning qubes/tests/ext_gui.py 2>&1
..............FFFFFFF                                                    [100%]
=================================== FAILURES ===================================
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:200: AttributeError: module 'qubes.ext.gui' has no attribute 'PROTECTED_FEATURES'
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:191: AttributeError: 'GUI' object has no attribute 'on_feature_set_or_remove'
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:191: AttributeError: 'GUI' object has no attribute 'on_feature_set_or_remove'
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:191: AttributeError: 'GUI' object has no attribute 'on_feature_set_or_remove'
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:194: AttributeError: 'GUI' object has no attribute 'on_property_set_or_reset'. Did you mean: 'on_property_pre_reset'?
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:194: AttributeError: 'GUI' object has no attribute 'on_property_set_or_reset'. Did you mean: 'on_property_pre_reset'?
/tmp/w/admin/base-with-tests/qubes/tests/ext_gui.py:194: AttributeError: 'GUI' object has no attribute 'on_property_set_or_reset'. Did you mean: 'on_property_pre_reset'?
=========================== short test summary info ============================
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_000_protected_features_denied
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_001_admin_and_guivm_allowed
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_002_unprotected_features_allowed
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_003_headless_and_no_guivm_dest
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_004_guivm_property_denied
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_005_guivm_property_adminvm_allowed
FAILED qubes/tests/ext_gui.py::TC_72_GuiFeaturePermission::test_006_other_properties_allowed
7 failed, 14 passed in 0.93s
```

</details>

<details><summary>First commit alone</summary>

```text
$ cd commit1-only && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -q --tb=line -p no:cacheprovider -W ignore::DeprecationWarning qubes/tests/ext_gui.py 2>&1
..............                                                           [100%]
14 passed in 0.50s
```

</details>

<details><summary>After the fix: branch head tests</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -q --tb=line -p no:cacheprovider -W ignore::DeprecationWarning qubes/tests/ext_gui.py 2>&1
.....................                                                    [100%]
21 passed in 0.98s
```

</details>

<details><summary>Neighboring tests</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -q --tb=line -p no:cacheprovider -W ignore::DeprecationWarning qubes/tests/ext_admin.py 2>&1
....                                                                     [100%]
4 passed in 0.23s
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 python3 setup.py -q egg_info && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -q --tb=line -p no:cacheprovider -W ignore::DeprecationWarning qubes/tests/api_admin.py -k 'feature or guivm or property' 2>&1 | tail -2
...................................................                      [100%]
51 passed, 254 deselected in 4.30s
```

</details>

<details><summary>Formatting, lint and type check</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 black -l80 --check qubes/ext/gui.py qubes/tests/ext_gui.py 2>&1
All done! ✨ 🍰 ✨
2 files would be left unchanged.
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:../qubes-core-qrexec python3 -m pylint --reports=n qubes/ext/gui.py qubes/tests/ext_gui.py 2>/dev/null

------------------------------------
Your code has been rated at 10.00/10
```

```text
$ cd base-with-tests && PYTHONDONTWRITEBYTECODE=1 python3 -m mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -1
Found 4 errors in 4 files (checked 63 source files)
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 python3 -m mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -1
Found 4 errors in 4 files (checked 63 source files)
```

</details>

<details><summary>Patch replay</summary>

```text
$ cd patch-replay && git am ../patches-admin/0001-gui-restrict-GUI-daemon-overrides-to-AdminVM-and-Gui.patch ../patches-admin/0002-tests-cover-GUI-feature-and-guivm-permission-handler.patch 2>&1
Applying: gui: restrict GUI daemon overrides to AdminVM and GuiVM
Applying: tests: cover GUI feature and guivm permission handlers
```

```text
$ cd patch-replay && git log --format='%T %an <%ae> %s' -2
76818c3f0e8c14f3730132d7dd4c5509501c3923 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> tests: cover GUI feature and guivm permission handlers
b6af8f2c1cab16246782825875df6705f3dbaa0e faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> gui: restrict GUI daemon overrides to AdminVM and GuiVM
```

```text
$ cd branch-head && git log --format='%T %an <%ae> %s' -2
76818c3f0e8c14f3730132d7dd4c5509501c3923 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> tests: cover GUI feature and guivm permission handlers
b6af8f2c1cab16246782825875df6705f3dbaa0e faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> gui: restrict GUI daemon overrides to AdminVM and GuiVM
```

```text
$ cd branch-head && git diff --check 8e45f31d198d5e70a991e77ab38395ea60424ada..HEAD && echo clean
clean
```

</details>

### qubes-core-admin-client

<details><summary>Validator before and after</summary>

```text
$ cd base-with-tests && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages xvfb-run -a python3 -c "from qubesadmin.tools.qvm_start_daemon import validator_key_sequence as v; print([(s, v(s)) for s in ('Return', 'space', 'Shift-A', 'Control_L', 'Ctrl-Shift_L', 'Ctrl-return', 'Ctrl-Shift-C', 'Mod4-v', 'none')])"
[('Return', True), ('space', True), ('Shift-A', True), ('Control_L', True), ('Ctrl-Shift_L', True), ('Ctrl-return', False), ('Ctrl-Shift-C', True), ('Mod4-v', True), ('none', True)]
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages xvfb-run -a python3 -c "from qubesadmin.tools.qvm_start_daemon import validator_key_sequence as v; print([(s, v(s)) for s in ('Return', 'space', 'Shift-A', 'Control_L', 'Ctrl-Shift_L', 'Ctrl-return', 'Ctrl-Shift-C', 'Mod4-v', 'none')])"
[('Return', False), ('space', False), ('Shift-A', False), ('Control_L', False), ('Ctrl-Shift_L', False), ('Ctrl-return', False), ('Ctrl-Shift-C', True), ('Mod4-v', True), ('none', True)]
```

</details>

<details><summary>Before the fix: base commit with the new tests</summary>

```text
$ cd base-with-tests && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages xvfb-run -a python3 -m unittest qubesadmin.tests.tools.qvm_start_daemon 2>&1 | grep -E '^(FAIL|ERROR|Ran |FAILED|OK)'
ERROR: test_074_invalid_int_feature (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_074_invalid_int_feature)
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Return')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='space')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='a')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Shift-A')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Control_L')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Alt_L')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Mod2-A')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Ctrl-Shift_L')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Ctrl-Control_L')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Alt-Shift_L')
FAIL: test_073_key_sequence_requires_modifier (qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui.test_073_key_sequence_requires_modifier) (sequence='Ctrl-Caps_Lock')
Ran 32 tests in 0.820s
FAILED (failures=11, errors=1, skipped=2)
```

</details>

<details><summary>First commit alone and branch head</summary>

```text
$ cd commit1-only && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages xvfb-run -a python3 -m unittest qubesadmin.tests.tools.qvm_start_daemon 2>&1 | grep -E '^(FAIL|ERROR|Ran |FAILED|OK)'
Ran 30 tests in 0.179s
OK (skipped=2)
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages xvfb-run -a python3 -m unittest qubesadmin.tests.tools.qvm_start_daemon 2>&1 | grep -E '^(FAIL|ERROR|Ran |FAILED|OK)'
Ran 32 tests in 0.282s
OK (skipped=2)
```

</details>

<details><summary>Neighboring tests</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages xvfb-run -a python3 -m unittest qubesadmin.tests.features qubesadmin.tests.tools.qvm_features qubesadmin.tests.backup.restore 2>&1 | grep -E '^(FAIL|ERROR|Ran |FAILED|OK)'
Ran 39 tests in 0.047s
OK
```

</details>

<details><summary>Lint and type check</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m pylint --extension-pkg-whitelist=rpm,lxml --reports=n qubesadmin/tools/qvm_start_daemon.py qubesadmin/tests/tools/qvm_start_daemon.py 2>/dev/null

------------------------------------
Your code has been rated at 10.00/10
```

```text
$ cd base-with-tests && PYTHONDONTWRITEBYTECODE=1 python3 -m mypy --ignore-missing-imports qubesadmin/tools/qvm_start_daemon.py 2>&1 | tail -1
Found 77 errors in 12 files (checked 1 source file)
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 python3 -m mypy --ignore-missing-imports qubesadmin/tools/qvm_start_daemon.py 2>&1 | tail -1
Found 77 errors in 12 files (checked 1 source file)
```

</details>

<details><summary>Patch replay</summary>

```text
$ cd patch-replay && git am ../patches-client/0001-qvm-start-daemon-require-modifier-for-key-sequences.patch ../patches-client/0002-tests-cover-key-sequence-modifier-and-invalid-int-fe.patch 2>&1
Applying: qvm-start-daemon: require modifier for key sequences
Applying: tests: cover key sequence modifier and invalid int features
```

```text
$ cd patch-replay && git log --format='%T %an <%ae> %s' -2
c36a62dcb41696082ea3f07ddfa1fa85ea89688c faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> tests: cover key sequence modifier and invalid int features
051fe09b93fed34a6e97a91c34d088e730704495 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> qvm-start-daemon: require modifier for key sequences
```

```text
$ cd branch-head && git log --format='%T %an <%ae> %s' -2
c36a62dcb41696082ea3f07ddfa1fa85ea89688c faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> tests: cover key sequence modifier and invalid int features
051fe09b93fed34a6e97a91c34d088e730704495 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> qvm-start-daemon: require modifier for key sequences
```

```text
$ cd branch-head && git diff --check e25f8150ed9631953c43d79fd1939bcd8ce3d510..HEAD && echo clean
clean
```

</details>

## Live Qubes OS 4.3.2 verification

The live checks ran on a Qubes OS 4.3.2 dom0. Each check applied Commit 1's hunk directly to the installed file and restored the original file afterwards. Neither check rebuilt the RPM or booted `origin/main` live.

### qubes-core-admin

The dom0 package is `qubes-core-dom0-4.3.51-1.fc41.noarch`. The check called the running qubesd over its socket, before and after applying the hunk to the installed GUI extension and restarting qubesd. The installed path was /usr/lib/python3.13/site-packages/qubes/ext/gui.py. The check then restored the pristine file (`fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315`). All three upstream checks passed: code signing, the documentation build and the pull-request integration check. The full unmodified log is `live-admin-4.3.2.log`.

<details><summary>Live Qubes OS 4.3.2 dom0 before/after trace (decisive lines)</summary>

```text
RPM: qubes-core-dom0-4.3.51-1.fc41.noarch
=== BEFORE (stock qubes-core-dom0-4.3.51-1.fc41) ===
  non_admin_set_fullscreen: OK
  non_admin_set_guivm: OK
  non_admin_reset_guivm: OK
  non_admin_set_gui_ok: OK
  non_admin_rm_gui_ok: OK
  dom0_set_fullscreen: OK
  dom0_rm_fullscreen: OK
=== AFTER (Commit 1 hunk applied to live qubesd qubes/ext/gui.py) ===
  non_admin_set_fullscreen: RAW:b''
  non_admin_set_guivm: RAW:b''
  non_admin_reset_guivm: RAW:b''
  non_admin_set_gui_ok: OK
  non_admin_rm_gui_ok: OK
  dom0_set_fullscreen: OK
  dom0_rm_fullscreen: OK
=== qubesd journalctl (AFTER) ===
Dec 28 02:40:45 dom0 qubesd[3942755]: WARNING: permission denied for call b'admin.vm.feature.Set'+b'gui-allow-fullscreen' (b'personal' → b'untrusted') with payload of 1 bytes
Dec 28 02:40:45 dom0 qubesd[3942755]: WARNING: permission denied for call b'admin.vm.property.Set'+b'guivm' (b'personal' → b'untrusted') with payload of 8 bytes
Dec 28 02:40:45 dom0 qubesd[3942755]: WARNING: permission denied for call b'admin.vm.property.Reset'+b'guivm' (b'personal' → b'untrusted') with payload of 0 bytes
=== RESTORE ===
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
qubesd: active
untrusted: CLEAN_FEATURES, guivm=dom0
```

</details>

### qubes-core-admin-client

The dom0 package is `qubes-core-admin-client-4.3.35-1.fc41.noarch`. The check used a live Xorg display `:0` and a live qubesadmin connection. It called the key sequence validator and the option reader before and after applying the hunk to the installed start-daemon module, at /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_start_daemon.py, then restored the pristine file (`9d4ba56dcf88fadff975283e276e7ba7ad03d122a4bc654c1b7c2d82627a189a`). The test features on `personal` were cleaned up on exit. All three upstream checks passed: code signing, the documentation build and the pull-request integration check. The full unmodified log is `live-client-4.3.2.log`.

<details><summary>Live Qubes OS 4.3.2 dom0 before/after trace (decisive lines)</summary>

```text
=== BEFORE (stock qubes-core-admin-client-4.3.35-1.fc41) ===
  validator_key_sequence('Return'): True
  validator_key_sequence('a'): True
  validator_key_sequence('Shift-a'): True
  validator_key_sequence('Control_L'): True
  validator_key_sequence('Ctrl-Shift_L'): True
  validator_key_sequence('Ctrl-Shift-c'): True
  validator_key_sequence('Mod4-v'): True
  validator_key_sequence('none'): True
  validator_key_sequence('disable'): True
  retrieve_gui_daemon_options(Return, notanint): RAISED ValueError: invalid literal for int() with base 10: 'notanint'
  retrieve_gui_daemon_options(Ctrl-Shift-c): OK copy='Ctrl-Shift-c'
=== AFTER (Commit 1 hunk applied to live qvm_start_daemon.py) ===
  validator_key_sequence('Return'): False
  validator_key_sequence('a'): False
  validator_key_sequence('Shift-a'): False
  validator_key_sequence('Control_L'): False
  validator_key_sequence('Ctrl-Shift_L'): False
  validator_key_sequence('Ctrl-Shift-c'): True
  validator_key_sequence('Mod4-v'): True
  validator_key_sequence('none'): True
  validator_key_sequence('disable'): True
2026-12-28 01:57:50,072 - qvm-start-daemon - ERROR - personal: Ignoring invalid feature:
gui-secure-copy-sequence=Return
2026-12-28 01:57:50,072 - qvm-start-daemon - ERROR - personal: Ignoring invalid feature:
gui-secure-copy-sequence=Return
2026-12-28 01:57:50,072 - qvm-start-daemon - ERROR - personal: Ignoring invalid feature:
gui-secure-copy-sequence=Return
2026-12-28 01:57:50,135 - qvm-start-daemon - ERROR - personal: Ignoring invalid feature:
gui-max-clipboard-size=notanint
2026-12-28 01:57:50,135 - qvm-start-daemon - ERROR - personal: Ignoring invalid feature:
gui-max-clipboard-size=notanint
2026-12-28 01:57:50,135 - qvm-start-daemon - ERROR - personal: Ignoring invalid feature:
gui-max-clipboard-size=notanint
  retrieve_gui_daemon_options(Return, notanint): OK copy=None max_clip=None
  retrieve_gui_daemon_options(Ctrl-Shift-c): OK copy='Ctrl-Shift-c'
RESTORED_PRISTINE_SHA: 9d4ba56dcf88fadff975283e276e7ba7ad03d122a4bc654c1b7c2d82627a189a
```

</details>

### Independent review

The review of the dom0 change called the real Admin API handlers with the shipped restore policy loaded. A restore-helper caller was refused for all 13 features and for guivm. Dom0 was allowed, and a GuiVM could change the 13 features of its own qubes but not guivm. The `gui` and `gui-emulated` features and unrelated properties stayed open.

The guivm handler exists because of an earlier finding. Without it, the restore helper could set the guivm of the restored qube to itself, and every protected feature was then allowed. A review reproduced that against the real Admin API. The final review re-ran the same calls against the finished change, where both the set and the reset of guivm were refused and the guivm stayed dom0.

The review of the client change compared the validator with libX11 for all 364 names in `Xlib.XK` and for a 78-case matrix under a virtual display, and found no mismatch. It also cleared the Shift, Lock, Control, Mod1 and Mod4 modifier mappings. Every modifier key stayed rejected, and `Ctrl-Shift-C` stayed valid. The two review notes are listed under Files.

## What was not done

No full paranoid-mode backup restore ran on a Qubes OS 4.3.2 dom0, and no live `qvm-start-daemon` process started against a restored qube. The live dom0 checks applied Commit 1's hunk directly to the installed files and called the running `qubesd` or the installed client module, without rebuilding the RPM or booting `origin/main` live. The unit tests still use mock callers instead of a running `qubesd`, and the restore-error logging path was not observed in a full restore. The notification a user sees for a rejected key sequence was not observed either.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery and initial analysis | Gemini 4 Carbon |
| Triage and deduplication | Gemini 4 Neon |
| Fix and test code, three rounds | Claude Sonnet 5.6 |
| Independent code and patch-replay review, three rounds | Gemini 4 Neon |
| Verification traces, issue, PR and proof text | Claude Sonnet 5.6, Claude Sonnet 5.5 |
| Independent prose review | Gemini 4 Neon |

The text session ran its first 32 assistant turns on Claude Sonnet 5.6. In those turns it read the evidence, ran the test arms, linters, type checks and patch replays. Two HTTP 503 provider errors then moved it to Claude Sonnet 5.5, which ran the remaining checks, captured the final scratch traces and wrote every file here. The tool that runs these sessions also ran a small background model (GPT 6 Luna Fast) for memory notes in some of the runs above. It wrote no code or text and changed no files. No step was checked by hand.

</details>

Written with AI assistance: Gemini 4 Carbon found it, Gemini 4 Neon triaged and reviewed it, and Claude Sonnet 5.6 and 5.5 wrote the fixes and text, with no step checked by hand.
