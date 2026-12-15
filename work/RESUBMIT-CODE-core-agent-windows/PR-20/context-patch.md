# Context for the patch round of QubesOS/qubes-core-agent-windows#20

The artifact is the full commit series as it would be pushed (git format-patch against main 02d51a15). Everything below is reference material: the PR thread, the plan choice and the answers to the plan round, the file on main, the helper APIs, and the whole file after the series.

## PR thread (reviews and comments, verbatim)

- review by omeg (CHANGES_REQUESTED, 2026-12-10T17:53:43Z): Looks good overall.
  - inline by omeg on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:40:44Z): ```suggestion
        DWORD err = win_perror("ShellExecute failed");
```
- review by faycalbaklouti (COMMENTED, 2026-12-10T17:54:49Z): 
  - inline by faycalbaklouti on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:54:49Z): Applied, thanks.

Written with AI assistance.
- review by omeg (APPROVED, 2026-12-10T18:49:24Z): 


## Choice after council round 1 (15 Dec)

Modified C (round-1/RESPONSES.md). Still only `wWinMain()`, still `QioReadUntilEof()`, but every refusal of the reviewed head stays: `QioReadUntilEof()` reads up to 4098 bytes, the first line (one CR before its LF stripped) is refused when empty or longer than 4096 bytes, and the character check covers every byte of the line, so NUL and bare CR are refused too. omeg's `DWORD err = win_perror("ShellExecute failed");` and the non-zero status stay (review https://github.com/QubesOS/qubes-core-agent-windows/pull/20#pullrequestreview-6285063132, approval #pullrequestreview-6286154797). The one difference from the reviewed head is that the request ends at EOF, as on `main`; `qvm-open-in-vm` closes its side right after the line (qubes-core-agent-linux `4f3a093e`, `qubes-rpc/qvm-open-in-vm` lines 110-111). Commit `0e3485d3`, tree `8405a70b`, +32 -6.

## Answers to the plan round (round-1 RESPONSES.md)


Author: Claude Opus 5.5. Critics with a valid answer: Gemini 4 Carbon, Gemini 4 Neon, GPT 6.3 Astra. The Claude Fable 5.2 critic failed and is not counted.

`git diff --shortstat 02d51a15` of the draft before this round: 1 file, 20 insertions, 1 deletion. After: 1 file, 32 insertions, 6 deletions (commit `0e3485d3`, tree `8405a70b`). The growth restores refusals omeg approved on the posted head (`5c563688`: +72 -10), so it answers C6.3, not a new branch.

## Gemini 4 Carbon

- B1 truncation and embedded NUL: accepted, fixed in `wWinMain()`. `QioReadUntilEof()` now reads up to 4098 bytes into a 4099-byte buffer; the first line (one CR before the LF stripped) is refused when empty or longer than 4096 bytes, and the character check runs over every byte of the line, so a NUL or a bare CR anywhere in it is refused. No helper function.
- B2 order of termination, checks and logging: accepted. Termination and the length check come before `LogDebug()`; every `LogError()` call uses a constant string. The `fwprintf(stderr, buffer)` path in qubes-windows-utils `log.c` is someone else's code and not part of this change; it goes to the tracker as its own note if confirmed.
- B3 links: accepted. PLAN.md cites https://github.com/QubesOS/qubes-core-agent-windows/pull/20 (review 6285063132, approval 6286154797) and https://github.com/QubesOS/qubes-core-agent-windows/pull/21.
- B4 commit message, body, reply: accepted for the commit message (rewritten, no `Co-authored-by`, 44-character subject, style check 0 failures 0 warnings). The PR body is written again by the prose step from FACTS.md (brief, step 4). Reply: rejected; the brief says to leave `reply_file` out when nobody asked for the change, and nobody did on #20 after the approval.
- NB LF and types: kept (LF, `unsigned char` cast, `DWORD` sizes).
- NB build command and caller matrix: accepted. `build.cmd` runs builderv2's `local\build.ps1 <dir> <artifacts> <cfg>`; the lane runs that same script in Release. The live matrix uses `qvm-open-in-vm` from a Fedora qube plus raw `qrexec-client-vm` requests (list below).
- NB prose faults: noted for the prose step; PLAN.md is internal.

## Gemini 4 Neon

- B1 truncation, NUL, bare CR: accepted, same fix as Carbon B1.
- B2 must-keep-working list and matrix: accepted. Must keep working: `qvm-open-in-vm <win> https://...` opens the default browser; http and ftp URLs; uppercase scheme; LF, CRLF and no line ending; only the first line used; a 4096-byte URL accepted. Refused: empty, newline only, 4097-byte URL, NUL after an https prefix, bare CR, quote, backslash, space, non-ASCII, `file://`, local paths. Run on stock QWT 4.3.0-1, this branch, and stock again.
- NB `LogDebug()` order: done.
- NB commit hygiene: done (single commit, trailer dropped, LF, `<qubes-io.h>` kept, `<string.h>` added, `Fixes` line last).
- NB links and reply: links added; reply see Carbon B4. omeg's `err` line is kept, so there is nothing to explain.

## GPT 6.3 Astra

- B1 truncated URLs: accepted, fixed (Carbon B1).
- B2 completion without EOF: rejected with evidence. `main` already waits for EOF with `QioReadUntilEof()`. The only caller, `qvm-open-in-vm` (qubes-core-agent-linux `4f3a093e`, `qubes-rpc/qvm-open-in-vm` lines 110-111), runs `printf %s\\n "$1"; exec cat >/dev/null`, which closes its side right after the line, so EOF follows the line. The live run records completion with that caller. PLAN.md now says: the shared reader waits for EOF or a full buffer; the posted reader stopped at the first newline.
- B3 embedded NUL and CR: accepted, fixed. Expected results: embedded NUL refused (exit 87); CR inside the line refused; CRLF accepted; empty line refused.
- B4 omeg's correction: accepted. `DWORD err = win_perror("ShellExecute failed");` and the non-zero status (`err ? err : ERROR_GEN_FAILURE`) stay as approved.
- B5 verification: accepted, matrix above, with completion, exit status and handler result recorded per request.
- NB ownership: kept in `wWinMain()`, constant and log helpers unchanged.
- NB scheme policy wording: accepted; PLAN.md says the handler gets printable ASCII without spaces, quotes and backslashes, citing #20.
- NB cleanup and cast: the `#pragma` cast stays; no `free()` added (the process exits, as on `main`).
- NB review history wording: accepted ("omeg approved `5c563688` after the error-handling change").
- NB problem statement: for the prose step.
- CHOICE B: rejected. Modified C keeps every refusal of the reviewed head and omeg's error handling in 38 changed lines instead of 82, and reuses `QioReadUntilEof()` (repository guide, section 8). The one remaining difference is waiting for EOF, which `main` does and the caller provides (B2).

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

## _win_perror (qubes-windows-utils src/log.c)

```c
// Helper function to report errors. Similar to win_perror, but uses GetLastError() instead of errno.
DWORD _win_perror(IN const char *functionName, IN const WCHAR *prefix)
{
    size_t charCount;
    WCHAR *message = NULL;
    WCHAR buffer[2048];
    HRESULT ret;
    DWORD errorCode;

    errorCode = GetLastError();

    ZeroMemory(buffer, sizeof(buffer));
    charCount = FormatMessage(
        FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS,
        NULL,
        errorCode,
        MAKELANGID(LANG_NEUTRAL, SUBLANG_DEFAULT),
        (WCHAR *) &message,
        0,
        NULL);

    if (!charCount)
    {
        if (FAILED(StringCchPrintf(buffer, RTL_NUMBER_OF(buffer), L" failed with error 0x%x\n", errorCode)))
            goto cleanup;
    }
    else
    {
        ret = StringCchPrintf(
            buffer,
            RTL_NUMBER_OF(buffer),
            L" failed with error 0x%x: %s%s",
            errorCode,
            message,
            ((charCount >= 1) && (0x0a == message[charCount - 1])) ? L"" : L"\n");
        LocalFree(message);

        if (FAILED(ret))
            goto cleanup;
    }

    _LogFormat(LOG_LEVEL_ERROR, FALSE, functionName, L"%s%s", prefix, buffer);
cleanup:
    SetLastError(errorCode); // preserve
    return errorCode;
}

// disabled if LOG_NO_HEX_DUMP is defined
void _hex_dump(IN const WCHAR *desc, IN const void *addr, IN int len)
{
    int i;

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


## src/qubes-rpc-services/open-url/open-url.c after the series (whole file)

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

    // the longest URL, CR LF after it and a terminating NUL
    Url = malloc(BufferSize + 3);
    if (Url == NULL)
        return ERROR_NOT_ENOUGH_MEMORY;

    ReadSize = QioReadUntilEof(GetStdHandle(STD_INPUT_HANDLE), Url, BufferSize + 2);

    // The request is the first line, as for qubes.OpenURL on Linux.
    char *lineEnd = memchr(Url, '\n', ReadSize);
    DWORD urlSize = lineEnd ? (DWORD)(lineEnd - Url) : ReadSize;
    if (urlSize > 0 && Url[urlSize - 1] == '\r')
        urlSize--;

    if (urlSize == 0 || urlSize > BufferSize)
    {
        LogError("empty or oversized URL request");
        return ERROR_INVALID_PARAMETER;
    }
    Url[urlSize] = '\0';

    LogDebug("request: %S", Url);

    // Open only web URLs, as on Linux. ShellExecute puts the URL into the command line of the
    // URL handler, so also refuse quotes, backslashes, spaces, control and non-ASCII characters.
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
