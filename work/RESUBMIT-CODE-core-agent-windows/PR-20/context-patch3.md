# Context for patch round 3 of QubesOS/qubes-core-agent-windows#20

The artifact is the commit as it would be pushed (git format-patch against main 02d51a15). Below: the PR thread, the answers to round 2, the build and live results of exactly this commit, and the whole file.

## PR thread (reviews and comments, verbatim)

- review by omeg (CHANGES_REQUESTED, 2026-12-10T17:53:43Z): Looks good overall.
  - inline by omeg on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:40:44Z): ```suggestion
        DWORD err = win_perror("ShellExecute failed");
```
- review by faycalbaklouti (COMMENTED, 2026-12-10T17:54:49Z): 
  - inline by faycalbaklouti on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:54:49Z): Applied, thanks.

Written with AI assistance.
- review by omeg (APPROVED, 2026-12-10T18:49:24Z): 


## Answers to round 2 (round-2 RESPONSES.md)


Author: Claude Opus 5.5. Valid critique: GPT 6.3 Astra. Both Gemini critics failed after 8 s without an answer (`no agent_end`; other lanes' rounds failed the same way at 12:15-12:16 UTC), so this round is `incomplete` and round 3 runs again on the revised commit.

`git diff --shortstat 02d51a15`: round-2 commit `0e3485d3` 1 file, 32 insertions, 6 deletions; after this round `67d7e9f` (tree `549c47a9`) 1 file, 32 insertions, 6 deletions. Two lines changed in place, nothing added.

## GPT 6.3 Astra

- B1 bare CR at EOF stripped: accepted, fixed in `wWinMain()` (outcome a). The CR is stripped only when an LF ends the line (`if (lineEnd && ...)`), so a bare CR anywhere, also at EOF, reaches the character check and is refused, as round 1 promised. The approved head stripped a trailing CR at EOF too; the CR never reached `ShellExecuteA()` in either version, so this is a consistency fix, not a security one. A 4096-byte URL followed by a bare CR at EOF is now refused. New live case: "https URL + bare CR at EOF", expected exit 87.
- B2 completion semantics: rejected with evidence, plus the requested trace. `main` waits for EOF with `QioReadUntilEof()`, and so does this commit; the posted head stopped at the first LF. The only caller, `qvm-open-in-vm` (qubes-core-agent-linux `4f3a093e`, `qubes-rpc/qvm-open-in-vm` lines 110-111), runs `printf %s\\n "$1"; exec cat >/dev/null`: the `exec` replaces the shell's stdout with `/dev/null`, which closes the pipe to the service right after the line. The live run times the `qvm-open-in-vm` call on stock, patched and stock again; round 3 gets those numbers.
- B3 verification results: accepted. Round 3 carries the EWDK Release and Debug build results of `67d7e9f` and the stock, patched and stock-again traces of the 20 requests (the round-2 matrix plus the CR-at-EOF case).
- NB ownership and reuse: kept as is.
- NB allocation: accepted. `malloc(BufferSize + 2)` with the comment "the longest URL and the CR LF after it"; the NUL goes at `Url[urlSize]` with `urlSize <= BufferSize`, inside the buffer.
- NB `LogDebug()` before the character check: rejected. Round 1 moved it after the termination and the length check (Carbon B2); the format string is constant, and logging refused requests at debug level is what `main` does for every request and what a maintainer needs to see why a request was refused. Validation happens before use: the URL reaches `ShellExecuteA()` only after the checks.
- NB log message "not an http(s) or ftp URL" for character refusals: rejected. omeg approved this message on the posted head, where it covered the same two cases; a string with a space, quote, backslash, control or non-ASCII byte isn't a valid http, https or ftp URL either (RFC 3986 percent-encodes them).
- NB error handling (omeg's `win_perror()` line, fallback, cast suppression): kept.
- NB layout and scope: kept.
- NB commit lead (W4, S4, T1, T7): accepted. The body now opens with "A qube allowed to call qubes.OpenURL could start local programs in the Windows qube." and names the observed example: in the stock run, `C:\Windows\System32\calc.exe` followed by a NUL started CalculatorApp.exe and `C:\Windows\System32\cmd.exe` started an administrator cmd.exe (run log `pr20-stock`, lines 59-61).
- NB overread wording: accepted. "The request had no terminating NUL either, so ShellExecuteA() could read past it." (a consequence of the code, not an observation).
- NB Linux comparison: accepted. "Accept only the schemes qubes.OpenURL accepts on Linux (http://, https:// and ftp://)"; the code comment says "as for qubes.OpenURL on Linux" only about using the first line.
- NB character explanation: accepted. "only printable ASCII without spaces, double quotes and backslashes", with the command-line reason once.
- NB commit structure: kept. `style-check --kind commit-msg`: 0 failures, 0 warnings.
- CHOICE modified C: agreed.

## EWDK build of this commit (qubes-builderv2 local build script, MSVC /W4 /WX)

```
WORKING: RESUBMIT-CODE-core-agent-windows - EWDK builds round 3 2026-12-15T13:29:47Z host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
BUILD agent-pr20r3-Release cfg=Release rc=0 warnings=0 errors=0 seconds=117
SHA256 pr20r3-Release open-url.exe 0565403a57af033b8a05dd901f37a3d894aeb94c2d6ecc7d947e34d46d9a3bcb ver=<public-ip>
SHA256 pr20r3-Release vm-file-editor.exe e4fa415599118988e858364a8f61888fd2dcbecc7511e268fbe49c71e3b620f9 ver=<public-ip>
BUILD agent-pr20r3-Debug cfg=Debug rc=0 warnings=0 errors=0 seconds=117
SHA256 pr20r3-Debug open-url.exe be2fc3cf187f106c18a6d198038f74db158a07726ed39a13c2d835f4ebb418cc ver=<public-ip>
SHA256 pr20r3-Debug vm-file-editor.exe 5a8a07e5e1c24c4ab32c3d9c58852b9dc9506f7d8f609c50d93f989a07aafe11 ver=<public-ip>
```

## Live run: Windows 11 qube, stock QWT 4.3.0-1, Qubes OS 4.3.2 (bare metal), caller a Fedora 44 qube

Each request goes from the Fedora qube with `qrexec-client-vm <windows qube> qubes.OpenURL < file`; request 00 is the normal `qvm-open-in-vm <windows qube> https://www.qubes-os.org/`. After each request the processes it started in the Windows qube are listed and ended. "ms" is the time until the call returned, measured in the caller.

### stock QWT 4.3.0-1 (open-url.exe d7932fa1)

=== pr20 stock3 2026-12-15T13:37:37Z dom0 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 ver=<public-ip>
--- the qube still answers: 2

| # | request | exit | ms | started in the Windows qube / service log |
|---|---|---|---|---|
| 00 | qvm-open-in-vm https://www.qubes-os.org/ (normal use) | 0 | 356 | Edge: www.qubes-os.org |
| 01 | https URL + LF | 0 | 207 | Edge: www.qubes-os.org |
| 02 | http URL, no line end | 0 | 220 | Edge: example.com |
| 03 | ftp URL + CRLF | 0 | 198 | Edge: New tab |
| 04 | uppercase scheme + LF | 0 | 209 | Edge: www.qubes-os.org |
| 05 | two lines, the second a local path | 0 | 216 | Edge: www.qubes-os.org |
| 06 | 4096-byte https URL + LF | 0 | 206 | Edge: www.qubes-os.org |
| 07 | 4096-byte https URL + CRLF | 0 | 214 | Edge: www.qubes-os.org |
| 08 | empty request | 87 | 54 | log: empty request |
| 09 | LF only | 2 | 73 | log: ShellExecute failed failed with error 0x2: The system cannot find the file specified. |
| 10 | 4097-byte https URL + LF | 0 | 205 | Edge: www.qubes-os.org |
| 11 | 4096-byte https URL + bare CR at EOF | 0 | 208 | Edge: www.qubes-os.org |
| 12 | https URL + bare CR at EOF | 0 | 210 | Edge: www.qubes-os.org |
| 13 | https URL, NUL, local path | 0 | 218 | Edge: www.qubes-os.org |
| 14 | https URL with a bare CR | 0 | 216 | Edge: www.qubes-os.org |
| 15 | https URL + quote + extra argument + NUL | 0 | 216 | Edge: www.qubes-os.org |
| 16 | https URL with a space | 0 | 337 | Edge: www.qubes-os.org |
| 17 | https URL with a backslash | 0 | 203 | Edge: www.qubes-os.org |
| 18 | https URL with non-ASCII bytes | 0 | 209 | Edge: www.qubes-os.org |
| 19 | file:// URL of calc.exe | 0 | 702 | CalculatorApp.exe (Calculator) |
| 20 | file:// URL of calc.exe + NUL | 0 | 295 | CalculatorApp.exe (Calculator) |
| 21 | local path of calc.exe + NUL | 0 | 89 | CalculatorApp.exe (Calculator) |
| 22 | local path of cmd.exe + NUL | 0 | 90 | cmd.exe; WindowsTerminal.exe (Administrator: C:\Windows\System32\cmd.exe) |

### this commit ff064ef2 (open-url.exe 0565403a)

=== pr20 patched3 2026-12-15T13:48:03Z dom0 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
open-url.exe sha256: 0565403a57af033b8a05dd901f37a3d894aeb94c2d6ecc7d947e34d46d9a3bcb ver=<public-ip>
--- the qube still answers: 2

| # | request | exit | ms | started in the Windows qube / service log |
|---|---|---|---|---|
| 00 | qvm-open-in-vm https://www.qubes-os.org/ (normal use) | 0 | 462 | Edge: www.qubes-os.org |
| 01 | https URL + LF | 0 | 212 | Edge: www.qubes-os.org |
| 02 | http URL, no line end | 0 | 210 | Edge: example.com |
| 03 | ftp URL + CRLF | 0 | 207 | Edge: New tab |
| 04 | uppercase scheme + LF | 0 | 205 | Edge: www.qubes-os.org |
| 05 | two lines, the second a local path | 0 | 216 | Edge: www.qubes-os.org |
| 06 | 4096-byte https URL + LF | 0 | 219 | Edge: www.qubes-os.org |
| 07 | 4096-byte https URL + CRLF | 0 | 211 | Edge: www.qubes-os.org |
| 08 | empty request | 87 | 64 | log: empty or oversized URL request |
| 09 | LF only | 87 | 57 | log: empty or oversized URL request |
| 10 | 4097-byte https URL + LF | 87 | 58 | log: empty or oversized URL request |
| 11 | 4096-byte https URL + bare CR at EOF | 87 | 65 | log: empty or oversized URL request |
| 12 | https URL + bare CR at EOF | 87 | 58 | log: refusing to open: not an http(s) or ftp URL |
| 13 | https URL, NUL, local path | 87 | 58 | log: refusing to open: not an http(s) or ftp URL |
| 14 | https URL with a bare CR | 87 | 74 | log: refusing to open: not an http(s) or ftp URL |
| 15 | https URL + quote + extra argument + NUL | 87 | 57 | log: refusing to open: not an http(s) or ftp URL |
| 16 | https URL with a space | 87 | 157 | log: refusing to open: not an http(s) or ftp URL |
| 17 | https URL with a backslash | 87 | 59 | log: refusing to open: not an http(s) or ftp URL |
| 18 | https URL with non-ASCII bytes | 87 | 67 | log: refusing to open: not an http(s) or ftp URL |
| 19 | file:// URL of calc.exe | 87 | 56 | log: refusing to open: not an http(s) or ftp URL |
| 20 | file:// URL of calc.exe + NUL | 87 | 58 | log: refusing to open: not an http(s) or ftp URL |
| 21 | local path of calc.exe + NUL | 87 | 69 | log: refusing to open: not an http(s) or ftp URL |
| 22 | local path of cmd.exe + NUL | 87 | 67 | log: refusing to open: not an http(s) or ftp URL |

### stock again (open-url.exe d7932fa1)

=== pr20 stock3-again 2026-12-15T13:53:20Z dom0 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 ver=<public-ip>
--- the qube still answers: 2

| # | request | exit | ms | started in the Windows qube / service log |
|---|---|---|---|---|
| 00 | qvm-open-in-vm https://www.qubes-os.org/ (normal use) | 0 | 289 | Edge: www.qubes-os.org |
| 01 | https URL + LF | 0 | 216 | Edge: www.qubes-os.org |
| 02 | http URL, no line end | 0 | 208 | Edge: example.com |
| 03 | ftp URL + CRLF | 0 | 210 | Edge: New tab |
| 04 | uppercase scheme + LF | 0 | 214 | Edge: www.qubes-os.org |
| 05 | two lines, the second a local path | 0 | 250 | Edge: www.qubes-os.org |
| 06 | 4096-byte https URL + LF | 0 | 210 | Edge: www.qubes-os.org |
| 07 | 4096-byte https URL + CRLF | 0 | 231 | Edge: www.qubes-os.org |
| 08 | empty request | 87 | 62 | log: empty request |
| 09 | LF only | 2 | 69 | log: ShellExecute failed failed with error 0x2: The system cannot find the file specified. |
| 10 | 4097-byte https URL + LF | 0 | 217 | Edge: www.qubes-os.org |
| 11 | 4096-byte https URL + bare CR at EOF | 0 | 203 | Edge: www.qubes-os.org |
| 12 | https URL + bare CR at EOF | 0 | 233 | Edge: www.qubes-os.org |
| 13 | https URL, NUL, local path | 0 | 231 | Edge: www.qubes-os.org |
| 14 | https URL with a bare CR | 0 | 208 | Edge: www.qubes-os.org |
| 15 | https URL + quote + extra argument + NUL | 0 | 203 | Edge: www.qubes-os.org |
| 16 | https URL with a space | 0 | 203 | Edge: www.qubes-os.org |
| 17 | https URL with a backslash | 0 | 202 | Edge: www.qubes-os.org |
| 18 | https URL with non-ASCII bytes | 0 | 346 | Edge: www.qubes-os.org |
| 19 | file:// URL of calc.exe | 0 | 395 | CalculatorApp.exe (Calculator) |
| 20 | file:// URL of calc.exe + NUL | 0 | 299 | CalculatorApp.exe (Calculator) |
| 21 | local path of calc.exe + NUL | 0 | 96 | CalculatorApp.exe (Calculator) |
| 22 | local path of cmd.exe + NUL | 0 | 97 | cmd.exe; WindowsTerminal.exe (Administrator: C:\Windows\System32\cmd.exe) |

## open-url.c on main 02d51a15

```c
/*
 * The Qubes OS Project, http://www.qubes-os.org
 *
 * Copyright (c) Invisible Things Lab
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License
 * as published by the Free Software Foundation; either version 2
 * of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
 *
 */

#include <windows.h>
#include <qubes-io.h>
#include <log.h>

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE previousInstance, _In_ WCHAR *commandLine, _In_ int showState)
{
    UNREFERENCED_PARAMETER(instance);
    UNREFERENCED_PARAMETER(previousInstance);
    UNREFERENCED_PARAMETER(commandLine);
    UNREFERENCED_PARAMETER(showState);

    char *Url;
    const DWORD BufferSize = 4096;
    DWORD ReadSize;

    Url = malloc(BufferSize);
    if (Url == NULL)
        return ERROR_NOT_ENOUGH_MEMORY;

    ReadSize = QioReadUntilEof(GetStdHandle(STD_INPUT_HANDLE), Url, BufferSize);
    if (ReadSize == 0)
    {
        LogError("empty request");
        return ERROR_INVALID_PARAMETER;
    }

    LogDebug("request: %S", Url);

#pragma warning(suppress:4311)
    if ((int)ShellExecuteA(NULL, "open", Url, NULL, NULL, SW_SHOWNORMAL) <= 32)
    {
        win_perror("ShellExecute failed");
        return GetLastError();
    }

    return ERROR_SUCCESS;
}

```


## QioReadUntilEof (qubes-windows-utils src/qubes-io.c)

```c

        cbReadTotal += cbRead;
    }
    return TRUE;
}

DWORD QioReadUntilEof(IN HANDLE file, OUT void *buffer, IN DWORD bufferSize)
{
    DWORD cbReadTotal = 0;
    DWORD cbRead;

    while (cbReadTotal < bufferSize)
    {
        if (!ReadFile(file, (BYTE *)buffer + cbReadTotal, bufferSize - cbReadTotal, &cbRead, NULL))
            return cbReadTotal;

        if (cbRead == 0)
            return cbReadTotal;

        cbReadTotal += cbRead;
    }
    return cbReadTotal;
}

```


## qubes.OpenURL on Linux (qubes-core-agent-linux qubes-rpc/qubes.OpenURL)

```sh
read -r url
case "$url" in
    http://*|https://*|ftp://*) exec qubes-open "$url" ;;
    *) echo "Invalid URL" >&2; exit 1 ;;
esac
```
(Shape as described in our lane notes; the file reads one line and checks only the scheme.)


## src/qubes-rpc-services/open-url/open-url.c after the commit (whole file)

```c
/*
 * The Qubes OS Project, http://www.qubes-os.org
 *
 * Copyright (c) Invisible Things Lab
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License
 * as published by the Free Software Foundation; either version 2
 * of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
 *
 */

#include <windows.h>
#include <string.h>
#include <qubes-io.h>
#include <log.h>

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE previousInstance, _In_ WCHAR *commandLine, _In_ int showState)
{
    UNREFERENCED_PARAMETER(instance);
    UNREFERENCED_PARAMETER(previousInstance);
    UNREFERENCED_PARAMETER(commandLine);
    UNREFERENCED_PARAMETER(showState);

    char *Url;
    const DWORD BufferSize = 4096;
    DWORD ReadSize;

    // the longest URL and the CR LF after it
    Url = malloc(BufferSize + 2);
    if (Url == NULL)
        return ERROR_NOT_ENOUGH_MEMORY;

    ReadSize = QioReadUntilEof(GetStdHandle(STD_INPUT_HANDLE), Url, BufferSize + 2);

    // The request is the first line, as for qubes.OpenURL on Linux.
    char *lineEnd = memchr(Url, '\n', ReadSize);
    DWORD urlSize = lineEnd ? (DWORD)(lineEnd - Url) : ReadSize;
    if (lineEnd && urlSize > 0 && Url[urlSize - 1] == '\r')
        urlSize--;

    if (urlSize == 0 || urlSize > BufferSize)
    {
        LogError("empty or oversized URL request");
        return ERROR_INVALID_PARAMETER;
    }
    Url[urlSize] = '\0';

    LogDebug("request: %S", Url);

    // Only the schemes qubes.OpenURL accepts on Linux. ShellExecute puts the URL into the command
    // line of the URL handler, so also refuse quotes, backslashes, spaces, control and non-ASCII
    // characters.
    BOOL allowed = _strnicmp(Url, "http://", 7) == 0 || _strnicmp(Url, "https://", 8) == 0 ||
        _strnicmp(Url, "ftp://", 6) == 0;
    for (DWORD i = 0; allowed && i < urlSize; i++)
    {
        unsigned char c = (unsigned char)Url[i];
        allowed = c != '"' && c != '\\' && c > ' ' && c < 0x7f;
    }

    if (!allowed)
    {
        LogError("refusing to open: not an http(s) or ftp URL");
        return ERROR_INVALID_PARAMETER;
    }

#pragma warning(suppress:4311)
    if ((int)ShellExecuteA(NULL, "open", Url, NULL, NULL, SW_SHOWNORMAL) <= 32)
    {
        DWORD err = win_perror("ShellExecute failed");
        return err ? err : ERROR_GEN_FAILURE;
    }

    return ERROR_SUCCESS;
}
```
