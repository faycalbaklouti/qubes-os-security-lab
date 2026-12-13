<details><summary>Before: stock qubes-manager 4.3.25-1, two qubes fail to start, Qube Manager aborts</summary>

```
## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-12T23:57:24Z
## KSM at L0: on (nested lab, mem-merge=on); dom0 xl info:
total_memory           : 14335
free_memory            : 3939
xen_version            : 4.19.6
label                 -  orange
maxmem                -  0
memory                -  40000
netvm                 -  None
template              -  fedora-44-xfce
## CLI start (expected to fail):
Error: Not enough memory to start domain 'e2e-if3-a'

real	0m0.165s
user	0m0.074s
sys	0m0.026s
rc=1
e2e-if3-a|Halted
e2e-if3-b|Halted
ls: cannot access '/home/user/.Xauthority': No such file or directory

## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-12T23:58:49Z
qubes-manager-4.3.25-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
rpm -V qubes-manager: clean
bffa950b09dfb58367c53a5dd1133704c0dac9695261867497ac03e9e0f91f79  /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
f8b1adf4817b33d33d9bc0d6a517957f0625387db5b4e53945d97445606cfbd5  /usr/lib/python3.13/site-packages/qubesmanager/settings.py
91d98f72c6b828d5973caa2547c7db8e4b1b9b00334cea434c68f7ae4f4050c0  /usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py
1216:                self.threads_list.remove(thread)
qube manager window: 75497490
Window 75497490
  Position: 4,55 (screen: 0)
  Geometry: 1280x520
## 2026-12-12T23:59:27Z arrange + select
terminal window: 73400323
## 2026-12-12T23:59:48Z click Start/Resume
## windows now:
75497490 Qube Manager
75497499 Error starting Qube!
75497502 Error starting Qube!
## 2026-12-13T00:00:11Z click OK on the top dialog
## windows now:
75497490 Qube Manager Window 75497490   Position: 4,55 (screen: 0)   Geometry: 1280x520 
75497499 Error starting Qube! Window 75497499   Position: 465,241 (screen: 0)   Geometry: 350x101 
## 2026-12-13T00:00:54Z click OK on the remaining dialog
## qubes-qube-manager process:
(no qubes-qube-manager process)
## windows named Qube Manager:
(none)
## terminal log /tmp/if3-qm-run.log:
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py", line 1216, in clear_threads
    self.threads_list.remove(thread)
    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^
ValueError: list.remove(x): x not in list
## coredumpctl:
Sat 2026-12-12 07:44:53 UTC   33489    0    0 SIGABRT present  /usr/bin/python3.13                         8.4M
Sat 2026-12-12 07:45:01 UTC   33557    0    0 SIGABRT present  /usr/bin/python3.13                         8.5M
Sun 2026-12-13 00:00:57 UTC    7776 1000 1000 SIGABRT present  /usr/bin/python3.13                         8.7M
           PID: 7776 (qubes-qube-mana)
           UID: 1000 (user)
        Signal: 6 (ABRT)
     Timestamp: Sun 2026-12-13 00:00:54 UTC (1min 37s ago)
  Command Line: /usr/bin/python3 /usr/bin/qubes-qube-manager
    Executable: /usr/bin/python3.13
     Owner UID: 0 (root)

## qubes-qube-manager stderr (terminal):
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py", line 1216, in clear_threads
    self.threads_list.remove(thread)
    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^
ValueError: list.remove(x): x not in list
```

</details>

<details><summary>After: qubes-manager 4.3.25 + this commit, same steps, each error shown once, no crash</summary>

```
## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-13T00:07:48Z
97321804d45346f947b483ebfa95fb67c26303fe296528263397d60065c1841b  /root/completion-20261212/IF3/rpms/qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm
qubes-manager-4.3.25-1.0.if3.10996.fc4########################################
Cleaning up / removing...
qubes-manager-4.3.25-1.fc41           ########################################
qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch
b37850589c5d3401416ea27fa2e4a42501df074f606430354891109eab314378  /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
3bb4c743d483903b0299d8bd7fcb0e3d5f6da574b2d6e7769382180a3d6dad25  /usr/lib/python3.13/site-packages/qubesmanager/settings.py
1204-                # event loop that can call this method for another thread
1205:                self.threads_list.remove(thread)
1206-
1207-                if thread.msg:
qube manager window: 75497481
terminal window: 73400323
## 2026-12-13T00:08:05Z select e2e-if3-a and e2e-if3-b
## 2026-12-13T00:08:35Z click Start/Resume
75497479 Qube Manager
75497494 Error starting Qube!
75497497 Error starting Qube!
## 2026-12-13T00:08:40Z click OK on the top dialog
75497479 Qube Manager
75497494 Error starting Qube!
## 2026-12-13T00:08:43Z click OK on the remaining dialog
75497479 Qube Manager
## qubes-qube-manager process:
8984 bash -c echo "[user@dom0 ~]\$ qubes-qube-manager"; qubes-qube-manager 2>&1 | tee /tmp/if3-qm-run3.log; echo "[qubes-qube-manager exited, status ${PIPESTATUS[0]}]"
9001 /usr/bin/python3 /usr/bin/qubes-qube-manager
## terminal log:
## coredumpctl (last 2):
Sat 2026-12-12 07:45:01 UTC   33557    0    0 SIGABRT present  /usr/bin/python3.13                         8.5M
Sun 2026-12-13 00:00:57 UTC    7776 1000 1000 SIGABRT present  /usr/bin/python3.13                         8.7M

## qubes-qube-manager stderr (terminal):
(empty)
```

</details>

<details><summary>Regression with this commit: one failing start, normal start and shutdown, rename from Qube Settings</summary>

```
## host: dom0 boot_id=d9411514-f9fe-493d-b191-a52096c150c8 2026-12-13T00:09:26Z
qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch
## R1: single failing qube (e2e-if3-a only)
75497479 Qube Manager
75497506 Error starting Qube!
## click OK
75497479 Qube Manager
9001 /usr/bin/python3 /usr/bin/qubes-qube-manager
9729 bash -c { pgrep -af /usr/bin/qubes-qube-manager || echo '(qubes-qube-manager not running)'; echo '## terminal log:'; cat /tmp/if3-qm-run3.log; } | tee -a /root/completion-20261212/IF3/regress-10996.log
9753 bash -c { pgrep -af /usr/bin/qubes-qube-manager || echo '(qubes-qube-manager not running)'; echo '## terminal log:'; cat /tmp/if3-qm-run3.log; } | tee -a /root/completion-20261212/IF3/regress-10996.log
## terminal log:
## R2: normal start of e2e-if3.dot, then Shutdown (2026-12-13T00:10:20Z)
running after ~6s: e2e-if3.dot|Transient
## click Shutdown (2026-12-13T00:10:30Z)
## 2026-12-13T00:12:08Z click Yes in Qube Shutdown Confirmation
after shutdown: e2e-if3.dot|Halted
75497479 Qube Manager
9001 /usr/bin/python3 /usr/bin/qubes-qube-manager
## terminal log:
## R3: Qube Settings rename (settings.py clear_threads path) 2026-12-13T00:14:44Z
settings window 75497582
Window 75497582
  Position: 222,55 (screen: 0)
  Geometry: 836x665
## click Rename 2026-12-13T00:15:18Z
## replace the name: ctrl+a, type e2e-if3-c, Return
usage: qvm-ls [--verbose] [--quiet] [--help] [--version] [--all]
              [--exclude EXCLUDE] [--format FORMAT] [--fields FIELD,...]
              [--tree] [--raw-data] [--raw-list] [--disk] [--network]
              [--kernel] [--help-formats] [--help-columns]
              [--class CLASS [CLASS ...]] [--label LABEL [LABEL ...]]
              [--tags TAG [TAG ...]] [--exclude-tags TAG [TAG ...]]
              [--running] [--paused] [--halted]
              [--template-source TEMPLATE [TEMPLATE ...]]
              [--netvm-is NETVM [NETVM ...]] [--internal <y|n>]
              [--servicevm <y|n>] [--pending-update]
              [--features FEATURE=VALUE [FEATURE=VALUE ...]]
              [--prefs PREFERENCE=VALUE [PREFERENCE=VALUE ...]]
              [--sort COLUMN] [--reverse] [--ignore-case] [--spinner]
              [--no-spinner]
              [VMNAME ...]
qvm-ls: error: no such domain: 'e2e-if3-b'
75497479 Qube Manager
qubes-qube-manager still running
## terminal log:
## R3 check: e2e-if3-c|Halted
```

</details>

<details><summary>Input events sent with xdotool (UTC)</summary>

```
2026-12-12T23:59:02.448Z xdotool windowmove 75497490 0 30
2026-12-12T23:59:02.575Z xdotool windowsize 75497490 1280 520
2026-12-12T23:59:27.394Z xdotool windowmove 73400323 0 580
2026-12-12T23:59:27.494Z xdotool windowsize 73400323 1280 218
2026-12-12T23:59:28.561Z xdotool mousemove 80 334 click 1
2026-12-12T23:59:29.211Z xdotool keydown ctrl mousemove 80 364 click 1 keyup ctrl
2026-12-12T23:59:48.047Z xdotool mousemove 222 105 click 1
2026-12-13T00:00:11.233Z xdotool mousemove 763 318 click 1
2026-12-13T00:00:54.753Z xdotool mousemove 763 318 click 1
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
2026-12-13T00:07:10.864Z xdotool windowkill 73400323
2026-12-13T00:08:02.843Z xdotool windowmove 75497481 0 30
2026-12-13T00:08:02.956Z xdotool windowsize 75497481 1280 520
2026-12-13T00:08:03.117Z xdotool windowmove 73400323 0 580
2026-12-13T00:08:03.164Z xdotool windowsize 73400323 1280 218
2026-12-13T00:08:05.225Z xdotool mousemove 80 334 click 1
2026-12-13T00:08:05.873Z xdotool keydown ctrl mousemove 80 364 click 1 keyup ctrl
2026-12-13T00:08:35.221Z xdotool mousemove 222 105 click 1
2026-12-13T00:08:40.678Z xdotool mousemove 763 318 click 1
2026-12-13T00:08:43.732Z xdotool mousemove 763 318 click 1
2026-12-13T00:09:26.313Z xdotool mousemove 80 334 click 1
2026-12-13T00:09:27.592Z xdotool mousemove 222 105 click 1
2026-12-13T00:09:32.805Z xdotool mousemove 763 318 click 1
2026-12-13T00:10:20.619Z xdotool mousemove 80 394 click 1
2026-12-13T00:10:21.929Z xdotool mousemove 222 105 click 1
2026-12-13T00:10:30.414Z xdotool mousemove 418 105 click 1
2026-12-13T00:12:08.378Z xdotool mousemove 718 318 click 1
2026-12-13T00:14:44.402Z xdotool mousemove 80 364 click 1
2026-12-13T00:14:45.698Z xdotool mousemove 546 105 click 1
2026-12-13T00:15:19.006Z xdotool mousemove 835 154 click 1
2026-12-13T00:15:22.462Z xdotool key ctrl+a
2026-12-13T00:15:22.536Z xdotool type --delay 120 e2e-if3-c
2026-12-13T00:15:24.400Z xdotool key Return
2026-12-13T00:16:32.790Z xdotool windowactivate --sync 75497481 key ctrl+q
```

</details>

<details><summary>Unit tests: main + only the new tests (fail), then the full suite with the change</summary>

```
## host: <lab-host> boot_id=f5499e3c-8777-430a-b19c-e05bdad32330 2026-12-13T00:02:06Z
## ci.sh origin/main A-tests.patch qubesmanager/tests/test_qube_manager.py::test_321_clear_threads_nested qubesmanager/tests/test_vm_settings.py::test_114_clear_threads_nested qubesmanager/tests/test_qube_manager.py::test_320_clear_threads
core-admin-client 9bd168a0688eb48ff711a45994b393adcb1d9945 Mon Dec 7 20:40:39 2026 +0100
linux-utils 3272160ced6ab83cdb43549c19b9e0c049f52e13 Wed Dec 9 08:48:39 2026 +0100
qubes-manager 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b Merge remote-tracking branch 'origin/pr/477'

collecting ... collected 3 items

qubesmanager/tests/test_qube_manager.py::test_321_clear_threads_nested FAILED [ 33%]
qubesmanager/tests/test_vm_settings.py::test_114_clear_threads_nested[test-vm-set] FAILED [ 66%]
qubesmanager/tests/test_qube_manager.py::test_320_clear_threads PASSED   [100%]

=================================== FAILURES ===================================
________________________ test_321_clear_threads_nested _________________________

mock_warning = <MagicMock name='warning' id='140137738741344'>
qubes_manager = <qubesmanager.qube_manager.VmManagerWindow object at 0x7f745c1263f0>

    @mock.patch('PyQt6.QtWidgets.QMessageBox.warning')
    def test_321_clear_threads_nested(mock_warning, qubes_manager):
        # a message box runs a nested event loop, which can deliver the finished
        # signal of another thread and call clear_threads() again
        mock_thread_1 = mock.Mock(
            spec=['isFinished', 'msg', 'msg_is_success'],
            msg=("Error", "First"), msg_is_success=False,
            **{'isFinished.return_value': True})
        mock_thread_2 = mock.Mock(
            spec=['isFinished', 'msg', 'msg_is_success'],
            msg=("Error", "Second"), msg_is_success=False,
            **{'isFinished.return_value': True})
    
        def deliver_second_signal(*_args):
            if mock_warning.call_count == 1:
                qubes_manager.clear_threads()
    
        mock_warning.side_effect = deliver_second_signal
        qubes_manager.threads_list = [mock_thread_1, mock_thread_2]
    
>       qubes_manager.clear_threads()

qubesmanager/tests/test_qube_manager.py:1149: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

self = <qubesmanager.qube_manager.VmManagerWindow object at 0x7f745c1263f0>

    def clear_threads(self):
        for thread in self.threads_list:
            if thread.isFinished():
                if self.progress:
                    self.progress.hide()
                    self.progress = None
    
                if thread.msg:
                    (title, msg) = thread.msg
                    if thread.msg_is_success:
                        QMessageBox.information(
                            self,
                            title,
                            msg)
                    else:
                        QMessageBox.warning(
                            self,
                            title,
                            msg)
    
>               self.threads_list.remove(thread)
E               ValueError: list.remove(x): x not in list

qubesmanager/qube_manager.py:1280: ValueError
__________________ test_114_clear_threads_nested[test-vm-set] __________________

mock_warning = <MagicMock name='warning' id='140133353765056'>
settings_fixture = (<qubesmanager.settings.VMSettingsWindow object at 0x7f73561def30>, 'basic', 'test-vm-set')

    @mock.patch("PyQt6.QtWidgets.QMessageBox.warning")
    @pytest.mark.parametrize("settings_fixture", ["test-vm-set"], indirect=True)
    def test_114_clear_threads_nested(mock_warning, settings_fixture):
        # a message box runs a nested event loop, which can deliver the finished
        # signal of another thread and call clear_threads() again
        settings_window, _, _ = settings_fixture
    
        def deliver_second_signal(*_args):
            if mock_warning.call_count == 1:
                settings_window.clear_threads()
    
        mock_warning.side_effect = deliver_second_signal
        settings_window.threads_list = [
            mock.Mock(
                spec=["isFinished", "msg"],
                msg=("Error", text),
                **{"isFinished.return_value": True},
            )
            for text in ("First", "Second")
        ]
    
>       settings_window.clear_threads()

qubesmanager/tests/test_vm_settings.py:853: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

self = <qubesmanager.settings.VMSettingsWindow object at 0x7f73561def30>

    def clear_threads(self):
        for thread in self.threads_list:
            if thread.isFinished():
                if self.progress:
                    self.progress.hide()
                    self.progress = None
    
                if thread.msg:
                    (title, msg) = thread.msg
                    QtWidgets.QMessageBox.warning(self, title, msg)
    
>               self.threads_list.remove(thread)
E               ValueError: list.remove(x): x not in list

qubesmanager/settings.py:344: ValueError
=========================== short test summary info ============================
FAILED qubesmanager/tests/test_qube_manager.py::test_321_clear_threads_nested - ValueError: list.remove(x): x not in list
FAILED qubesmanager/tests/test_vm_settings.py::test_114_clear_threads_nested[test-vm-set] - ValueError: list.remove(x): x not in list
========================= 2 failed, 1 passed in 0.63s ==========================
PYTEST_RC=1
## exit 0 2026-12-13T00:02:11Z

## main 55a87fe, full suite:
======================= 422 passed, 1 skipped in 54.38s ========================
PYTEST_RC=0

## this commit, full suite:
qubes-manager f2bb5a4df5605a9089e747aef1873ba5a0d10949 Fix crash when a qube operation finishes during an error message
qubesmanager/tests/test_qube_manager.py::test_321_clear_threads_nested PASSED [ 21%]
qubesmanager/tests/test_vm_settings.py::test_114_clear_threads_nested[test-vm-set] PASSED [ 68%]
======================= 424 passed, 1 skipped in 54.84s ========================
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
