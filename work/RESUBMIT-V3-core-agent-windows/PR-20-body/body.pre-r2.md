A compromised qube that the qrexec policy allows to call `qubes.OpenURL` on a Windows qube controls every byte of the request. It can make the Windows qube start local programs instead of opening a web URL. On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0, the request `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and the same request with `cmd.exe` opened a command prompt. Both ran as Administrator in the tested qube. The default policy asks first. The URL travels in the service's input, so the prompt shows the service and the two qubes but not the URL.

`open-url.exe` passes the request to `ShellExecuteA()` without checking the scheme, so it can "open" any path or URI handler. It doesn't NUL-terminate its input buffer, so the attacker supplies the terminating NUL.

The service now:
- reads only the first line, stops at the newline without waiting for EOF, and strips a trailing CR;
- refuses empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL;
- opens only `http://`, `https://` and `ftp://` URLs, in any letter case, like `qubes.OpenURL` on Linux;
- refuses spaces, double quotes, backslashes and bytes outside printable ASCII, because `ShellExecuteA()` puts the URL into the handler's command line and these characters could split or end its argument;
- returns `ERROR_GEN_FAILURE` instead of success when `ShellExecuteA()` fails without an error code.

Spaces and non-ASCII bytes in URLs now require percent-encoding.

<details><summary><strong>Testing and verification</strong></summary>

I tested in a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, built from this PR's base. I replaced only `open-url.exe` with a build of this head. A Fedora qube sent raw requests with `printf '<request>' | qrexec-client-vm <windows qube> qubes.OpenURL`. With stock `open-url.exe`, the NUL-terminated requests started Calculator and opened a command prompt.

With this head, every request that isn't an http(s) or ftp URL was refused with exit code 87. That includes the NUL-terminated requests, a URL with a quote and an extra argument, and a URL over 4096 bytes. https URLs still opened Edge, and qubes.VMShell, file copy and the seamless GUI kept working. I didn't test Windows 10 or Server, or a full Qubes Windows Tools installer built from this branch.

Before, stock: two Calculator windows and a cmd.exe window from the Windows qube.
![Before, stock open-url.exe](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/pr20-before-stock-final/screen.png)

After, this head: only Edge with the two https pages. The qube has no network, so Edge shows its offline page.
![After, this head](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/pr20-after-pr20-gui/screen.png)

The proof page has the requests, the logs, the binary hashes and the full screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/README.md

</details>

<details><summary>Before: stock open-url.exe</summary>

```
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

The service logs the NUL-containing lines as empty or oversized.

```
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

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the tests in a Windows 11 qube on Qubes OS 4.3.2; no step was checked by hand.
