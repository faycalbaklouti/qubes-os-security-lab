Restarting `lightdm.service` in dom0 leaves the qubes that were already running without audio until each one is restarted, even though their windows come back on their own.

`pacat-simple-vchan` removes its pidfile `/var/run/qubes/pacat.<xid>` only when it exits normally, so when the session is stopped the file stays behind. After the next login, `qvm-start-daemon` sees that the file exists, logs `AUDIO process exists. Skipping.` and never starts a new `pacat-simple-vchan`.

`pacat-simple-vchan` holds an exclusive `flock` on that pidfile for as long as it runs (`create_pidfile()` in qubes-gui-daemon's `pulse/pacat-simple-vchan.c`). `start_audio()` now checks the lock instead of the file, so a stale pidfile no longer blocks audio, whether a lightdm restart, a crash or `SIGKILL` left it. `cleanup_pacat_process()` checks the same lock before `os.kill()`, so it no longer sends `SIGTERM` to whatever process reused the PID written in a stale file.

Tested on Qubes OS 4.3.2 in a nested lab (dom0 kernel 6.18.64, Xen 4.19.6, qubes-audio-daemon 4.3.20, PipeWire 1.2.8). The lab has no sound card, so the check plays a 440 Hz tone in a running test qube and records dom0's `auto_null.monitor`. I compared stock `python3-qubesadmin-4.3.36-1.fc41` with the same version rebuilt from `release4.3` plus this change; the `qvm_start_daemon.py` hunk is identical on both branches. On `main`, both new tests fail without the fix and pass with it, the full test suite passes, and pylint reports nothing new.

| Check | Stock 4.3.36 | 4.3.36 + this change |
|---|---|---|
| Audio before the lightdm restart | `peak=15373 nonzero=171498` | `peak=15000 nonzero=107752` |
| `qvm-start-daemon` after the restart and re-login | `AUDIO process exists. Skipping.` | `Starting AUDIO` (new `pacat-simple-vchan`, PID 17137) |
| Audio after the restart, same running qube | `peak=0 nonzero=0` | `peak=15000 nonzero=175680` |
| Daemon run again while audio works (R1) | not run | skips, still one `pacat-simple-vchan` (`pacat_count=1`) |
| `qvm-shutdown` of the qube (R3) | not run | `pacat-simple-vchan` stopped, pidfile removed |

Key lines after `systemctl restart lightdm.service` and re-login:

```text
# Stock 4.3.36-1.fc41:
e2e-if8-aud: Starting GUI
e2e-if8-aud: AUDIO process exists. Skipping.
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=0 nonzero=0

# With this change:
e2e-if8-aud: Starting GUI
e2e-if8-aud: Starting AUDIO
AUDIO_PROBE vm=e2e-if8-aud play_rc=0 cap_rc=0 peak=15000 nonzero=175680
```

Not tested with real audio hardware, or with a `main` build installed on 4.3.2 (that package conflicts with `qubes-core-dom0 < 4.4.1`). The code change cherry-picks cleanly to `release4.3`; only the test hunk needs new context there. I can open a `release4.3` PR if you want one.

#533 also appends tests numbered 090 to 093 to `qubesadmin/tests/tools/qvm_start_daemon.py`, so whichever of the two is merged second needs a small rebase.

Raw logs and the patch: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2603088cf99a0d1383c62a27f445f9664bba2c83/proofs/QubesOS__qubes-core-admin-client__10960-lightdm-audio/README.md).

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
<summary>After and R1: patched build, lightdm restart, then the daemon run again while pacat-simple-vchan is alive</summary>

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
```

The raw log continues with a SIGKILL probe that doesn't count: it ran the one-shot `qvm-start-daemon` inside a transient `systemd-run` unit, and systemd killed the `pacat-simple-vchan` it had started when that unit exited. The lightdm run above goes through the same stale-pidfile path.

</details>

<details>
<summary>R3: qvm-shutdown still stops a live pacat-simple-vchan and removes its pidfile</summary>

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
<summary>Unit tests: the two new tests fail on main and pass with the fix; full suite</summary>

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


=== pylint (report tables cut, full output in fix1-tests-pylint.log) ===
Your code has been rated at 10.00/10

=== Full suite, CI's command under xvfb-run (python3 -m unittest discover -s qubesadmin/tests -p '*.py'), Python 3.12.3 ===
main 9bd168a0:   Ran 892 tests in 1.162s / OK (skipped=25, expected failures=2)
with this change: Ran 894 tests in 1.087s / OK (skipped=25, expected failures=2)
```

</details>

Fixes QubesOS/qubes-issues#10960

Written with AI assistance.
