# Context for the plan of QubesOS/qubes-core-agent-windows#20

## PR thread (reviews and comments, verbatim)

- review by omeg (CHANGES_REQUESTED, 2026-12-10T17:53:43Z): Looks good overall.
  - inline by omeg on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:40:44Z): ```suggestion
        DWORD err = win_perror("ShellExecute failed");
```
- review by faycalbaklouti (COMMENTED, 2026-12-10T17:54:49Z): 
  - inline by faycalbaklouti on src/qubes-rpc-services/open-url/open-url.c (2026-12-10T17:54:49Z): Applied, thanks.

Written with AI assistance.
- review by omeg (APPROVED, 2026-12-10T18:49:24Z): 

## Posted head 5c563688 (the patch being replaced)

```diff
From 5c563688657892d5c1a22113f1dbcbfcf3779dec Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Thu, 10 Dec 2026 18:54:33 +0100
Subject: [PATCH] open-url: open only http(s)/ftp URLs, bound line length

The qubes.OpenURL handler read up to 4096 bytes sent by the calling
qube into a 4096-byte buffer and passed them to ShellExecuteA() as
the target to "open", with no terminating NUL and no check on the
scheme. The calling qube could therefore start local programs or
non-web URI handlers in the Windows qube, and ShellExecuteA() could
read past the buffer.

Read up to the first newline (stopping immediately without requiring
stdin EOF, and refusing inputs longer than 4096 bytes or containing
embedded NULs instead of truncating them). Accept only http://,
https:// and ftp:// URLs made of printable ASCII without spaces,
quotes or backslashes, matching qubes.OpenURL on Linux.

Fixes QubesOS/qubes-issues#11363
Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>
---
 src/qubes-rpc-services/open-url/open-url.c | 82 +++++++++++++++++++---
 1 file changed, 72 insertions(+), 10 deletions(-)

diff --git a/src/qubes-rpc-services/open-url/open-url.c b/src/qubes-rpc-services/open-url/open-url.c
index 8f3c0ef..5fc4718 100644
--- a/src/qubes-rpc-services/open-url/open-url.c
+++ b/src/qubes-rpc-services/open-url/open-url.c
@@ -20,9 +20,64 @@
  */
 
 #include <windows.h>
-#include <qubes-io.h>
+#include <stdlib.h>
+#include <string.h>
 #include <log.h>
 
+// Same policy as qubes.OpenURL in qubes-core-agent-linux: only web URLs are opened.
+static BOOL IsAllowedUrl(IN const char *url)
+{
+    const char *allowedPrefixes[] = { "http://", "https://", "ftp://" };
+    BOOL allowed = FALSE;
+
+    for (size_t i = 0; i < ARRAYSIZE(allowedPrefixes); i++)
+    {
+        if (_strnicmp(url, allowedPrefixes[i], strlen(allowedPrefixes[i])) == 0)
+            allowed = TRUE;
+    }
+
+    // ShellExecute puts the URL into the handler's command line. Accept only printable
+    // ASCII without spaces, quotes and backslashes (URLs encode anything else as %XX),
+    // so that the URL cannot split or end the handler's argument.
+    for (const char *c = url; allowed && *c; c++)
+    {
+        if (*c == '"' || *c == '\\' || (unsigned char)*c <= 0x20 || (unsigned char)*c >= 0x7f)
+            allowed = FALSE;
+    }
+
+    return allowed;
+}
+
+// Read the first line up to maxLen bytes. Stop at '\n' without waiting for EOF,
+// and refuse lines longer than maxLen instead of opening a truncated URL.
+static BOOL ReadUrlLine(IN HANDLE input, OUT char *buf, IN DWORD maxLen)
+{
+    DWORD total = 0;
+
+    while (total <= maxLen)
+    {
+        char ch;
+        DWORD got = 0;
+
+        if (!ReadFile(input, &ch, 1, &got, NULL))
+        {
+            if (GetLastError() == ERROR_BROKEN_PIPE)
+                break;
+            return FALSE;
+        }
+        if (got == 0 || ch == '\n')
+            break;
+        if (ch == '\0' || total == maxLen)
+            return FALSE;
+        buf[total++] = ch;
+    }
+
+    if (total > 0 && buf[total - 1] == '\r')
+        total--;
+    buf[total] = '\0';
+    return total > 0;
+}
+
 int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE previousInstance, _In_ WCHAR *commandLine, _In_ int showState)
 {
     UNREFERENCED_PARAMETER(instance);
@@ -32,27 +87,34 @@ int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE previousInstan
 
     char *Url;
     const DWORD BufferSize = 4096;
-    DWORD ReadSize;
 
-    Url = malloc(BufferSize);
+    Url = malloc(BufferSize + 1);
     if (Url == NULL)
         return ERROR_NOT_ENOUGH_MEMORY;
 
-    ReadSize = QioReadUntilEof(GetStdHandle(STD_INPUT_HANDLE), Url, BufferSize);
-    if (ReadSize == 0)
+    if (!ReadUrlLine(GetStdHandle(STD_INPUT_HANDLE), Url, BufferSize))
     {
-        LogError("empty request");
+        LogError("empty or oversized URL request");
+        free(Url);
         return ERROR_INVALID_PARAMETER;
     }
 
     LogDebug("request: %S", Url);
 
-#pragma warning(suppress:4311)
-    if ((int)ShellExecuteA(NULL, "open", Url, NULL, NULL, SW_SHOWNORMAL) <= 32)
+    if (!IsAllowedUrl(Url))
+    {
+        LogError("refusing to open: not an http(s) or ftp URL");
+        free(Url);
+        return ERROR_INVALID_PARAMETER;
+    }
+
+    if ((INT_PTR)ShellExecuteA(NULL, "open", Url, NULL, NULL, SW_SHOWNORMAL) <= 32)
     {
-        win_perror("ShellExecute failed");
-        return GetLastError();
+        DWORD err = win_perror("ShellExecute failed");
+        free(Url);
+        return err ? err : ERROR_GEN_FAILURE;
     }
 
+    free(Url);
     return ERROR_SUCCESS;
 }
-- 
2.43.0


```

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

## Evidence for the quote case

qubes-issues#11363 (Wine 10.0, stub URL handler `"browser.exe" "%1"`): request `https://www.qubes-os.org/" C:\Windows\System32\calc.exe` + NUL gave
`marker: RAN C:\qwt-test\browser.exe as user 'root' arg1='https://www.qubes-os.org/' arg2='C:\Windows\System32\calc.exe'`.
