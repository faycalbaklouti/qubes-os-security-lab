# Context for the shape round of QubesOS/qubes-core-agent-windows#20

The artifact is the exact series that would ship: HEAD `ff064ef2a31b084205bca752202b890c8fb1a9e4`, tree `8e31a0db68ea83db4edcb7db0c7487eb33b067a0`, on main `02d51a15`. You may only remove. Reference material below: the maintainer thread, main's version of every changed file, the helpers the change uses, and every changed file after the series.

## PR thread (reviews and comments, verbatim)

- review by omeg (CHANGES_REQUESTED, 2026-12-10T17:53:43Z): Looks good overall.
  - inline by omeg on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:40:44Z): ```suggestion
        DWORD err = win_perror("ShellExecute failed");
```
- review by faycalbaklouti (COMMENTED, 2026-12-10T17:54:49Z): 
  - inline by faycalbaklouti on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:54:49Z): Applied, thanks.

Written with AI assistance.
- review by omeg (APPROVED, 2026-12-10T18:49:24Z): 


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


## src/qubes-rpc-services/open-url/open-url.c on main 02d51a15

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

## src/qubes-rpc-services/open-url/open-url.c after the series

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

