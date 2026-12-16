A compromised qube allowed by qrexec policy to call `qubes.OpenURL` on a Windows qube controls every request byte. It can make the Windows qube start local programs instead of opening a web URL. NUL-terminated requests naming `calc.exe` and `cmd.exe` started Calculator and a command prompt whose title starts with `Administrator:`. The default policy prompts for confirmation, showing the service and both qubes but not the URL.

`open-url.exe` passes the request to `ShellExecuteA()` without checking the scheme, so it will "open" any path or URI handler. It doesn't terminate the buffer, so the caller supplies the final NUL byte.

The service now reads only the first line, stopping at the newline without waiting for the caller to close its side. It strips a trailing CR. It rejects empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL. It accepts only `http://`, `https://` and `ftp://`, regardless of case. These match the schemes allowed on Linux. It also refuses spaces, double quotes, backslashes and bytes outside printable ASCII. `ShellExecuteA()` puts the URL into the handler's command line, and these characters could split or end its argument. When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.

URLs with spaces or non-ASCII bytes now require percent-encoding. On `main`, non-ASCII went through the ANSI code page.

<details><summary><strong>Testing and verification</strong></summary>

I tested a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, built from this PR's base. I replaced only `open-url.exe` with a build of this head. A Fedora qube sent raw requests with `printf '<request>' | qrexec-client-vm <windows qube> qubes.OpenURL`. With stock `open-url.exe`, the NUL-terminated requests started Calculator and a command prompt whose title starts with `Administrator:`. This head rejected local paths and `file:///` URLs with or without a NUL byte. It also refused two malformed https requests: one with a double quote, an extra argument and a NUL byte, and one over 4096 bytes. https URLs still opened Edge, and qubes.VMShell, file copy and the seamless GUI kept working. I didn't test Windows 10 or Server, or a full Qubes Windows Tools installer built from this branch.

Before, stock `open-url.exe`: two Calculator windows and an `Administrator: C:\Windows\System32\cmd.exe` window from the Windows qube.
![before](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/pr20-before-stock-final/screen.png)

After, this head: only Edge with the two https pages. The qube has no network, so Edge shows its offline page.
![after](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/pr20-after-pr20-gui/screen.png)

The proof page has the requests, the logs, the binary hashes and the full screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/README.md

</details>

<details><summary>Before: stock open-url.exe</summary>

```
$ printf "$payload" | qrexec-client-vm win11 qubes.OpenURL

-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
   qrexec-client-vm exit code: 0
--- processes and markers in win11 after the calls
CalculatorApp  pid=7856   started=12:57:33 title='Calculator'
cmd            pid=9192   started=12:57:36 title=''
```

</details>

<details><summary>After: this head</summary>

The NUL byte makes the line invalid, so the service logs it as "empty or oversized URL request".

```
$ printf "$payload" | qrexec-client-vm win11 qubes.OpenURL

-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
[20261212.120816.335-3524-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
[20261212.120816.403-3988-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
```

</details>

<details><summary>Normal use: this head</summary>

```
$ printf "$payload" | qrexec-client-vm win11 qubes.OpenURL

-- https URL (normal use)
   payload (printf format): https://www.qubes-os.org/
   qrexec-client-vm exit code: 0
-- https URL + newline (normal use)
   payload (printf format): https://www.qubes-os.org/doc/\n
   qrexec-client-vm exit code: 0
--- processes and markers in win11 after the calls
msedge         pid=8256   started=12:08:14 title='www.qubes-os.org and 1 more page - Profile 1 - Microsoft? Edge'
```

</details>

Fixes QubesOS/qubes-issues#11363

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the tests in a Windows 11 qube on Qubes OS 4.3.2, with no step checked by hand.
