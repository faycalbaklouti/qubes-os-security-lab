A compromised qube that may open URLs in another qube, a Windows qube, can make it start local programs instead of opening a web page. The programs run as the logged-on Windows user, who is an administrator in qubes made by `qvm-create-windows-qube`. The attack needs a policy that allows the call, or a user who confirms the prompt. The default policy asks, and the prompt doesn't show the URL. I tested this on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and `C:\Windows\System32\cmd.exe` followed by a NUL byte started an administrator command prompt.

`open-url.exe` passes the request to `ShellExecuteA()` without checking its scheme. Without a terminating NUL, `ShellExecuteA()` may read past the request.

The service now uses the first line and refuses empty requests or requests longer than 4096 bytes. It accepts only `http://`, `https://` and `ftp://`, ignoring case. These are the schemes `qubes.OpenURL` accepts on Linux. It also refuses spaces, double quotes, backslashes and bytes outside printable ASCII, because `ShellExecuteA()` puts the URL into the URL handler's command line. These characters need percent-encoding. Literal spaces and non-ASCII characters are now refused. When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.

This keeps the refusals and `DWORD err = win_perror(...)` line from the larger version omeg approved on 10 Dec. Reusing the reader from `main` and checking the request inline cuts the diff from 82 lines to 39. Unlike the approved version, this reads to EOF as on `main`, not to the first newline. The only caller, `qvm-open-in-vm`, closes its side right after the line.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11363

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.
