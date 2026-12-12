<details><summary>Before: base bf7ab356 kloak 0.9.2-1 DEB</summary>

```text
=== Whonix/kloak#60 live E2E (base) ===
Date: 2026-12-12T10:45:08Z
PR head SHA: 2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4 (base SHA: bf7ab35694247ae2b122b64f05b6edf88013e8cd)
(Reading database ... 30317 files and directories currently installed.)
Preparing to unpack .../base/kloak_0.9.2-1_amd64.deb ...
Unpacking kloak (0.9.2-1) over (0.9.2-1) ...
Setting up kloak (0.9.2-1) ...
Processing triggers for man-db (2.13.1-1) ...
dpkg-rc=0
apparmor	4.1.0-1	install ok installed
foot	1.21.0-2	install ok installed
kloak	0.9.2-1	install ok installed
labwc	0.8.3-1	install ok installed
python3-evdev	1.9.1-1	install ok installed
c81d28c4024e4c8f3f7ee4cce997e1c6320c26548063c5116e2f40cff58ac961  /root/l5/debs/base/kloak_0.9.2-1_amd64.deb
2cec85101cf314a473c4536a9c4161f59c5d3e386b654d3869d282602a8e65fb  /usr/libexec/kloak/find_wl_compositor
94a453dbfdef3acc3d035b481c6e129aa70d6661da08b8a987b270bdbf27a657  /usr/bin/kloak
6fe859e0e7fd06766ab9ec3e377f4984cfa44ddb4f2e3b43704dc0a9e9ca9e3b  /usr/bin/kloakwl
Linux e2e-l5-kloak 6.12.121+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.121-1 (2026-12-06) x86_64 GNU/Linux
13.8
uid=1000(user) gid=1000(user) groups=1000(user),5(tty),44(video),995(input),991(render)
109 profiles are loaded.
10 profiles are in enforce mode.
   /usr/bin/kloak
   /usr/bin/kloakwl
   /usr/libexec/kloak/find_wl_compositor
23 profiles are in complain mode.
0 profiles are in prompt mode.
0 profiles are in kill mode.
76 profiles are in unconfined mode.
   /usr/bin/kloak (4935) 
   /usr/bin/kloakwl (4938) 
fgconsole=1

--- Case 1 (AppArmor ENFORCING): hostile WAYLAND_DISPLAY socket name in /run/user/1000 ---
   4983 user     tty1     labwc           /home/user/l5/labwc /home/user/l5/attack_sock.py
   4987 root     ?        grep            grep -E [l]abwc|attack_sock
--- /run/kloak_wl_compositor_data after Case 1:
-rw------- 1 root root 130 Dec 12 10:45 /run/kloak_wl_compositor_data
XDG_RUNTIME_DIR=/run/user/1000$
WAYLAND_DISPLAY=wayland-0$
KLOAK_WL_INJECTED=from-wayland-socket$
KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1$
Starting kloak.service - kloak anti keystroke deanonymization tool...
Started kloak.service - kloak anti keystroke deanonymization tool.
/root/l5/kloak-e2e.sh: line 40:  4983 Killed                  env XDG_RUNTIME_DIR=/run/user/1000 ATTACK_SOCKNAME="$WL_INJ" /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py

--- Case 2 (non-AppArmor / complain mode): newline-injected XDG_RUNTIME_DIR under /run/user/1000 ---
   5026 user     tty1     labwc           /home/user/l5/labwc /home/user/l5/attack_sock.py
   5030 root     ?        grep            grep -E [l]abwc|attack_sock
--- /run/kloak_wl_compositor_data after Case 2:
-rw------- 1 root root 128 Dec 12 10:45 /run/kloak_wl_compositor_data
XDG_RUNTIME_DIR=/run/user/1000/rt$
KLOAK_XDG_INJECTED=from-user-xdg$
WAYLAND_DISPLAY=wayland-0$
KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1$
Starting kloak.service - kloak anti keystroke deanonymization tool...
Started kloak.service - kloak anti keystroke deanonymization tool.
/root/l5/kloak-e2e.sh: line 40:  5026 Killed                  env XDG_RUNTIME_DIR="$RT_INJ" ATTACK_SOCKNAME="wayland-0" /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py
```

</details>

<details><summary>After: PR #60 head 2c0d2db6 kloak 0.9.2-1 DEB</summary>

```text
=== Whonix/kloak#60 live E2E (head) ===
Date: 2026-12-12T10:45:52Z
PR head SHA: 2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4 (base SHA: bf7ab35694247ae2b122b64f05b6edf88013e8cd)
(Reading database ... 30317 files and directories currently installed.)
Preparing to unpack .../head/kloak_0.9.2-1_amd64.deb ...
Unpacking kloak (0.9.2-1) over (0.9.2-1) ...
Setting up kloak (0.9.2-1) ...
Processing triggers for man-db (2.13.1-1) ...
dpkg-rc=0
apparmor	4.1.0-1	install ok installed
foot	1.21.0-2	install ok installed
kloak	0.9.2-1	install ok installed
labwc	0.8.3-1	install ok installed
python3-evdev	1.9.1-1	install ok installed
34db99c8d2dce7f2a79e2decd3973a27b5e79f3ae6760c71bd4a99d55d4029ce  /root/l5/debs/head/kloak_0.9.2-1_amd64.deb
8b676ec18e8cf543d225320e744e43a59dd9107935cdb4e14d722123650f109f  /usr/libexec/kloak/find_wl_compositor
94a453dbfdef3acc3d035b481c6e129aa70d6661da08b8a987b270bdbf27a657  /usr/bin/kloak
6fe859e0e7fd06766ab9ec3e377f4984cfa44ddb4f2e3b43704dc0a9e9ca9e3b  /usr/bin/kloakwl
Linux e2e-l5-kloak 6.12.121+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.121-1 (2026-12-06) x86_64 GNU/Linux
13.8
uid=1000(user) gid=1000(user) groups=1000(user),5(tty),44(video),995(input),991(render)
109 profiles are loaded.
10 profiles are in enforce mode.
   /usr/bin/kloak
   /usr/bin/kloakwl
   /usr/libexec/kloak/find_wl_compositor
23 profiles are in complain mode.
0 profiles are in prompt mode.
0 profiles are in kill mode.
76 profiles are in unconfined mode.
   /usr/bin/kloak (5200) 
   /usr/bin/kloakwl (5204) 
fgconsole=1

--- Case 1 (AppArmor ENFORCING): hostile WAYLAND_DISPLAY socket name in /run/user/1000 ---
   5250 user     tty1     labwc           /home/user/l5/labwc /home/user/l5/attack_sock.py
   5254 root     ?        grep            grep -E [l]abwc|attack_sock
--- /run/kloak_wl_compositor_data after Case 1:
NOT_WRITTEN (/run/kloak_wl_compositor_data absent)
Starting kloak.service - kloak anti keystroke deanonymization tool...
log_error: ERROR: No Wayland compositors found on active VT!
Started kloak.service - kloak anti keystroke deanonymization tool.
/root/l5/kloak-e2e.sh: line 40:  5250 Killed                  env XDG_RUNTIME_DIR=/run/user/1000 ATTACK_SOCKNAME="$WL_INJ" /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py

--- Case 2 (non-AppArmor / complain mode): newline-injected XDG_RUNTIME_DIR under /run/user/1000 ---
   5304 user     tty1     labwc           /home/user/l5/labwc /home/user/l5/attack_sock.py
   5308 root     ?        grep            grep -E [l]abwc|attack_sock
--- /run/kloak_wl_compositor_data after Case 2:
NOT_WRITTEN (/run/kloak_wl_compositor_data absent)
log_error: ERROR: No Wayland compositors found on active VT!
Started kloak.service - kloak anti keystroke deanonymization tool.
Stopping kloak.service - kloak anti keystroke deanonymization tool...
kloak.service: Deactivated successfully.
Stopped kloak.service - kloak anti keystroke deanonymization tool.
Starting kloak.service - kloak anti keystroke deanonymization tool...
log_error: ERROR: Unsafe XDG_RUNTIME_DIR value!
Started kloak.service - kloak anti keystroke deanonymization tool.
/root/l5/kloak-e2e.sh: line 40:  5304 Killed                  env XDG_RUNTIME_DIR="$RT_INJ" ATTACK_SOCKNAME="wayland-0" /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py
```

</details>

<details><summary>Regression: real labwc Wayland session on tty1 + uinput keyboard grab</summary>

```text
=== Whonix/kloak#60 live E2E (head) ===
Date: 2026-12-12T10:45:52Z
PR head SHA: 2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4 (base SHA: bf7ab35694247ae2b122b64f05b6edf88013e8cd)
(Reading database ... 30317 files and directories currently installed.)
Preparing to unpack .../head/kloak_0.9.2-1_amd64.deb ...
Unpacking kloak (0.9.2-1) over (0.9.2-1) ...
Setting up kloak (0.9.2-1) ...
Processing triggers for man-db (2.13.1-1) ...
dpkg-rc=0
apparmor	4.1.0-1	install ok installed
foot	1.21.0-2	install ok installed
kloak	0.9.2-1	install ok installed
labwc	0.8.3-1	install ok installed
python3-evdev	1.9.1-1	install ok installed
34db99c8d2dce7f2a79e2decd3973a27b5e79f3ae6760c71bd4a99d55d4029ce  /root/l5/debs/head/kloak_0.9.2-1_amd64.deb
8b676ec18e8cf543d225320e744e43a59dd9107935cdb4e14d722123650f109f  /usr/libexec/kloak/find_wl_compositor
94a453dbfdef3acc3d035b481c6e129aa70d6661da08b8a987b270bdbf27a657  /usr/bin/kloak
6fe859e0e7fd06766ab9ec3e377f4984cfa44ddb4f2e3b43704dc0a9e9ca9e3b  /usr/bin/kloakwl
Linux e2e-l5-kloak 6.12.121+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.121-1 (2026-12-06) x86_64 GNU/Linux
13.8
uid=1000(user) gid=1000(user) groups=1000(user),5(tty),44(video),995(input),991(render)
109 profiles are loaded.
10 profiles are in enforce mode.
   /usr/bin/kloak
   /usr/bin/kloakwl
   /usr/libexec/kloak/find_wl_compositor
23 profiles are in complain mode.
0 profiles are in prompt mode.

--- Case 3 (Regression, AppArmor ENFORCING): real labwc Wayland compositor on tty1 (seatd DRM+libinput) + foot + kloak keystroke anonymization ---
Created virtual physical keyboard: /dev/input/event4 AT Translated Set 2 keyboard
/run/user/1000 entries: ['wayland-0', 'wayland-0.lock']
kloak.service active: active
/run/kloak_wl_compositor_data contents:
XDG_RUNTIME_DIR=/run/user/1000
WAYLAND_DISPLAY=wayland-0
KLOAK_EXIT_ON_WL_CONNECT_FAILURE=1
running process: 5355 /usr/bin/kloak
running process: 5357 /usr/bin/kloakwl
GRAB_CHECK: EBUSY ([Errno 16] Device or resource busy) -> kloak holds exclusive grab on keyboard
kloak.service still active: active
kloak journal:
Starting kloak.service - kloak anti keystroke deanonymization tool...
Started kloak.service - kloak anti keystroke deanonymization tool.
=== Whonix/kloak#60 live E2E (head) DONE ===
```

</details>

<details><summary>Unit and syntax checks</summary>

```text
$ head_sha=2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4
py_compile find_wl_compositor: OK
valid_numeric: allowed=True (expected=True)
valid_named: allowed=True (expected=True)
xdg_newline_inject: allowed=False (expected=False)
wl_newline_inject: allowed=False (expected=False)
xdg_relative: allowed=False (expected=False)
wl_slash: allowed=False (expected=False)
```

</details>
