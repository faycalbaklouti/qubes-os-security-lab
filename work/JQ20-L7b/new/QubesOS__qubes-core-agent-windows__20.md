In a Windows qube, `open-url.exe` passed up to 4096 bytes from the calling qube straight to `ShellExecuteA(NULL, "open", ...)`, with no terminating NUL and no scheme check. A permitted caller that ends its request with a NUL byte can start local programs (for example `C:\Windows\System32\calc.exe`) instead of opening a web URL. Without that NUL, the path is followed by uninitialized heap bytes and the call usually fails with "file not found".

This change updates `open-url.exe` to:

- read up to the first newline without waiting for stdin EOF, and fail closed with `ERROR_INVALID_PARAMETER` on empty input, embedded NULs, or lines over 4096 bytes (rather than opening a truncated URL);
- accept only `http://`, `https://` and `ftp://` URLs made of printable ASCII without spaces, quotes or backslashes (non-ASCII is refused too; `main` mangled it through the ANSI code page).

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with stock Qubes Windows Tools 4.3.0-1, which is built from this PR's base. Only `open-url.exe` was replaced, with this branch's build (EWDK, qubes-builderv2 local build script). A Fedora qube sent raw requests with `printf '<request>' | qrexec-client-vm <windows-qube> qubes.OpenURL`.

| Request from the calling qube | QWT 4.3.0 (`main`) | This branch |
|---|---|---|
| `https://www.qubes-os.org/`, with or without a trailing newline | opens Edge | opens Edge |
| `file:///C:/Windows/System32/calc.exe` | fails, error 0x2 | refused (exit 87) |
| `file:///C:/Windows/System32/calc.exe` + NUL | starts Calculator | refused (exit 87) |
| `C:\Windows\System32\calc.exe` + NUL | starts Calculator | refused (exit 87) |
| `C:\Windows\System32\cmd.exe` + NUL | opens a cmd.exe window | refused (exit 87) |
| `https://www.qubes-os.org/" --new-window` + NUL, or a URL over 4096 bytes | passed to `ShellExecuteA` | refused (exit 87) |

Full screen after the requests with QWT 4.3.0: two Calculator windows and a cmd.exe window from the Windows qube.

![QWT 4.3.0: Calculator and cmd.exe started by qubes.OpenURL](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/pr20-before-stock-final/screen.png)

Same requests with this branch: only Edge with the two https pages (the qube has no network, so Edge shows its offline page).

![This branch: only the https URLs open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/pr20-after-pr20-gui/screen.png)

What the branch logs for the refused requests:

```text
wWinMain: refusing to open: not an http(s) or ftp URL
wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
```

Not covered: Windows 10 and Server, and a full QWT installer built from this branch. `release4.3` (`v4.2.2`) has the same `open-url.c` and the commit cherry-picks cleanly.

Full traces, request script, binary hashes and an earlier stock run: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/README.md

<details><summary>Before: stock QWT 4.3.0-1 open-url.exe</summary>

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
--- calls from fedora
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
--- processes and markers in win11 after the calls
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
win11: AUDIO process exists. Skipping.
1144903 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
runs/pr20-before-stock-final/screen.png (1024, 768) colours(64x48): 546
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

<details><summary>After: open-url.exe from this branch, same qube</summary>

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
--- calls from fedora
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
--- processes and markers in win11 after the calls
msedge         pid=8256   started=12:08:14 title='www.qubes-os.org and 1 more page - Profile 1 - Microsoft? Edge'
msedge         pid=1192   started=12:08:14 title=''
msedge         pid=8208   started=12:08:14 title=''
msedge         pid=8656   started=12:08:14 title=''
msedge         pid=8628   started=12:08:14 title=''
msedge         pid=8832   started=12:08:14 title=''
msedge         pid=1144   started=12:08:15 title=''
msedge         pid=5840   started=12:08:18 title=''
cmd            pid=8888   started=12:08:29 title=''
runs/pr20-after-pr20-gui/screen.png (1024, 768) colours(64x48): 651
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

Fixes QubesOS/qubes-issues#11363

Written with AI assistance.
