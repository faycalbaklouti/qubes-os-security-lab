Restarting `lightdm.service` in dom0 leaves already-running qubes without audio until each qube is restarted, even though their GUI windows reconnect automatically.

When `lightdm` stops the user session, `pacat-simple-vchan` exits on `SIGTERM` without removing `/var/run/qubes/pacat.<xid>`. After logging back in, `qvm-start-daemon` checks only `os.path.exists()` on that stale pidfile, logs `AUDIO process exists. Skipping.`, and never restarts `pacat-simple-vchan`.

`pacat-simple-vchan` already holds an advisory `LOCK_EX` `flock` on `/var/run/qubes/pacat.<xid>` for its lifetime (`pulse/pacat-simple-vchan.c`). `start_audio()` now checks that lock instead of file existence, so stale pidfiles from `lightdm` restarts, crashes, or `SIGKILL` no longer block audio recovery. `cleanup_pacat_process()` checks the same lock before calling `os.kill()`, avoiding signaling a recycled PID when a pidfile is already stale.

Tested on a nested Qubes OS 4.3.2 lab (KSM on at L0, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-audio-daemon-4.3.20-1.fc41`, PipeWire `1.2.8` with `Dummy Output`) by building a native Fedora 41 RPM of `release4.3` (`57a4b6c6baff`) with the identical `qvm_start_daemon.py` change (`python3-qubesadmin-4.3.36-1.if8fix1.fc41`) and running a 440 Hz PCM audio probe before and after `systemctl restart lightdm.service`. Also tested directly on `main` (`9bd168a0`) with `pytest` (`28 passed, 2 skipped`; both new tests fail on unmodified `main`) and `pylint` (`10.00/10`). The `qvm_start_daemon.py` hunk applies cleanly to `release4.3`.

| Check | Stock `4.3.36-1.fc41` | Patched `4.3.36-1.if8fix1.fc41` |
|---|---|---|
| Audio before `lightdm` restart (dom0 `auto_null.monitor`) | `peak=15373 nonzero=171498` | `peak=15000 nonzero=107752` |
| `qvm-start-daemon` after `lightdm` restart + re-login | `AUDIO process exists. Skipping.` | `Starting AUDIO` (new `pacat-simple-vchan` PID `17137`) |
| Audio after `lightdm` restart (same running AppVM) | `peak=0 nonzero=0` | `peak=15000 nonzero=175680` |
| Regression: live daemon re-run / `qvm-shutdown` | N/A | Skips live PID (`pacat_count=1`); shutdown unlinks pidfile (`running=0`) |

Key observed lines after `systemctl restart lightdm.service` and re-login:

```text
# Stock 4.3.36-1.fc41:
e2e-if8-aud: Starting GUI
e2e-if8-aud: AUDIO process exists. Skipping.
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=0 nonzero=0

# Patched 4.3.36-1.if8fix1.fc41:
e2e-if8-aud: Starting GUI
e2e-if8-aud: Starting AUDIO
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=15000 nonzero=175680
```

Not tested on bare-metal audio hardware (nested lab verifies PCM through PipeWire `Dummy Output` / `auto_null.monitor`) or as a 4.4-devel RPM installed on 4.3.2 (`Conflicts: qubes-core-dom0 < 4.4.1`). Full raw logs and patch: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2603088cf99a0d1383c62a27f445f9664bba2c83/proofs/QubesOS__qubes-core-admin-client__10960-lightdm-audio/README.md).

<details>
<summary>Before: stock 4.3.36-1.fc41 lightdm restart trace</summary>

```text
=== #10960 BEFORE (stock python3-qubesadmin-4.3.36-1.fc41) ===
host=dom0 boot_id=b654d481-6991-4d8e-8946-953d54842474 kernel=6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-audio-daemon-4.3.20-1.fc41.x86_64
qubes-gui-daemon-4.3.20-1.fc41.x86_64
lightdm-1.32.0-11.fc41.x86_64
pipewire-1.2.8-1.fc41.x86_64
e2e-if8-aud xid=9
--- Before lightdm restart ---
user        9673    9445  0 Dec12 ?        00:00:00 /usr/bin/python3 /usr/bin/qvm-start-daemon --all --watch
user       11716    9673  0 00:15 ?        00:00:00 /usr/bin/pacat-simple-vchan -l 9 e2e-if8-aud
user       11719       1  0 00:15 ?        00:00:00 /usr/bin/qubes-guid -N e2e-if8-aud -c 0x3465a4 -i /usr/share/icons/hicolor/128x128/devices/appvm-blue.png -l 6 -q -C /var/run/qubes/guid-conf.9 -d 9
-rw------- 1 user qubes 6 Dec 13 00:15 /var/run/qubes/guid-running.9
-rw-r--r-- 1 user qubes 6 Dec 13 00:15 /var/run/qubes/pacat.9
 └─ Streams:
        55. e2e-if8-aud                                                 
             57. output_FL       > Dummy Output:playback_FL	[paused]
             59. output_FR       > Dummy Output:playback_FR	[paused]

--
 └─ Streams:

Settings
 └─ Default Configured Devices:
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=15373 nonzero=171498
--- Running: systemctl restart lightdm.service ---
After lightdm stop (before login):
ls: cannot access '/var/run/qubes/guid-running.9': No such file or directory
-rw-r--r-- 1 user qubes 6 Dec 13 00:15 /var/run/qubes/pacat.9
--- Logging back into lightdm ---
sent
--- After lightdm restart + re-login (stock) ---
user       12294   12091  3 00:15 ?        00:00:00 /usr/bin/python3 /usr/bin/qvm-start-daemon --all --watch
user       12426       1  0 00:15 ?        00:00:00 /usr/bin/qubes-guid -N e2e-if8-aud -c 0x3465a4 -i /usr/share/icons/hicolor/128x128/devices/appvm-blue.png -l 6 -q -C /var/run/qubes/guid-conf.9 -d 9
-rw------- 1 user qubes 6 Dec 13 00:15 /var/run/qubes/guid-running.9
-rw-r--r-- 1 user qubes 6 Dec 13 00:15 /var/run/qubes/pacat.9
pidfile content: 11716
e2e-if8-aud: Starting GUI
e2e-if8-aud: AUDIO process exists. Skipping.
e2e-if8-aud: Sending monitor layout
2026-12-13 00:15:38,329 icon-receiver: connected: e2e-if8-aud
 └─ Streams:

Video
 ├─ Devices:
 │  
--
 └─ Streams:

Settings
 └─ Default Configured Devices:
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=0 nonzero=0
```

</details>

<details>
<summary>After and regression R1: patched 4.3.36-1.if8fix1.fc41 lightdm restart trace</summary>

Note: the intermediate one-shot `systemd-run` SIGKILL check (R2) at the bottom of this log restarted PID `17468` before systemd stopped the transient cgroup. Clean shutdown verification (R3) follows in the next block.

```text
=== #10960 AFTER (patched python3-qubesadmin-4.3.36-1.if8fix1.fc41 RPM installed in dom0) ===
host=dom0 boot_id=b654d481-6991-4d8e-8946-953d54842474 kernel=6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.if8fix1.fc########################################
qubes-core-admin-client-4.3.36-1.if8fi########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
python3-qubesadmin-4.3.36-1.if8fix1.fc41.noarch
qubes-core-admin-client-4.3.36-1.if8fix1.fc41.noarch
--- Restarting lightdm once so running qvm-start-daemon --all --watch loads the installed RPM ---
sent
e2e-if8-aud xid=15
--- Before lightdm restart (patched RPM) ---
user       15999   15788  0 00:33 ?        00:00:00 /usr/bin/python3 /usr/bin/qvm-start-daemon --all --watch
user       16398   15999  0 00:34 ?        00:00:00 /usr/bin/pacat-simple-vchan -l 15 e2e-if8-aud
user       16401       1  0 00:34 ?        00:00:00 /usr/bin/qubes-guid -N e2e-if8-aud -c 0x3465a4 -i /usr/share/icons/hicolor/128x128/devices/appvm-blue.png -l 6 -q -C /var/run/qubes/guid-conf.15 -d 15
-rw------- 1 user qubes 6 Dec 13 00:34 /var/run/qubes/guid-running.15
-rw-r--r-- 1 user qubes 6 Dec 13 00:34 /var/run/qubes/pacat.15
 └─ Streams:
        55. e2e-if8-aud                                                 
             58. output_FL       > Dummy Output:playback_FL	[paused]
             61. output_FR       > Dummy Output:playback_FR	[paused]

--
 └─ Streams:

Settings
 └─ Default Configured Devices:
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=15000 nonzero=107752
--- Running: systemctl restart lightdm.service (under test!) ---
After lightdm stop (before login):
ls: cannot access '/var/run/qubes/guid-running.15': No such file or directory
-rw-r--r-- 1 user qubes 6 Dec 13 00:34 /var/run/qubes/pacat.15
--- Logging back into lightdm ---
sent
--- After lightdm restart + re-login (PATCHED) ---
user       16981   16812  2 00:34 ?        00:00:00 /usr/bin/python3 /usr/bin/qvm-start-daemon --all --watch
user       17137   16981  0 00:34 ?        00:00:00 /usr/bin/pacat-simple-vchan -l 15 e2e-if8-aud
user       17138       1  0 00:34 ?        00:00:00 /usr/bin/qubes-guid -N e2e-if8-aud -c 0x3465a4 -i /usr/share/icons/hicolor/128x128/devices/appvm-blue.png -l 6 -q -C /var/run/qubes/guid-conf.15 -d 15
-rw------- 1 user qubes 6 Dec 13 00:34 /var/run/qubes/guid-running.15
-rw-r--r-- 1 user qubes 6 Dec 13 00:34 /var/run/qubes/pacat.15
pidfile content: 17137
e2e-if8-aud: Starting GUI
e2e-if8-aud: Starting AUDIO
e2e-if8-aud: Sending monitor layout
1797122082.655901 no /audio-input-config/e2e-if8-aud entry in QubesDB
2026-12-13 00:34:43,240 icon-receiver: connected: e2e-if8-aud
 └─ Streams:
        58. e2e-if8-aud                                                 
             51. output_FR       > Dummy Output:playback_FR	[init]
             56. output_FL       > Dummy Output:playback_FL	[init]

--
 └─ Streams:

Settings
 └─ Default Configured Devices:
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=15000 nonzero=175680
=== REGRESSION CHECKS (#10960) ===
--- R1: Running qvm-start-daemon again while pacat IS alive must NOT duplicate ---
e2e-if8-aud: AUDIO process exists. Skipping.
R1_RESULT: pid_before=17137 pid_after=17137 pacat_count=1
--- R2: SIGKILL pacat-simple-vchan -> stale pidfile -> qvm-start-daemon restarts it ---
After SIGKILL: pidfile exists=yes, running=0
0
R2_RESULT: restarted_pid=17468 running=0
0
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=0 nonzero=0
--- R3: qvm-shutdown cleans up pacat-simple-vchan and unlinks pidfile ---
R3_RESULT: pidfile_exists=no running=0
0
--- R2 (clean): SIGKILL pacat-simple-vchan -> stale pidfile -> qvm-start-daemon restarts it ---
Before R2 restart: pidfile_exists=no running=0
```

</details>

<details>
<summary>Regression R3: live pacat-simple-vchan cleanup on qvm-shutdown</summary>

```text
=== #10960 REGRESSION R3 (clean shutdown of running qube with live pacat-simple-vchan) ===
host=dom0 boot_id=b654d481-6991-4d8e-8946-953d54842474
python3-qubesadmin-4.3.36-1.if8fix1.fc41.noarch
qubes-core-admin-client-4.3.36-1.if8fix1.fc41.noarch
Running: xid=20 pidfile=20497 running=1
After qvm-shutdown: pidfile_exists=no running=0
```

</details>

<details>
<summary>Unit tests (fail on main, pass with fix) and pylint on main (9bd168a0)</summary>

```text
=== Unmodified main (9bd168a0) ===
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /tmp/src
configfile: pyproject.toml
collecting ... collected 30 items / 28 deselected / 2 selected

qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_090_start_audio_stale_pidfile FAILED [ 50%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_091_cleanup_pacat_process_lock FAILED [100%]

=================================== FAILURES ===================================
____________ TC_00_qvm_start_gui.test_090_start_audio_stale_pidfile ____________

self = <qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui testMethod=test_090_start_audio_stale_pidfile>

    def test_090_start_audio_stale_pidfile(self):
        self.app.expected_calls[("dom0", "admin.vm.List", None, None)] = (
            b"0\x00test-vm class=AppVM state=Running\n"
        )
        vm = self.app.domains["test-vm"]
        self.app.expected_calls[
            ("test-vm", "admin.vm.property.Get", "is_preload", None)
        ] = b"2\x00QubesNoSuchPropertyError\x00\x00No such property\x00"
        self.app.expected_calls[
            ("test-vm", "admin.vm.property.Get", "audiovm", None)
        ] = f"0\x00default=True type=vm {self.app.local_name}".encode()
        self.app.expected_calls[
            ("test-vm", "admin.vm.feature.CheckWithTemplate", "audio", None)
        ] = b"0\x001"
        self.app.expected_calls[
            (
                "test-vm",
                "admin.vm.feature.CheckWithTemplate",
                "audio-model",
                None,
            )
        ] = b"2\x00QubesFeatureNotFoundError\x00\x00Feature not set\x00"
        self.app.expected_calls[
            ("test-vm", "admin.vm.property.Get", "xid", None)
        ] = b"0\x00default=True type=int 42"
    
        with tempfile.TemporaryDirectory() as tmpdir:
            pidfile = os.path.join(tmpdir, "pacat.42")
            with open(pidfile, "w", encoding="ascii") as fh:
                fh.write("99999\n")
    
            with (
                unittest.mock.patch.object(
                    self.launcher, "pacat_pidfile", return_value=pidfile
                ),
                unittest.mock.patch.object(
                    self.launcher,
                    "start_audio_for_vm",
                    new_callable=unittest.mock.AsyncMock,
                ) as mock_start,
            ):
                # Unlocked stale pidfile (e.g. after lightdm restart) restarts audio
                asyncio.run(self.launcher.start_audio(vm))
>               mock_start.assert_awaited_once_with(vm)

qubesadmin/tests/tools/qvm_start_daemon.py:1317: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

self = <AsyncMock name='start_audio_for_vm' id='128298235910800'>
args = (<qubesadmin.vm.QubesVM object at 0x74afc2c6d010>,), kwargs = {}
msg = 'Expected start_audio_for_vm to have been awaited once. Awaited 0 times.'

    def assert_awaited_once_with(self, /, *args, **kwargs):
        """
        Assert that the mock was awaited exactly once and with the specified
        arguments.
        """
        if not self.await_count == 1:
            msg = (f"Expected {self._mock_name or 'mock'} to have been awaited once."
                   f" Awaited {self.await_count} times.")
>           raise AssertionError(msg)
E           AssertionError: Expected start_audio_for_vm to have been awaited once. Awaited 0 times.

/usr/lib64/python3.13/unittest/mock.py:2392: AssertionError
___________ TC_00_qvm_start_gui.test_091_cleanup_pacat_process_lock ____________

self = <qubesadmin.tests.tools.qvm_start_daemon.TC_00_qvm_start_gui testMethod=test_091_cleanup_pacat_process_lock>

    def test_091_cleanup_pacat_process_lock(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            pidfile = os.path.join(tmpdir, "pacat.43")
            with open(pidfile, "w", encoding="ascii") as fh:
                fh.write("12345\n")
    
            with (
                unittest.mock.patch.object(
                    self.launcher, "pacat_pidfile", return_value=pidfile
                ),
                unittest.mock.patch("os.kill") as mock_kill,
            ):
                # Unlocked stale pidfile: unlink without signaling recycled PID
                self.launcher.cleanup_pacat_process(43)
>               mock_kill.assert_not_called()

qubesadmin/tests/tools/qvm_start_daemon.py:1348: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

self = <MagicMock name='kill' id='128298235912480'>

    def assert_not_called(self):
        """assert that the mock was never called.
        """
        if self.call_count != 0:
            msg = ("Expected '%s' to not have been called. Called %s times.%s"
                   % (self._mock_name or 'mock',
                      self.call_count,
                      self._calls_repr()))
>           raise AssertionError(msg)
E           AssertionError: Expected 'kill' to not have been called. Called 1 times.
E           Calls: [call(12345, <Signals.SIGTERM: 15>)].

/usr/lib64/python3.13/unittest/mock.py:940: AssertionError
=========================== short test summary info ============================
FAILED qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_090_start_audio_stale_pidfile
FAILED qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_091_cleanup_pacat_process_lock
======================= 2 failed, 28 deselected in 0.25s =======================
EXPECTED_FAIL_ON_MAIN_FIX1

=== With fix ===
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /tmp/src
configfile: pyproject.toml
collecting ... collected 30 items

qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_000_kde_args PASSED [  3%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_010_common_args PASSED [  6%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_011_common_args_debug PASSED [ 10%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_012_common_args_rpc_clipboard PASSED [ 13%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_013_common_args_guid_config PASSED [ 16%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_020_start_gui_for_vm PASSED [ 20%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_021_start_gui_for_vm_hvm PASSED [ 23%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_022_start_gui_for_vm_hvm_stubdom PASSED [ 26%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_030_start_gui_for_stubdomain PASSED [ 30%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_031_start_gui_for_stubdomain_forced PASSED [ 33%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_038_start_gui_skip_preload PASSED [ 36%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_039_start_gui_for_preload PASSED [ 40%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_040_start_gui PASSED [ 43%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_041_start_gui_running SKIPPED [ 46%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_042_start_gui_pvh SKIPPED [ 50%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_050_get_monitor_layout1 PASSED [ 53%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_051_get_monitor_layout_multiple PASSED [ 56%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_052_get_monitor_layout_hidpi1 PASSED [ 60%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_052_get_monitor_layout_hidpi2 PASSED [ 63%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_052_get_monitor_layout_hidpi3 PASSED [ 66%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_060_send_monitor_layout PASSED [ 70%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_061_send_monitor_layout_exclude PASSED [ 73%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_062_send_monitor_layout_not_running PASSED [ 76%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_063_send_monitor_layout_signal_existing PASSED [ 80%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_070_send_monitor_layout_all PASSED [ 83%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_071_validators PASSED [ 86%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_072_feature_validation PASSED [ 90%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_080_connection_established PASSED [ 93%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_090_start_audio_stale_pidfile PASSED [ 96%]
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_091_cleanup_pacat_process_lock PASSED [100%]

=============================== warnings summary ===============================
qubesadmin/tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_080_connection_established
  /usr/lib64/python3.13/asyncio/base_events.py:750: RuntimeWarning: coroutine 'AsyncMockMixin._execute_mock_call' was never awaited
    self._ready.clear()
  Enable tracemalloc to get traceback where the object was allocated.
  See https://docs.pytest.org/en/stable/how-to/capture-warnings.html#resource-warnings for more info.

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=================== 28 passed, 2 skipped, 1 warning in 0.22s ===================


------------------
---------------------
-----------
-----------
--------------------
--------
------------------------------------
Your code has been rated at 10.00/10
```

</details>

Fixes QubesOS/qubes-issues#10960

Written with AI assistance.
