# Title
`Fix crash when a thread finishes during a message box [bug:mid]`

(Priority is a proposal for the priority judge: the issue carries `P: default`, the main GUI tool aborts and loses its window, and QubesOS/qubes-issues#11142 was closed as a duplicate, so more than one user hit it.)

# Target
- Repository: `QubesOS/qubes-manager`, base branch `main` at `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` (upstream head on 2026-12-13 00:30 UTC).
- Commit: `63ea5bd2bb8a142f1cb80309f6cc760f3bb25dfd` (tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270`), author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned: sign with C639016166787AC6 and check that the signed commit has the same tree.
- Bundle: `/srv/qubes-lab/runs/completion-20261212/IF3/bundles/qubes-manager-10996-clear-threads.bundle` (branch `fix/10996-clear-threads`); patch: `/srv/qubes-lab/runs/completion-20261212/IF3/bundles/qubes-manager-10996-clear-threads.patch`.
- Backport: the commit cherry-picks cleanly onto `release4.3` (`1408601c75d5b834044c2025bc1fc8e6604c270f`), which is the code the lab RPM was built from.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md

# PR Body

Qube Manager aborts if a qube operation finishes while the error message of another operation is still open. The usual way to hit it is restarting several qubes when one of them fails to start (QubesOS/qubes-issues#10996, and QubesOS/qubes-issues#11142, which was closed as its duplicate).

`clear_threads()` removes a finished thread from `threads_list` only after its message box is closed. The message box runs a nested event loop, so the `finished` signal of a second thread calls `clear_threads()` again. That call finds the first thread still in the list, shows its message a second time and removes it. When the user closes the first box, `self.threads_list.remove(thread)` raises `ValueError: list.remove(x): x not in list` and PyQt aborts the process.

This change removes the thread from the list before its message is shown, which is the reordering suggested in the issue. Qube Settings has the same method, so it gets the same change.

Tested on a nested Qubes OS 4.3.2 lab (Xen 4.19.6, KSM on at the host) in a real XFCE session on dom0's display, with two throwaway qubes whose start always fails with "Not enough memory":

| Select both qubes, Start/Resume, then OK on each dialog | qubes-manager 4.3.25-1 | 4.3.25 with this change |
|---|---|---|
| First dialog | `Not enough memory to start domain 'e2e-if3-a'` | `Not enough memory to start domain 'e2e-if3-b'` |
| Second dialog | the same `e2e-if3-a` message again | `e2e-if3-a` |
| After the second OK | Qube Manager aborts with `ValueError: list.remove(x): x not in list` | Qube Manager keeps running |

Before: Qube Manager is gone and the traceback is in the terminal it was started from.

![Before: Qube Manager aborted after the second OK](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/shots/10996-before-05-crashed.png)

After: each message was shown once and Qube Manager is still open.

![After: Qube Manager still running after both error messages](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/shots/10996-after-04-manager-still-running.png)

With the change, a single failing start still shows its message, a qube still starts and shuts down from Qube Manager without dialogs, and renaming a qube from Qube Settings still renames it and closes the window. Unit tests: 424 passed, 1 skipped; the two new tests fail on `main` with the same `ValueError`.

Not tested: real hardware (nested lab only), the libxl start failure from the report (the failures here come from a memory setting), and the re-entrant case in Qube Settings, which only its unit test covers.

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

Full record with every screenshot: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md)

Fixes QubesOS/qubes-issues#10996

Written with AI assistance.
