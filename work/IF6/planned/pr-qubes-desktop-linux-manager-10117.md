Title: qui-updater: refresh details pane on selection changes [bug:low]

Fix `qubes-update-gui` leaving the details header and log on the previous qube when clicking quickly across rows, or showing the wrong qube after sorting the summary table.

`ProgressPage` only connected `GtkTreeView::row-activated` on `progress_list`. In GTK 3 (`activate-on-single-click`), button-press updates `Gtk.TreeSelection` right away, while `row-activated` is emitted only on button-release if the pointer stays on the pressed row. Releasing the mouse button after slight pointer motion onto another row leaves the new row highlighted while the details pane keeps showing the earlier qube. `row_selected()` also indexed `self.vms_to_update` by `TreePath` index instead of reading column 0 of the `Gtk.ListStore`, which picks the wrong qube once `summary_list` has been sorted.

Connect `GtkTreeSelection::changed` on `self.selection` and read the `RowWrapper` directly from `model[tree_iter][0]`.

Qubes OS 4.3 is affected and this commit cherry-picks cleanly onto `release4.3`. Checked with `git merge-tree` against open PRs `#363`, `#365`, `#350`, and `#325` (no conflicts).

Tested end to end on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`, Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`; nested lab with KSM on at L0, deterministic UI signal check) by building `qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch.rpm` from `release4.3` + clean cherry-pick, and with `pytest` (`93 passed` in `qui/updater/tests`), `black -l88 --check`, `pylint` (`10.00/10`), and `mypy` on `main` ([full proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/README.md)). Not tested on bare-metal hardware or a separate GuiVM.

| Scenario | Stock `4.3.26-1.fc41` | Patched `4.3.26-1.patched.fc41` |
|---|---|---|
| Fast click across rows (`mousedown` on `test-vm-b`, release over `test-vm-a`) | `test-vm-b` highlighted blue, details stuck on `Details for test-vm-a:` | `test-vm-b` highlighted blue, details show `Details for test-vm-b:` |
| Sort `summary_list` descending by `Qube name`, click top row (`test-vm-b`) | `test-vm-b` highlighted at row 0, details show `Details for test-vm-a:` | `test-vm-b` highlighted at row 0, details show `Details for test-vm-b:` |
| Normal use (`Copy details to global clipboard`, `Next -> Finish`) | N/A | Copies `test-vm-b` log to global clipboard (`.source = dom0`) and exits cleanly |

Before (stock `4.3.26-1.fc41`, fast click across rows):

![Before rapid click mismatch](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/01-before-rapid-click-mismatch.png)

After (patched `4.3.26-1.patched.fc41`, fast click across rows):

![After rapid click synced](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/03-after-rapid-click-synced.png)

<details>
<summary>Sorted summary table before/after full-screen captures</summary>

Before (stock `4.3.26-1.fc41`, clicking top row `test-vm-b` on descending-sorted `summary_list` shows `Details for test-vm-a:`):

![Before sorted summary mismatch](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/02-before-sorted-summary-mismatch.png)

After (patched `4.3.26-1.patched.fc41`, clicking top row `test-vm-b` on descending-sorted `summary_list` shows `Details for test-vm-b:`):

![After sorted summary synced](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/04-after-sorted-summary-synced.png)

</details>

<details>
<summary>Before: stock qubes-desktop-linux-manager-4.3.26-1.fc41.noarch live dom0 trace</summary>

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
<summary>After: patched qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch live dom0 trace</summary>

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
<summary>Regression: clipboard copy and clean Finish exit trace</summary>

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
<summary>Unit tests and CI checks on main (pytest, coverage, black, pylint, mypy)</summary>

```text
+ PYTHONPATH=/work/qubes-core-admin-client:/work/qubes-core-qrexec
+ xvfb-run -a python3 -m coverage run -m pytest -vv qui/updater/tests
/usr/lib/python3.13/site-packages/pytest_asyncio/plugin.py:208: PytestDeprecationWarning: The configuration option "asyncio_default_fixture_loop_scope" is unset.
The event loop scope for asynchronous fixtures will default to the fixture caching scope. Future versions of pytest-asyncio will default the loop scope for asynchronous fixtures to function scope. Set the default fixture loop scope explicitly in order to avoid unexpected behavior in the future. Valid fixture loop scopes are: "function", "class", "module", "package", "session"

  warnings.warn(PytestDeprecationWarning(_DEFAULT_FIXTURE_LOOP_SCOPE_UNSET))
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
PyQt6 6.8.1 -- Qt runtime 6.8.3 -- Qt compiled 6.8.3
rootdir: /work/qubes-desktop-linux-manager
plugins: asyncio-0.24.0, xvfb-3.0.0, qt-4.5.0
asyncio: mode=Mode.STRICT, default_loop_scope=None
collecting ... collected 93 items

qui/updater/tests/test_intro_page.py::test_qapp_impl <- qui/updater/tests/conftest.py PASSED [  1%]
qui/updater/tests/test_intro_page.py::test_row_with_refused_features PASSED [  2%]
qui/updater/tests/test_intro_page.py::test_populate_vm_list PASSED       [  3%]
qui/updater/tests/test_intro_page.py::test_on_header_toggled[updates_available0-expectations0] PASSED [  4%]
qui/updater/tests/test_intro_page.py::test_on_header_toggled[updates_available1-expectations1] PASSED [  5%]
qui/updater/tests/test_intro_page.py::test_on_checkbox_toggled PASSED    [  6%]
qui/updater/tests/test_intro_page.py::test_prohibit_start PASSED         [  7%]
qui/updater/tests/test_intro_page.py::test_prohibit_start_rationale_tooltip PASSED [  8%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[all] PASSED [  9%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[if-stale with dom0] PASSED [ 10%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[if-stale without dom0] PASSED [ 11%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[targets] PASSED [ 12%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[standalones] PASSED [ 13%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[dom0] PASSED [ 15%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[skip all] PASSED [ 16%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[skip dom0] PASSED [ 17%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[skip non dom0] PASSED [ 18%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[skip all targets] PASSED [ 19%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[templates with skip] PASSED [ 20%]
qui/updater/tests/test_intro_page.py::test_select_rows_ignoring_conditions[force-update] PASSED [ 21%]
qui/updater/tests/test_progress_page.py::test_init_update PASSED         [ 22%]
qui/updater/tests/test_progress_page.py::test_selection_changed_updates_details PASSED [ 23%]
qui/updater/tests/test_progress_page.py::test_back_by_row_selection_sorted_model PASSED [ 24%]
qui/updater/tests/test_progress_page.py::test_perform_update PASSED      [ 25%]
qui/updater/tests/test_progress_page.py::test_update_templates[interrupted] PASSED [ 26%]
qui/updater/tests/test_progress_page.py::test_update_templates[not interrupted] PASSED [ 27%]
qui/updater/tests/test_progress_page.py::test_do_update_selected PASSED  [ 29%]
qui/updater/tests/test_progress_page.py::test_get_update_summary PASSED  [ 30%]
qui/updater/tests/test_progress_page.py::test_set_active_row PASSED      [ 31%]
qui/updater/tests/test_progress_page.py::test_set_active_row_none PASSED [ 32%]
qui/updater/tests/test_progress_page.py::test_restart_update PASSED      [ 33%]
qui/updater/tests/test_progress_page.py::test_restart_update_ignored_while_updating PASSED [ 34%]
qui/updater/tests/test_progress_page.py::test_perform_update_given_rows PASSED [ 35%]
qui/updater/tests/test_progress_page.py::test_restart_button_after_failed_update PASSED [ 36%]
qui/updater/tests/test_summary_page.py::test_show PASSED                 [ 37%]
qui/updater/tests/test_summary_page.py::test_on_header_toggled PASSED    [ 38%]
qui/updater/tests/test_summary_page.py::test_on_checkbox_toggled PASSED  [ 39%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[True-True-excluded0-12] PASSED [ 40%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[True-False-excluded1-3] PASSED [ 41%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[False-False-excluded2-0] PASSED [ 43%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[False-True-excluded3-9] PASSED [ 44%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[True-True-excluded4-11] PASSED [ 45%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[True-False-excluded5-3] PASSED [ 46%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[False-True-excluded6-9] PASSED [ 47%]
qui/updater/tests/test_summary_page.py::test_populate_restart_list[True-False-excluded7-2] PASSED [ 48%]
qui/updater/tests/test_summary_page.py::test_restart_selected_vms[True-RestartStatus.OK] PASSED [ 49%]
qui/updater/tests/test_summary_page.py::test_restart_selected_vms[False-RestartStatus.OK] PASSED [ 50%]
qui/updater/tests/test_summary_page.py::test_restart_selected_vms[True-RestartStatus.ERROR_TMPL_DOWN] PASSED [ 51%]
qui/updater/tests/test_summary_page.py::test_restart_selected_vms[True-RestartStatus.NOTHING_TO_DO] PASSED [ 52%]
qui/updater/tests/test_summary_page.py::test_perform_restart PASSED      [ 53%]
qui/updater/tests/test_updater.py::test_setup PASSED                     [ 54%]
qui/updater/tests/test_updater.py::test_updater_enables_cache_and_owns_event_listener PASSED [ 55%]
qui/updater/tests/test_updater.py::test_exit_cancels_event_listener PASSED [ 56%]
qui/updater/tests/test_updater.py::test_window_close_interrupts_running_update PASSED [ 58%]
qui/updater/tests/test_updater.py::test_window_close_exits_when_idle PASSED [ 59%]
qui/updater/tests/test_updater.py::test_interrupt_and_wait_waits_then_exits PASSED [ 60%]
qui/updater/tests/test_updater.py::test_cancel_twice_schedules_single_notice PASSED [ 61%]
qui/updater/tests/test_updater.py::test_close_after_cancel_still_exits PASSED [ 62%]
qui/updater/tests/test_updater.py::test_setup_non_interactive_nothing_to_do PASSED [ 63%]
qui/updater/tests/test_updater.py::test_setup_non_interactive_defers_update_start PASSED [ 64%]
qui/updater/tests/test_updater.py::test_setup_update_if_available PASSED [ 65%]
qui/updater/tests/test_updater.py::test_setup_force_update PASSED        [ 66%]
qui/updater/tests/test_updater.py::test_setup_apply[all] PASSED          [ 67%]
qui/updater/tests/test_updater.py::test_setup_apply[sys] PASSED          [ 68%]
qui/updater/tests/test_updater.py::test_setup_apply[none] PASSED         [ 69%]
qui/updater/tests/test_updater.py::test_retcode[nothing to do] PASSED    [ 70%]
qui/updater/tests/test_updater.py::test_retcode[failed] PASSED           [ 72%]
qui/updater/tests/test_updater.py::test_retcode[failed with retcode] PASSED [ 73%]
qui/updater/tests/test_updater.py::test_retcode[cancelled] PASSED        [ 74%]
qui/updater/tests/test_updater.py::test_retcode[failed + cancelled] PASSED [ 75%]
qui/updater/tests/test_updater.py::test_retcode[no updates] PASSED       [ 76%]
qui/updater/tests/test_updater.py::test_retcode[no updates + failed] PASSED [ 77%]
qui/updater/tests/test_updater.py::test_retcode[success] PASSED          [ 78%]
qui/updater/tests/test_updater.py::test_retcode[success + failed] PASSED [ 79%]
qui/updater/tests/test_updater.py::test_retcode[success + no updated] PASSED [ 80%]
qui/updater/tests/test_updater.py::test_retcode[all] PASSED              [ 81%]
qui/updater/tests/test_updater.py::test_dialog[no reboot] PASSED         [ 82%]
qui/updater/tests/test_updater.py::test_dialog[reboot required] PASSED   [ 83%]
qui/updater/tests/test_updater.py::test_log_file_handler_writable PASSED [ 84%]
qui/updater/tests/test_updater.py::test_log_file_handler_falls_back PASSED [ 86%]
qui/updater/tests/test_updater_settings.py::test_show_and_hide PASSED    [ 87%]
qui/updater/tests/test_updater_settings.py::test_update_if_stale PASSED  [ 88%]
qui/updater/tests/test_updater_settings.py::test_restart_service_vms PASSED [ 89%]
qui/updater/tests/test_updater_settings.py::test_restart_other_vms PASSED [ 90%]
qui/updater/tests/test_updater_settings.py::test_max_concurrency PASSED  [ 91%]
qui/updater/tests/test_updater_settings.py::test_save[update-if-stale-7-30-days_without_update_button] PASSED [ 92%]
qui/updater/tests/test_updater_settings.py::test_save[restart-servicevms-True-False-restart_servicevms_checkbox] PASSED [ 93%]
qui/updater/tests/test_updater_settings.py::test_save[restart-other-False-True-restart_other_checkbox] PASSED [ 94%]
qui/updater/tests/test_updater_settings.py::test_save[hide-updated-False-True-hide_updated_checkbox] PASSED [ 95%]
qui/updater/tests/test_updater_settings.py::test_save[hide-skipped-True-False-hide_skipped_checkbox] PASSED [ 96%]
qui/updater/tests/test_updater_settings.py::test_save[hide-prohibited-True-False-hide_prohibited_checkbox] PASSED [ 97%]
qui/updater/tests/test_updater_settings.py::test_limit_concurrency PASSED [ 98%]
qui/updater/tests/test_utils.py::test_check_support PASSED               [100%]

=============================== warnings summary ===============================
qui/updater/tests/test_intro_page.py::test_qapp_impl
  /usr/lib/python3.13/site-packages/_pytest/python.py:163: PytestReturnNotNoneWarning: Expected None, but qui/updater/tests/test_intro_page.py::test_qapp_impl returned <qubesadmin.tests.mock_app.MockQubesComplete object at 0x7dffceaae710>, which will be an error in a future version of pytest.  Did you mean to use `assert` instead of `return`?
    warnings.warn(

qui/updater/tests/test_progress_page.py::test_perform_update
  /work/qubes-desktop-linux-manager/qui/updater/tests/conftest.py:33: DeprecationWarning: There is no current event loop
    loop = asyncio.get_event_loop()

qui/updater/tests/test_updater.py::test_setup
  /work/qubes-desktop-linux-manager/qubes_config/widgets/gtk_utils.py:308: DeprecationWarning: Gtk.StyleContext.get_background_color is deprecated
    background_color: Gdk.RGBA = style_context.get_background_color(

qui/updater/tests/test_updater.py: 21 warnings
qui/updater/tests/test_updater_settings.py: 12 warnings
  /work/qubes-desktop-linux-manager/qui/updater/updater_settings.py:102: PyGTKDeprecationWarning: Using positional arguments with the GObject constructor has been deprecated. Please specify keyword(s) for "value, lower, upper, step_increment, page_increment, page_size" or use a class specific constructor. See: https://wiki.gnome.org/PyGObject/InitializerDeprecations
    adj = Gtk.Adjustment(

qui/updater/tests/test_updater.py: 21 warnings
qui/updater/tests/test_updater_settings.py: 12 warnings
  /work/qubes-desktop-linux-manager/qui/updater/updater_settings.py:167: PyGTKDeprecationWarning: Using positional arguments with the GObject constructor has been deprecated. Please specify keyword(s) for "value, lower, upper, step_increment, page_increment, page_size" or use a class specific constructor. See: https://wiki.gnome.org/PyGObject/InitializerDeprecations
    adj = Gtk.Adjustment(

qui/updater/tests/test_updater.py::test_setup
  /work/qubes-desktop-linux-manager/qui/updater/updater.py:269: DeprecationWarning: Gdk.Screen.get_width is deprecated
    width = min(width, screen.get_width() - 12)

qui/updater/tests/test_updater.py::test_setup
  /work/qubes-desktop-linux-manager/qui/updater/updater.py:270: DeprecationWarning: Gdk.Screen.get_height is deprecated
    height = min(int(width * 1.2), screen.get_height() - 100)

qui/updater/tests/test_updater.py::test_exit_cancels_event_listener
  /work/qubes-core-admin-client/qubesadmin/tests/mock_app.py:109: RuntimeWarning: coroutine 'AsyncMockMixin._execute_mock_call' was never awaited
    return f"default={self.default} type={self.type} {self.value}"
  Enable tracemalloc to get traceback where the object was allocated.
  See https://docs.pytest.org/en/stable/how-to/capture-warnings.html#resource-warnings for more info.

qui/updater/tests/test_updater.py::test_window_close_exits_when_idle
  /work/qubes-core-admin-client/qubesadmin/tests/mock_app.py:670: RuntimeWarning: coroutine 'AsyncMockMixin._execute_mock_call' was never awaited
    " ".join(f"{key}={value}" for key, value in rule_dict.items())
  Enable tracemalloc to get traceback where the object was allocated.
  See https://docs.pytest.org/en/stable/how-to/capture-warnings.html#resource-warnings for more info.

qui/updater/tests/test_updater.py::test_interrupt_and_wait_waits_then_exits
  /usr/lib64/python3.13/copy.py:119: RuntimeWarning: coroutine 'AsyncMockMixin._execute_mock_call' was never awaited
    def deepcopy(x, memo=None, _nil=[]):
  Enable tracemalloc to get traceback where the object was allocated.
  See https://docs.pytest.org/en/stable/how-to/capture-warnings.html#resource-warnings for more info.

qui/updater/tests/test_updater.py::test_cancel_twice_schedules_single_notice
  /usr/lib64/python3.13/copy.py:221: RuntimeWarning: coroutine 'AsyncMockMixin._execute_mock_call' was never awaited
    for key, value in x.items():
  Enable tracemalloc to get traceback where the object was allocated.
  See https://docs.pytest.org/en/stable/how-to/capture-warnings.html#resource-warnings for more info.

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
======================= 93 passed, 75 warnings in 5.19s ========================
+ python3 -m coverage report -m qui/updater/progress_page.py
Name                           Stmts   Miss  Cover   Missing
------------------------------------------------------------
qui/updater/progress_page.py     323     79    76%   58-66, 212-220, 229, 252-255, 264-268, 271-291, 294-314, 318-320, 415-422, 474, 505, 513-526, 532-539
------------------------------------------------------------
TOTAL                            323     79    76%
+ black -l88 --check qui/updater/progress_page.py qui/updater/tests/test_progress_page.py
All done! ✨ 🍰 ✨
2 files would be left unchanged.
+ PYTHONPATH=/work/qubes-core-admin-client:/work/qubes-core-qrexec
+ python3 -m pylint --rcfile=.pylintrc qui/updater
pylint: Command line or configuration file:1: UserWarning: 'Exception' is not a proper value for the 'overgeneral-exceptions' option. Use fully qualified name (maybe 'builtins.Exception' ?) instead. This will cease to be checked at runtime when the configuration upgrader is released.
pylint: Command line or configuration file:1: UserWarning: 'EnvironmentError' is not a proper value for the 'overgeneral-exceptions' option. Use fully qualified name (maybe 'builtins.EnvironmentError' ?) instead. This will cease to be checked at runtime when the configuration upgrader is released.


Report
======
1544 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |7      |NC         |NC         |14.29       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |24     |NC         |NC         |29.17       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |182    |NC         |NC         |63.74       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|function |14     |NC         |NC         |50.00       |7.14     |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    gbulb (qui.updater.updater)
    gi (qui.updater.intro_page,qui.updater.progress_page,qui.updater.summary_page,qui.updater.updater,qui.updater.updater_settings,qui.updater.utils)
      \-repository (qui.updater.intro_page,qui.updater.progress_page,qui.updater.summary_page,qui.updater.updater,qui.updater.updater_settings,qui.updater.utils)
    qubes_config 
      \-global_config 
      | \-vm_flowbox (qui.updater.updater_settings)
      \-widgets 
        \-gtk_utils (qui.updater.intro_page,qui.updater.progress_page,qui.updater.summary_page,qui.updater.updater)
        \-utils (qui.updater.summary_page,qui.updater.updater,qui.updater.updater_settings)
    qubesadmin (qui.updater.summary_page,qui.updater.updater)
      \-events (qui.updater.updater)
      \-exc (qui.updater.intro_page,qui.updater.updater)
      \-utils (qui.updater.summary_page)
    qui 
      \-utils (qui.updater.intro_page)



3019 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |2165   |71.71 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |259    |8.58  |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |180    |5.96  |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |415    |13.75 |NC       |NC         |
+----------+-------+------+---------+-----------+



Duplication
-----------

+-------------------------+------+---------+-----------+
|                         |now   |previous |difference |
+=========================+======+=========+===========+
|nb duplicated lines      |0     |NC       |NC         |
+-------------------------+------+---------+-----------+
|percent duplicated lines |0.000 |NC       |NC         |
+-------------------------+------+---------+-----------+



Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10

+ mypy
Success: no issues found in 32 source files
```

</details>

Fixes QubesOS/qubes-issues#10117

Written with AI assistance.
