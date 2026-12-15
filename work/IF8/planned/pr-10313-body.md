When `EventsDispatcher` property caching is enabled, `qvm-start-daemon` in an AudioVM with a least-privilege `admin.Events` policy receives stale cached `xid=-1` on `domain-start` for non-disposable qubes that were halted when the AudioVM started, breaking audio for those qubes.

`EventsDispatcher.handle()` updates `_power_state_cache` and clears the device cache on `POWER_EVENTS`, but leaves runtime Xen properties (`xid`, `stubdom_xid`, `stubdom_uuid`, `start_time`) in `_properties_cache` unless a separate `property-reset:*` event arrives. When `admin.Events` is restricted to domain lifecycle events (as in #10313), `xid` stays `-1` after `domain-start`. In addition, `qubesd` never emits `property-reset:stubdom_uuid`, so `stubdom_uuid` stays stale across restarts even with `admin.Events *` in dom0.

`_update_power_state_cache()` now drops `xid`, `stubdom_xid`, `stubdom_uuid`, and `start_time` from `_properties_cache` on domain start and stop lifecycle events (`domain-pre-start`, `domain-spawn`, `domain-start`, `domain-start-failed`, `domain-stopped`, `domain-shutdown`), while preserving them on pause/resume/pre-shutdown events and preserving all other cached properties. `POWER_EVENTS` also includes `domain-spawn` and `domain-stopped`.

Tested on a nested Qubes OS 4.3.2 lab (KSM on at L0, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`) with an AudioVM (`fedora-44-xfce`, `qubes-audio-daemon-4.3.20-1.fc44`, least-privilege `admin.Events` policy from #10313) and a non-disposable AppVM started after the AudioVM. Built native Fedora 44 and Fedora 41 RPMs from `release4.3` (`57a4b6c6baff`) with the same change (`4.3.36-1.if8fix2.fc44` in the AudioVM, `4.3.36-1.if8fix2.fc41` in dom0). Also tested directly on `main` (`9bd168a0`) with `pytest` (`80 passed` in `tests/events.py` and `tests/app.py`, excluding `test_014_run_service_prefix_data` which fails identically on unmodified `main` without a PTY; the new test fails on unmodified `main`) and `pylint` (`10.00/10`). Backporting to `release4.3` needs a minor context adjustment in `qubesadmin/events/__init__.py` because `POWER_EVENTS` is an inline tuple there.

| Check | Stock `4.3.36-1.fc44` | Patched `4.3.36-1.if8fix2.fc44` |
|---|---|---|
| Start halted AppVM after AudioVM watches | `Skipping AUDIO start: invalid XID (-1)` (actual `xid=14`), no `pacat` | `Starting AUDIO`, `pacat-simple-vchan -l 25` (actual `xid=25`) |
| 440 Hz PCM captured in AudioVM (`auto_null.monitor`) | `peak=0 nonzero=0` | `peak=14999 nonzero=173636` |
| Shutdown and restart AppVM (new Xen `xid=26`) | Stale XID | Old `pacat` stopped (`0`), new `pacat -l 26` started, `peak=14999 nonzero=170076` |
| Dom0 `EventsDispatcher` cache lifecycle (`fc41` RPM) | Runtime props stay cached across `domain-start` | Dropped on `domain-shutdown`/`domain-start`, kept on `domain-paused`/`unpaused`, `audiovm` preserved |

Key observed lines in the AudioVM:

```text
# Stock 4.3.36-1.fc44 (actual client xid=14):
e2e-if8-client: Skipping AUDIO start: invalid XID (-1)
SYSAUDIO_CAPTURE rc=0 peak=0 nonzero=0

# Patched 4.3.36-1.if8fix2.fc44 (Run 1 xid=25, Run 2 restart xid=26):
e2e-if8-client: Starting AUDIO
user 1094 1044 ... /usr/bin/pacat-simple-vchan -l 25 e2e-if8-client
SYSAUDIO_CAPTURE rc=0 peak=14999 nonzero=173636
user 1310 1044 ... /usr/bin/pacat-simple-vchan -l 26 e2e-if8-client
SYSAUDIO_CAPTURE rc=0 peak=14999 nonzero=170076
```

Not tested with physical PCI audio passthrough (nested lab uses PipeWire `qubes-sink` / `auto_null.monitor`), live HVM `stubdom_uuid` boot (verified via unit tests and dom0 `EventsDispatcher` cache lifecycle check), or a 4.4-devel RPM installed on 4.3.2. Full raw logs and patch: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/90b68bd5c86dedac4dfcf33c63449cb1cb57d9d2/proofs/QubesOS__qubes-core-admin-client__10313-events-runtime-cache/README.md).

<details>
<summary>Before: stock 4.3.36-1.fc44 AudioVM trace</summary>

```text
=== #10313 BEFORE (stock python3-qubesadmin-4.3.36-1.fc44 in e2e-if8-sysaudio) ===
host=dom0 boot_id=b654d481-6991-4d8e-8946-953d54842474 kernel=6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
total 0
drwxr-xr-x.  2 root root 160 Dec 13 00:20 .
drwxr-xr-x. 42 root root 980 Dec 13 00:17 ..
-rw-r--r--.  1 root root   0 Dec 13 00:17 audiovm
-rw-r--r--.  1 root root   0 Dec 13 00:17 evolution-data-server
-rw-r--r--.  1 root root   0 Dec 13 00:17 meminfo-writer
-rw-r--r--.  1 root root   0 Dec 13 00:17 qubes-update-check
-rw-r--r--.  1 root root   0 Dec 13 00:17 software-rendering
-rw-r--r--.  1 root root   0 Dec 13 00:17 tracker
python3-qubesadmin-4.3.36-1.fc44.noarch
qubes-core-admin-client-4.3.36-1.fc44.noarch
qubes-audio-daemon-4.3.20-1.fc44.x86_64
active
--- initial qsd log (e2e-if8-client is halted -> GetAll caches xid=-1) ---
Can't open display 
--- Starting halted non-disposable e2e-if8-client AFTER e2e-if8-sysaudio is watching ---
dom0 actual: e2e-if8-client xid=14
--- e2e-if8-sysaudio qvm-start-daemon log (stock) ---
Can't open display 
e2e-if8-client: Skipping AUDIO start: invalid XID (-1)
--- pacat processes in e2e-if8-sysaudio ---
(none)
--- wpctl streams in e2e-if8-sysaudio ---
 └─ Streams:

Video
 ├─ Devices:
 │  
--
 └─ Streams:

Settings
 └─ Default Configured Devices:
--- Audio probe: e2e-if8-client -> e2e-if8-sysaudio (stock BEFORE) ---
SYSAUDIO_CAPTURE rc=0 peak=0 nonzero=0
--- Dom0 live EventsDispatcher check on PVH e2e-if8-client restart (also checks xid/start_time/stubdom_uuid cache behavior) ---
```

</details>

<details>
<summary>After and regressions R1/R2: patched 4.3.36-1.if8fix2.fc44 AudioVM + fc41 dom0 trace</summary>

```text
=== #10313 AFTER (patched python3-qubesadmin-4.3.36-1.if8fix2.fc44 RPM in e2e-if8-sysaudio) ===
host=dom0 boot_id=b654d481-6991-4d8e-8946-953d54842474 kernel=6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-pydbus-0.6.0-34.fc44          ########################################
libconfig-1.8.2-2.fc44                ########################################
qubes-audio-daemon-4.3.20-1.fc44      ########################################
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.if8fix2.fc########################################
qubes-core-admin-client-4.3.36-1.if8fi########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.fc44 ########################################
python3-qubesadmin-4.3.36-1.fc44      ########################################
python3-qubesadmin-4.3.36-1.if8fix2.fc44.noarch
qubes-core-admin-client-4.3.36-1.if8fix2.fc44.noarch
qubes-audio-daemon-4.3.20-1.fc44.x86_64
active
--- Starting halted non-disposable e2e-if8-client (Run 1) AFTER e2e-if8-sysaudio is watching ---
dom0 actual Run 1: e2e-if8-client xid=25
--- e2e-if8-sysaudio qvm-start-daemon log (PATCHED Run 1) ---
Can't open display 
e2e-if8-client: Starting AUDIO
1797122838.418105 no /audio-input-config/e2e-if8-client entry in QubesDB
1797122839.788356 Connection to qube established, connecting to PulseAudio daemon

1797122839.920549 Connection established.[K
1797122839.924689 Stream already corked
1797122839.960682 Stream successfully created.
1797122839.960694 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
1797122839.960706 Using sample spec 's16le 2ch 44100Hz', channel map 'front-left,front-right'.
1797122839.960710 Connected to device qubes-sink (34, not suspended).
--- pacat processes in e2e-if8-sysaudio ---
user        1094    1044  1 00:47 ?        00:00:00 /usr/bin/pacat-simple-vchan -l 25 e2e-if8-client
--- wpctl streams in e2e-if8-sysaudio ---
 └─ Streams:
        60. e2e-if8-client                                              
             61. output_FL       > Qubes Virtual Audio Sink:playback_FL	[paused]
             62. output_FR       > Qubes Virtual Audio Sink:playback_FR	[paused]

--
 └─ Streams:

Settings
 └─ Default Configured Devices:
--- Audio probe Run 1: e2e-if8-client -> e2e-if8-sysaudio (PATCHED) ---
SYSAUDIO_CAPTURE rc=0 peak=14999 nonzero=173636
=== REGRESSION R1 (#10313): Shutdown + restart e2e-if8-client (new XID!) ===
After shutdown pacat count: 0
dom0 actual Run 2: e2e-if8-client xid=26 (was 25)
--- pacat processes Run 2 ---
user        1310    1044  1 00:48 ?        00:00:00 /usr/bin/pacat-simple-vchan -l 26 e2e-if8-client
SYSAUDIO_CAPTURE rc=0 peak=14999 nonzero=170076
=== REGRESSION R2 (#10313): Dom0 patched fc41 RPM EventsDispatcher cache lifecycle ===
python3-qubesadmin-4.3.36-1.if8fix2.fc41.noarch
qubes-core-admin-client-4.3.36-1.if8fix2.fc41.noarch
DOM0_PRIMED: {'xid': (True, 26), 'stubdom_xid': (True, -1), 'stubdom_uuid': (True, ''), 'start_time': (True, '1797122859.08'), 'audiovm': (False, <qubesadmin.vm.QubesVM object at 0x797b501e02d0>)}
AFTER_PAUSED_XID_STILL_CACHED: True (True, 26)
AFTER_UNPAUSED_XID_STILL_CACHED: True
AFTER_SHUTDOWN_DROPPED: {'xid': False, 'stubdom_xid': False, 'stubdom_uuid': False, 'start_time': False, 'audiovm': True}
AFTER_START_DROPPED: {'xid': False, 'stubdom_xid': False, 'stubdom_uuid': False, 'start_time': False, 'audiovm': True}
AFTER_START_FRESH_LIVE_XID: 26 expected: 26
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
collecting ... collected 15 items / 13 deselected / 2 selected

qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_non_lifecycle_power_events_keep_runtime_properties PASSED [ 50%]
qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_power_events_invalidate_runtime_properties FAILED [100%]

=================================== FAILURES ===================================
____ TC_10_FeatureTagEvents.test_power_events_invalidate_runtime_properties ____

self = <qubesadmin.tests.events.TC_10_FeatureTagEvents testMethod=test_power_events_invalidate_runtime_properties>

    def test_power_events_invalidate_runtime_properties(self) -> None:
        # pylint: disable=protected-access
        runtime_props = ("xid", "stubdom_xid", "stubdom_uuid", "start_time")
        observed: dict[str, object] = {}
    
        def record_xid(subject: QubesVM, _ev: str, **_kw) -> None:
            observed["present"] = [
                p for p in runtime_props if p in subject._properties_cache
            ]
            observed["audiovm"] = subject._properties_cache.get("audiovm")
    
        for event in (
            "domain-pre-start",
            "domain-spawn",
            "domain-start",
            "domain-start-failed",
            "domain-stopped",
            "domain-shutdown",
        ):
            with self.subTest(event=event):
                observed.clear()
                self.vm._properties_cache = {
                    "xid": (True, -1),
                    "stubdom_xid": (True, -1),
                    "stubdom_uuid": (True, ""),
                    "start_time": (True, ""),
                    "audiovm": (False, self.other_vm),
                }
                dispatcher = qubesadmin.events.EventsDispatcher(self.app)
                dispatcher.add_handler(event, record_xid)
                dispatcher.handle("test-vm", event)
>               self.assertEqual(observed["present"], [])
E               AssertionError: Lists differ: ['xid', 'stubdom_xid', 'stubdom_uuid', 'start_time'] != []
E               
E               First list contains 4 additional elements.
E               First extra element 0:
E               'xid'
E               
E               - ['xid', 'stubdom_xid', 'stubdom_uuid', 'start_time']
E               + []

qubesadmin/tests/events.py:378: AssertionError
=========================== short test summary info ============================
FAILED qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_power_events_invalidate_runtime_properties
================== 1 failed, 1 passed, 13 deselected in 0.10s ==================
EXPECTED_FAIL_ON_MAIN_FIX2

=== With fix ===
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /tmp/src
configfile: pyproject.toml
collecting ... collected 81 items / 1 deselected / 80 selected

qubesadmin/tests/events.py::TC_00_Events::test_000_handler_specific PASSED [  1%]
qubesadmin/tests/events.py::TC_00_Events::test_001_handler_glob PASSED   [  2%]
qubesadmin/tests/events.py::TC_00_Events::test_002_handler_glob_partial PASSED [  3%]
qubesadmin/tests/events.py::TC_00_Events::test_003_handler_error PASSED  [  5%]
qubesadmin/tests/events.py::TC_00_Events::test_010_listen_for_events PASSED [  6%]
qubesadmin/tests/events.py::TC_00_Events::test_020_get_events_reader_local PASSED [  7%]
qubesadmin/tests/events.py::TC_00_Events::test_021_get_events_reader_local_vm PASSED [  8%]
qubesadmin/tests/events.py::TC_00_Events::test_022_get_events_reader_remote PASSED [ 10%]
qubesadmin/tests/events.py::TC_00_Events::test_023_get_events_reader_remote_vm PASSED [ 11%]
qubesadmin/tests/events.py::TC_00_Events::test_030_events_device PASSED  [ 12%]
qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_change_events_update_cache_before_callbacks PASSED [ 13%]
qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_non_lifecycle_power_events_keep_runtime_properties PASSED [ 15%]
qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_power_events_invalidate_runtime_properties PASSED [ 16%]
qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_pre_change_events_preserve_cache PASSED [ 17%]
qubesadmin/tests/events.py::TC_10_FeatureTagEvents::test_reconnection_invalidates_before_callbacks PASSED [ 18%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_000_list PASSED        [ 20%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_001_getitem PASSED     [ 21%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_002_in PASSED          [ 22%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_003_iter PASSED        [ 23%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_004_delitem PASSED     [ 25%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_005_keys PASSED        [ 26%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_006_values PASSED      [ 27%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_007_getitem_blind_mode PASSED [ 28%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_008_in_blind_mode PASSED [ 30%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_009_getitem_cache_class PASSED [ 31%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_010_getitem_cache_power_state PASSED [ 32%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_011_getitem_non_cache_power_state PASSED [ 33%]
qubesadmin/tests/app.py::TC_00_VMCollection::test_012_getitem_cached_object PASSED [ 35%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_010_new_simple PASSED     [ 36%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_011_new_template PASSED   [ 37%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_012_new_template_based PASSED [ 38%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_013_new_objects_params PASSED [ 40%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_014_new_pool PASSED       [ 41%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_015_new_pools PASSED      [ 42%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_016_new_template_based_default PASSED [ 43%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_020_get_label PASSED      [ 45%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_021_get_nonexistant_label PASSED [ 46%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_030_clone PASSED          [ 47%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_031_clone_object PASSED   [ 48%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_032_clone_pool PASSED     [ 50%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_033_clone_pools PASSED    [ 51%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_034_clone_class_change PASSED [ 52%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_035_clone_fail PASSED     [ 53%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_036_clone_ignore_errors_prop PASSED [ 55%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_037_clone_ignore_errors_feature PASSED [ 56%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_038_clone_ignore_errors_tag PASSED [ 57%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_039_clone_ignore_errors_firewall PASSED [ 58%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_040_clone_ignore_errors_storage PASSED [ 60%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_041_clone_fail_storage PASSED [ 61%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_042_clone_nondefault_pool PASSED [ 62%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_043_clone_devices PASSED  [ 63%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_044_clone_devices_fail PASSED [ 65%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_045_clone_notes_fail PASSED [ 66%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_050_automatic_reset_cache PASSED [ 67%]
qubesadmin/tests/app.py::TC_10_QubesBase::test_051_space_in_vmname PASSED [ 68%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_000_qubesd_call PASSED   [ 70%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_001_qubesd_call_none_arg PASSED [ 71%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_002_qubesd_call_none_payload PASSED [ 72%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_003_qubesd_call_payload_stream PASSED [ 73%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_004_qubesd_call_payload_stream_proc PASSED [ 75%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_005_qubesd_call_payload_stream_with_prefix PASSED [ 76%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_010_run_service PASSED   [ 77%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_011_run_service_filter_esc PASSED [ 78%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_012_run_service_user PASSED [ 80%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_013_run_service_default_target PASSED [ 81%]
qubesadmin/tests/app.py::TC_20_QubesLocal::test_015_run_service_user_colon PASSED [ 82%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_000_qubesd_call PASSED  [ 83%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_001_qubesd_call_none_arg PASSED [ 85%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_002_qubesd_call_none_payload PASSED [ 86%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_003_qubesd_call_payload_stream PASSED [ 87%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_004_qubesd_call_payload_stream_with_prefix PASSED [ 88%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_010_run_service PASSED  [ 90%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_011_run_service_filter_esc PASSED [ 91%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_012_run_service_user PASSED [ 92%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_013_run_service_default_target PASSED [ 93%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_014_run_service_no_autostart1 PASSED [ 95%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_015_run_service_no_autostart2 PASSED [ 96%]
qubesadmin/tests/app.py::TC_30_QubesRemote::test_016_run_service_prefix_data PASSED [ 97%]
qubesadmin/tests/app.py::TC_30_ContainerCacheInvalidation::test_disabling_cache_invalidates_everything PASSED [ 98%]
qubesadmin/tests/app.py::TC_30_ContainerCacheInvalidation::test_invalidate_existing_vm_containers_without_api_calls PASSED [100%]

======================= 80 passed, 1 deselected in 0.30s =======================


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

Fixes QubesOS/qubes-issues#10313

Written with AI assistance.
