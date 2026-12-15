Any qube can stop dom0's `qvm-start-daemon` (and any other qubesadmin `admin.Events` listener) with one `qubes.FeaturesRequest` call, which the default policy allows from every qube. Qubes started after that get no GUI or audio daemon until the user logs in again.

`admin.Events` forwards the internal `features-request` event. Its `untrusted_features` argument is the whole dict the qube wrote under `/features-request/`, sent as one field. 24 values of 3000 bytes make that field 72 KB. qubesadmin's `EventsDispatcher` reads fields with `StreamReader.readuntil()` and the default 64 KiB limit, and `listen_for_events()` doesn't catch the error:

```
  File "/usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py", line 192, in _listen_for_events
    value = (await reader.readuntil(b'\0'))[:-1].\
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit
```

Only extensions inside qubesd handle `features-request` (core features, services, windows, whonix, kicksecure). Nothing in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or the other `qubes-*` repos subscribes to it over `admin.Events`. This treats it as an internal event, like `domain-is-fully-usable`; handlers inside qubesd still get it.

Tested on a nested Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36) with this change built into the core-dom0 RPM. The request came from the normal user in an AppVM:

| | stock 4.3.53 | with this change |
|---|---|---|
| `admin.Events` listener (qubesadmin `EventsDispatcher`) | dies: `LimitOverrunError` | keeps running, gets the later shutdown, start and feature events |
| `qvm-start-daemon --watch` | dies with the same traceback a few seconds after the request; no "Starting GUI" when the qube restarts | keeps running; "Starting GUI" and "Starting AUDIO" on restart |
| qubesd's own `features-request` handler | runs | runs |

`qvm-start-daemon` ran against Xvnc (this dom0 has no monitor) and was given the qube's name instead of `--all`; it's the same event loop. The tray widgets weren't run in this test. Unit test, black and pylint pass on current `main`, and the commit cherry-picks cleanly onto `release4.3`.

This doesn't change the 64 KiB per-field limit on the client side. A two-line qubes-core-admin-client change that reconnects on `LimitOverrunError` is tested in the same record, if you want it as well. Full record (live log, qubesd journal, client fix): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md

<details><summary>Live run: stock 4.3.53, then with this change (incl. normal-use check)</summary>

```
### host / versions
dom0
boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
Sat Dec 12 05:29:09 PM UTC 2026
$ rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client qubes-desktop-linux-manager
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
rpm -V before: [.M.......    /var/run/qubes ]
dom0 KSM run: 0
25:qubes.FeaturesRequest   *           @anyvm	        dom0	    allow
2026-12-12T17:29:09Z START create test-vm (debian-13-xfce, netvm none); phases stock -> core-dom0 4.3.53-1.u5vcore -> python3-qubesadmin 4.3.36-1.u5vcli

### X display for qvm-start-daemon (dom0 here has no monitor; Xvnc :19 stands in for the session's :0)
113853 Xvnc :19 -SecurityTypes None -localhost -geometry 1280x800

### create throwaway qube
$ qvm-create -t debian-13-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=400 test-vm
$ qvm-start test-vm

### [stock] start qvm-start-daemon --watch (same event loop as the session autostart --all --watch, limited to the test qube) and an admin.Events listener (as user)
qvm-start-daemon pid 115744, listener pid 115747

### [stock] attack: inside test-vm as the normal user, 24 QubesDB values of 3000 bytes + qubes.FeaturesRequest
$ qvm-run -p test-vm 'bash -s' < attack.sh
keys: 24, bytes: 72288
qubes.FeaturesRequest exit 0

### [stock] are the dom0 event clients still running?
qvm-start-daemon (115744): RUNNING
admin.Events listener (115747): EXITED

### [stock] normal use: restart the qube, set a feature, send a normal features request
$ qvm-shutdown --wait --timeout 60 test-vm
$ qvm-start test-vm
$ qvm-features test-vm u5v-regression-stock 1
$ qvm-run -p test-vm 'bash -s' < valid.sh
qubes.FeaturesRequest exit 0
$ qvm-features test-vm supported-service.u5vtest
$ qvm-ls --raw-data --fields name,state test-vm
test-vm|Running
qubes-guid for test-vm (started by qvm-start-daemon): 

### [stock] clients after normal use
qvm-start-daemon (115744): EXITED
admin.Events listener (115747): EXITED

### [stock] qvm-start-daemon log
test-vm: Starting GUI
test-vm: Starting AUDIO
test-vm: Sending monitor layout
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
1797096600.262459 no /audio-input-config/test-vm entry in QubesDB
1797096601.586035 Connection to qube established, connecting to PulseAudio daemon

XDG_RUNTIME_DIR (/run/user/0) is not owned by us (uid 1000), but by uid 0! (This could e.g. happen if you try to connect to a non-root PulseAudio as a root user, over the native protocol. Don't do that.)
Traceback (most recent call last):
  File "/usr/bin/qvm-start-daemon", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_start_daemon.py", line 1200, in main
    loop.run_until_complete(events_listener)
    ~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 725, in run_until_complete
    return future.result()
           ~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py", line 144, in listen_for_events
    await self._reader_task
  File "/usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py", line 192, in _listen_for_events
    value = (await reader.readuntil(b'\0'))[:-1].\
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/streams.py", line 680, in readuntil
    raise exceptions.LimitOverrunError(
        'Separator is found, but chunk is longer than limit', match_start)
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit
1797096615.270830 vchan_is_eof (timer)
1797096615.270902 pulseaudio connection terminated
1797096615.295566 no /audio-input-config/test-vm entry in QubesDB
domain dead
libvchan_client_init_async_finish: No such process

### [stock] admin.Events listener log
17:29:59 EVENT None connection-established {}
17:30:04 LISTENER DIED: LimitOverrunError Separator is found, but chunk is longer than limit
Traceback (most recent call last):
  File "/tmp/u5v/printer.py", line 12, in <module>
    asyncio.run(d.listen_for_events())
    ~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/runners.py", line 195, in run
    return runner.run(main)
           ~~~~~~~~~~^^^^^^
  File "/usr/lib64/python3.13/asyncio/runners.py", line 118, in run
    return self._loop.run_until_complete(task)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 725, in run_until_complete
    return future.result()
           ~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py", line 144, in listen_for_events
    await self._reader_task
  File "/usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py", line 192, in _listen_for_events
    value = (await reader.readuntil(b'\0'))[:-1].\
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/streams.py", line 680, in readuntil
    raise exceptions.LimitOverrunError(
        'Separator is found, but chunk is longer than limit', match_start)
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit

### install core-dom0 with the features-request filter
2026-12-12T17:31:00Z SWAP qubes-core-dom0 -> 4.3.53-1.u5vcore (api/admin: do not send features-request on admin.Events), qubesd restart
$ rpm -Uvh --oldpackage rpms/qubes-core-dom0-4.3.53-1.u5vcore.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-1.u5vcore.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
qubesd active (ready after 1s)
$ rpm -q qubes-core-dom0 python3-qubesadmin
qubes-core-dom0-4.3.53-1.u5vcore.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch

### [core-fix] start qvm-start-daemon --watch (same event loop as the session autostart --all --watch, limited to the test qube) and an admin.Events listener (as user)
qvm-start-daemon pid 116673, listener pid 116676

### [core-fix] attack: inside test-vm as the normal user, 24 QubesDB values of 3000 bytes + qubes.FeaturesRequest
$ qvm-run -p test-vm 'bash -s' < attack.sh
keys: 24, bytes: 72288
qubes.FeaturesRequest exit 0

### [core-fix] are the dom0 event clients still running?
qvm-start-daemon (116673): RUNNING
admin.Events listener (116676): RUNNING

### [core-fix] normal use: restart the qube, set a feature, send a normal features request
$ qvm-shutdown --wait --timeout 60 test-vm
$ qvm-start test-vm
$ qvm-features test-vm u5v-regression-core-fix 1
$ qvm-run -p test-vm 'bash -s' < valid.sh
qubes.FeaturesRequest exit 0
$ qvm-features test-vm supported-service.u5vtest
$ qvm-ls --raw-data --fields name,state test-vm
test-vm|Running
qubes-guid for test-vm (started by qvm-start-daemon): 

### [core-fix] clients after normal use
qvm-start-daemon (116673): RUNNING
admin.Events listener (116676): RUNNING

### [core-fix] qvm-start-daemon log
test-vm: Starting GUI
test-vm: Starting AUDIO
test-vm: Sending monitor layout
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
1797096665.968440 no /audio-input-config/test-vm entry in QubesDB
1797096666.549042 Connection to qube established, connecting to PulseAudio daemon

XDG_RUNTIME_DIR (/run/user/0) is not owned by us (uid 1000), but by uid 0! (This could e.g. happen if you try to connect to a non-root PulseAudio as a root user, over the native protocol. Don't do that.)
test-vm: Failed to send monitor layout: b''
2026-12-12 17:31:18,301 - qvm-start-daemon - INFO - Sent SIGTERM signal to pacat-simple-vchan process 116681
qvm-start-daemon: Sent SIGTERM signal to pacat-simple-vchan process 116681
test-vm: Starting GUI
test-vm: Starting AUDIO
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
test-vm: Sending monitor layout
1797096713.879045 no /audio-input-config/test-vm entry in QubesDB
1797096715.554613 Connection to qube established, connecting to PulseAudio daemon

XDG_RUNTIME_DIR (/run/user/0) is not owned by us (uid 1000), but by uid 0! (This could e.g. happen if you try to connect to a non-root PulseAudio as a root user, over the native protocol. Don't do that.)

### [core-fix] admin.Events listener log
17:31:05 EVENT None connection-established {}
17:31:19 EVENT test-vm domain-shutdown {}
17:31:20 EVENT test-vm domain-pre-start {'start_guid': 'True', 'mem_required': 'None'}
17:31:23 EVENT test-vm domain-spawn {'start_guid': 'True'}
17:31:53 EVENT test-vm domain-start {'start_guid': 'True'}
17:31:53 EVENT test-vm domain-feature-pre-set:u5v-regression-core-fix {'feature': 'u5v-regression-core-fix', 'value': '1'}
17:31:53 EVENT test-vm domain-feature-set:u5v-regression-core-fix {'feature': 'u5v-regression-core-fix', 'value': '1'}

### [core-fix] qubesd journal (pid 116659 = patched qubesd): its own features-request handler still runs
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.test-vm: Ignoring qubes.NotifyTools for template-based VM
```

</details>

<details><summary>Unit test (fails without the fix), black, pylint, full api_admin on main d6f47cb4</summary>

```
base d6f47cb4
--- black ---
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- pylint ---

------------------------------------
Your code has been rated at 10.00/10

--- events AFTER ---
........                                                                 [100%]
8 passed, 296 deselected in 3.25s
--- full AFTER ---
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
35
--- events BEFORE (fix reverted) ---
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_278_events_skip_features_request
1 failed, 7 passed, 296 deselected in 3.32s
--- full BEFORE (plain main) ---
35
--- failing-set diff before/after ---
bash: line 14: diff: command not found
--- merge-tree vs open PRs ---
PR #1013: with fix CONFLICT, plain main CONFLICT
PR #1019: with fix CLEAN, plain main CLEAN
PR #1020: with fix CLEAN, plain main CLEAN
PR #1021: with fix CLEAN, plain main CLEAN
PR #1012: with fix CLEAN, plain main CLEAN
PR #1004: with fix CLEAN, plain main CLEAN
PR #1003: with fix CLEAN, plain main CLEAN
PR #989: with fix CLEAN, plain main CLEAN
PR #939: with fix CONFLICT, plain main CONFLICT
PR #970: with fix CONFLICT, plain main CONFLICT
```

The 35 failures in the full `api_admin` run are the same count on plain `main` in this container (environment, not this change).

</details>

Written with AI assistance.