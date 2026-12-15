The updater's details pane can show the log of a different qube than the one highlighted in the list. This fixes both ways that happens. QubesOS/qubes-issues#10117 reports it on 4.2 and 4.3.

The pane is only updated from `row-activated`. With `activate-on-single-click`, GTK moves the selection when the mouse button goes down, but emits `row-activated` only if the button comes up over the same row. A click that slides onto another row before release moves the highlight and leaves the pane on the old qube. That is the "click around quickly" case from the issue.

`row_selected()` also looks the qube up in `vms_to_update` by row number. The progress and summary lists share one `Gtk.ListStore`, so once the summary table is sorted by a column, row numbers stop matching `vms_to_update` and clicking a qube can show another qube's log.

The pane now follows `Gtk.TreeSelection::changed` and takes the row object from column 0 of the model. `row_selected()` only selects the row, which also covers going back from the summary page.

Qubes OS 4.3 is affected, and the commit cherry-picks cleanly onto `release4.3`. It touches the same files as #363 and #365, and `git merge-tree` shows no conflicts with either.

Tested on Qubes OS 4.3.2 in a nested lab (KSM on at the outer host). The first run used the stock `qubes-desktop-linux-manager-4.3.26-1.fc41`; the second used the same version rebuilt from `release4.3` with this commit, installed in dom0 with `rpm -U`. Each run started the updater for two test qubes, then clicked the rows with `xdotool` on dom0's display. The screenshots are full-screen captures of that display. The test qubes failed to start in this lab, so each log only holds the start error, but the header and log still show which qube the pane follows. `xvfb-run ./run-tests.sh` passes with this commit, and both new tests fail on `main` without the fix. Not tested on bare metal or with a separate GuiVM.

| Scenario | Stock 4.3.26 | With this commit |
|---|---|---|
| Press on `test-vm-b`, release over `test-vm-a` | `test-vm-b` highlighted, pane shows `test-vm-a` | pane shows `test-vm-b` |
| Sort the summary table by name (descending), click `test-vm-b` in the top row | back on the progress page, `test-vm-b` highlighted, pane shows `test-vm-a` | pane shows `test-vm-b` |
| Copy details to global clipboard, then Next and Finish | not run | copies the shown log, updater exits cleanly |

Before (stock 4.3.26), after pressing on `test-vm-b` and releasing over `test-vm-a`:

![Stock 4.3.26: test-vm-b is highlighted while the details pane still shows test-vm-a](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/01-before-rapid-click-mismatch.png)

After (with this commit), same clicks:

![With this commit: test-vm-b is highlighted and the details pane shows test-vm-b](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/03-after-rapid-click-synced.png)

<details>
<summary>Sorted summary table: before and after screenshots</summary>

Before (stock 4.3.26): `test-vm-b` is the top row after sorting, and clicking it shows `test-vm-a`.

![Stock 4.3.26: sorted table, test-vm-b highlighted, details pane shows test-vm-a](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/02-before-sorted-summary-mismatch.png)

After (with this commit): clicking the same row shows `test-vm-b`.

![With this commit: sorted table, test-vm-b highlighted, details pane shows test-vm-b](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/04-after-sorted-summary-synced.png)

</details>

<details>
<summary>Before run: versions and clicks with the stock package (the result is in the screenshots)</summary>

```text
$ hostname && cat /proc/sys/kernel/random/boot_id && uname -r && xl info | grep xen_version
dom0
7224ae64-3a36-4d89-9b7f-b443dfecc63f
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
$ rpm -q qubes-core-dom0 python3-qubesadmin qubes-desktop-linux-manager && rpm -V qubes-desktop-linux-manager
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
2ee0f0ab4672c4b3eb07f4de1dec6701437722b96645ba1de21eeb848236a2ca  /usr/lib/python3.13/site-packages/qui/updater/progress_page.py
WINDOW_ID=37748743
WINDOW=37748743
X=119
Y=89
WIDTH=1050
HEIGHT=700
SCREEN=0
$ xdotool mousemove 220 226 click 1 && xdotool mousemove 220 258 mousedown 1 mousemove 220 226 mouseup 1

$ xdotool mousemove 185 252 click 1 && sleep 0.4 && xdotool mousemove 185 252 click 1 && sleep 0.4 && xdotool mousemove 185 286 click 1
```

</details>

<details>
<summary>After run: install, versions and clicks with this commit (the result is in the screenshots)</summary>

```text
$ rpm -Uvh --force /root/rpms/qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-desktop-linux-manager-4.3.26-1.p########################################
Cleaning up / removing...
qubes-desktop-linux-manager-4.3.26-1.f########################################
$ rpm -q qubes-desktop-linux-manager && rpm -V qubes-desktop-linux-manager
qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch
736deb37d8ba31c4a9db4417e5891c4a074ad113273578bdfdca4e85de46a9c8  /usr/lib/python3.13/site-packages/qui/updater/progress_page.py
AFTER_WINDOW_ID=37748743
WINDOW=37748743
X=119
Y=89
WIDTH=1050
HEIGHT=700
SCREEN=0
$ xdotool mousemove 220 226 click 1 && xdotool mousemove 220 258 mousedown 1 mousemove 220 226 mouseup 1

$ xdotool mousemove 1089 754 click 1 && sleep 1.2 && xdotool mousemove 185 252 click 1 && sleep 0.4 && xdotool mousemove 185 252 click 1 && sleep 0.4 && xdotool mousemove 185 286 click 1
```

</details>

<details>
<summary>Regression checks with this commit: copy to clipboard and Finish, then open and close the updater</summary>

The second check printed an asyncio `no running event loop` traceback from `qubesadmin.events` when the updater closed. All of its frames are in qubesadmin's event listener, which this commit doesn't touch, but this check wasn't repeated with the stock package.

```text
=== REGRESSION 1: Copy details to global clipboard & Finish clean exit ===
Updating test-vm-b

Start failed: internal error: libxenlight failed to create new domain 'test-vm-b', see /var/log/libvirt/libxl/libxl-driver.log for details

dom0
EXITED_CLEANLY
=== REGRESSION 2: Normal interactive IntroPage launch & window close ===
INTRO_WINDOW_ID=37748743
19111
19114
INTRO_STILL_RUNNING
Task exception was never retrieved
future: <Task finished name='Task-1' coro=<EventsDispatcher.listen_for_events() done, defined at /usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py:127> exception=RuntimeError('no running event loop')>
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py", line 142, in listen_for_events
    self._reader_task = asyncio.create_task(
                        ~~~~~~~~~~~~~~~~~~~^
        self._listen_for_events(vm))
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/tasks.py", line 407, in create_task
    loop = events.get_running_loop()
RuntimeError: no running event loop
<sys>:0: RuntimeWarning: coroutine 'EventsDispatcher._listen_for_events' was never awaited
RuntimeWarning: Enable tracemalloc to get the object allocation traceback
```

</details>

<details>
<summary>Unit tests and linters: the new tests on main without the fix, then the CI commands with it</summary>

```text
# Fedora 41 container, commands from .gitlab-ci.yml; Python 3.13.9, pytest 8.3.4,
# pylint 4.2.0, black 26.12.0, mypy 1.16.0; qubes-core-admin-client 9bd168a and
# qubes-core-qrexec af10573 from main. Output trimmed to the result lines.

$ git checkout main && git checkout <this PR> -- qui/updater/tests/test_progress_page.py
$ PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run -a python3 -m pytest -q qui/updater/tests/test_progress_page.py
E       assert None is <qui.updater.intro_page.UpdateRowWrapper object at 0x71e74d025400>
E       assert <qui.updater.intro_page.UpdateRowWrapper object at 0x71e74ceef9a0> is <qui.updater.intro_page.UpdateRowWrapper object at 0x71e74ceefb60>
FAILED qui/updater/tests/test_progress_page.py::test_selection_changed_updates_details
FAILED qui/updater/tests/test_progress_page.py::test_back_by_row_selection_sorted_model
2 failed, 12 passed, 1 warning in 0.37s

$ git checkout <this PR>
$ PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run -a ./run-tests.sh
================ 448 passed, 1 skipped, 357 warnings in 54.92s =================

$ black -l88 --check .
All done! ✨ 🍰 ✨
122 files would be left unchanged.

$ PYTHONPATH=~/core-admin-client:~/core-qrexec python3 -m pylint --rcfile=.pylintrc qui qubes_config
Your code has been rated at 10.00/10
# (same 10.00/10 on main)

$ mypy
Success: no issues found in 32 source files
```

</details>

Full proof record with the raw logs: [proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/README.md)

Fixes QubesOS/qubes-issues#10117

Written with AI assistance.
