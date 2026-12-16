A compromised qube that may open URLs in another qube, a Windows qube, can make it start local programs instead of opening a web page. I tested this on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and `C:\Windows\System32\cmd.exe` followed by a NUL byte started an administrator command prompt. The programs run as the logged-on user, an administrator in qubes made by `qvm-create-windows-qube`. The attack requires policy approval or user confirmation. The default policy asks, and the prompt doesn't show the URL.

The service passes the request to `ShellExecuteA()` without checking its scheme or adding a terminating NUL, so the function can read past the request.

The service now uses the first line of the request and rejects empty lines or lines longer than 4096 bytes. Like qubes.OpenURL on Linux, it accepts only http://, https:// and ftp:// schemes, regardless of case. `ShellExecuteA()` puts the URL into the URL handler's command line, so the service also refuses spaces, double quotes, backslashes and bytes outside printable ASCII. Valid URLs percent-encode these characters. Literal spaces and non-ASCII characters are now refused. When `ShellExecuteA()` fails without an error code, the service returns `ERROR_GEN_FAILURE` instead of success.

omeg approved the larger version on 10 Dec. This version keeps the same refusals and his `win_perror()` line but reuses the reader on `main` and checks the request inline, changing 39 lines instead of 82. Unlike the approved version, this one reads to EOF as on `main`, not to the first newline. The only caller, `qvm-open-in-vm`, closes its side right after the line.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11363

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.
