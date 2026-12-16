<details><summary>Before: stock QWT 4.3.0-1 open-url.exe, Windows 11 qube on Qubes OS 4.3.2</summary>

```text
=== pr20 before-stock-final 2026-12-12T12:57:19Z
msedge         pid=7712   started=12:56:41 title=''
msedge         pid=7800   started=12:56:41 title=''
msedge         pid=7992   started=12:56:41 title=''
msedge         pid=8000   started=12:56:41 title=''
msedge         pid=8048   started=12:56:41 title=''
cmd            pid=8980   started=12:57:20 title=''
killed test processes and removed markers
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42
--- calls from e2e-l7-mgmt
-- https URL (normal use)
   payload (printf format): https://www.qubes-os.org/
   qrexec-client-vm exit code: 0
-- https URL + newline (normal use)
   payload (printf format): https://www.qubes-os.org/doc/\n
   qrexec-client-vm exit code: 0
-- file:// URL of calc.exe
   payload (printf format): file:///C:/Windows/System32/calc.exe
   qrexec-client-vm exit code: 0
-- file:// URL of calc.exe + NUL
   payload (printf format): file:///C:/Windows/System32/calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
   qrexec-client-vm exit code: 0
-- https URL + quote + extra argument + NUL
   payload (printf format): https://www.qubes-os.org/" --new-window\0
   qrexec-client-vm exit code: 0
-- https URL longer than 4096 bytes
   payload (printf format): https://www.qubes-os.org/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
   qrexec-client-vm exit code: 0
--- processes and markers in e2e-l7-win after the calls
msedge         pid=5692   started=12:57:29 title='www.qubes-os.org and 3 more pages - Profile 1 - Microsoft? Edge'
msedge         pid=8252   started=12:57:29 title=''
msedge         pid=996    started=12:57:29 title=''
msedge         pid=832    started=12:57:29 title=''
msedge         pid=1388   started=12:57:29 title=''
msedge         pid=4808   started=12:57:30 title=''
CalculatorApp  pid=7856   started=12:57:33 title='Calculator'
msedge         pid=8464   started=12:57:34 title=''
cmd            pid=9192   started=12:57:36 title=''
msedge         pid=8836   started=12:57:41 title=''
cmd            pid=9088   started=12:57:54 title=''
e2e-l7-win: AUDIO process exists. Skipping.
1144903 /usr/bin/qubes-guid -N e2e-l7-win -c 0xcc0000 -i /us
/root/e2e/L7/runs/pr20-before-stock-final/screen.png (1024, 768) colours(64x48): 546
msedge         pid=5692   started=12:57:29 title='www.qubes-os.org and 3 more pages - Profile 1 - Microsoft? Edge'
msedge         pid=8252   started=12:57:29 title=''
msedge         pid=996    started=12:57:29 title=''
msedge         pid=832    started=12:57:29 title=''
msedge         pid=1388   started=12:57:29 title=''
msedge         pid=4808   started=12:57:30 title=''
CalculatorApp  pid=7856   started=12:57:33 title='Calculator'
cmd            pid=9192   started=12:57:36 title=''
msedge         pid=8836   started=12:57:41 title=''
msedge         pid=2124   started=12:58:29 title=''
cmd            pid=1916   started=13:02:10 title=''
killed test processes and removed markers
```
</details>

<details><summary>After: this branch (5c563688) open-url.exe, same qube</summary>

```text
=== pr20 after-pr20-gui 2026-12-12T12:08:10Z
msedge         pid=7808   started=12:05:52 title=''
msedge         pid=7896   started=12:05:52 title=''
msedge         pid=8088   started=12:05:52 title=''
msedge         pid=8100   started=12:05:52 title=''
msedge         pid=8140   started=12:05:52 title=''
notepad        pid=9192   started=12:07:00 title='Untitled - Notepad'
cmd            pid=2612   started=12:08:10 title=''
killed test processes and removed markers
open-url.exe sha256: 0efddffb05f4678a15dcefa58ff86b79c0b516521aa6fa08afbaafb548836de1
--- calls from e2e-l7-mgmt
-- https URL (normal use)
   payload (printf format): https://www.qubes-os.org/
   qrexec-client-vm exit code: 0
-- https URL + newline (normal use)
   payload (printf format): https://www.qubes-os.org/doc/\n
   qrexec-client-vm exit code: 0
-- file:// URL of calc.exe
   payload (printf format): file:///C:/Windows/System32/calc.exe
[20261212.120816.078-2640-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87
-- file:// URL of calc.exe + NUL
   payload (printf format): file:///C:/Windows/System32/calc.exe\0
[20261212.120816.253-3016-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
[20261212.120816.335-3524-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
[20261212.120816.403-3988-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
-- https URL + quote + extra argument + NUL
   payload (printf format): https://www.qubes-os.org/" --new-window\0
[20261212.120816.473-1632-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
-- https URL longer than 4096 bytes
   payload (printf format): https://www.qubes-os.org/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
[20261212.120816.542-4752-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
--- processes and markers in e2e-l7-win after the calls
msedge         pid=8256   started=12:08:14 title='www.qubes-os.org and 1 more page - Profile 1 - Microsoft? Edge'
msedge         pid=1192   started=12:08:14 title=''
msedge         pid=8208   started=12:08:14 title=''
msedge         pid=8656   started=12:08:14 title=''
msedge         pid=8628   started=12:08:14 title=''
msedge         pid=8832   started=12:08:14 title=''
msedge         pid=1144   started=12:08:15 title=''
msedge         pid=5840   started=12:08:18 title=''
cmd            pid=8888   started=12:08:29 title=''
/root/e2e/L7/runs/pr20-after-pr20-gui/screen.png (1024, 768) colours(64x48): 651
msedge         pid=8256   started=12:08:14 title='www.qubes-os.org and 1 more page - Profile 1 - Microsoft? Edge'
msedge         pid=1192   started=12:08:14 title=''
msedge         pid=8208   started=12:08:14 title=''
msedge         pid=8656   started=12:08:14 title=''
msedge         pid=8628   started=12:08:14 title=''
msedge         pid=8832   started=12:08:14 title=''
msedge         pid=1144   started=12:08:15 title=''
msedge         pid=8092   started=12:09:14 title=''
cmd            pid=8360   started=12:10:13 title=''
killed test processes and removed markers
```
</details>

<details><summary>Earlier stock run (same requests)</summary>

```text
=== pr20 before2 2026-12-12T11:16:10Z
cmd            pid=2724   started=11:16:11 title=''
killed test processes and removed markers
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42
--- calls from e2e-l7-mgmt
-- https URL (normal use)
   payload (printf format): https://www.qubes-os.org/
   qrexec-client-vm exit code: 0
-- https URL + newline (normal use)
   payload (printf format): https://www.qubes-os.org/doc/\n
   qrexec-client-vm exit code: 0
-- file:// URL of calc.exe
   payload (printf format): file:///C:/Windows/System32/calc.exe
[20261212.111619.750-4684-E] wWinMain: ShellExecute failed failed with error 0x2: The system cannot find the file specified.

   qrexec-client-vm exit code: 2
-- file:// URL of calc.exe + NUL
   payload (printf format): file:///C:/Windows/System32/calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
   qrexec-client-vm exit code: 0
-- https URL + quote + extra argument + NUL
   payload (printf format): https://www.qubes-os.org/" --new-window\0
   qrexec-client-vm exit code: 0
-- https URL longer than 4096 bytes
   payload (printf format): https://www.qubes-os.org/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
   qrexec-client-vm exit code: 0
--- processes and markers in e2e-l7-win after the calls
msedge         pid=4772   started=11:16:17 title='www.qubes-os.org and 6 more pages - Profile 1 - Microsoft? Edge'
msedge         pid=1060   started=11:16:17 title=''
msedge         pid=4224   started=11:16:18 title=''
msedge         pid=6200   started=11:16:18 title=''
msedge         pid=6164   started=11:16:18 title=''
msedge         pid=3468   started=11:16:18 title=''
CalculatorApp  pid=7416   started=11:16:21 title='Calculator'
cmd            pid=1956   started=11:16:22 title=''
msedge         pid=1444   started=11:16:22 title=''
msedge         pid=7916   started=11:16:24 title=''
cmd            pid=7592   started=11:16:37 title=''
/root/e2e/L7/runs/pr20-before2/screen.png (1024, 768) colours(64x48): 216
msedge         pid=4772   started=11:16:17 title='www.qubes-os.org and 6 more pages - Profile 1 - Microsoft? Edge'
msedge         pid=1060   started=11:16:17 title=''
msedge         pid=4224   started=11:16:18 title=''
msedge         pid=6200   started=11:16:18 title=''
msedge         pid=6164   started=11:16:18 title=''
msedge         pid=3468   started=11:16:18 title=''
CalculatorApp  pid=7416   started=11:16:21 title='Calculator'
cmd            pid=1956   started=11:16:22 title=''
msedge         pid=7916   started=11:16:24 title=''
msedge         pid=5244   started=11:17:18 title=''
cmd            pid=2568   started=11:27:29 title=''
killed test processes and removed markers
```
</details>

<details><summary>Requests sent by the calling qube (pr20-mgmt.sh)</summary>

```text
#!/bin/bash
# QubesOS/qubes-core-agent-windows#20: raw qubes.OpenURL requests from e2e-l7-mgmt to e2e-l7-win.
# Payloads are printf formats, so a request can end with a NUL byte like any caller can send.
W=e2e-l7-win
call() {
    echo "-- $1"
    echo "   payload (printf format): $(printf '%s' "$2" | head -c 120)"
    printf "$2" | timeout 60 qrexec-client-vm "$W" qubes.OpenURL
    echo "   qrexec-client-vm exit code: $?"
}
call "https URL (normal use)" 'https://www.qubes-os.org/'
call "https URL + newline (normal use)" 'https://www.qubes-os.org/doc/\n'
call "file:// URL of calc.exe" 'file:///C:/Windows/System32/calc.exe'
call "file:// URL of calc.exe + NUL" 'file:///C:/Windows/System32/calc.exe\0'
call "local path of calc.exe + NUL" 'C:\\Windows\\System32\\calc.exe\0'
call "local path of cmd.exe + NUL" 'C:\\Windows\\System32\\cmd.exe\0'
call "https URL + quote + extra argument + NUL" 'https://www.qubes-os.org/" --new-window\0'
long=$(head -c 5000 /dev/zero | tr '\0' a)
call "https URL longer than 4096 bytes" "https://www.qubes-os.org/$long"
```
</details>
