Qube Manager can show the same error twice and crash when you start or restart several qubes at once and one fails. The error dialog runs a nested event loop. If another thread finishes while it's open, `clear_threads()` shows the first thread's message again and tries to remove that thread twice.

Remove the finished thread from the list before showing its message, in both Qube Manager and Qube Settings.

<details><summary><strong>Testing and verification</strong></summary>

Tested on Qubes OS 4.3.2 in a virtual machine with scripted mouse and keyboard input and two qubes configured to request more memory than available. On stock qubes-manager 4.3.25-1, both starts failed, and Qube Manager showed the first error twice and aborted after the second OK.

![Before: after the second OK, Qube Manager is gone and its terminal shows the ValueError traceback](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/shots/10996-before-05-crashed.png)

With the fix applied to 4.3.25, each error showed once and Qube Manager kept running.

![After: Qube Manager is still running after both error messages](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/shots/10996-after-04-manager-still-running.png)

With the fix, a single failed start showed one error, a qube started and shut down, and Qube Settings renamed a qube. The reported libxl error wasn't reproduced. Only the unit test covers the nested call in Qube Settings.

Full logs and all screenshots: [proof page](PROOF_URL)

</details>

<details><summary>Before: stock qubes-manager 4.3.25-1, two qubes fail to start, Qube Manager aborts</summary>

```
qubes-manager-4.3.25-1.fc41.noarch
...
## 2026-12-12T23:59:48Z click Start/Resume
## windows now:
75497490 Qube Manager
75497499 Error starting Qube!
75497502 Error starting Qube!
## 2026-12-13T00:00:11Z click OK on the top dialog
...
## 2026-12-13T00:00:54Z click OK on the remaining dialog
## qubes-qube-manager process:
(no qubes-qube-manager process)
## qubes-qube-manager stderr (terminal):
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py", line 1216, in clear_threads
    self.threads_list.remove(thread)
    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^
ValueError: list.remove(x): x not in list
```

</details>

<details><summary>After: qubes-manager 4.3.25 with the fix, same steps, each error shown once, no crash</summary>

```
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
...
9001 /usr/bin/python3 /usr/bin/qubes-qube-manager
## qubes-qube-manager stderr (terminal):
(empty)
```

</details>

<details><summary>Regression with the fix: one failing start, normal start and shutdown, rename from Qube Settings</summary>

```
## R1: single failing qube (<qube-a> only)
75497479 Qube Manager
75497506 Error starting Qube!
## click OK
75497479 Qube Manager
...
## R2: normal start of <qube-d>, then Shutdown (2026-12-13T00:10:20Z)
running after ~6s: <qube-d>|Transient
## click Shutdown (2026-12-13T00:10:30Z)
## 2026-12-13T00:12:08Z click Yes in Qube Shutdown Confirmation
after shutdown: <qube-d>|Halted
...
## R3: Qube Settings rename (settings.py clear_threads path) 2026-12-13T00:14:44Z
...
## click Rename 2026-12-13T00:15:18Z
## replace the name: ctrl+a, type <qube-c>, Return
...
qvm-ls: error: no such domain: '<qube-b>'
75497479 Qube Manager
qubes-qube-manager still running
...
## R3 check: <qube-c>|Halted
```

</details>

<details><summary>Unit tests: the tests commit with the fix commit reverted (fail), then each commit's full suite</summary>

```
## the tests commit with the fix commit reverted
E               ValueError: list.remove(x): x not in list
qubesmanager/settings.py:344: ValueError
FAILED qubesmanager/tests/test_qube_manager.py::test_321_clear_threads_nested
FAILED qubesmanager/tests/test_vm_settings.py::test_114_clear_threads_nested[test-vm-set]
2 failed, 1 passed in 1.44s

## the fix commit, full suite
======================= 422 passed, 1 skipped in 59.18s ========================

## the tests commit, full suite
======================= 424 passed, 1 skipped in 59.73s ========================
```

</details>

Fixes QubesOS/qubes-issues#10996

Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.

