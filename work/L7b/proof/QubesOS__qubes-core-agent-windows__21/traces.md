<details><summary>Before: stock QWT 4.3.0-1 (run-pr21.sh)</summary>

```text
e2e-l7-win: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
=== pr21 before-stock-b 2026-12-12T14:24:52Z
msedge         pid=7636   started=14:23:51 title=''
msedge         pid=7704   started=14:23:51 title=''
msedge         pid=7888   started=14:23:51 title=''
msedge         pid=7896   started=14:23:51 title=''
msedge         pid=7988   started=14:23:51 title=''
cmd            pid=7596   started=14:24:52 title=''
killed test processes and removed markers
vm-file-editor.exe sha256: b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca
/bin/bash: line 1: printf: missing unicode digit for \U
total 8
-rw-------. 1 user user 15 Dec 12 14:24 notes.txt
-rw-r--r--. 1 user user 72 Dec 12 14:24 payload.bat
e91265a7082022199bafb192d424643a6dd9fd63adabdaf5f8cb12c3203667f5  t21/notes.txt
96f8b52d202827c3ec5afec4fc8b5524a4bf8cc64e79928d87edf50a6f6ee18c  t21/payload.bat
--- e2e-l7-mgmt: qvm-open-in-vm e2e-l7-win payload.bat
--- e2e-l7-win while the request is open
CalculatorApp  pid=3524   started=14:24:57 title=''
cmd            pid=8776   started=14:25:21 title=''
marker l7-payload-ran.txt: host\user
e2e-l7-win: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
/root/e2e/L7/runs/pr21-before-stock-b/screen-payload.bat.png (1024, 768) colours(64x48): 505
CalculatorApp  pid=3524   started=14:24:57 title=''
cmd            pid=1752   started=14:25:47 title=''
marker l7-payload-ran.txt: host\user
killed test processes and removed markers
qvm-open-in-vm exit code: 0
content now:
@echo off
whoami > C:\Users\Public\l7-payload-ran.txt
start calc.exe
--- e2e-l7-mgmt: qvm-open-in-vm e2e-l7-win notes.txt
--- e2e-l7-win while the request is open
Notepad        pid=8412   started=14:25:49 title=''
Notepad        pid=5032   started=14:25:49 title='73f794bb-8b87-4efb-a716-6366f82fbf6bnotes - Notepad'
cmd            pid=8884   started=14:26:14 title=''
e2e-l7-win: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
/root/e2e/L7/runs/pr21-before-stock-b/screen-notes.txt.png (1024, 768) colours(64x48): 709
There are no windows in the stack
Invalid window '%1'
Usage: getwindowname [window=%1]
If no window is given, %1 is used. See WINDOW STACK in xdotool(1)
editor window:  
There are no windows in the stack
Invalid window '%1'
Usage: windowactivate [options] [window=%1]
--sync    - only exit once the window is active (is visible + active)
If no window is given, %1 is used. See WINDOW STACK in xdotool(1)
You specified the wrong number of args.
Usage: key [options] <keysequence> [keysequence ...]
--clearmodifiers     - clear active keyboard modifiers during keystrokes
--delay DELAY        - Use DELAY milliseconds between keystrokes
--repeat TIMES       - How many times to repeat the key sequence
--repeat-delay DELAY - DELAY milliseconds between repetitions
--window WINDOW      - send keystrokes to a specific window
Each keysequence can be any number of modifiers and keys, separated by plus (+)
  For example: alt+r

Any letter or key symbol such as Shift_L, Return, Dollar, a, space are valid,
including those not currently available on your keyboard.

If no window is given, and there are windows in the stack, %1 is used. Otherwise
the currently-focused window is used
/root/e2e/L7/runs/pr21-before-stock-b/screen-edited.png (1024, 768) colours(64x48): 560
cmd            pid=4464   started=14:26:48 title=''
killed test processes and removed markers
qvm-open-in-vm exit code: 0
content now:
edited in Windowsoriginal line
```

</details>

<details><summary>Install: vm-file-editor.exe from this PR, reboot</summary>

```text
=== 2026-12-12T14:14:53Z swap e2e-l7-win to pr21 vm-file-editor.exe
scheduled swap to pr21 (vm-file-editor.exe)
e2e-l7-win: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
1263631 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q 
qrexec-agent.exe     bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93
gui-agent.exe        dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24
open-url.exe         d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42
vm-file-editor.exe   b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca
services: QrexecAgent=Running QubesGuiWatchdog=Running
=== swap to 'pr21' files='xvm-file-editor.exe' at 2026-12-12T14:14:57.8116868+00:00
windows-utils.dll    e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20
qrexec-agent.exe     bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93
gui-agent.exe        dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24
open-url.exe         d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42
vm-file-editor.exe   d10f72cdd047abd7061e9d0775a0c902928dddfaa76e375c916bc87a7650bd5b
services: QrexecAgent=Running QubesGuiWatchdog=Running
```

</details>

<details><summary>After: this PR (run-pr21.sh, edit round trip included)</summary>

```text
e2e-l7-win: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
=== pr21 after-pr21b 2026-12-12T14:20:00Z
cmd            pid=4244   started=14:20:01 title=''
killed test processes and removed markers
vm-file-editor.exe sha256: d10f72cdd047abd7061e9d0775a0c902928dddfaa76e375c916bc87a7650bd5b
/bin/bash: line 1: printf: missing unicode digit for \U
total 8
-rw-r--r--. 1 user user 15 Dec 12 14:20 notes.txt
-rw-r--r--. 1 user user 72 Dec 12 14:20 payload.bat
e91265a7082022199bafb192d424643a6dd9fd63adabdaf5f8cb12c3203667f5  t21/notes.txt
96f8b52d202827c3ec5afec4fc8b5524a4bf8cc64e79928d87edf50a6f6ee18c  t21/payload.bat
--- e2e-l7-mgmt: qvm-open-in-vm e2e-l7-win payload.bat
--- e2e-l7-win while the request is open
notepad        pid=3576   started=14:20:04 title='payload.bat - Notepad'
cmd            pid=7172   started=14:20:29 title=''
temp file: C:\Users\user\AppData\Local\Temp\6be5cbc9-75fe-4842-a91d-2a9a01315264\payload.bat
e2e-l7-win: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
/root/e2e/L7/runs/pr21-after-pr21b/screen-payload.bat.png (1024, 768) colours(64x48): 506
notepad        pid=3576   started=14:20:04 title='payload.bat - Notepad'
cmd            pid=6828   started=14:20:55 title=''
killed test processes and removed markers
qvm-open-in-vm exit code: 255
content now:
@echo off
whoami > C:\Users\Public\l7-payload-ran.txt
start calc.exe
--- e2e-l7-mgmt: qvm-open-in-vm e2e-l7-win notes.txt
--- e2e-l7-win while the request is open
notepad        pid=1304   started=14:20:56 title='notes.txt - Notepad'
cmd            pid=5948   started=14:21:21 title=''
temp file: C:\Users\user\AppData\Local\Temp\0f89e9e5-d188-4b68-959c-16deba5d8ba2\notes.txt
e2e-l7-win: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
/root/e2e/L7/runs/pr21-after-pr21b/screen-notes.txt.png (1024, 768) colours(64x48): 706
editor window: 58720653 notes.txt - Notepad
/root/e2e/L7/runs/pr21-after-pr21b/screen-edited.png (1024, 768) colours(64x48): 703
cmd            pid=2156   started=14:22:00 title=''
killed test processes and removed markers
qvm-open-in-vm exit code: 0
content now:
original line
edited in Windows
```

</details>
