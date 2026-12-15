Title: api/admin: don't send features-request on admin.Events [bug:mid]

Any qube can stop dom0's `qvm-start-daemon` (and any other `admin.Events` client) with one `qubes.FeaturesRequest` call, which the default policy allows from `@anyvm`. Qubes started later in the same session then get no GUI or audio daemon until the user logs in again.

`admin.Events` forwards the internal `features-request` event. Its `untrusted_features` argument is the whole dict the qube wrote under `/features-request/`, sent as one field. 24 values of 3000 bytes make that field 72 KB. qubesadmin's `EventsDispatcher` reads fields with `StreamReader.readuntil()` and the default 64 KiB limit, so it raises `LimitOverrunError`, which `listen_for_events()` doesn't catch.

Only extensions inside qubesd handle `features-request`. Nothing in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or the other `qubes-*` repos subscribes to it over `admin.Events`. This treats it as an internal event, next to `domain-is-fully-usable`; handlers inside qubesd still get it.

Tested on a nested Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36), with this commit on top of v4.3.53 built into the core-dom0 RPM. The request came from the normal user in an AppVM:

| | stock 4.3.53 | with this change |
|---|---|---|
| `admin.Events` listener (qubesadmin `EventsDispatcher`) | dies: `LimitOverrunError` | keeps running, gets the later shutdown, start and feature events |
| `qvm-start-daemon --watch` | dies with the same traceback; no "Starting GUI" when the qube restarts | keeps running; "Starting GUI" and "Starting AUDIO" on restart |
| qubesd handles the request itself | yes | yes |

`qvm-start-daemon` ran against Xvnc (this dom0 has no monitor) and was given the qube's name instead of `--all`; it's the same event loop. The tray widgets weren't run in this test. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md

This doesn't change the 64 KiB per-field limit on the client side. A two-line change to qubes-core-admin-client that reconnects on `LimitOverrunError` is tested in the same record, if you want it as well.

<details><summary>Setup: versions, policy, test qube (nested Qubes 4.3.2)</summary>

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
2026-12-12T17:29:09Z EXP-U5-ver START create e2e-u5v-atk (debian-13-xfce, netvm none); phases stock -> core-dom0 4.3.53-1.u5vcore -> python3-qubesadmin 4.3.36-1.u5vcli

### X display for qvm-start-daemon (dom0 here has no monitor; Xvnc :19 stands in for the session's :0)
113853 Xvnc :19 -SecurityTypes None -localhost -geometry 1280x800

### create throwaway qube
$ qvm-create -t debian-13-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=400 e2e-u5v-atk
$ qvm-start e2e-u5v-atk
```

</details>

<details><summary>Before: stock qubes-core-dom0 4.3.53-1</summary>

```
### [stock] start qvm-start-daemon --watch (same event loop as the session autostart --all --watch, limited to the test qube) and an admin.Events listener (as user)
qvm-start-daemon pid 115744, listener pid 115747

### [stock] attack: inside e2e-u5v-atk as the normal user, 24 QubesDB values of 3000 bytes + qubes.FeaturesRequest
$ qvm-run -p e2e-u5v-atk 'bash -s' < attack.sh
keys: 24, bytes: 72288
qubes.FeaturesRequest exit 0

### [stock] are the dom0 event clients still running?
qvm-start-daemon (115744): RUNNING
admin.Events listener (115747): EXITED

### [stock] normal use: restart the qube, set a feature, send a normal features request
$ qvm-shutdown --wait --timeout 60 e2e-u5v-atk
$ qvm-start e2e-u5v-atk
$ qvm-features e2e-u5v-atk u5v-regression-stock 1
$ qvm-run -p e2e-u5v-atk 'bash -s' < valid.sh
qubes.FeaturesRequest exit 0
$ qvm-features e2e-u5v-atk supported-service.u5vtest
$ qvm-ls --raw-data --fields name,state e2e-u5v-atk
e2e-u5v-atk|Running
qubes-guid for e2e-u5v-atk (started by qvm-start-daemon): 

### [stock] clients after normal use
qvm-start-daemon (115744): EXITED
admin.Events listener (115747): EXITED

### [stock] qvm-start-daemon log
e2e-u5v-atk: Starting GUI
e2e-u5v-atk: Starting AUDIO
e2e-u5v-atk: Sending monitor layout
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
1797096600.262459 no /audio-input-config/e2e-u5v-atk entry in QubesDB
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
1797096615.295566 no /audio-input-config/e2e-u5v-atk entry in QubesDB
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
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 + this commit (RPM), incl. normal-use regression</summary>

```
### install core-dom0 with the features-request filter
2026-12-12T17:31:00Z EXP-U5-ver SWAP qubes-core-dom0 -> 4.3.53-1.u5vcore (api/admin: do not send features-request on admin.Events), qubesd restart
$ rpm -Uvh --oldpackage /root/e2e/exp-u5-ver/rpms/qubes-core-dom0-4.3.53-1.u5vcore.fc41.noarch.rpm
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

### [core-fix] attack: inside e2e-u5v-atk as the normal user, 24 QubesDB values of 3000 bytes + qubes.FeaturesRequest
$ qvm-run -p e2e-u5v-atk 'bash -s' < attack.sh
keys: 24, bytes: 72288
qubes.FeaturesRequest exit 0

### [core-fix] are the dom0 event clients still running?
qvm-start-daemon (116673): RUNNING
admin.Events listener (116676): RUNNING

### [core-fix] normal use: restart the qube, set a feature, send a normal features request
$ qvm-shutdown --wait --timeout 60 e2e-u5v-atk
$ qvm-start e2e-u5v-atk
$ qvm-features e2e-u5v-atk u5v-regression-core-fix 1
$ qvm-run -p e2e-u5v-atk 'bash -s' < valid.sh
qubes.FeaturesRequest exit 0
$ qvm-features e2e-u5v-atk supported-service.u5vtest
$ qvm-ls --raw-data --fields name,state e2e-u5v-atk
e2e-u5v-atk|Running
qubes-guid for e2e-u5v-atk (started by qvm-start-daemon): 

### [core-fix] clients after normal use
qvm-start-daemon (116673): RUNNING
admin.Events listener (116676): RUNNING

### [core-fix] qvm-start-daemon log
e2e-u5v-atk: Starting GUI
e2e-u5v-atk: Starting AUDIO
e2e-u5v-atk: Sending monitor layout
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
1797096665.968440 no /audio-input-config/e2e-u5v-atk entry in QubesDB
1797096666.549042 Connection to qube established, connecting to PulseAudio daemon

XDG_RUNTIME_DIR (/run/user/0) is not owned by us (uid 1000), but by uid 0! (This could e.g. happen if you try to connect to a non-root PulseAudio as a root user, over the native protocol. Don't do that.)
e2e-u5v-atk: Failed to send monitor layout: b''
2026-12-12 17:31:18,301 - qvm-start-daemon - INFO - Sent SIGTERM signal to pacat-simple-vchan process 116681
qvm-start-daemon: Sent SIGTERM signal to pacat-simple-vchan process 116681
e2e-u5v-atk: Starting GUI
e2e-u5v-atk: Starting AUDIO
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
e2e-u5v-atk: Sending monitor layout
1797096713.879045 no /audio-input-config/e2e-u5v-atk entry in QubesDB
1797096715.554613 Connection to qube established, connecting to PulseAudio daemon

XDG_RUNTIME_DIR (/run/user/0) is not owned by us (uid 1000), but by uid 0! (This could e.g. happen if you try to connect to a non-root PulseAudio as a root user, over the native protocol. Don't do that.)

### [core-fix] admin.Events listener log
17:31:05 EVENT None connection-established {}
17:31:19 EVENT e2e-u5v-atk domain-shutdown {}
17:31:20 EVENT e2e-u5v-atk domain-pre-start {'start_guid': 'True', 'mem_required': 'None'}
17:31:23 EVENT e2e-u5v-atk domain-spawn {'start_guid': 'True'}
17:31:53 EVENT e2e-u5v-atk domain-start {'start_guid': 'True'}
17:31:53 EVENT e2e-u5v-atk domain-feature-pre-set:u5v-regression-core-fix {'feature': 'u5v-regression-core-fix', 'value': '1'}
17:31:53 EVENT e2e-u5v-atk domain-feature-set:u5v-regression-core-fix {'feature': 'u5v-regression-core-fix', 'value': '1'}
```

</details>

<details><summary>qubesd journal: in-process features-request handlers still run with the change (qubesd pid 116659 = patched)</summary>

```
Dec 12 17:30:04 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:30:04 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:30:04 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:30:04 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:30:53 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:30:53 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:30:53 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:30:53 dom0 qubesd[110707]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:02 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
Dec 12 17:31:03 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
Dec 12 17:31:04 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
Dec 12 17:31:05 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:10 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:31:55 dom0 qubesd[116659]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:32:04 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
Dec 12 17:32:05 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
Dec 12 17:32:07 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
Dec 12 17:32:08 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
Dec 12 17:32:13 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:32:13 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:32:13 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:32:13 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:33:03 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:33:03 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.FeaturesRequest from template-based VM
Dec 12 17:33:03 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:33:03 dom0 qubesd[117584]: WARNING: vm.e2e-u5v-atk: Ignoring qubes.NotifyTools for template-based VM
Dec 12 17:33:13 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
Dec 12 17:33:14 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
Dec 12 17:33:15 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
Dec 12 17:33:16 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
```

</details>

<details><summary>Companion client change (qubes-core-admin-client 4.3.36 + reconnect fix, stock qubesd)</summary>

```
### back to stock core-dom0, install python3-qubesadmin with the reconnect fix
2026-12-12T17:32:02Z EXP-U5-ver SWAP qubes-core-dom0 -> 4.3.53-1 stock, python3-qubesadmin+qubes-core-admin-client -> 4.3.36-1.u5vcli (events: reconnect on oversized field)
$ rpm -Uvh --oldpackage --replacepkgs /root/e2e/exp-u5-ver/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.u5vcore.fc41 ########################################
$ rpm -Uvh --oldpackage /root/e2e/exp-u5-ver/rpms/python3-qubesadmin-4.3.36-1.u5vcli.fc41.noarch.rpm /root/e2e/exp-u5-ver/rpms/qubes-core-admin-client-4.3.36-1.u5vcli.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.u5vcli.fc4########################################
qubes-core-admin-client-4.3.36-1.u5vcl########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
qubesd active (ready after 1s)
$ rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.u5vcli.fc41.noarch
qubes-core-admin-client-4.3.36-1.u5vcli.fc41.noarch

### [client-fix] start qvm-start-daemon --watch (same event loop as the session autostart --all --watch, limited to the test qube) and an admin.Events listener (as user)
qvm-start-daemon pid 117601, listener pid 117604

### [client-fix] attack: inside e2e-u5v-atk as the normal user, 24 QubesDB values of 3000 bytes + qubes.FeaturesRequest
$ qvm-run -p e2e-u5v-atk 'bash -s' < attack.sh
keys: 24, bytes: 72288
qubes.FeaturesRequest exit 0

### [client-fix] are the dom0 event clients still running?
qvm-start-daemon (117601): RUNNING
admin.Events listener (117604): RUNNING

### [client-fix] normal use: restart the qube, set a feature, send a normal features request
$ qvm-shutdown --wait --timeout 60 e2e-u5v-atk
$ qvm-start e2e-u5v-atk
$ qvm-features e2e-u5v-atk u5v-regression-client-fix 1
$ qvm-run -p e2e-u5v-atk 'bash -s' < valid.sh
qubes.FeaturesRequest exit 0
$ qvm-features e2e-u5v-atk supported-service.u5vtest
$ qvm-ls --raw-data --fields name,state e2e-u5v-atk
e2e-u5v-atk|Running
qubes-guid for e2e-u5v-atk (started by qvm-start-daemon): 

### [client-fix] clients after normal use
qvm-start-daemon (117601): RUNNING
admin.Events listener (117604): RUNNING

### [client-fix] qvm-start-daemon log
e2e-u5v-atk: Starting GUI
e2e-u5v-atk: AUDIO process exists. Skipping.
e2e-u5v-atk: Sending monitor layout
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
app: Connection to qubesd terminated, reconnecting in 1.0 seconds
e2e-u5v-atk: Starting GUI
e2e-u5v-atk: AUDIO process exists. Skipping.
e2e-u5v-atk: Sending monitor layout
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
e2e-u5v-atk: Failed to send monitor layout: b''
e2e-u5v-atk: Failed to send monitor layout: b''
2026-12-12 17:32:25,285 - qvm-start-daemon - ERROR - Failed to send SIGTERM signal for the pacat-simple-vchan with xid of 68
qvm-start-daemon: Failed to send SIGTERM signal for the pacat-simple-vchan with xid of 68
e2e-u5v-atk: Starting GUI
e2e-u5v-atk: Starting AUDIO
Missing /var/run/qubes/shm.id.19; run X with preloaded shmoverride
e2e-u5v-atk: Sending monitor layout
1797096782.335232 no /audio-input-config/e2e-u5v-atk entry in QubesDB
1797096783.930513 Connection to qube established, connecting to PulseAudio daemon

XDG_RUNTIME_DIR (/run/user/0) is not owned by us (uid 1000), but by uid 0! (This could e.g. happen if you try to connect to a non-root PulseAudio as a root user, over the native protocol. Don't do that.)

### [client-fix] admin.Events listener log
17:32:08 EVENT None connection-established {}
Connection to qubesd terminated, reconnecting in 1.0 seconds
17:32:14 EVENT None connection-established {}
17:32:26 EVENT e2e-u5v-atk domain-shutdown {}
17:32:27 EVENT e2e-u5v-atk domain-pre-start {'start_guid': 'True', 'mem_required': 'None'}
17:32:30 EVENT e2e-u5v-atk domain-spawn {'start_guid': 'True'}
17:33:02 EVENT e2e-u5v-atk domain-start {'start_guid': 'True'}
17:33:02 EVENT e2e-u5v-atk domain-feature-pre-set:u5v-regression-client-fix {'feature': 'u5v-regression-client-fix', 'value': '1'}
17:33:02 EVENT e2e-u5v-atk domain-feature-set:u5v-regression-client-fix {'feature': 'u5v-regression-client-fix', 'value': '1'}
17:33:03 EVENT e2e-u5v-atk features-request {'untrusted_features': "{'supported-service.u5vtest': '1'}"}
```

</details>

<details><summary>Restore to stock (rpm -V)</summary>

```
### restore stock packages
qubesd active (ready after 1s)
$ rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
rpm -V: [.M.......    /var/run/qubes ]
qubesd active; e2e-u5v-atk exists: no
2026-12-12T17:33:25Z EXP-U5-ver END restored stock qubes-core-dom0 4.3.53-1 + python3-qubesadmin/qubes-core-admin-client 4.3.36-1, rpm -V=[.M.......    /var/run/qubes ], qubesd active, boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
```

</details>

<details><summary>Unit tests, black, pylint (main and release4.3), merge check against open PRs</summary>

```
##### u5v-main 7469341b (base d6f47cb4)
qubes.egg-info
--- black --check -l 80 ---
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- pylint (changed files) ---
+===========+============+




------------------------------------
Your code has been rated at 10.00/10

--- pylint on base (HEAD~1) for comparison ---

------------------------------------
Your code has been rated at 10.00/10

--- pytest AFTER ---
........                                                                 [100%]
8 passed, 296 deselected in 3.36s
--- pytest full api_admin AFTER ---
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_655_vm_device_set_mode_invalid_value
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
35 failed, 264 passed, 5 skipped, 242 subtests passed in 35.41s
--- pytest BEFORE (fix reverted in qubes/api/admin.py) ---
E       AssertionError: [call[848 chars]e>, 'features-request', untrusted_features={'x[888 chars]bc')] != [call[848 chars]e>, 'test-event', arg1='abc')]
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_276_events_skip_features_request
1 failed, 7 passed, 296 deselected in 3.34s
##### u5v-r43 3bc2c0e9 (base 16d5a733)
qubes.egg-info
--- black --check -l 80 ---
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- pylint (changed files) ---
+-------------------------------+------------+




----------------------------------------------------------------------
Your code has been rated at 9.99/10 -- below fail-under threshold (10)

--- pylint on base (HEAD~1) for comparison ---

----------------------------------------------------------------------
Your code has been rated at 9.99/10 -- below fail-under threshold (10)

--- pytest AFTER ---
....                                                                     [100%]
4 passed, 257 deselected in 3.76s
--- pytest full api_admin AFTER ---
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_655_vm_device_set_mode_invalid_value
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_notes_set - qubes.exc.Protoc...
34 failed, 222 passed, 5 skipped, 244 subtests passed in 33.14s
--- pytest BEFORE (fix reverted in qubes/api/admin.py) ---
E       AssertionError: [call[821 chars]e>, 'features-request', untrusted_features={'x[861 chars]bc')] != [call[821 chars]e>, 'test-event', arg1='abc')]
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_276_events_skip_features_request
1 failed, 3 passed, 257 deselected in 2.49s
##### merge-tree u5v-main vs our open core-admin PRs
PR #997: with fix CLEAN, with plain origin/main CLEAN
PR #999: with fix CLEAN, with plain origin/main CLEAN
PR #1000: with fix CLEAN, with plain origin/main CLEAN
PR #1005: with fix CONFLICT, with plain origin/main CONFLICT
PR #1006: with fix CLEAN, with plain origin/main CLEAN
PR #1007: with fix CLEAN, with plain origin/main CLEAN
PR #1010: with fix CLEAN, with plain origin/main CLEAN
PR #1011: with fix CLEAN, with plain origin/main CLEAN
PR #1014: with fix CLEAN, with plain origin/main CLEAN
PR #1015: with fix CLEAN, with plain origin/main CLEAN
PR #1016: with fix CLEAN, with plain origin/main CLEAN
PR #1017: with fix CLEAN, with plain origin/main CLEAN
PR #1018: with fix CONFLICT, with plain origin/main CONFLICT
PR #1019: with fix CLEAN, with plain origin/main CLEAN
##### merge-tree client u5v-main vs our open client PRs
PR #540: CLEAN
PR #541: CLEAN
PR #542: CLEAN
PR #543: CLEAN
PR #544: CLEAN
PR #545: CLEAN

```

</details>

Written with AI assistance.
