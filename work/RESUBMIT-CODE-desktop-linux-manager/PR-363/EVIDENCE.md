# Evidence for the revision of #363 (tree f9766858)


```text
## CI on rcdlm/363 5d114996 (tree f9766858)
== checks:tests
tests exit=0 (full log: ci/wt-363-tests.log)
================ 447 passed, 1 skipped, 359 warnings in 41.35s =================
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
######## 363 arm 1: main code + new test (364dc8a + M  qui/updater/tests/test_progress_page.py ?? qui/updater/tests/scratch_test_main_symptom.py )
E               OverflowError: cannot convert float infinity to integer
1 failed in 0.11s
######## 363 arm 2: branch (5d11499 + )
1 passed in 0.07s
######## 363 arm 3: branch with the fix reverted (5d11499 +  M qui/updater/progress_page.py )
E               OverflowError: cannot convert float infinity to integer
1 failed in 0.14s
######## 363 main symptom, container: main (364dc8a + M  qui/updater/tests/test_progress_page.py ?? qui/updater/tests/scratch_test_main_symptom.py )
RESULT perform_update raised OverflowError: cannot convert float infinity to integer | header='Update in progress...' | next_sensitive=False | row status=<span foreground="red">In progress</span> progress=10
            f"\nRESULT {outcome} | header={mock_label.text!r} "
E       AssertionError: assert 'perform_upda...ty to integer' == 'perform_update finished'
E         + perform_update raised OverflowError: cannot convert float infinity to integer
1 failed in 0.08s
######## 363 main symptom, container: branch (5d11499 + ?? qui/updater/tests/scratch_test_main_symptom.py )
RESULT perform_update finished | header='Update finished' | next_sensitive=True | row status=<span foreground="green">Updated successfully</span> progress=100
1 passed in 0.09s
checks:screenshots wt-363: 1 passed, 6 warnings in 0.88s
R3-EXIT=0
```

```text
Commands (inside the CI container, PYTHONPATH=/w/core-admin-client:/w/core-qrexec; ci/arms.sh and ci/ci.sh in the lane's tmp):
  arm 1: a worktree at main 364dc8a with only the branch's test file checked out, then
         xvfb-run -a python3 -m pytest -p no:cacheprovider -q -s <test id>
  arm 2: the same command in the branch worktree
  arm 3: the branch with the production hunk applied in reverse (git diff origin/main <branch> -- <file> | git apply -R), same command
  container check of main's symptom: a scratch test (ci/scratch_test_main_symptom.py, not in the committed tree) copied into the main and branch worktrees; it runs the real ProgressPage.perform_update() against a fake qubes-vm-update on PATH that prints 10.0, inf, 50.0 and the result on stderr
The two "fatal: gitfile does not point to a valid repository" lines of the first main baseline come from git rev-parse inside the container: that run mounted the lane's tmp only at /w, so the worktree's .git file pointed to an unmounted path. Later runs mount it at its own path too. The baseline's commit, 364dc8a, is recorded on the host.
```

Earlier record (tree 9e222910, same production line):

```text
## CI on main 364dc8a (privileged Fedora 45 container, the repository CI commands)
fatal: gitfile does not point to a valid repository: /w/wt-main/.git
fatal: gitfile does not point to a valid repository: /w/wt-main/.git
== checks:tests
tests exit=0 (full log: ci/wt-main-tests.log)
================ 446 passed, 1 skipped, 359 warnings in 40.91s =================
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
CI-EXIT=0

## CI on rcdlm/363 f2d8ba56
== checks:tests
tests exit=0 (full log: ci/wt-363-tests.log)
================ 447 passed, 1 skipped, 359 warnings in 42.28s =================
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
CI-EXIT=0

## Three arms and the main-branch container check
######## 363 arm 1: main code + new test (364dc8a + M  qui/updater/tests/test_progress_page.py ?? qui/updater/tests/scratch_test_main_symptom.py )
E               OverflowError: cannot convert float infinity to integer
1 failed in 0.19s
######## 363 arm 2: branch (f2d8ba5 + )
1 passed in 0.08s
######## 363 arm 3: branch with the fix reverted (f2d8ba5 +  M qui/updater/progress_page.py )
######## 363 arm 3: branch with the fix reverted (f2d8ba5 +  M qui/updater/progress_page.py )
E               OverflowError: cannot convert float infinity to integer
1 failed in 0.13s
######## 363 main symptom, container: main (364dc8a + M  qui/updater/tests/test_progress_page.py ?? qui/updater/tests/scratch_test_main_symptom.py )
RESULT perform_update raised OverflowError: cannot convert float infinity to integer | header='Update in progress...' | next_sensitive=False | row status=<span foreground="red">In progress</span> progress=10
            f"\nRESULT {outcome} | header={mock_label.text!r} "
1 failed in 0.10s
######## 363 main symptom, container: branch (f2d8ba5 + ?? qui/updater/tests/scratch_test_main_symptom.py )
RESULT perform_update finished | header='Update finished' | next_sensitive=True | row status=<span foreground="green">Updated successfully</span> progress=100
1 passed in 0.08s
```

## Live on bare-metal Qubes OS 4.3.2 (perf host, KSM off in dom0), 15:47-15:50 UTC

Official 4.3.26-1 RPM (signed, header ae2022a6), then 4.3.26-1.pr363 (v4.3.26 plus the identical one-line change, header df868984), then the official RPM again; stock qubes-core-dom0-linux 4.3.26 (qubes-vm-update). Two throwaway templates: one makes the update agent report 10, inf, 50, 100, the other 25, 50, 75, 100. Per package a mixed run (both templates) and a normal-only run (second template). The update GUI ran in its own UTS namespace with the host name dom0, because this host's dom0 has another host name and qubesadmin falls back to the host name to find dom0.

| run | official 4.3.26 | 4.3.26 + change | official again |
|---|---|---|---|
| mixed: GUI log | `Exception in thread Thread-2 (read_stderrs)` ... `OverflowError: cannot convert float infinity to integer` | no traceback | same OverflowError traceback |
| mixed: row of the template that reports inf | stays at 10%, no result icon | result icon | stays at 10%, no result icon |
| mixed: row of the other template | result icon | result icon | result icon |
| normal-only | result icon, no traceback | result icon, no traceback | result icon, no traceback |

On 4.3 the dialog still reaches "Update finished" with Next enabled (thread-based reader); the disabled Next button is the symptom of `main`, shown by the container check above. End state: official RPM, rpm -V clean, both templates removed.
