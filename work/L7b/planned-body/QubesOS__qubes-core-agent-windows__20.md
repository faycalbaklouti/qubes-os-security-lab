In a Windows qube, `open-url.exe` passed up to 4096 bytes from the calling qube directly to `ShellExecuteA(NULL, "open", ...)` without a terminating NUL or scheme check. A permitted caller that ends its request with a NUL byte can start local programs (such as `C:\Windows\System32\calc.exe` or `file:///...`) instead of opening a web URL. Without the caller's NUL, the path is followed by uninitialized heap bytes and the call usually fails with "file not found".

This change updates `open-url.exe` to:

- read up to the first newline without waiting for stdin EOF, and fail closed with `ERROR_INVALID_PARAMETER` on empty inputs, embedded NULs, or lines exceeding 4096 bytes (rather than opening a truncated URL);
- accept only `http://`, `https://` and `ftp://` URLs consisting of printable ASCII without spaces, quotes or backslashes (non-ASCII characters are also refused; `main` previously mangled them via ANSI code-page conversion).

### Tested

Tested end to end in a Windows 11 qube on Qubes OS 4.3.2 (bare metal, Xen 4.19.6) with stock Qubes Windows Tools 4.3.0-1, which is built from this PR's base. `open-url.exe` from this branch was built with the EWDK through qubes-builderv2's local build script and copied over the stock file. A Fedora qube sent raw `qubes.OpenURL` requests (`printf '<request>' | qrexec-client-vm <windows-qube> qubes.OpenURL`).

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

Not covered: Windows 10 and Server, and a full QWT installer built from this branch (only `open-url.exe` was replaced). `release4.3` (`v4.2.2`) has identical `open-url.c` and cherry-picks cleanly. Record, binary hashes and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/README.md

TRACES_FROM: proofs/QubesOS__qubes-core-agent-windows__20/traces.md (tracker 65c53602; insert the collapsed blocks here)

Fixes QubesOS/qubes-issues#11363

Written with AI assistance.
