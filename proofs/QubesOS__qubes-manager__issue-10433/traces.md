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

<details><summary>Input events sent with xdotool (UTC)</summary>

```
2026-12-13T00:02:34.134Z xdotool windowkill 73400323
2026-12-13T00:02:46.341Z xdotool windowmove 75497481 0 30
2026-12-13T00:02:46.450Z xdotool windowsize 75497481 1280 520
2026-12-13T00:03:08.725Z xdotool windowmove 73400323 0 580
2026-12-13T00:03:08.821Z xdotool windowsize 73400323 1280 218
2026-12-13T00:03:09.869Z xdotool mousemove 80 394 click 1
2026-12-13T00:03:10.509Z xdotool click 3
2026-12-13T00:03:27.424Z xdotool mousemove 148 735 click 1
2026-12-13T00:03:48.208Z xdotool mousemove 700 388 click 1
2026-12-13T00:03:48.929Z xdotool key --delay 150 BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace
2026-12-13T00:03:50.089Z xdotool type --delay 150 copy
2026-12-13T00:04:11.978Z xdotool mousemove 892 486 click 1
2026-12-13T00:04:13.697Z xdotool mousemove 222 158 click 1
2026-12-13T00:04:14.399Z xdotool type --delay 150 e2e-if3.
2026-12-13T00:06:52.579Z xdotool windowactivate --sync 75497481 key ctrl+q
2026-12-13T00:16:50.399Z xdotool windowkill 73400323
2026-12-13T00:17:03.697Z xdotool windowmove 75497481 0 30
2026-12-13T00:17:03.811Z xdotool windowsize 75497481 1280 520
2026-12-13T00:17:03.931Z xdotool windowmove 73400323 0 580
2026-12-13T00:17:03.965Z xdotool windowsize 73400323 1280 218
2026-12-13T00:17:06.010Z xdotool mousemove 80 394 click 1
2026-12-13T00:17:06.651Z xdotool click 3
2026-12-13T00:17:08.292Z xdotool mousemove 148 735 click 1
2026-12-13T00:17:36.823Z xdotool mousemove 700 388 click 1
2026-12-13T00:17:37.545Z xdotool key --delay 150 BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace
2026-12-13T00:17:38.700Z xdotool type --delay 150 copy
2026-12-13T00:17:40.241Z xdotool mousemove 806 486 click 1
2026-12-13T00:18:15.470Z xdotool mousemove 720 394 click 1
2026-12-13T00:18:17.773Z xdotool mousemove 222 158 click 1
2026-12-13T00:18:18.458Z xdotool type --delay 150 e2e-if3.
2026-12-13T00:18:20.935Z xdotool key Escape
2026-12-13T00:18:21.989Z xdotool mousemove 80 334 click 1
2026-12-13T00:18:22.759Z xdotool click 3
2026-12-13T00:18:50.034Z xdotool mousemove 148 678 click 1
2026-12-13T00:18:53.357Z xdotool type --delay 120 e2e-if3-new
2026-12-13T00:18:55.405Z xdotool type --delay 150  x/y+z
2026-12-13T00:18:57.211Z xdotool mousemove 892 486 click 1
2026-12-13T00:19:31.370Z xdotool windowactivate --sync 75497481 key ctrl+q
2026-12-13T00:19:48.921Z xdotool windowkill 73400323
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

<details><summary>RPM build and restore</summary>

```
## host: <lab-host> boot_id=f5499e3c-8777-430a-b19c-e05bdad32330 2026-12-13T00:06:36Z
building qubes-manager 4.3.25-1.0.if3.10996 from r4.3/10996-clear-threads 802fcc96d3a567747aeda08924ed626795534ad5 Fix crash when a qube operation finishes during an error message
        Follow the current Python packaging guidelines when building
'/tmp/b/RPMS/noarch/qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm' -> '/w/rpms/qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm'
## rpm build r4.3/10996-clear-threads exit 0
building qubes-manager 4.3.25-1.0.if3.10433 from r4.3/10433-name-dot 5a7accc7c17b39c33cee9da38b7e8d6ec8cfd7f2 Accept dots in the clone name and search fields
        Follow the current Python packaging guidelines when building
'/tmp/b/RPMS/noarch/qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm' -> '/w/rpms/qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm'
## rpm build r4.3/10433-name-dot exit 0
downloaded https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/qubes-manager-4.3.25-1.fc41.noarch.rpm
-rw-r--r-- 1 ubuntu ubuntu 403511 Dec 13 00:06 qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm
-rw-r--r-- 1 ubuntu ubuntu 403833 Dec 13 00:06 qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm
-rw-rw-r-- 1 ubuntu ubuntu 408112 Dec 13 00:06 qubes-manager-4.3.25-1.fc41.noarch.rpm
88041fcda36d5fa5891b1909fcb011043cb8e1eeab1ea8bb9efd39984003fc94  /srv/e2e/if3/work/rpms/qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm
97321804d45346f947b483ebfa95fb67c26303fe296528263397d60065c1841b  /srv/e2e/if3/work/rpms/qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm
cd6dcceca379a270518115811d5aa2709c9619a0db40fa25df22feb40c763676  /srv/e2e/if3/work/stock/qubes-manager-4.3.25-1.fc41.noarch.rpm

## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-13T00:19:49Z
qube manager not running
/root/completion-20261212/IF3/rpms/qubes-manager-4.3.25-1.fc41.noarch.rpm: digests signatures OK
Cleaning up / removing...
qubes-manager-4.3.25-1.0.if3.10433.fc4########################################
qubes-manager-4.3.25-1.fc41.noarch
rpm -V qubes-manager: clean
bffa950b09dfb58367c53a5dd1133704c0dac9695261867497ac03e9e0f91f79  /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
f8b1adf4817b33d33d9bc0d6a517957f0625387db5b4e53945d97445606cfbd5  /usr/lib/python3.13/site-packages/qubesmanager/settings.py
91d98f72c6b828d5973caa2547c7db8e4b1b9b00334cea434c68f7ae4f4050c0  /usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py
2026-12-13T00:07:48Z IF3 start: qubes-manager 4.3.25-1 -> 4.3.25-1.0.if3.10996 (test build)
2026-12-13T00:16:50Z IF3: qubes-manager 4.3.25-1.0.if3.10996 -> 4.3.25-1.0.if3.10433 (test build)
2026-12-13T00:19:49Z IF3 end: qubes-manager back to 4.3.25-1.fc41 (official RPM), rpm -V clean
```

</details>
