Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t198e.sh`, PCM timestamp lines of the pacat log removed):

<details><summary>Round 1: official 4.3.20 vs 4.3.20 + this commit, slow and stalled reader</summary>

```
# qube: /tmp/l2pa_guest mic 14 8 64   (or 14 8 0 = no reads in the first 14 s)
# dom0, desktop user: pacat-simple-vchan -l <domid> e2e-l2-aud
# dom0: qvm-device mic attach e2e-l2-aud dom0:mic; painject.py 0x11 3; qvm-device mic detach e2e-l2-aud dom0:mic; sleep 2; painject.py 0x5a 5
# dom0: qubesdb-read /audio-input/e2e-l2-aud every 20 ms

######## run 1, build stock, guest mic 14 8 64
-- install stock
   installed: qubes-gui-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan bda798ca6bdf98fc
-- mic case, build stock-14_8_64-r1: guest mic 14 8 64 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1280348 exe=/usr/bin/pacat-simple-vchan sha256=bda798ca6bdf98fc rss_kB= 6344
   14:27:05.056 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.04 s
   14:27:09.325 mic detached; qvm-device mic ls shows 0 attachment
   14:27:11.517 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.06 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=567296 x11=371552 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=1152 x11=0 x5a=0 ring=65472
     T 6.0 slow total=2432 x11=0 x5a=0 ring=65472
     T 8.0 slow total=3712 x11=0 x5a=0 ring=65472
     T 10.0 slow total=4992 x11=0 x5a=0 ring=65472
     T 12.0 slow total=6272 x11=0 x5a=0 ring=65472
     T 14.0 fast total=73024 x11=0 x5a=0 ring=0
     T 16.0 fast total=567296 x11=371552 x5a=0 ring=0
     T 18.0 fast total=567296 x11=371552 x5a=0 ring=0
     T 20.0 fast total=567296 x11=371552 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen:  1 0 ; went to 0 at detach+7618 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## run 1, build gd43p198, guest mic 14 8 64
-- install gd43p198
   installed: qubes-gui-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.gd43p198.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan 855779c6d6a9492f
-- mic case, build gd43p198-14_8_64-r1: guest mic 14 8 64 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1283247 exe=/usr/bin/pacat-simple-vchan sha256=855779c6d6a9492f rss_kB= 6372
   14:27:39.490 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.05 s
   14:27:43.446 mic detached; qvm-device mic ls shows 0 attachment
   14:27:45.645 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=68096 x11=128 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=1216 x11=0 x5a=0 ring=65472
     T 6.0 slow total=2496 x11=0 x5a=0 ring=65472
     T 8.0 slow total=3776 x11=0 x5a=0 ring=64320
     T 10.0 slow total=5056 x11=0 x5a=0 ring=63040
     T 12.0 slow total=6336 x11=0 x5a=0 ring=61760
     T 14.0 fast total=68096 x11=128 x5a=0 ring=0
     T 16.0 fast total=68096 x11=128 x5a=0 ring=0
     T 18.0 fast total=68096 x11=128 x5a=0 ring=0
     T 20.0 fast total=68096 x11=128 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+2 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## run 1, build stock, guest mic 14 8 0
-- install stock
   installed: qubes-gui-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan bda798ca6bdf98fc
-- mic case, build stock-14_8_0-r1: guest mic 14 8 0 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1286355 exe=/usr/bin/pacat-simple-vchan sha256=bda798ca6bdf98fc rss_kB= 6280
   14:28:13.918 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.05 s
   14:28:17.846 mic detached; qvm-device mic ls shows 0 attachment
   14:28:20.046 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=92160 x11=0 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=0 x11=0 x5a=0 ring=65536
     T 6.0 slow total=0 x11=0 x5a=0 ring=65536
     T 8.0 slow total=0 x11=0 x5a=0 ring=65536
     T 10.0 slow total=0 x11=0 x5a=0 ring=65536
     T 12.0 slow total=0 x11=0 x5a=0 ring=65536
     T 14.0 fast total=65536 x11=0 x5a=0 ring=0
     T 16.0 fast total=92160 x11=0 x5a=0 ring=0
     T 18.0 fast total=92160 x11=0 x5a=0 ring=0
     T 20.0 fast total=92160 x11=0 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+7971 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## run 1, build gd43p198, guest mic 14 8 0
-- install gd43p198
   installed: qubes-gui-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.gd43p198.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan 855779c6d6a9492f
-- mic case, build gd43p198-14_8_0-r1: guest mic 14 8 0 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1289699 exe=/usr/bin/pacat-simple-vchan sha256=855779c6d6a9492f rss_kB= 6312
   14:28:48.062 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.03 s
   14:28:51.988 mic detached; qvm-device mic ls shows 0 attachment
   14:28:54.173 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=65536 x11=0 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=0 x11=0 x5a=0 ring=65536
     T 6.0 slow total=0 x11=0 x5a=0 ring=65536
     T 8.0 slow total=0 x11=0 x5a=0 ring=65536
     T 10.0 slow total=0 x11=0 x5a=0 ring=65536
     T 12.0 slow total=0 x11=0 x5a=0 ring=65536
     T 14.0 fast total=65536 x11=0 x5a=0 ring=0
     T 16.0 fast total=65536 x11=0 x5a=0 ring=0
     T 18.0 fast total=65536 x11=0 x5a=0 ring=0
     T 20.0 fast total=65536 x11=0 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+30 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument
```

</details>

<details><summary>Round 2 and regression with the real PipeWire agent</summary>

```
######## run 2, build stock, guest mic 14 8 64
-- install stock
   installed: qubes-gui-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan bda798ca6bdf98fc
-- mic case, build stock-14_8_64-r2: guest mic 14 8 64 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1293055 exe=/usr/bin/pacat-simple-vchan sha256=bda798ca6bdf98fc rss_kB= 6480
   14:29:22.420 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.04 s
   14:29:26.358 mic detached; qvm-device mic ls shows 0 attachment
   14:29:28.542 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.05 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=567296 x11=431766 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=1152 x11=0 x5a=0 ring=65472
     T 6.0 slow total=2432 x11=0 x5a=0 ring=65472
     T 8.0 slow total=3712 x11=0 x5a=0 ring=65472
     T 10.0 slow total=4992 x11=0 x5a=0 ring=65472
     T 12.0 slow total=6272 x11=0 x5a=0 ring=65472
     T 14.0 fast total=73024 x11=0 x5a=0 ring=0
     T 16.0 fast total=567296 x11=431766 x5a=0 ring=0
     T 18.0 fast total=567296 x11=431766 x5a=0 ring=0
     T 20.0 fast total=567296 x11=431766 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+7927 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## run 2, build gd43p198, guest mic 14 8 64
-- install gd43p198
   installed: qubes-gui-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.gd43p198.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan 855779c6d6a9492f
-- mic case, build gd43p198-14_8_64-r2: guest mic 14 8 64 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1296205 exe=/usr/bin/pacat-simple-vchan sha256=855779c6d6a9492f rss_kB= 6356
   14:29:56.747 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.04 s
   14:30:00.709 mic detached; qvm-device mic ls shows 0 attachment
   14:30:02.936 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.04 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=68096 x11=128 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=1216 x11=0 x5a=0 ring=65472
     T 6.0 slow total=2496 x11=0 x5a=0 ring=65472
     T 8.0 slow total=3776 x11=0 x5a=0 ring=64320
     T 10.0 slow total=5056 x11=0 x5a=0 ring=63040
     T 12.0 slow total=6336 x11=0 x5a=0 ring=61760
     T 14.0 fast total=68096 x11=128 x5a=0 ring=0
     T 16.0 fast total=68096 x11=128 x5a=0 ring=0
     T 18.0 fast total=68096 x11=128 x5a=0 ring=0
     T 20.0 fast total=68096 x11=128 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+14 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## run 2, build stock, guest mic 14 8 0
-- install stock
   installed: qubes-gui-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan bda798ca6bdf98fc
-- mic case, build stock-14_8_0-r2: guest mic 14 8 0 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1299493 exe=/usr/bin/pacat-simple-vchan sha256=bda798ca6bdf98fc rss_kB= 6480
   14:30:31.205 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.04 s
   14:30:35.135 mic detached; qvm-device mic ls shows 0 attachment
   14:30:37.328 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.05 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=92160 x11=0 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=0 x11=0 x5a=0 ring=65536
     T 6.0 slow total=0 x11=0 x5a=0 ring=65536
     T 8.0 slow total=0 x11=0 x5a=0 ring=65536
     T 10.0 slow total=0 x11=0 x5a=0 ring=65536
     T 12.0 slow total=0 x11=0 x5a=0 ring=65536
     T 14.0 fast total=65536 x11=0 x5a=0 ring=0
     T 16.0 fast total=92160 x11=0 x5a=0 ring=0
     T 18.0 fast total=92160 x11=0 x5a=0 ring=0
     T 20.0 fast total=92160 x11=0 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+7945 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## run 2, build gd43p198, guest mic 14 8 0
-- install gd43p198
   installed: qubes-gui-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.gd43p198.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan 855779c6d6a9492f
-- mic case, build gd43p198-14_8_0-r2: guest mic 14 8 0 = slow phase s, fast phase s, bytes read per 100 ms in the slow phase (0 = no reads at all)
   pacat pid 1302330 exe=/usr/bin/pacat-simple-vchan sha256=855779c6d6a9492f rss_kB= 6316
   14:31:05.343 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.04 s
   14:31:09.290 mic detached; qvm-device mic ls shows 0 attachment
   14:31:11.482 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.05 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=65536 x11=0 x5a=0
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=0 x11=0 x5a=0 ring=65536
     T 6.0 slow total=0 x11=0 x5a=0 ring=65536
     T 8.0 slow total=0 x11=0 x5a=0 ring=65536
     T 10.0 slow total=0 x11=0 x5a=0 ring=65536
     T 12.0 slow total=0 x11=0 x5a=0 ring=65536
     T 14.0 fast total=65536 x11=0 x5a=0 ring=0
     T 16.0 fast total=65536 x11=0 x5a=0 ring=0
     T 18.0 fast total=65536 x11=0 x5a=0 ring=0
     T 20.0 fast total=65536 x11=0 x5a=0 ring=0
   /audio-input/e2e-l2-aud values seen: 0 1 0 ; went to 0 at detach+17 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument

######## regression: the qube's real PipeWire agent (pipewire-qubes) with release4.3 + this commit
Removed '/run/user/1000/systemd/user/pipewire.socket'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.socket'.
Removed '/run/user/1000/systemd/user/pipewire.service'.
Removed '/run/user/1000/systemd/user/pipewire-pulse.service'.
Removed '/run/user/1000/systemd/user/wireplumber.service'.
active active 
-- install gd43p198
   installed: qubes-gui-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.gd43p198.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.gd43p198.fc41.x86_64
   sha256 /usr/bin/pacat-simple-vchan 855779c6d6a9492f
   pacat pid 1305432 exe=/usr/bin/pacat-simple-vchan sha256=855779c6d6a9492f rss_kB= 6328
   gd43p198: in the qube: recorded 524288 bytes, 0x11 bytes: 265952
paplay ran (exit 124 from timeout = played 3 s)
   gd43p198: pacat still running: yes; pacat log:
/root/e2e/L2/t198e.sh: line 13: 1305430 Killed                  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1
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

<details><summary>Earlier stock-only run where post-detach audio reached the qube</summary>

```
######## installed official 4.3.20, guest mic 14 8 64
   installed: qubes-gui-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-daemon-4.3.20-1.fc41.x86_64
   installed: qubes-audio-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-dom0-4.3.20-1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
-- mic case, build stock-14_8_64: guest reads nothing for 14 s (stalled reader), then as fast as it can for 8 s
   pacat pid 1230713 exe=/usr/bin/pacat-simple-vchan sha256=bda798ca6bdf98fc rss_kB= 6324
   13:39:59.752 mic attached: dom0:mic Microphone: default microphone e2e-l2-aud (attached)
   inject 0x11 3.0 s done in 3.04 s
   13:40:04.033 mic detached; qvm-device mic ls shows 0 attachment
   13:40:06.224 injecting 0x5A for 5 s (all of it after detach)
   inject 0x5a 5.0 s done in 5.05 s
   guest:
     CONNECTED play state=1
     CONNECTED rec state=1
     SENT SOURCE_START
     RESULT total=2095104 x11=529082 x5a=881852
     T 2.0 slow total=0 x11=0 x5a=0 ring=0
     T 4.0 slow total=1216 x11=0 x5a=0 ring=65472
     T 6.0 slow total=2496 x11=0 x5a=0 ring=65472
     T 8.0 slow total=3776 x11=0 x5a=0 ring=65472
     T 10.0 slow total=5056 x11=0 x5a=0 ring=65472
     T 12.0 slow total=6336 x11=0 x5a=0 ring=65472
     T 14.0 fast total=73088 x11=0 x5a=0 ring=0
     T 16.0 fast total=2095104 x11=529082 x5a=881852 ring=0
     T 18.0 fast total=2095104 x11=529082 x5a=881852 ring=0
     T 20.0 fast total=2095104 x11=529082 x5a=881852 ring=0
   /audio-input/e2e-l2-aud values seen:  1 0 ; went to 0 at detach+7693 ms
   pacat log:
     
     libvchan_client_init_async_finish: Invalid argument
```

</details>
