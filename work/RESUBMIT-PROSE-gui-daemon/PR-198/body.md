A qube can keep getting microphone audio after the user detaches the microphone, if it reads the recorded audio slowly or not at all.

Security grounds: a compromised qube controls how fast it reads its recorded audio. If it has the microphone, this lets it get audio recorded after the user took the microphone away in dom0 (`qvm-device mic detach` or the devices widget). Attaching the microphone is a per-qube choice, off by default. The runs below showed it on Qubes OS 4.3.2: on `main` the qube got all 5 s of audio played after the detach.

While the qube doesn't read, `pacat-simple-vchan` waits in a blocking `libvchan_write()`. It sees the detach in QubesDB only when the qube reads at normal speed again, 64 s later in the longest test. With this change both vchans are non-blocking. Recorded audio that doesn't fit waits in the recording stream's queue until the qube reads, so `-b` still discards nothing while that queue has room. On the playback side this keeps a read from stalling the main loop too. That part comes from reading libxenvchan, and no run showed a blocked playback read on `main`.

Tested on bare-metal Qubes OS 4.3.2 with RPMs of `main`, this change and `main` again. A test program stood in for the qube's audio agent:

| Test program in the qube | `main` | this change | `main` again |
|---|---|---|---|
| Reads 37 kB/s: bytes it gets of a 5 s marker played after the detach | 881,852 | 0 | 881,850 |
| Same case: ms until the detach takes effect | 64,178 | 24 | 64,043 |
| Reads nothing; detach, 3 s marker, attach again: marker bytes it gets | 529,052 | 0 | 529,052 |

The older PulseAudio agent's ring sizes give the same results. With the qube's own PipeWire agent, recording works on both builds, also after a detach and attach, and `paplay` runs without an error. Both builds also discard as before with `-n`, recover from a PipeWire restart in dom0 and pass the Python microphone tests. The build with `-Werror` and the lint pass, also with #200 on top. Runs, logs and test kit: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md).

There is one behaviour change: after a long stall the qube first gets the audio queued meanwhile, up to the recording stream's `maxlength` (4 MiB here, about 24 s). pacat-simple-vchan holds that queue in memory (12.9 MB RSS after a 35 s stall, 6.6 MB before it). I didn't test the older PulseAudio agent itself, only its ring sizes. The commit cherry-picks cleanly onto `release4.3`.

Should the `-b` and `-n` help texts ("always block" and "never block on vchan I/O") change, now that neither waits in the vchan? Should the recording stream get a smaller `maxlength`?

In the logs, `x11` and `x5a` count the marker bytes played before and after the detach.

<details><summary>Before: main, with the test program in place of the qube's audio agent</summary>

```text
== 2026-12-14T20:51:08Z host dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   pipewire-1.2.8-1.fc41.x86_64 pipewire-pulseaudio-1.2.8-1.fc41.x86_64 pulseaudio-libs-17.0-2.fc41.x86_64 
   qubes-audio-daemon-4.3.20-1.fc41.x86_64 qubes-audio-dom0-4.3.20-1.fc41.x86_64 qubes-gui-daemon-4.3.20-1.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bda798ca6bdf98fc
dom0 PipeWire: sinks:  │ * 34. Dummy Output [vol: 1.00]; sources: none, so recording uses the sink's monitor
qube mic-test: template fedora-44-xfce, no network, domid 2464, audiovm dom0
qube packages: pipewire-1.6.12-1.fc44.x86_64 pipewire-qubes-4.3.21-1.fc44.x86_64 
   dc8e07097a1e5dbd61ce32932e7983b4ca36fe06a534bf5e968892e93d26f8ed  bin/pa_guest
   21b39f7ca5164e7e757c6d252b857c3116fd0e3a78e7f9d0fd2a929a0117930c  painject2.py
   536662be083c1f1f96b1a1743c7fbaf54b1d5053ed31f5486f215acea7cc5249  markdet.py
   2d85a243c370e1b0e181452e4ce7bf51b11ed1d55883fc9b6c62a4d5966e034f  t198f.sh
   rpms/rcmain: 4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d
   rpms/rc198: fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734
   qube PipeWire stopped, test program takes its place

# kit/t198f.sh, function mic_case: the test program in the qube serves the audio vchans in place of the agent
#   qvm-run -p --no-gui mic-test '/tmp/pa_guest mic <slow s> <fast s> <bytes read every 100 ms in the slow part>'
#   /usr/bin/pacat-simple-vchan -l <domid> mic-test        (installed binary, as the desktop user)
#   qvm-device mic attach mic-test dom0:mic; painject2.py 0x11 3; qvm-device mic detach mic-test dom0:mic; painject2.py 0x5a 5
#   qubesdb-read /audio-input/mic-test every 20 ms

######## rcmain (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-stalled: guest 'mic 14 8 0'
   pacat  -l pid 2330337 sha256 c4b551c3a2df1418
   20:51:31.919 mic attached
   inject 0x11 3.0 s done in 3.04 s
   20:51:35.631 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=92160 x11=0 x5a=0 frames=23040 jumps=0
   /audio-input/mic-test after the detach: detach+8227 ms (values seen:  1 0 )
   pacat log:
     1797281489.802397 no /audio-input-config/mic-test entry in QubesDB
     1797281489.806375 Recording requested but not allowed
     1797281489.822025 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797281491.902975 Setting audio-input to enabled
     1797281491.922753 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281491.922872 Recording start
     1797281503.823486 Setting audio-input to disabled
     1797281503.829535 rec stream terminated
     1797281511.806006 pulseaudio connection terminated
-- rcmain-reattach: guest 'mic 14 8 0', reattached during the stall
   pacat  -l pid 2334701 sha256 c4b551c3a2df1418
   20:51:58.833 mic attached
   inject 0x11 3.0 s done in 3.04 s
   20:52:02.592 mic detached (qvm-device returned)
   inject 0x5a 3.0 s done in 3.04 s
   20:52:06.814 mic attached again
   inject 0x11 2.0 s done in 2.03 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3502080 x11=881762 x5a=529052 frames=875520 jumps=115
   /audio-input/mic-test after the detach: not within the poll (values seen: 0 1 )
   pacat log:
     1797281516.709250 Recording requested but not allowed
     1797281516.723361 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797281518.816462 Setting audio-input to enabled
     1797281518.840013 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281518.840120 Recording start
     1797281538.708960 pulseaudio connection terminated
-- rcmain-slow37k-long: guest 'mic 70 6 3724'
   pacat  -l pid 2337780 sha256 c4b551c3a2df1418
   20:52:25.735 mic attached
   inject 0x11 3.0 s done in 3.04 s
   20:52:29.494 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=2772992 x11=529080 x5a=881852 frames=693248 jumps=86
   /audio-input/mic-test after the detach: detach+64178 ms (values seen: 1 0 )
   pacat log:
     1797281543.605593 Recording requested but not allowed
     1797281543.623053 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797281545.719368 Setting audio-input to enabled
     1797281545.737897 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281545.738001 Recording start
     1797281613.652586 Setting audio-input to disabled
     1797281613.661881 rec stream terminated
     1797281619.605783 pulseaudio connection terminated
```

</details>

<details><summary>After: the revision</summary>

```text
######## rc198 (fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734)
-- install rc198
   qubes-audio-daemon-4.4.0-1.rc198.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc198.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rc198.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bc1abd63bbfd2463
-- rc198-stalled: guest 'mic 14 8 0'
   pacat  -l pid 2353842 sha256 bc1abd63bbfd2463
   20:58:18.441 mic attached
   inject 0x11 3.0 s done in 3.05 s
   20:58:22.203 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=65536 x11=0 x5a=0 frames=16384 jumps=0
   /audio-input/mic-test after the detach: detach+12 ms (values seen: 0 1 0 )
   pacat log:
     1797281896.342133 Recording requested but not allowed
     1797281896.354078 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797281898.425911 Setting audio-input to enabled
     1797281898.442987 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281898.443167 Recording start
     1797281902.181402 Setting audio-input to disabled
     1797281902.185253 rec stream terminated
     1797281918.340036 pulseaudio connection terminated
-- rc198-reattach: guest 'mic 14 8 0', reattached during the stall
   pacat  -l pid 2356595 sha256 bc1abd63bbfd2463
   20:58:45.335 mic attached
   inject 0x11 3.0 s done in 3.03 s
   20:58:49.065 mic detached (qvm-device returned)
   inject 0x5a 3.0 s done in 3.04 s
   20:58:53.298 mic attached again
   inject 0x11 2.0 s done in 2.03 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=2168832 x11=352680 x5a=0 frames=542208 jumps=29
   /audio-input/mic-test after the detach: detach+28 ms (values seen: 0 1 0 1 )
   pacat log:
     1797281923.227463 Recording requested but not allowed
     1797281923.241206 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797281925.318485 Setting audio-input to enabled
     1797281925.335940 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281925.336043 Recording start
     1797281929.044595 Setting audio-input to disabled
     1797281929.048587 rec stream terminated
     1797281933.282901 Setting audio-input to enabled
     1797281933.295726 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281933.295875 Recording start
     1797281945.226469 pulseaudio connection terminated
-- rc198-slow37k-long: guest 'mic 70 6 3724'
   pacat  -l pid 2359319 sha256 bc1abd63bbfd2463
   20:59:12.216 mic attached
   inject 0x11 3.0 s done in 3.03 s
   20:59:15.956 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=203324 x11=97896 x5a=0 frames=50831 jumps=15
   /audio-input/mic-test after the detach: detach+24 ms (values seen: 1 0 )
   pacat log:
     1797281950.108759 Recording requested but not allowed
     1797281950.128874 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797281952.199625 Setting audio-input to enabled
     1797281952.213962 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797281952.214123 Recording start
     1797281955.935719 Setting audio-input to disabled
     1797281955.939349 rec stream terminated
     1797282026.107266 pulseaudio connection terminated
```

</details>

<details><summary>Reverted: main again, then the official packages are restored</summary>

```text
######## rcmain-again (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-again-stalled: guest 'mic 14 8 0'
   pacat  -l pid 2378982 sha256 c4b551c3a2df1418
   21:05:07.575 mic attached
   inject 0x11 3.0 s done in 3.03 s
   21:05:11.317 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=92160 x11=0 x5a=0 frames=23040 jumps=0
   /audio-input/mic-test after the detach: detach+8104 ms (values seen: 0 1 0 )
   pacat log:
     1797282305.391425 Recording requested but not allowed
     1797282305.413620 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797282307.556937 Setting audio-input to enabled
     1797282307.586855 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797282307.586972 Recording start
     1797282319.412763 Setting audio-input to disabled
     1797282319.418682 rec stream terminated
     1797282327.390771 pulseaudio connection terminated
-- rcmain-again-reattach: guest 'mic 14 8 0', reattached during the stall
   pacat  -l pid 2382470 sha256 c4b551c3a2df1418
   21:05:34.608 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:05:38.443 mic detached (qvm-device returned)
   inject 0x5a 3.0 s done in 3.04 s
   21:05:42.700 mic attached again
   inject 0x11 2.0 s done in 2.05 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3497984 x11=881776 x5a=529052 frames=874496 jumps=121
   /audio-input/mic-test after the detach: not within the poll (values seen: 0 1 )
   pacat log:
     1797282332.450589 Recording requested but not allowed
     1797282332.486025 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797282334.587054 Setting audio-input to enabled
     1797282334.619805 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797282334.619971 Recording start
     1797282354.446372 Recording stop
     1797282354.446497 pulseaudio connection terminated
-- rcmain-again-slow37k-long: guest 'mic 70 6 3724'
   pacat  -l pid 2388295 sha256 c4b551c3a2df1418
   21:06:01.547 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:06:05.362 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.06 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3078144 x11=529080 x5a=881850 frames=769536 jumps=89
   /audio-input/mic-test after the detach: detach+64043 ms (values seen: 1 0 )
   pacat log:
     1797282359.357723 Recording requested but not allowed
     1797282359.384907 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797282361.523484 Setting audio-input to enabled
     1797282361.567506 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797282361.567748 Recording start
     1797282429.386374 Setting audio-input to disabled
     1797282429.387912 rec stream terminated
     1797282435.355935 pulseaudio connection terminated
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
T198F-DONE
```

</details>

<details><summary>The qube's own PipeWire agent while parecord records: main, the revision, main again</summary>

```text
# kit/t198g.sh; kit/recmark.py counts the marker bytes parecord gets

== 2026-12-14T21:08:38Z host dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   pipewire-1.2.8-1.fc41.x86_64 pipewire-pulseaudio-1.2.8-1.fc41.x86_64 pulseaudio-libs-17.0-2.fc41.x86_64 
   qubes-audio-daemon-4.3.20-1.fc41.x86_64 qubes-audio-dom0-4.3.20-1.fc41.x86_64 qubes-gui-daemon-4.3.20-1.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bda798ca6bdf98fc
dom0 PipeWire: sinks:  │ * 34. Dummy Output [vol: 1.00]; sources: none, so recording uses the sink's monitor
qube mic-test: template fedora-44-xfce, no network, domid 2499, audiovm dom0
qube packages: pipewire-1.6.12-1.fc44.x86_64 pipewire-qubes-4.3.21-1.fc44.x86_64 
   21b39f7ca5164e7e757c6d252b857c3116fd0e3a78e7f9d0fd2a929a0117930c  painject2.py
   451d5229eb18091733a8e282ceb2c18bb8e2373bad0db2bf6cb952726b7311c1  recmark.py
   f9f9badee5cda2e78b2e25d6f0007ce22c4ceea84175afa663f4ebd01cd66270  t198g.sh
   rpms/rcmain: 4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d
   rpms/rc198: fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734

######## rcmain (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-agent-detach: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped (SIGSTOP) for 20 s and the microphone is detached 12 s into the stop
   qube PipeWire stopped
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2413365 sha256 c4b551c3a2df1418
   in the qube: parecord is running; pacat log: 1 'Recording start' line(s)
   inject 0x11 1.0 s done in 1.03 s
   21:09:13.108 SIGSTOP to the qube's pipewire
   21:09:25.239 mic detached (qvm-device returned), 12131 ms after the SIGSTOP
   inject 0x5a 3.0 s done in 3.03 s
   21:09:33.529 SIGCONT, 8290 ms after the detach
   /audio-input/mic-test after the detach: detach+8232 ms (values seen: 1 0 ; polled until detach+48281 ms)
   in the qube (parecord output):
     START 1797282547.552
     COUNT 0x11 n=175542 first=1797282550.852 last=1797282551.843
     COUNT 0x5a n=0
     END 1797282613.641 total=10202976
   audio played in dom0 after the detach (0x5a) that reached the application in the qube: 0 bytes
   pacat alive: yes; pacat log:
     1797282543.341605 no /audio-input-config/mic-test entry in QubesDB
     1797282547.475503 Setting audio-input to enabled
     1797282547.663743 Recording start
     1797282573.466511 Setting audio-input to disabled
     1797282573.470188 rec stream terminated
   qube PipeWire stopped
-- rcmain-agent-delay: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped for 30 s, no detach; delay of a marker played 8 s after it continues
   qube PipeWire stopped
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2423537 sha256 c4b551c3a2df1418
   in the qube: parecord is running; pacat log: 1 'Recording start' line(s)
   inject 0x11 1.0 s done in 1.04 s
   21:10:34.603 SIGSTOP to the qube's pipewire
   21:11:04.753 SIGCONT
   inject 0x5a 1.0 s done in 1.04 s
   in the qube (parecord output):
     START 1797282629.100
     COUNT 0x11 n=176282 first=1797282632.403 last=1797282633.404
     COUNT 0x5a n=176140 first=1797282672.844 last=1797282673.833
     END 1797282723.964 total=16687440
   marker played before the stop: first seen in the qube 73 ms after dom0 started the player (this includes the clock difference between dom0 and the qube)
   marker played 8 s after the stop ended: first seen 84 ms after; delay added by the stop: 11 ms
   pacat alive: yes; RSS 6552 kB
   qube PipeWire stopped

######## rc198 (fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734)
-- install rc198
   qubes-audio-daemon-4.4.0-1.rc198.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc198.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rc198.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bc1abd63bbfd2463
-- rc198-agent-detach: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped (SIGSTOP) for 20 s and the microphone is detached 12 s into the stop
   qube PipeWire stopped
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2426977 sha256 bc1abd63bbfd2463
   in the qube: parecord is running; pacat log: 1 'Recording start' line(s)
   inject 0x11 1.0 s done in 1.04 s
   21:12:33.333 SIGSTOP to the qube's pipewire
   21:12:45.485 mic detached (qvm-device returned), 12153 ms after the SIGSTOP
   inject 0x5a 3.0 s done in 3.12 s
   21:12:53.850 SIGCONT, 8365 ms after the detach
   /audio-input/mic-test after the detach: detach+14 ms (values seen: 1 0 ; polled until detach+48349 ms)
   in the qube (parecord output):
     START 1797282747.839
     COUNT 0x11 n=175542 first=1797282751.113 last=1797282752.103
     COUNT 0x5a n=0
     END 1797282813.950 total=11324880
   audio played in dom0 after the detach (0x5a) that reached the application in the qube: 0 bytes
   pacat alive: yes; pacat log:
     1797282747.769557 Setting audio-input to enabled
     1797282747.924530 Recording start
     1797282765.463105 Setting audio-input to disabled
     1797282765.467085 rec stream terminated
   qube PipeWire stopped
-- rc198-agent-delay: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped for 30 s, no detach; delay of a marker played 8 s after it continues
   qube PipeWire stopped
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2433774 sha256 bc1abd63bbfd2463
   in the qube: parecord is running; pacat log: 1 'Recording start' line(s)
   inject 0x11 1.0 s done in 1.03 s
   21:13:54.838 SIGSTOP to the qube's pipewire
   21:14:25.020 SIGCONT
   inject 0x5a 1.0 s done in 1.03 s
   in the qube (parecord output):
     START 1797282829.298
     COUNT 0x11 n=176280 first=1797282832.620 last=1797282833.621
     COUNT 0x5a n=175410 first=1797282873.098 last=1797282874.086
     END 1797282924.219 total=16592184
   marker played before the stop: first seen in the qube 90 ms after dom0 started the player (this includes the clock difference between dom0 and the qube)
   marker played 8 s after the stop ended: first seen 66 ms after; delay added by the stop: -24 ms
   pacat alive: yes; RSS 12756 kB
   qube PipeWire stopped

######## rcmain-again (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-again-agent-detach: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped (SIGSTOP) for 20 s and the microphone is detached 12 s into the stop
   qube PipeWire stopped
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2435148 sha256 c4b551c3a2df1418
   in the qube: parecord is running; pacat log: 1 'Recording start' line(s)
   inject 0x11 1.0 s done in 1.04 s
   21:15:53.653 SIGSTOP to the qube's pipewire
   21:16:05.794 mic detached (qvm-device returned), 12141 ms after the SIGSTOP
   inject 0x5a 3.0 s done in 3.04 s
   21:16:14.091 SIGCONT, 8297 ms after the detach
   /audio-input/mic-test after the detach: detach+8275 ms (values seen: 1 0 ; polled until detach+48282 ms)
   in the qube (parecord output):
     START 1797282948.159
     COUNT 0x11 n=175542 first=1797282951.436 last=1797282952.426
     COUNT 0x5a n=0
     END 1797283014.185 total=11310768
   audio played in dom0 after the detach (0x5a) that reached the application in the qube: 0 bytes
   pacat alive: yes; pacat log:
     1797282948.097852 Setting audio-input to enabled
     1797282948.247532 Recording start
     1797282974.045892 Setting audio-input to disabled
     1797282974.049368 rec stream terminated
   qube PipeWire stopped
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
T198G-DONE
```

</details>

<details><summary>The older agent's ring sizes (8192 bytes for recorded audio), test program: main, the revision, main again</summary>

```text
== 2026-12-14T21:51:14Z host dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   pipewire-1.2.8-1.fc41.x86_64 pipewire-pulseaudio-1.2.8-1.fc41.x86_64 pulseaudio-libs-17.0-2.fc41.x86_64 
   qubes-audio-daemon-4.3.20-1.fc41.x86_64 qubes-audio-dom0-4.3.20-1.fc41.x86_64 qubes-gui-daemon-4.3.20-1.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bda798ca6bdf98fc
dom0 PipeWire: sinks:  │ * 34. Dummy Output [vol: 1.00]; sources: none, so recording uses the sink's monitor
qube mic-test7: template fedora-44-xfce, no network, domid 2689, audiovm dom0
qube packages: pipewire-1.6.12-1.fc44.x86_64 pipewire-qubes-4.3.21-1.fc44.x86_64 
   727cb942141669d49ce0f8d37321920911490e0499ad8639fae2dd4f37896097  bin/pa_guest
   21b39f7ca5164e7e757c6d252b857c3116fd0e3a78e7f9d0fd2a929a0117930c  painject2.py
   7ce0dd8275ae132554d5b2772506d4fd8e22b701abda40efaa885c30b718e768  t198h.sh
   rpms/rcmain: 4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d
   rpms/rc198: fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734
   qube PipeWire stopped, test program takes its place

######## rcmain (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-legacy-stalled: guest 'mic 14 8 0'
   pacat  -l pid 2523598 sha256 c4b551c3a2df1418
   21:51:40.188 mic attached
   inject 0x11 3.0 s done in 3.03 s
   21:51:43.945 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.05 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=2193408 x11=529082 x5a=881852 frames=548352 jumps=86
   /audio-input/mic-test7 after the detach: detach+8725 ms (values seen:  1 0 )
   pacat log:
     1797285098.030022 no /audio-input-config/mic-test7 entry in QubesDB
     1797285098.040071 Recording requested but not allowed
     1797285098.071402 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285100.170476 Setting audio-input to enabled
     1797285100.207878 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285100.207999 Recording start
     1797285112.648955 Setting audio-input to disabled
     1797285112.659339 rec stream terminated
     1797285120.035234 pulseaudio connection terminated
-- rcmain-legacy-reattach: guest 'mic 14 8 0', reattached during the stall
   pacat  -l pid 2526584 sha256 c4b551c3a2df1418
   21:52:07.311 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:52:11.072 mic detached (qvm-device returned)
   inject 0x5a 3.0 s done in 3.04 s
   21:52:15.339 mic attached again
   inject 0x11 2.0 s done in 2.03 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3502080 x11=881770 x5a=529052 frames=875520 jumps=118
   /audio-input/mic-test7 after the detach: not within the poll (values seen: 0 1 )
   pacat log:
     1797285125.199343 Recording requested but not allowed
     1797285125.232936 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285127.294612 Setting audio-input to enabled
     1797285127.325640 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285127.325751 Recording start
     1797285147.196390 Recording stop
     1797285147.196525 pulseaudio connection terminated
-- rcmain-legacy-slow37k-long: guest 'mic 70 6 3724'
   pacat  -l pid 2529656 sha256 c4b551c3a2df1418
   21:52:34.268 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:52:38.019 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3782656 x11=529078 x5a=881852 frames=945664 jumps=85
   /audio-input/mic-test7 after the detach: detach+64500 ms (values seen: 1 0 )
   pacat log:
     1797285152.132895 Recording requested but not allowed
     1797285152.158330 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285154.251563 Setting audio-input to enabled
     1797285154.275272 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285154.275403 Recording start
     1797285222.515011 Setting audio-input to disabled
     1797285222.524828 rec stream terminated
     1797285228.130798 pulseaudio connection terminated
-- rcmain-legacy-ramp-slow: guest 'ramp 6 0 4 64' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2539829 sha256 c4b551c3a2df1418

Session terminated, killing shell...   guest:
     VCHAN_SERVERS_READY mode=ramp rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 937 (6.01 s, fast): -41 -> 94
     JUMP at frame 938 (6.01 s, fast): 94 -> -163
     JUMP at frame 939 (6.01 s, fast): -163 -> 265
     JUMP at frame 940 (6.01 s, fast): 265 -> -540
     JUMP at frame 941 (6.01 s, fast): -540 -> -2748
     JUMP at frame 943 (6.01 s, fast): -2809 -> -2626
     JUMP at frame 944 (6.01 s, fast): -2626 -> -2829
     JUMP at frame 945 (6.01 s, fast): -2829 -> -2667
     JUMP at frame 946 (6.01 s, fast): -2667 -> -2785
     RESULT total=1384448 x11=2820 x5a=13584 frames=346112 jumps=9
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 slow total=576 (+320) x11=0 x5a=0 ring=8128
     T 4.0 slow total=1216 (+320) x11=0 x5a=0 ring=8128
     T 5.0 slow total=1856 (+320) x11=0 x5a=0 ring=8128
     T 6.0 fast total=10624 (+8448) x11=4 x5a=52 ring=1664
     T 7.0 fast total=856064 (+90112) x11=1796 x5a=8440 ring=0
     T 8.0 fast total=1034240 (+90112) x11=2180 x5a=10086 ring=0
     T 9.0 fast total=1206272 (+86016) x11=2564 x5a=11938 ring=0
 ...killed.
Terminated
-- rcmain-legacy-ramp-stall: guest 'ramp 2 3 6 17640' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2540435 sha256 c4b551c3a2df1418

Session terminated, killing shell...   guest:
     VCHAN_SERVERS_READY mode=ramp rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 937 (5.01 s, fast): -41 -> 94
     JUMP at frame 938 (5.01 s, fast): 94 -> -163
     JUMP at frame 939 (5.01 s, fast): -163 -> 265
     JUMP at frame 940 (5.01 s, fast): 265 -> -540
     JUMP at frame 941 (5.01 s, fast): -540 -> -2748
     JUMP at frame 943 (5.01 s, fast): -2809 -> -2626
     JUMP at frame 944 (5.01 s, fast): -2626 -> -2829
     JUMP at frame 945 (5.01 s, fast): -2829 -> -2667
     JUMP at frame 946 (5.01 s, fast): -2667 -> -2785
     RESULT total=1556480 x11=3226 x5a=15438 frames=389120 jumps=9
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 stall total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 stall total=0 (+0) x11=0 x5a=0 ring=8192
     T 4.0 stall total=0 (+0) x11=0 x5a=0 ring=8192
     T 5.0 fast total=8192 (+8192) x11=4 x5a=34 ring=0
     T 6.0 fast total=675840 (+86016) x11=1412 x5a=6522 ring=0
     T 7.0 fast total=854016 (+88064) x11=1796 x5a=8424 ring=0
     T 8.0 fast total=1030144 (+86016) x11=2180 x5a=10054 ring=0
     T 9.0 fast total=1206272 (+90112) x11=2564 x5a=11938 ring=0
     T 10.0 fast total=1384448 (+90112) x11=2820 x5a=13584 ring=0
 ...killed.
Terminated

######## rc198 (fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734)
-- install rc198
   qubes-audio-daemon-4.4.0-1.rc198.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc198.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rc198.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bc1abd63bbfd2463
-- rc198-legacy-stalled: guest 'mic 14 8 0'
   pacat  -l pid 2542885 sha256 bc1abd63bbfd2463
   21:54:36.601 mic attached
   inject 0x11 3.0 s done in 3.04 s
   21:54:40.343 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=8192 x11=0 x5a=0 frames=2048 jumps=0
   /audio-input/mic-test7 after the detach: detach+20 ms (values seen: 1 0 )
   pacat log:
     1797285274.459737 Recording requested but not allowed
     1797285274.474310 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285276.584058 Setting audio-input to enabled
     1797285276.607458 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285276.607589 Recording start
     1797285280.317572 Setting audio-input to disabled
     1797285280.322047 rec stream terminated
     1797285296.459255 pulseaudio connection terminated
-- rc198-legacy-reattach: guest 'mic 14 8 0', reattached during the stall
   pacat  -l pid 2547240 sha256 bc1abd63bbfd2463
   21:55:03.512 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:55:07.264 mic detached (qvm-device returned)
   inject 0x5a 3.0 s done in 3.05 s
   21:55:11.517 mic attached again
   inject 0x11 2.0 s done in 2.04 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=2095104 x11=352688 x5a=0 frames=523776 jumps=32
   /audio-input/mic-test7 after the detach: detach+1 ms (values seen: 0 1 0 1 )
   pacat log:
     1797285301.365330 Recording requested but not allowed
     1797285301.393143 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285303.491356 Setting audio-input to enabled
     1797285303.513259 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285303.513399 Recording start
     1797285307.242952 Setting audio-input to disabled
     1797285307.247030 rec stream terminated
     1797285311.494749 Setting audio-input to enabled
     1797285311.520463 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285311.520704 Recording start
     1797285323.363139 Recording stop
     1797285323.363275 pulseaudio connection terminated
-- rc198-legacy-slow37k-long: guest 'mic 70 6 3724'
   pacat  -l pid 2551923 sha256 bc1abd63bbfd2463
   21:55:30.434 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:55:34.217 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.06 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=149704 x11=44276 x5a=0 frames=37426 jumps=15
   /audio-input/mic-test7 after the detach: detach+28 ms (values seen: 1 0 )
   pacat log:
     1797285328.277675 Recording requested but not allowed
     1797285328.294881 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285330.417049 Setting audio-input to enabled
     1797285330.445213 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285330.445341 Recording start
     1797285334.189886 Setting audio-input to disabled
     1797285334.194582 rec stream terminated
     1797285404.276099 pulseaudio connection terminated
-- rc198-legacy-ramp-slow: guest 'ramp 6 0 4 64' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2565951 sha256 bc1abd63bbfd2463

Session terminated, killing shell...   guest:
     VCHAN_SERVERS_READY mode=ramp rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 938 (6.01 s, fast): -36 -> 63
     JUMP at frame 939 (6.01 s, fast): 63 -> -101
     JUMP at frame 940 (6.01 s, fast): -101 -> 207
     JUMP at frame 941 (6.01 s, fast): 207 -> 1051
     JUMP at frame 943 (6.01 s, fast): 1069 -> 993
     JUMP at frame 944 (6.01 s, fast): 993 -> 1065
     JUMP at frame 945 (6.01 s, fast): 1065 -> 998
     RESULT total=1384448 x11=8228 x5a=2816 frames=346112 jumps=7
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 slow total=576 (+320) x11=0 x5a=0 ring=8128
     T 4.0 slow total=1216 (+320) x11=0 x5a=0 ring=8128
     T 5.0 slow total=1856 (+320) x11=0 x5a=0 ring=8128
     T 6.0 fast total=10624 (+8448) x11=52 x5a=0 ring=0
     T 7.0 fast total=856064 (+90112) x11=5178 x5a=1792 ring=0
     T 8.0 fast total=1030144 (+86016) x11=6178 x5a=2048 ring=0
     T 9.0 fast total=1206272 (+86016) x11=7278 x5a=2560 ring=0
 ...killed.
Terminated
-- rc198-legacy-ramp-stall: guest 'ramp 2 3 6 17640' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2566232 sha256 bc1abd63bbfd2463

Session terminated, killing shell...   guest:
     VCHAN_SERVERS_READY mode=ramp rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 938 (5.01 s, fast): -36 -> 63
     JUMP at frame 939 (5.01 s, fast): 63 -> -101
     JUMP at frame 940 (5.01 s, fast): -101 -> 207
     JUMP at frame 941 (5.01 s, fast): 207 -> 1051
     JUMP at frame 943 (5.01 s, fast): 1069 -> 993
     JUMP at frame 944 (5.01 s, fast): 993 -> 1065
     JUMP at frame 945 (5.01 s, fast): 1065 -> 998
     RESULT total=1560576 x11=9412 x5a=3328 frames=390144 jumps=7
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 stall total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 stall total=0 (+0) x11=0 x5a=0 ring=8192
     T 4.0 stall total=0 (+0) x11=0 x5a=0 ring=8192
     T 5.0 fast total=8192 (+8192) x11=34 x5a=0 ring=0
     T 6.0 fast total=679936 (+90112) x11=4000 x5a=1280 ring=0
     T 7.0 fast total=854016 (+88064) x11=5162 x5a=1792 ring=0
     T 8.0 fast total=1030144 (+86016) x11=6178 x5a=2048 ring=0
     T 9.0 fast total=1206272 (+86016) x11=7278 x5a=2560 ring=0
     T 10.0 fast total=1384448 (+88064) x11=8228 x5a=2816 ring=0
 ...killed.
Terminated

######## rcmain-again (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-again-legacy-stalled: guest 'mic 14 8 0'
   pacat  -l pid 2566706 sha256 c4b551c3a2df1418
   21:57:32.847 mic attached
   inject 0x11 3.0 s done in 3.04 s
   21:57:36.593 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.05 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=36864 x11=0 x5a=0 frames=9216 jumps=0
   /audio-input/mic-test7 after the detach: detach+8149 ms (values seen: 1 0 )
   pacat log:
     1797285450.697791 Recording requested but not allowed
     1797285450.716122 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285452.829900 Setting audio-input to enabled
     1797285452.853434 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285452.853556 Recording start
     1797285464.723812 Setting audio-input to disabled
     1797285464.727081 rec stream terminated
     1797285472.697309 pulseaudio connection terminated
-- rcmain-again-legacy-reattach: guest 'mic 14 8 0', reattached during the stall
   pacat  -l pid 2572351 sha256 c4b551c3a2df1418
   21:57:59.743 mic attached
   inject 0x11 3.0 s done in 3.05 s
   21:58:03.492 mic detached (qvm-device returned)
   inject 0x5a 3.0 s done in 3.03 s
   21:58:07.701 mic attached again
   inject 0x11 2.0 s done in 2.04 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3502080 x11=881762 x5a=529052 frames=875520 jumps=115
   /audio-input/mic-test7 after the detach: not within the poll (values seen: 0 1 )
   pacat log:
     1797285477.605486 Recording requested but not allowed
     1797285477.620500 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285479.726781 Setting audio-input to enabled
     1797285479.749594 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285479.749704 Recording start
     1797285499.605795 pulseaudio connection terminated
-- rcmain-again-legacy-slow37k-long: guest 'mic 70 6 3724'
   pacat  -l pid 2576323 sha256 c4b551c3a2df1418
   21:58:26.670 mic attached
   inject 0x11 3.0 s done in 3.04 s
   21:58:30.395 mic detached (qvm-device returned)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     VCHAN_SERVERS_READY mode=mic rings=legacy
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=3833856 x11=529082 x5a=881852 frames=958464 jumps=84
   /audio-input/mic-test7 after the detach: detach+64521 ms (values seen: 1 0 )
   pacat log:
     1797285504.536117 Recording requested but not allowed
     1797285504.556509 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797285506.652206 Setting audio-input to enabled
     1797285506.678400 Buffer metrics: maxlength=4194304, tlength=4096, prebuf=4294967295, minreq=4294967295
     1797285506.678540 Recording start
     1797285574.900227 Setting audio-input to disabled
     1797285574.903873 rec stream terminated
     1797285580.534236 pulseaudio connection terminated
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
T198H-DONE
```

</details>

<details><summary>Must keep working: main, then the revision</summary>

```text
# kit/t198f.sh, functions ramp_case, nmode_case, long_case, restart_cases, agent_cases

######## rcmain (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 c4b551c3a2df1418
-- rcmain-ramp-slow: guest 'ramp 6 0 4 64' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2349538 sha256 c4b551c3a2df1418

Session terminated, killing shell...   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 938 (6.01 s, fast): -36 -> 63
     JUMP at frame 939 (6.01 s, fast): 63 -> -101
     JUMP at frame 940 (6.01 s, fast): -101 -> 207
     JUMP at frame 941 (6.01 s, fast): 207 -> 1051
     JUMP at frame 943 (6.01 s, fast): 1069 -> 993
     JUMP at frame 944 (6.01 s, fast): 993 -> 1065
     JUMP at frame 945 (6.01 s, fast): 1065 -> 998
     RESULT total=1386496 x11=8228 x5a=2816 frames=346624 jumps=7
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 slow total=576 (+320) x11=0 x5a=0 ring=65472
     T 4.0 slow total=1216 (+320) x11=0 x5a=0 ring=65472
     T 5.0 slow total=1856 (+320) x11=0 x5a=0 ring=65472
     T 6.0 fast total=67968 (+65792) x11=242 x5a=0 ring=0
     T 7.0 fast total=856064 (+86016) x11=5178 x5a=1792 ring=0
     T 8.0 fast total=1034240 (+90112) x11=6178 x5a=2048 ring=0
     T 9.0 fast total=1210368 (+90112) x11=7310 x5a=2560 ring=0
 ...killed.
Terminated
-- rcmain-ramp-stall: guest 'ramp 2 3 6 17640' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2349860 sha256 c4b551c3a2df1418

Session terminated, killing shell...   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 1 (5.01 s, fast): -9126 -> -11024
     JUMP at frame 2 (5.01 s, fast): -11024 -> -9682
     JUMP at frame 3 (5.01 s, fast): -9682 -> -10648
     JUMP at frame 4 (5.01 s, fast): -10648 -> -10045
     JUMP at frame 5 (5.01 s, fast): -10045 -> -10350
     JUMP at frame 6 (5.01 s, fast): -10350 -> -10284
     JUMP at frame 7 (5.01 s, fast): -10284 -> -10213
     JUMP at frame 8 (5.01 s, fast): -10213 -> -10358
     JUMP at frame 9 (5.01 s, fast): -10358 -> -10217
     JUMP at frame 10 (5.01 s, fast): -10217 -> -10334
     RESULT total=1548288 x11=3328 x5a=3330 frames=387072 jumps=11
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 stall total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 stall total=0 (+0) x11=0 x5a=0 ring=65536
     T 4.0 stall total=0 (+0) x11=0 x5a=0 ring=65536
     T 5.0 fast total=65536 (+65536) x11=128 x5a=2 ring=2048
     T 6.0 fast total=665600 (+88064) x11=1408 x5a=1282 ring=0
     T 7.0 fast total=841728 (+86016) x11=1792 x5a=1794 ring=0
     T 8.0 fast total=1017856 (+86016) x11=2176 x5a=2050 ring=0
     T 9.0 fast total=1196032 (+90112) x11=2560 x5a=2562 ring=0
     T 10.0 fast total=1372160 (+90112) x11=2816 x5a=2818 ring=0
 ...killed.
Terminated
-- rcmain-n: pacat -n (discard), guest 'mic 5 3 0' (no reads for 5 s, then fast)
   qube PipeWire stopped, test program takes its place
   pacat -n -l pid 2350263 sha256 c4b551c3a2df1418
   inject 0x11 5.0 s done in 5.05 s
   pacat alive while the test program is still connected: yes
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=591872 x11=439512 x5a=0 frames=147968 jumps=29
   'Overrun: discarding' lines: 216
-- rcmain-long: guest 'mic 35 3 0' (no reads for 35 s), audio injected the whole time; pacat RSS (kB) and CPU time (ticks) every 5 s
   pacat  -l pid 2350402 sha256 c4b551c3a2df1418
   0s:rss=6520,cpu=0 5s:rss=6528,cpu=1 10s:rss=6528,cpu=1 15s:rss=6528,cpu=1 20s:rss=6528,cpu=1 25s:rss=6528,cpu=1 30s:rss=6528,cpu=1 35s:rss=6528,cpu=5 40s:rss=6528,cpu=6
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=608256 x11=596908 x5a=0 frames=152064 jumps=15
   pacat log: 1797281671.303824 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
-- rcmain-restart: PipeWire restart in dom0 while recording, then the test program exits and starts again (pacat reconnects)
   pacat  -l pid 2351206 sha256 c4b551c3a2df1418
   inject 0x11 3.0 s done in 3.03 s
   20:55:29 dom0 PipeWire restarted
   inject 0x11 3.0 s done in 3.05 s
   guest, first run:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=638976 x11=529080 x5a=0 frames=159744 jumps=29
     T 2.0 fast total=0 (+0) x11=0 x5a=0 ring=0
     T 4.0 fast total=325632 (+86016) x11=314284 x5a=0 ring=0
     T 6.0 fast total=638976 (+49152) x11=529080 x5a=0 ring=0
     T 8.0 fast total=638976 (+0) x11=529080 x5a=0 ring=0
     T 10.0 fast total=638976 (+0) x11=529080 x5a=0 ring=0
   inject 0x11 3.0 s done in 3.04 s
   guest, second run after the first exited: 
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=1052672 x11=529080 x5a=0 frames=263168 jumps=29
   pacat same pid: yes; pacat log:
     1797281723.698651 Connection to qube established, connecting to PulseAudio daemon
     1797281723.701270 Connection established.[K
     1797281725.812434 Setting audio-input to enabled
     1797281729.540284 Connection established.[K
     1797281735.699370 vchan_is_eof
     1797281735.699462 pulseaudio connection terminated
     1797281737.827431 Connection to qube established, connecting to PulseAudio daemon
     1797281737.829853 Connection established.[K
     1797281743.829757 vchan_is_eof
     1797281743.829944 pulseaudio connection terminated
-- rcmain-agent: the qube's own PipeWire agent: record, play, detach, attach, SIGSTOP
   qube PipeWire stopped, test program takes its place
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2351731 sha256 c4b551c3a2df1418
   pacat connected: 1 stream(s) created, alive yes
   in the qube: recorded 524288 bytes, 0x11 bytes: 265952
paplay exit 124 (124 = played the full 3 s)
   in the qube: after detach and attach: recorded 393216 bytes, 0x11 bytes: 127352
   20:56:13 SIGSTOP to the qube's pipewire (the process that holds the record vchan)
   inject 0x11 2.0 s done in 2.09 s
   20:56:15.382 mic detached
   qubesdb-read /audio-input/mic-test while the qube's pipewire is stopped: detach+26 ms
   pacat alive: yes; pacat log:
     1797281762.343772 Recording stop
     1797281765.566552 Setting audio-input to disabled
     1797281765.570059 rec stream terminated
     1797281766.680035 Setting audio-input to enabled
     1797281766.808923 Recording start
     1797281770.800798 Recording stop
     1797281775.361028 Setting audio-input to disabled
     1797281775.364769 rec stream terminated
   qube PipeWire stopped, test program takes its place

######## rc198 (fix/pacat-record-nonblocking 7395373bc165 (same tree as the submitted commit)5989d3b62639c4925ae3727b6734)
-- install rc198
   qubes-audio-daemon-4.4.0-1.rc198.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc198.fc41.x86_64 qubes-gui-daemon-4.4.0-1.rc198.fc41.x86_64 
   /usr/bin/pacat-simple-vchan sha256 bc1abd63bbfd2463
-- rc198-ramp-slow: guest 'ramp 6 0 4 64' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2369161 sha256 bc1abd63bbfd2463

Session terminated, killing shell...   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 938 (6.01 s, fast): -36 -> 63
     JUMP at frame 939 (6.01 s, fast): 63 -> -101
     JUMP at frame 940 (6.01 s, fast): -101 -> 207
     JUMP at frame 941 (6.01 s, fast): 207 -> 1051
     JUMP at frame 943 (6.01 s, fast): 1069 -> 993
     JUMP at frame 944 (6.01 s, fast): 993 -> 1065
     JUMP at frame 945 (6.01 s, fast): 1065 -> 998
     RESULT total=1386496 x11=8228 x5a=2816 frames=346624 jumps=7
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 slow total=576 (+320) x11=0 x5a=0 ring=65472
     T 4.0 slow total=1216 (+320) x11=0 x5a=0 ring=65472
     T 5.0 slow total=1856 (+320) x11=0 x5a=0 ring=65472
     T 6.0 fast total=67968 (+65792) x11=242 x5a=0 ring=32384
     T 7.0 fast total=860160 (+86016) x11=5210 x5a=1792 ring=0
     T 8.0 fast total=1038336 (+92160) x11=6178 x5a=2048 ring=0
     T 9.0 fast total=1214464 (+90112) x11=7342 x5a=2560 ring=0
 ...killed.
Terminated
-- rc198-ramp-stall: guest 'ramp 2 3 6 17640' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time
   pacat  -l pid 2369365 sha256 bc1abd63bbfd2463

Session terminated, killing shell...   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     JUMP at frame 938 (5.01 s, fast): -36 -> 63
     JUMP at frame 939 (5.01 s, fast): 63 -> -101
     JUMP at frame 940 (5.01 s, fast): -101 -> 207
     JUMP at frame 941 (5.01 s, fast): 207 -> 1051
     JUMP at frame 943 (5.01 s, fast): 1069 -> 993
     JUMP at frame 944 (5.01 s, fast): 993 -> 1065
     JUMP at frame 945 (5.01 s, fast): 1065 -> 998
     RESULT total=1566720 x11=9460 x5a=3328 frames=391680 jumps=7
     T 1.0 slow total=0 (+0) x11=0 x5a=0 ring=0
     T 2.0 stall total=0 (+0) x11=0 x5a=0 ring=0
     T 3.0 stall total=0 (+0) x11=0 x5a=0 ring=65536
     T 4.0 stall total=0 (+0) x11=0 x5a=0 ring=65536
     T 5.0 fast total=65536 (+65536) x11=242 x5a=0 ring=32768
     T 6.0 fast total=684032 (+86016) x11=4000 x5a=1280 ring=0
     T 7.0 fast total=860160 (+86016) x11=5210 x5a=1792 ring=0
     T 8.0 fast total=1038336 (+88064) x11=6178 x5a=2048 ring=0
     T 9.0 fast total=1214464 (+90112) x11=7342 x5a=2560 ring=0
     T 10.0 fast total=1390592 (+90112) x11=8356 x5a=2816 ring=0
 ...killed.
Terminated
-- rc198-n: pacat -n (discard), guest 'mic 5 3 0' (no reads for 5 s, then fast)
   qube PipeWire stopped, test program takes its place
   pacat -n -l pid 2369577 sha256 bc1abd63bbfd2463
   inject 0x11 5.0 s done in 5.04 s
   pacat alive while the test program is still connected: yes
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=591872 x11=439512 x5a=0 frames=147968 jumps=29
   'Overrun: discarding' lines: 216
-- rc198-long: guest 'mic 35 3 0' (no reads for 35 s), audio injected the whole time; pacat RSS (kB) and CPU time (ticks) every 5 s
   pacat  -l pid 2369820 sha256 bc1abd63bbfd2463
   0s:rss=6572,cpu=1 5s:rss=8204,cpu=9 10s:rss=9968,cpu=17 15s:rss=11256,cpu=25 20s:rss=12184,cpu=34 25s:rss=12920,cpu=42 30s:rss=12920,cpu=49 35s:rss=12920,cpu=61 40s:rss=8824,cpu=63
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=4777984 x11=4766636 x5a=0 frames=1194496 jumps=15
   pacat log: 1797282077.683175 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
-- rc198-restart: PipeWire restart in dom0 while recording, then the test program exits and starts again (pacat reconnects)
   pacat  -l pid 2370615 sha256 bc1abd63bbfd2463
   inject 0x11 3.0 s done in 3.04 s
   21:02:15 dom0 PipeWire restarted
   inject 0x11 3.0 s done in 3.05 s
   guest, first run:
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=643072 x11=529080 x5a=0 frames=160768 jumps=29
     T 2.0 fast total=0 (+0) x11=0 x5a=0 ring=0
     T 4.0 fast total=329728 (+86016) x11=318380 x5a=0 ring=0
     T 6.0 fast total=643072 (+45056) x11=529080 x5a=0 ring=0
     T 8.0 fast total=643072 (+0) x11=529080 x5a=0 ring=0
     T 10.0 fast total=643072 (+0) x11=529080 x5a=0 ring=0
   inject 0x11 3.0 s done in 3.04 s
   guest, second run after the first exited: 
     CONNECTED play state=1
     CONNECTED rec state=1
     RESULT total=1052672 x11=529088 x5a=0 frames=263168 jumps=32
   pacat same pid: yes; pacat log:
     1797282130.080155 Connection to qube established, connecting to PulseAudio daemon
     1797282130.082320 Connection established.[K
     1797282132.179826 Setting audio-input to enabled
     1797282135.890154 Connection established.[K
     1797282142.081766 vchan_is_eof
     1797282142.081842 pulseaudio connection terminated
     1797282144.794698 Connection to qube established, connecting to PulseAudio daemon
     1797282144.796841 Connection established.[K
     1797282150.795999 vchan_is_eof
     1797282150.796041 pulseaudio connection terminated
-- rc198-agent: the qube's own PipeWire agent: record, play, detach, attach, SIGSTOP
   qube PipeWire stopped, test program takes its place
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
   qube PipeWire: active active 
   pacat  -l pid 2373696 sha256 bc1abd63bbfd2463
   pacat connected: 1 stream(s) created, alive yes
   in the qube: recorded 524288 bytes, 0x11 bytes: 269718
paplay exit 124 (124 = played the full 3 s)
   in the qube: after detach and attach: recorded 393216 bytes, 0x11 bytes: 123592
   21:03:00 SIGSTOP to the qube's pipewire (the process that holds the record vchan)
   inject 0x11 2.0 s done in 2.09 s
   21:03:03.245 mic detached
   qubesdb-read /audio-input/mic-test while the qube's pipewire is stopped: detach+21 ms
   pacat alive: yes; pacat log:
     1797282169.744013 Recording stop
     1797282172.913061 Setting audio-input to disabled
     1797282172.915295 rec stream terminated
     1797282174.566036 Setting audio-input to enabled
     1797282174.692530 Recording start
     1797282178.680440 Recording stop
     1797282183.223233 Setting audio-input to disabled
     1797282183.225084 rec stream terminated
   qube PipeWire stopped, test program takes its place
```

</details>

<details><summary>Build and lint: make with -Werror and black, on main, on the revision and on the revision with #200</summary>

```text
== main 4d8c2519ec70
$ make all BACKEND_VMM=xen   (Fedora 41 container, qubes-gui-common-devel 4.4.0)
   exit 0; 12 compiler calls with -Werror, 0 warnings
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon
   4 files would be left unchanged.

== revision, tree 8d6de2cc2808
$ make all BACKEND_VMM=xen   (Fedora 41 container, qubes-gui-common-devel 4.4.0)
   exit 0; 12 compiler calls with -Werror, 0 warnings
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon
   4 files would be left unchanged.

== revision with qubes-gui-daemon#200 applied on top
$ make all BACKEND_VMM=xen   (Fedora 41 container, qubes-gui-common-devel 4.4.0)
   exit 0; 12 compiler calls with -Werror, 0 warnings
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon
   4 files would be left unchanged.
```

</details>

Fixes QubesOS/qubes-issues#11368

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
