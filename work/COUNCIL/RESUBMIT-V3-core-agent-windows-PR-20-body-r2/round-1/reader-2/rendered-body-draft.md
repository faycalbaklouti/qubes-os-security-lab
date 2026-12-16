A compromised qube allowed by qrexec policy to call `qubes.OpenURL` on a Windows qube controls every request byte. It can make the Windows qube start local programs instead of opening a web URL. NUL-terminated requests naming `calc.exe` and `cmd.exe` started Calculator and a command prompt whose title starts with `Administrator:`. The default policy prompts for confirmation, showing the service and both qubes but not the URL.

`open-url.exe` passes the request to `ShellExecuteA()` without checking the scheme, so it will "open" any path or URI handler. It doesn't terminate the buffer, so the caller supplies the final NUL byte.

The service now reads only the first line, stopping at the newline without waiting for the caller to close its side. It strips a trailing CR. It rejects empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL. It accepts only `http://`, `https://` and `ftp://`, regardless of case. These match the schemes allowed on Linux. It also refuses spaces, double quotes, backslashes and bytes outside printable ASCII. `ShellExecuteA()` puts the URL into the handler's command line, and these characters could split or end its argument. When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.

URLs with spaces or non-ASCII bytes now require percent-encoding. On `main`, non-ASCII went through the ANSI code page.

[collapsed: Testing and verification]

[collapsed: Before: stock open-url.exe]

[collapsed: After: this head]

[collapsed: Normal use: this head]

Fixes QubesOS/qubes-issues#11363

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the tests in a Windows 11 qube on Qubes OS 4.3.2, with no step checked by hand.
