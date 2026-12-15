# Evidence for the revision of #366 (tree 575b1f52, commit 330de294)

```text
## CI on rcdlm/366 7a335589
== checks:tests
tests exit=0 (full log: ci/wt-366-tests.log)
================ 447 passed, 1 skipped, 359 warnings in 40.31s =================
== checks:pylint
Your code has been rated at 10.00/10
pylint exit=0
== mypy
Success: no issues found in 32 source files
mypy exit=0
== checks:black
All done! ✨ 🍰 ✨
122 files would be left unchanged.
black exit=0
######## 366 arm 1: main code + new test (364dc8a + M  qui/tests/test_device_input_warning.py )
(__main__.py:2998): Gtk-WARNING **: 15:12:53.888: Failed to set text '<b>FAKE</b> & "USB" <span foreground="#63a0ff"><b>NEW</b></span>' from markup due to error parsing markup: Error on line 1: Entity
1 failed, 2 warnings in 0.12s
######## 366 arm 2: branch (7a33558 + )
1 passed, 2 warnings in 0.11s
######## 366 arm 3: branch with the fix reverted (7a33558 +  M qui/devices/actionable_widgets.py )
######## 366 arm 3: branch with the fix reverted (7a33558 +  M qui/devices/actionable_widgets.py )
(__main__.py:3346): Gtk-WARNING **: 15:13:01.243: Failed to set text '<b>FAKE</b> & "USB" <span foreground="#63a0ff"><b>NEW</b></span>' from markup due to error parsing markup: Error on line 1: Entity
1 failed, 2 warnings in 0.13s
checks:screenshots wt-main: 1 passed, 6 warnings in 1.08s
checks:screenshots wt-363: 1 passed, 6 warnings in 0.99s
checks:screenshots wt-366: 1 passed, 6 warnings in 1.12s
R2-EXIT=0
```

Live on Qubes OS 4.3.2 (nested lab: KSM off in its dom0, on in the KVM host underneath; official 4.3.26 RPM, 4.3.26 plus the identical hunks, official again), run 2 at 15:14-15:20 UTC: on the official RPM the row and the submenu header of a device named "Mouse: CHERRY Wireless Mouse & Keyboard" (real usb.ids entry 046a:002a) are empty and the widget logs "Failed to set text ... from markup"; a device named `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span>` shows large red text in the row, the header and the microphone's "Detach from test-usb with ..." row. With the patched RPM the names show as text and the NEW marker still shows. A block device's parent line could not be shown: qubesd fails to list the block device when its parent id has markup characters (qubesdb.Error in qubes/ext/block.py).

```text
Commands (inside the CI container, PYTHONPATH=/w/core-admin-client:/w/core-qrexec; ci/arms.sh and ci/ci.sh in the lane's tmp):
  arm 1: a worktree at main 364dc8a with only the branch's test file checked out, then
         xvfb-run -a python3 -m pytest -p no:cacheprovider -q -s <test id>
  arm 2: the same command in the branch worktree
  arm 3: the branch with the production hunk applied in reverse (git diff origin/main <branch> -- <file> | git apply -R), same command
  container check of main's symptom: a scratch test ((#363 only), not in the committed tree) copied into the main and branch worktrees; it runs the real ProgressPage.perform_update() against a fake qubes-vm-update on PATH that prints 10.0, inf, 50.0 and the result on stderr
The two "fatal: gitfile does not point to a valid repository" lines of the first main baseline come from git rev-parse inside the container: that run mounted the lane's tmp only at /w, so the worktree's .git file pointed to an unmounted path. Later runs mount it at its own path too. The baseline's commit, 364dc8a, is recorded on the host.
```

Proof folder for the live runs: proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r2/ (README, run logs, full-screen screenshots).
