A qube that the qrexec policy allows to call `qubes.OpenURL` in a Windows qube can make that qube start local programs instead of opening a web page, because it controls every byte of the request. The programs start as the logged-on Windows user, who is an administrator in qubes made by `qvm-create-windows-qube`. On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0, I sent `C:\Windows\System32\calc.exe` followed by a NUL byte, and it started Calculator. The same request for `cmd.exe` started an administrator command prompt.

This needs a policy that allows the call or a user who confirms the prompt. The default policy asks, but the prompt doesn't show the URL.

`open-url.exe` passes the request to `ShellExecuteA()` without checking its scheme. It also doesn't add a terminating NUL, so I think `ShellExecuteA()` can read past the end of the request. I found that by reading the code and didn't observe it.

With this change, the service:

- uses the first line of the request and refuses it when it is empty or longer than 4096 bytes
- opens only `http://`, `https://` and `ftp://` URLs, in any letter case, which are the schemes `qubes.OpenURL` accepts on Linux
- refuses spaces, double quotes, backslashes and bytes outside printable ASCII, because `ShellExecuteA()` puts the URL into the URL handler's command line (a valid URL percent-encodes them)
- returns `ERROR_GEN_FAILURE` instead of success when `ShellExecuteA()` fails without an error code

As a result, a URL with a literal space or non-ASCII character that isn't percent-encoded is now refused.

@omeg, you approved an earlier, larger version of this commit on 10 Dec. This version has the same refusals and keeps your `DWORD err = win_perror(...)` line. It reuses `QioReadUntilEof()` from `main` and does the checks inline in `wWinMain()`, so it changes 39 lines instead of 82. There is one difference: the service still reads until EOF, as on `main`, instead of stopping at the first newline. The only caller, `qvm-open-in-vm`, closes its side right after the line.

<details><summary><strong>Testing and verification</strong></summary>

I built Release and Debug with the EWDK through qubes-builderv2's local Windows build script, with MSVC `/W4 /WX` and 0 warnings. In a Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2, I sent 22 raw requests and one normal `qvm-open-in-vm` call from a Fedora qube. I ran them on stock, with this commit, and on stock again, replacing only `open-url.exe`. Web URLs opened in Edge in all three runs, with or without a line end. On stock, four requests started Calculator or an administrator command prompt. With this commit, every request that isn't a plain web URL was refused with exit code 87 and started nothing. I didn't test Windows 10, Windows Server, a full installer built from this branch, or a `ShellExecuteA()` failure for an allowed URL; I checked that last branch by reading the code. The proof page has all 23 rows for the three runs, the scripts, the build logs and the binary hashes: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Stock Qubes Windows Tools 4.3.0:

```
-- 21 local path of calc.exe + NUL (29 bytes)
   qrexec-client-vm exit code: 0 after 89 ms
CalculatorApp.exe   pid=2656   started=13:40:20 title='Calculator'
-- 22 local path of cmd.exe + NUL (28 bytes)
   qrexec-client-vm exit code: 0 after 90 ms
WindowsTerminal.exe pid=2704   started=13:40:27 title='Administrator: C:\Windows\System32\cmd.exe'
```

This commit:

```
--- fedora: qvm-open-in-vm win11 https://www.qubes-os.org/ (normal use)
   qvm-open-in-vm exit code: 0 after 462 ms
msedge.exe          pid=5364   started=13:48:13 title='www.qubes-os.org - Profile 1 - Microsoft? Edge'
-- 21 local path of calc.exe + NUL (29 bytes)
[20261215.135037.837-6736-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 69 ms
-- 22 local path of cmd.exe + NUL (28 bytes)
[20261215.135044.814-8580-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 67 ms
```

The ends of these lines are cut: the byte dump after "bytes" and the process command lines are left out. The full lines are on the proof page.

</details>

Fixes QubesOS/qubes-issues#11363
