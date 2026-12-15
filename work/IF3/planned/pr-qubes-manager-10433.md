# Title
`Accept dots in the clone name and search fields [bug:low]`

(Priority is a proposal for the priority judge: the issue carries `P: default`, but there is an easy workaround (type over the preselected name, or rename after cloning) and nothing breaks beyond the dialog.)

# Target
- Repository: `QubesOS/qubes-manager`, base branch `main` at `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` (upstream head on 2026-12-13 00:30 UTC).
- Commit: `22379863f46e4d954833424d42fe3b57f62bd2d0` (tree `41c8d2aa8478ff8dd69b3d06f559c151795dce31`), author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned: sign with C639016166787AC6 and check that the signed commit has the same tree.
- Bundle: `/srv/qubes-lab/runs/completion-20261212/IF3/bundles/qubes-manager-10433-name-dot.bundle` (branch `fix/10433-name-dot`); patch: `/srv/qubes-lab/runs/completion-20261212/IF3/bundles/qubes-manager-10433-name-dot.patch`.
- Backport: the commit cherry-picks cleanly onto `release4.3` (`5a7accc7c17b39c33cee9da38b7e8d6ec8cfd7f2`), which is the code the lab RPM was built from.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md

# PR Body

The Clone qube dialog won't let you edit the suggested name when the source qube's name contains a dot (QubesOS/qubes-issues#10433). Qube names may contain dots, but the clone name field and the Qube Manager search box only accept letters, digits, `_` and `-`, so a suggested name such as `my.vm-clone-1` is already invalid. The search box drops a typed dot for the same reason. This change adds `.` to both validators.

Some edits seemed to work in the issue because of how `QLineEdit` applies a validator: it rolls back an edit that makes the text invalid only when the text was valid before. `CloneVMDlg` fills in the suggested name before it sets the validator, so the field starts out counted as valid and every later keystroke that keeps the dot is undone. Typing straight over the preselected name replaces it with a valid one, so that path works.

Tested on a nested Qubes OS 4.3.2 lab (Xen 4.19.6, KSM on at the host) in a real XFCE session on dom0's display, cloning a throwaway qube named `e2e-if3.dot`:

| Step | qubes-manager 4.3.25-1 | 4.3.25 with this change |
|---|---|---|
| Click at the end of the suggested name, Backspace 7 times, type `copy` | stays `e2e-if3.dot-clone-1` | `e2e-if3.dot-copy`, and OK creates the clone |
| Type `e2e-if3.` in the Qube Manager search box | `e2e-if3` | `e2e-if3.` |

Before: the name is unchanged after Backspace and typing.

![Before: the suggested clone name did not change](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/shots/10433-before-04-edit-refused.png)

After: the same keys edit the name.

![After: the clone name was edited to e2e-if3.dot-copy](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/shots/10433-after-02-name-edited.png)

With the change, typing over the preselected name still works, and spaces, `/` and `+` are still refused. Qube Settings uses the same pattern on its name field, but that field is always disabled (renaming goes through a separate dialog), so it is left alone. Unit tests: 424 passed, 1 skipped; the two new tests fail on `main`.

Not tested on real hardware (nested lab only).

<details><summary>Before: stock qubes-manager 4.3.25-1, the clone name cannot be edited, the search box drops the dot</summary>

```
## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-13T00:02:31Z
qubes-manager-4.3.25-1.fc41.noarch
rpm -V qubes-manager: clean
/usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py:82:                "[a-zA-Z0-9_-]*",
/usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py:804:                "[a-zA-Z0-9_-]*",
e2e-if3.dot|Halted|AppVM
qube manager window: 75497481
terminal window: 73400323
## 2026-12-13T00:03:09Z right-click e2e-if3.dot
## 2026-12-13T00:03:27Z click Clone qube
clone dialog: 75497560
Window 75497560
  Position: 328,272 (screen: 0)
  Geometry: 616x238
## 2026-12-13T00:03:48Z click at end of the name field, BackSpace x7, type 'copy'
## 2026-12-13T00:04:11Z Cancel the clone dialog, then type 'e2e-if3.' in the search box
## qvm-ls after cancel (no clone expected):
e2e-if3-a
e2e-if3-b
e2e-if3.dot
## 2026-12-13T00:06:52Z close Qube Manager (Ctrl+Q) and the terminal
XGetWindowProperty[_NET_WM_DESKTOP] failed (code=1)
(qubes-qube-manager exited)
terminal output:
```

</details>


<details><summary>After: qubes-manager 4.3.25 + this commit, the name is edited and the clone is created</summary>

```
## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-13T00:16:50Z
88041fcda36d5fa5891b1909fcb011043cb8e1eeab1ea8bb9efd39984003fc94  /root/completion-20261212/IF3/rpms/qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm
Cleaning up / removing...
qubes-manager-4.3.25-1.0.if3.10996.fc4########################################
qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch
/usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py:82:                "[a-zA-Z0-9_.-]*",
/usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py:804:                "[a-zA-Z0-9_.-]*",
1214-                            msg)
1215-
1216:                self.threads_list.remove(thread)
qube manager window: 75497481
## 2026-12-13T00:17:06Z right-click e2e-if3.dot, Clone qube
clone dialog: 75497560
Window 75497560
  Position: 328,272 (screen: 0)
  Geometry: 616x238
## 2026-12-13T00:17:36Z click at end of the name field, BackSpace x7, type copy
## 2026-12-13T00:17:40Z click OK (clone)
clone check after ~2s:
e2e-if3.dot|Halted|AppVM|fedora-44-xfce|green
e2e-if3.dot-copy|Halted|AppVM|fedora-44-xfce|green
75497479 Qube Manager Window 75497479   Position: 4,55 (screen: 0)   Geometry: 1280x520 
75497560 Clone qube Window 75497560   Position: 328,272 (screen: 0)   Geometry: 616x238 
75497576 Success Window 75497576   Position: 493,317 (screen: 0)   Geometry: 279x101 
## 2026-12-13T00:18:15Z click OK on Success
## 2026-12-13T00:18:17Z type e2e-if3. in the search box
```

</details>


<details><summary>Regression with this commit: typing over the selection, invalid characters, Cancel</summary>

```
## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-13T00:18:20Z
qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch
## R1: clear search (Escape), clone dialog for e2e-if3-a, type a name over the selection, then try invalid characters
## 2026-12-13T00:18:50Z Clone qube for e2e-if3-a; type e2e-if3-new over the preselected name
## 2026-12-13T00:18:55Z type " x/y+z" at the end (space, slash and plus must be refused)
## 2026-12-13T00:18:57Z Cancel
qubes named e2e-if3*:
e2e-if3-a
e2e-if3-c
e2e-if3.dot
e2e-if3.dot-copy
75497479 Qube Manager
```

</details>


<details><summary>Unit tests: main + only the new tests (fail), then the full suite with the change</summary>

```
## host: <lab-host> boot_id=f5499e3c-8777-430a-b19c-e05bdad32330 2026-12-13T00:06:07Z
## ci.sh origin/main B-tests.patch qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot
core-admin-client 9bd168a0688eb48ff711a45994b393adcb1d9945 Mon Dec 7 20:40:39 2026 +0100
linux-utils 3272160ced6ab83cdb43549c19b9e0c049f52e13 Wed Dec 9 08:48:39 2026 +0100
qubes-manager 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b Merge remote-tracking branch 'origin/pr/477'

collecting ... collected 2 items

qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot FAILED   [ 50%]
qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot FAILED   [100%]

=================================== FAILURES ===================================
__________________________ test_08_edit_name_with_dot __________________________

qapp = <PyQt6.QtWidgets.QApplication object at 0x7bed59139590>
test_qubes_app = <qubesadmin.tests.mock_app.MockQubesComplete object at 0x7bed591f0ad0>
qtbot = <pytestqt.qtbot.QtBot object at 0x7bed591f1400>

    def test_08_edit_name_with_dot(qapp, test_qubes_app, qtbot):
        # qube names may contain dots, so the suggested clone name can too
        test_qubes_app._qubes["test.dot"] = MockQube(
            name="test.dot", qapp=test_qubes_app, template="fedora-36")
        test_qubes_app.update_vm_calls()
        clone_dlg = clone_vm.CloneVMDlg(
            qapp, test_qubes_app, src_vm=test_qubes_app.domains["test.dot"])
        assert clone_dlg.name.text() == 'test.dot-clone-1'
    
        clone_dlg.name.end(False)
        qtbot.keyClicks(clone_dlg.name, '0')
    
>       assert clone_dlg.name.text() == 'test.dot-clone-10'
E       AssertionError: assert 'test.dot-clone-1' == 'test.dot-clone-10'
E         
E         - test.dot-clone-10
E         ?                 -
E         + test.dot-clone-1

qubesmanager/tests/test_clone_vm.py:226: AssertionError
____________________________ test_237_searchbox_dot ____________________________

qubes_manager = <qubesmanager.qube_manager.VmManagerWindow object at 0x7bed58e30230>
qtbot = <pytestqt.qtbot.QtBot object at 0x7bed58db7890>

    def test_237_searchbox_dot(qubes_manager, qtbot):
        # qube names may contain dots
        qtbot.keyClicks(qubes_manager.searchbox, 'sys.')
    
>       assert qubes_manager.searchbox.text() == 'sys.'
E       AssertionError: assert 'sys' == 'sys.'
E         
E         - sys.
E         ?    -
E         + sys

qubesmanager/tests/test_qube_manager.py:748: AssertionError
=========================== short test summary info ============================
FAILED qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot - AssertionError: assert 'test.dot-clone-1' == 'test.dot-clone-10'
  
  - test.dot-clone-10
  ?                 -
  + test.dot-clone-1
FAILED qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot - AssertionError: assert 'sys' == 'sys.'
  
  - sys.
  ?    -
  + sys
============================== 2 failed in 0.42s ===============================
PYTEST_RC=1
## exit 0 2026-12-13T00:06:12Z

## main 55a87fe, full suite:
======================= 422 passed, 1 skipped in 54.38s ========================
PYTEST_RC=0

## this commit, full suite:
qubes-manager 22379863f46e4d954833424d42fe3b57f62bd2d0 Accept dots in the clone name and search fields
qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot PASSED   [  9%]
qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot PASSED   [ 19%]
======================= 424 passed, 1 skipped in 55.30s ========================
PYTEST_RC=0
```

</details>

Full record with every screenshot: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md)

Fixes QubesOS/qubes-issues#10433

Written with AI assistance.
