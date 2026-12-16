A compromised qube that the qrexec policy allows to call `qubes.OpenURL` on a Windows qube controls every byte of the request. It can make the Windows qube start local programs instead of opening a web URL. On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0, the request `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and the same request with `cmd.exe` opened a command prompt. Both ran as Administrator in the tested qube. The default policy asks first. The URL travels in the service's input, so the prompt shows the service and the two qubes but not the URL.

`open-url.exe` passes the request to `ShellExecuteA()` without checking the scheme, so it can "open" any path or URI handler. It doesn't NUL-terminate its input buffer, so the attacker supplies the terminating NUL.

The service now:
- reads only the first line, stops at the newline without waiting for EOF, and strips a trailing CR;
- refuses empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL;
- opens only `http://`, `https://` and `ftp://` URLs, in any letter case, like `qubes.OpenURL` on Linux;
- refuses spaces, double quotes, backslashes and bytes outside printable ASCII, because `ShellExecuteA()` puts the URL into the handler's command line and these characters could split or end its argument;
- returns `ERROR_GEN_FAILURE` instead of success when `ShellExecuteA()` fails without an error code.

A refused request exits with `ERROR_INVALID_PARAMETER` (87). Spaces and non-ASCII bytes in URLs now require percent-encoding. On `main`, non-ASCII bytes went through the ANSI code page.

[collapsed: Testing and verification]

[collapsed: Before: stock open-url.exe]

[collapsed: After: this head]

[collapsed: Normal use: this head]

Fixes QubesOS/qubes-issues#11363

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the tests in a Windows 11 qube on Qubes OS 4.3.2; no step was checked by hand.
