Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output):

<details><summary>Post-drain cork: main vs this branch</summary>

```
# qube: /tmp/l2pa_guest postdrain   (writes playback, closes the playback vchan, then sends CORK/UNCORK)
# dom0, as the desktop user: /usr/bin/pacat-simple-vchan -l <domid> e2e-l2-aud; echo exit $?
# (the gd200 'coredump:' line repeats the earlier main core dump; no new one was written)

-- post-drain case, build gdmain: close playback vchan, then CORK/UNCORK
   pacat pid 648308 exe sha  rss_kB=
   pacat exit status: 134
   guest: CLOSED playback vchan at 0.30 s record vchan closed after 164 commands at 0.67 s SENT 164 CORK/UNCORK after close 
   pacat log tail:
     1797070601.073069 Stream uncork
     1797070601.075318 Playback stream drained.
     1797070601.075348 Draining connection to server.
     Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.
     Aborted (core dumped)
   coredump: Sat 2026-12-12 10:16:41 UTC 648311 1000 1000 SIGABRT present  /usr/bin/pacat-simple-vchan 169.9K

-- post-drain case, build gd200: close playback vchan, then CORK/UNCORK
   pacat pid 650132 exe sha 39a0d03075a803bf rss_kB= 6300
   pacat exit status: 1
   guest: CLOSED playback vchan at 0.30 s SENT 1733 CORK/UNCORK after close 
   pacat log tail:
     1797070621.622649 Stream already corked
     1797070621.624974 vchan_is_eof
     1797070621.625048 pulseaudio connection terminated
     1797070621.628146 mic allowed: initial value read from Qubes DB '0'
     libvchan_client_init_async_finish: Invalid argument
   coredump: Sat 2026-12-12 10:16:41 UTC 648311 1000 1000 SIGABRT present  /usr/bin/pacat-simple-vchan 169.9K
```

</details>

<details><summary>500,000 UNCORK commands: main vs this branch</summary>

```
-- flood case, build gdmain: 500000 UNCORK commands
   pacat pid 930217 exe=/usr/bin/pacat-simple-vchan sha256=e124a095a598f34d rss_kB=10012
   guest: SENT 500000 UNCORK in 49.33 s
   pacat RSS at start 10264 kB, peak while the qube was connected 66368 kB (growth 56104 kB); pacat log lines: 500014; 'Stream uncork' lines: 500000

######## build gd200
-- install gd200
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd200.fc41.x86_64
   sha256 /usr/bin/qubes-guid a3c1c780347bd7fd  /usr/bin/pacat-simple-vchan 2b9287221e23490b
-- flood case, build gd200: 500000 UNCORK commands
   pacat pid 932705 exe=/usr/bin/pacat-simple-vchan sha256=2b9287221e23490b rss_kB= 6444
   guest: SENT 500000 UNCORK in 0.17 s
   pacat RSS at start  6444 kB, peak while the qube was connected  6444 kB (growth 0 kB); pacat log lines: 502; 'Stream uncork' lines: 488
```

</details>

<details><summary>Regression: real PipeWire agent, playback and mic</summary>

```
######## regression: the qube's real PipeWire agent (pipewire-qubes) with the PR builds
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
active active 
-- install gd198
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd198.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd198.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd198.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd198.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd198.fc41.x86_64
   sha256 /usr/bin/qubes-guid b7e5c8abfabe043c  /usr/bin/pacat-simple-vchan 5be75808353cc1d9
   pacat pid 933747 exe=/usr/bin/pacat-simple-vchan sha256=5be75808353cc1d9 rss_kB= 6380
   gd198: in the qube: recorded 524288 bytes, 0x11 bytes: 263904
paplay ran (exit 124 from timeout = played 3 s)
   gd198: pacat still running: yes; pacat log:
     1797075647.592386 Stream buffer attributes changed.
     1797075647.613801 Stream started.
     1797075650.573954 Stream drain
     1797075650.579765 Cork requested and playback vchan empty. Draining playback stream.
     1797075650.600494 Cork requested and playback vchan empty. Draining playback stream.
     1797075650.643939 Playback vchan empty and playback stream drained. Corking playback stream.
     1797075650.719752 Setting audio-input to disabled
     1797075650.725755 rec stream terminated
/root/e2e/L2/t198b.sh: line 13: 933741 Killed                  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1
-- install gd200
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd200.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd200.fc41.x86_64
   sha256 /usr/bin/qubes-guid a3c1c780347bd7fd  /usr/bin/pacat-simple-vchan 2b9287221e23490b
   pacat pid 934574 exe=/usr/bin/pacat-simple-vchan sha256=2b9287221e23490b rss_kB= 6644
   gd200: in the qube: recorded 589824 bytes, 0x11 bytes: 321912
paplay ran (exit 124 from timeout = played 3 s)
   gd200: pacat still running: yes; pacat log:
     1797075670.504380 Stream buffer attributes changed.
     1797075670.525964 Stream started.
     1797075673.491213 Stream drain
     1797075673.512528 Cork requested and playback vchan empty. Draining playback stream.
     1797075673.533845 Cork requested and playback vchan empty. Draining playback stream.
     1797075673.576549 Playback vchan empty and playback stream drained. Corking playback stream.
     1797075673.627839 Setting audio-input to disabled
     1797075673.633698 rec stream terminated
/root/e2e/L2/t198b.sh: line 13: 934572 Killed                  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
qube e2e-l2-aud shut down
```

</details>
