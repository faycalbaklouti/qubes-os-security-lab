# Global Config: three settings show the old value after "Apply Changes", and the next Apply undoes two of them

After "Apply Changes", Global Config shows the old value again for three settings, although the new value was saved. They are the "Dom0 update proxy" and the "check for updates" exceptions on the Updates page, and the two memory fields on the General page. For the exceptions and the memory fields, the next Apply on the same page also undoes the change.

The update proxy and the exceptions list were reported for 4.2 as [qubes-issues#8753](https://github.com/QubesOS/qubes-issues/issues/8753). The issue was closed in July 2026 as probably fixed in 4.3 or by [qubes-desktop-linux-manager#319](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/319), which changed the repository check boxes. The code for these settings didn't change, and the problem still happens with `qubes-desktop-linux-manager-4.3.26-1` (Qubes OS 4.3.2) and on `main`. A one-commit fix with tests is in `patches/`.

No security impact: it needs the dom0 user's own action in Global Config. The practical harm is that a saved change is silently undone: a qube taken out of update checks is checked again, and a memory value goes back to the old one.

No pull request was opened for the commit (checked on 18 December 2026). New pull requests for bugs without a security impact were paused on 14 December 2026, so the fix stays in this tracker.

## Result

Three runs in one lab, in this order: the official package, a build of the same version plus the commit, and the official package again.

| Case | Official 4.3.26-1 | With the commit |
|---|---|---|
| Change "Dom0 update proxy" to `sys-net`, Apply. | saved, but the list still shows the old proxy | the list shows `sys-net` |
| No update-check exception exists yet. Tick "except the following qubes", add a qube, Apply. Then Apply again. | After the first Apply the box is unticked and the list hidden. The second Apply removes the exception. | The box stays ticked and the qube listed. The exception is still there after the second Apply. |
| Set "Minimum qube memory" to 250, Apply. Then set "Additional dom0 memory" to 400, Apply. | The field shows 190 again. The second Apply writes `vm-min-mem = 190MiB`. | The field shows 250. The file keeps `vm-min-mem = 250MiB`. |

The update proxy changed from `sys-firewall` to `sys-net`. On the official package, `qubes-prefs updatevm` is `sys-net` after Apply, and the list shows `sys-firewall`. The third run restored the official package and matched the first in every case.

The update proxy. Official package (`logs/1-official.log`):

```text
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-firewall
```

With the commit (`logs/2-with-the-commit.log`):

```text
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-net
```

![Official 4.3.26-1: sys-net was applied, the list shows sys-firewall](shots/1-official-update-proxy.png)

![With the commit: the list shows sys-net](shots/2-with-the-commit-update-proxy.png)

The exceptions list on a system that has no exception yet. `''` is how qubesd stores "update check off" for a qube, and `None` means the feature is not set. Official package:

```text
  right after Apply: 'except the following qubes' ticked=False, list visible=False, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  after the second Apply: 'except the following qubes' ticked=False, list visible=False, qubes in the list=[]
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
```

With the commit:

```text
  right after Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  after the second Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
```

![Official 4.3.26-1 after the first Apply: the box is unticked and the list is hidden](shots/1-official-exceptions.png)

![With the commit after the first Apply: the box is ticked and the qube is listed](shots/2-with-the-commit-exceptions.png)

The red `10-lab-updates` notice comes from a lab policy file unrelated to the test.

The memory fields. Official package:

```text
  spin buttons (min qube memory, dom0 boost) at start: (190, 333)
  /etc/qubes/qmemman.conf after the first Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 333MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
  spin buttons right after Apply: (190, 333)
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 190MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
```

With the commit:

```text
  spin buttons right after Apply: (250, 333)
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
```

The fields show 190 and 333 for the shipped `200M` and `350M` because Global Config works in MiB. That is not part of this problem.

![Official 4.3.26-1: "Minimum qube memory" shows 190 after 250 was applied](shots/1-official-memory.png)

![With the commit: the field shows 250](shots/2-with-the-commit-memory.png)

The official package again gives the same results as the first run (`logs/3-official-again.log`, `shots/3-official-again-*.png`).

## Cause and fix

After every save Global Config resets the page: `perform_save()` calls `page.save()` and then `page.reset()`, which puts each widget back to its initial value. A handler therefore has to record what it saved as the new initial value, and most do. Three didn't: `UpdatesHandler.save()` for the dom0 update proxy, `UpdateCheckerHandler.save()` for the list of exceptions, and `MemoryHandler.save()`.

The next Apply undoes the change for two of them. The reset hides the exceptions list again, a hidden list counts as empty, and the next save writes "no exceptions". The memory handler writes both fields on every save, and the field that was reset holds the old value.

The commit (`patches/0001-global-config-show-the-saved-values-after-Apply.patch`, on `main` 364dc8a9) adds one line to each of the three `save()` methods. `UpdateCheckerHandler.save()` already does the same for its other two values. It also lets the memory test's mock return a copy of its values, as the real helper does: before, the "initial" values changed with every save, so the test couldn't see the problem.

## What must keep working

Written before the run with the commit. Each line was checked in all three runs.

| Behaviour | Result with the commit |
|---|---|
| The new values are saved (every case above) | `qubes-prefs updatevm`, the qube's feature and `qmemman.conf` hold the new values, as on the official package |
| Adding an exception when others already exist | saved and shown, as on the official package |
| Removing an exception | the feature is removed, as on the official package |
| "Reset" after an Apply goes back to the last saved value | the list goes back to the applied `sys-net`, while on the official package it goes back to `sys-firewall`, the value from before the Apply |

In the logs, the last three checks are the scenarios `checker-exceptions`, `checker-remove` and `updatevm-reset`.

## Unit tests

The commit adds one test and extends two. In a Fedora 41 container they fail on `main` with only the tests added, and pass with the commit. They fail again when the fix is reverted and the tests kept (`logs/unit-tests.log`):

```text
=== qubes-desktop-linux-manager: the PR's new tests on testonly
FAILED qubes_config/tests/test_update_handler.py::test_updates_checker_save_first_exception
FAILED qubes_config/tests/test_update_handler.py::test_complete_handle_dom0updatevm
FAILED qubes_config/tests/test_basics_handler.py::test_memory_handler - asser...
3 failed, 2 warnings
=== qubes-desktop-linux-manager: the PR's new tests on pr
3 passed, 2 warnings
=== qubes-desktop-linux-manager: the PR's new tests on pr-reverted
3 failed, 2 warnings
=== qubes-desktop-linux-manager: full suite qubes_config/tests qui/tests on main
355 passed, 1 skipped
=== qubes-desktop-linux-manager: full suite qubes_config/tests qui/tests on pr
356 passed, 1 skipped
```

The commit cherry-picks onto `release4.3` without conflicts, and there the full suite goes from 301 to 302 passed. The branch merges into every open pull request of the repository without adding a conflict, including [#345](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/345), which changes the same function. The four that already conflict with `main` keep the same conflicts (`logs/merge-check.log`).

## How it was tested

Qubes OS 4.3.2 running nested under QEMU/KVM: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. KSM is on at the outer host and off in the lab's dom0, and nothing here depends on timing or memory accounting. On 14 Dec 2026 `qubes-desktop-linux-manager-4.3.26-1.fc41` is the newest build in the 4.3 `current` and `current-testing` repositories and `security-testing` has none. The lab runs the official signed package (`rpm -K` and `rpm -V` in `logs/packages.log`).

The build with the commit is `qubes-desktop-linux-manager-4.3.26-1.0.u14r2pr.fc41`: tag `v4.3.26` (04cf4265) plus this commit, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U`. `main` needs a newer `python3-qubesadmin` than 4.3.2 has, so the live run used the 4.3 tag. The change to the two source files has the same patch id on both. The test build differs from the official package only in those two files (`logs/packages.log`). After the runs the official package was put back and `rpm -V` reports no differences.

Global Config ran in dom0's XFCE session with its live qubesd, `qmemman.conf` and policy files. A script (`scripts/t04.py`) created the tool's own application object in that session, set its fields and pressed its buttons through GTK, so there was no pointer or keyboard input. Error dialogs were written to the log. The screenshots are full-screen captures of the lab display, taken from the host. `qmemman.conf`, the update proxy and the qubes' features were put back after each case. For the "no exception yet" case the update-check feature of `sys-net` and `sys-usb` was unset during the run and put back afterwards.

## Not covered

- Pointer and keyboard input.
- Whether qmemman picks up a changed value (it reads the file when it starts).
- `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53 from `current`).
- `main` was not run live.

## Files

- `logs/1-official.log`, `logs/2-with-the-commit.log`, `logs/3-official-again.log`: the three runs, including the normal-use checks
- `logs/packages.log`: package versions, signatures, the swaps, the payload comparison and the final `rpm -V`
- `logs/unit-tests.log`, `logs/merge-check.log`
- `patches/`: the commit as made on `main`
- `scripts/`: the driver, its wrapper, the lab setup and chain, and the build, unit, payload and merge checks
- `shots/`: the update proxy, the exceptions and the memory fields in the three runs

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
