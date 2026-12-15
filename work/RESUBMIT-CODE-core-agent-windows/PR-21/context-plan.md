# Context for the plan of QubesOS/qubes-core-agent-windows#21

## PR thread (reviews and comments, verbatim)

- comment by omeg (2026-12-10T18:30:08Z):

While the temp path fix is good, an explicit extension blocklist seems like a wrong approach. Such lists are hard to maintain and are prone to breaking (Microsoft can introduce another executable extension in the future etc).
I'd rather avoid using `ShellExecute` altogether and use an explicit editor for opening sent files. It can be just Notepad by default, with a configurable editor path (registry, maybe also qdb?).

- comment by faycalbaklouti (2026-12-10T18:35:27Z):

Makes sense, dropped the extension blocklist and `ShellExecuteEx()` completely. Commit 2 now launches an explicit editor via `CreateProcessW()`, reading `FileEditor` (`REG_SZ`) through `CfgReadString()` under `vm-file-editor` (falling back to the root `Qubes Tools` key) and defaulting to `<SystemDirectory>\notepad.exe`.

I left QubesDB out for now since I wasn't sure which key path you want there; let me know if you want a QubesDB lookup too and what path to use.

Written with AI assistance.

- comment by omeg (2026-12-14T17:14:49Z):

After thinking about this a bit more, let's preserve the behavior of opening documents in applications specified by the system handlers (so formats like PDF and DOCX are usable). I guess blocklist similar to the first version of this PR can work, but we need to guard against it going out of date. My proposal is:
- Store approved handler associations in the Qubes registry config (executable and potential fixed arguments).
- Initialize that list either during QWT setup or on the first run of `vm-file-editor` using the OS-configured handlers. Blocking potentially dangerous handlers happens here.
- The list stays immutable until a QWT update (or a user) changes it.
- Files without an approved handler are opened in a default text editor (we can use the current PR version for that).
- Running handlers should be done via `CreateProcess` to remove any higher-level logic from it.
- We should support a scenario where the immediate OS handler spawns a child or children and exits itself.


## Posted head c37142d9 (two commits, the code being replaced), diff against main 02d51a15

```diff
diff --git a/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c b/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
index 4edbd7d..6e144f1 100644
--- a/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
+++ b/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
@@ -22,17 +22,20 @@
 #include <windows.h>
 #include <stdio.h>
 #include <string.h>
+#include <wchar.h>
 #include <stdlib.h>
-#include <shellapi.h>
 #include <rpc.h>
 #include <strsafe.h>
 
 #include <log.h>
 #include <utf8-conv.h>
 #include <qubes-io.h>
+#include <config.h>
 
 #include "dvm2.h"
 
+#define REG_CONFIG_EDITOR_VALUE L"FileEditor"
+
 HANDLE g_stdIn = INVALID_HANDLE_VALUE;
 HANDLE g_stdOut = INVALID_HANDLE_VALUE;
 
@@ -121,11 +124,28 @@ WCHAR *GetTempFilePath(OUT WCHAR **tempDirPath)
 
     for (int i = 0; i < DVM_FILENAME_SIZE && fileNameUtf8[i] != 0; i++)
     {
-        // replace some characters with _ (eg mimeopen have problems with some of them)
-        if (strchr(" !?\"#$%^&*()[]<>;`~", fileNameUtf8[i]))
+        // replace characters disallowed in Windows filenames (including NTFS ADS ':')
+        // or problematic for command lines
+        if (strchr(" !?\"#$%^&*()[]<>;`~:", fileNameUtf8[i]))
             fileNameUtf8[i] = '_';
     }
 
+    // Reject empty or dot-only names (".", "..", etc.)
+    BOOL hasNonDot = FALSE;
+    for (int i = 0; i < DVM_FILENAME_SIZE && fileNameUtf8[i] != 0; i++)
+    {
+        if (fileNameUtf8[i] != '.')
+        {
+            hasNonDot = TRUE;
+            break;
+        }
+    }
+    if (!hasNonDot)
+    {
+        fprintf(stderr, "Invalid file name\n");
+        return NULL;
+    }
+
     WCHAR* fileName;
     size_t cchFileName;
     // convert to utf16
@@ -142,12 +162,12 @@ WCHAR *GetTempFilePath(OUT WCHAR **tempDirPath)
         return NULL;
     }
 
-    size_t cchFullPath = cchTempDirPath + cchFileName + 1;
+    size_t cchFullPath = cchTempDirPath + 1 + cchFileName + 1;
     WCHAR* fullPath = malloc(sizeof(WCHAR) * cchFullPath);
     if (!fullPath)
         exit(ERROR_OUTOFMEMORY);
 
-    StringCchPrintf(fullPath, cchFullPath, L"%s%s", *tempDirPath, fileName);
+    StringCchPrintf(fullPath, cchFullPath, L"%s\\%s", *tempDirPath, fileName);
     return fullPath;
 }
 
@@ -211,12 +231,51 @@ cleanup:
     return retval;
 }
 
+static BOOL GetEditorPath(OUT WCHAR *editorPath, IN DWORD cchEditorPath)
+{
+    WCHAR moduleName[CFG_MODULE_MAX];
+    const WCHAR *module = NULL;
+    DWORD status;
+
+    if (CfgGetModuleName(moduleName, ARRAYSIZE(moduleName)) == ERROR_SUCCESS)
+        module = moduleName;
+
+    status = CfgReadString(module, REG_CONFIG_EDITOR_VALUE, editorPath, cchEditorPath, NULL);
+    if (status == ERROR_SUCCESS && editorPath[0] != L'\0')
+    {
+        // Allow optional surrounding quotes in the registry value.
+        size_t len = wcslen(editorPath);
+        if (len >= 2 && editorPath[0] == L'"' && editorPath[len - 1] == L'"')
+        {
+            wmemmove(editorPath, editorPath + 1, len - 2);
+            editorPath[len - 2] = L'\0';
+        }
+        if (editorPath[0] != L'\0')
+            return TRUE;
+    }
+
+    WCHAR sysDir[MAX_PATH];
+    UINT sysLen = GetSystemDirectoryW(sysDir, ARRAYSIZE(sysDir));
+    if (sysLen == 0 || sysLen >= ARRAYSIZE(sysDir))
+    {
+        win_perror("GetSystemDirectoryW");
+        return FALSE;
+    }
+
+    if (FAILED(StringCchPrintfW(editorPath, cchEditorPath, L"%s\\notepad.exe", sysDir)))
+        return FALSE;
+
+    return TRUE;
+}
+
 int wmain(int argc, WCHAR *argv[])
 {
     UNREFERENCED_PARAMETER(argc);
     UNREFERENCED_PARAMETER(argv);
 
     WCHAR *filePath = NULL;
+    WCHAR *editorPath = NULL;
+    WCHAR *commandLine = NULL;
     int	exitCode = 1;
     WCHAR *tempDir = NULL;
 
@@ -250,46 +309,63 @@ int wmain(int argc, WCHAR *argv[])
         goto cleanup;
     }
 
-    SHELLEXECUTEINFO sei;
-    sei.cbSize = sizeof(sei);
-    sei.fMask = SEE_MASK_NOCLOSEPROCESS | SEE_MASK_NOASYNC | SEE_MASK_UNICODE;
-    sei.hwnd = NULL;
-    sei.lpVerb = L"open";
-    sei.lpFile = filePath;
-    sei.lpParameters = NULL;
-    sei.lpDirectory = NULL;
-    sei.nShow = SW_SHOW;
-    sei.hProcess = NULL;
+    editorPath = (WCHAR *)malloc(MAX_PATH_LONG_WSIZE);
+    if (!editorPath)
+    {
+        exitCode = ERROR_OUTOFMEMORY;
+        goto cleanup;
+    }
 
-    LogDebug("Opening '%s'", filePath);
+    if (!GetEditorPath(editorPath, MAX_PATH_LONG))
+    {
+        fprintf(stderr, "Failed to determine editor path\n");
+        goto cleanup;
+    }
 
-    if (!ShellExecuteEx(&sei))
+    size_t cchCmdLine = wcslen(editorPath) + wcslen(filePath) + 6;
+    commandLine = (WCHAR *)malloc(cchCmdLine * sizeof(WCHAR));
+    if (!commandLine)
     {
-        exitCode = win_perror("ShellExecuteEx");
-        fprintf(stderr, "Editor startup failed: 0x%x\n", exitCode);
+        exitCode = ERROR_OUTOFMEMORY;
+        goto cleanup;
+    }
+
+    if (FAILED(StringCchPrintfW(commandLine, cchCmdLine, L"\"%s\" \"%s\"", editorPath, filePath)))
+    {
+        exitCode = ERROR_INVALID_PARAMETER;
         goto cleanup;
     }
 
-    if (sei.hProcess == NULL)
+    STARTUPINFOW si;
+    PROCESS_INFORMATION pi;
+    ZeroMemory(&si, sizeof(si));
+    si.cb = sizeof(si);
+    ZeroMemory(&pi, sizeof(pi));
+
+    LogDebug("Opening '%s' with '%s'", filePath, editorPath);
+
+    if (!CreateProcessW(editorPath, commandLine, NULL, NULL, FALSE, 0, NULL, NULL, &si, &pi))
     {
-        fprintf(stderr, "Failed to start editor process\n");
-        exitCode = ERROR_UNIDENTIFIED_ERROR;
+        exitCode = win_perror("CreateProcessW");
+        fprintf(stderr, "Editor startup failed: 0x%x\n", exitCode);
         goto cleanup;
     }
 
+    CloseHandle(pi.hThread);
+
     // Wait until child process exits.
-    WaitForSingleObject(sei.hProcess, INFINITE);
+    WaitForSingleObject(pi.hProcess, INFINITE);
 
     DWORD childExitCode;
-    if (!GetExitCodeProcess(sei.hProcess, &childExitCode))
+    if (!GetExitCodeProcess(pi.hProcess, &childExitCode))
     {
         exitCode = win_perror("GetExitCodeProcess");
+        CloseHandle(pi.hProcess);
         fprintf(stderr, "Cannot get editor exit code: 0x%x\n", exitCode);
         goto cleanup;
     }
 
-    // Close child process handle.
-    CloseHandle(sei.hProcess);
+    CloseHandle(pi.hProcess);
 
     if (childExitCode != ERROR_SUCCESS)
     {
@@ -317,9 +393,17 @@ int wmain(int argc, WCHAR *argv[])
     exitCode = ERROR_SUCCESS;
 
 cleanup:
+    free(commandLine);
+    free(editorPath);
     if (filePath)
+    {
         DeleteFile(filePath);
+        free(filePath);
+    }
     if (tempDir)
+    {
         RemoveDirectory(tempDir);
+        free(tempDir);
+    }
     return exitCode;
 }

```

## The first version of this PR (the blocklist omeg mentions on 14 Dec)

```diff
From d84453a863284ed128141006f58c06148d0f131a Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Thu, 10 Dec 2026 07:31:29 +0000
Subject: [PATCH 1/2] vm-file-editor: put the received file into its temporary
 directory

GetTempFilePath() joined the new temporary directory and the file name
without a path separator. The file was therefore written next to the
directory, into the user's temp directory, with the directory's name
as a prefix, and the directory itself stayed empty.

Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>
---
 src/qubes-rpc-services/vm-file-editor/vm-file-editor.c | 4 ++--
 1 file changed, 2 insertions(+), 2 deletions(-)

diff --git a/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c b/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
index 4edbd7d..4e8e8dc 100644
--- a/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
+++ b/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
@@ -142,12 +142,12 @@ WCHAR *GetTempFilePath(OUT WCHAR **tempDirPath)
         return NULL;
     }
 
-    size_t cchFullPath = cchTempDirPath + cchFileName + 1;
+    size_t cchFullPath = cchTempDirPath + 1 + cchFileName + 1;
     WCHAR* fullPath = malloc(sizeof(WCHAR) * cchFullPath);
     if (!fullPath)
         exit(ERROR_OUTOFMEMORY);
 
-    StringCchPrintf(fullPath, cchFullPath, L"%s%s", *tempDirPath, fileName);
+    StringCchPrintf(fullPath, cchFullPath, L"%s\\%s", *tempDirPath, fileName);
     return fullPath;
 }
 
-- 
2.43.0


From df70119daade91242b4e470dd76f6f5085d78892 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Thu, 10 Dec 2026 07:31:52 +0000
Subject: [PATCH 2/2] vm-file-editor: refuse program and script types in
 OpenInVM

qubes.OpenInVM saves the received file under the name chosen by the
calling qube and opens it with ShellExecuteEx("open"). For programs,
scripts and shell packages (.exe, .bat, .js, .hta, .lnk, .theme, ...)
"open" executes them. On Linux the file is saved without execute
permission and passed to xdg-open.

Refuse an explicit blocklist of executable, script, shortcut and
package extensions, extensions containing non-alphanumeric characters
(such as .{CLSID} shell suffixes), and types AssocIsDangerous() marks
dangerous, before writing the received file. Also replace : in the
name (NTFS stream separator) and strip trailing dots (which Windows
trims), refusing names that become empty.

Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>
---
 .../vm-file-editor/vm-file-editor.c           | 65 ++++++++++++++++++-
 .../vm-file-editor/vm-file-editor.vcxproj     |  4 +-
 2 files changed, 66 insertions(+), 3 deletions(-)

diff --git a/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c b/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
index 4e8e8dc..b008ddb 100644
--- a/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
+++ b/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
@@ -24,6 +24,7 @@
 #include <string.h>
 #include <stdlib.h>
 #include <shellapi.h>
+#include <shlwapi.h>
 #include <rpc.h>
 #include <strsafe.h>
 
@@ -122,10 +123,21 @@ WCHAR *GetTempFilePath(OUT WCHAR **tempDirPath)
     for (int i = 0; i < DVM_FILENAME_SIZE && fileNameUtf8[i] != 0; i++)
     {
         // replace some characters with _ (eg mimeopen have problems with some of them)
-        if (strchr(" !?\"#$%^&*()[]<>;`~", fileNameUtf8[i]))
+        // ':' would select an NTFS stream
+        if (strchr(" !?\"#$%^&*()[]<>;`~:", fileNameUtf8[i]))
             fileNameUtf8[i] = '_';
     }
 
+    // Windows drops trailing dots from file names, don't let them hide the extension
+    for (size_t len = strlen(fileNameUtf8); len > 0 && fileNameUtf8[len - 1] == '.'; len--)
+        fileNameUtf8[len - 1] = '\0';
+
+    if (fileNameUtf8[0] == '\0')
+    {
+        fprintf(stderr, "Empty file name\n");
+        return NULL;
+    }
+
     WCHAR* fileName;
     size_t cchFileName;
     // convert to utf16
@@ -211,6 +223,48 @@ cleanup:
     return retval;
 }
 
+// "open" runs programs and scripts. Refuse an explicit blocklist of executable,
+// script, shortcut and shell-package extensions, non-alphanumeric extension
+// suffixes (such as .{CLSID}), and anything AssocIsDangerous() reports.
+static BOOL IsDangerousFileExtension(IN const WCHAR *filePath)
+{
+    static const WCHAR *const blocked[] = {
+        L".exe", L".com", L".scr", L".pif", L".cpl", L".msc",
+        L".bat", L".cmd", L".lnk", L".url", L".scf", L".reg", L".chm", L".hta",
+        L".js", L".jse", L".vbs", L".vbe", L".wsf", L".wsh", L".wsc", L".sct",
+        L".ps1", L".psm1", L".psd1", L".ps1xml", L".psc1", L".psc2", L".msh",
+        L".msi", L".msp", L".mst", L".msu",
+        L".appref-ms", L".application", L".gadget", L".settingcontent-ms", L".diagcab",
+        L".msix", L".msixbundle", L".appx", L".appxbundle", L".appinstaller",
+        L".library-ms", L".search-ms", L".searchconnector-ms",
+        L".theme", L".themepack", L".deskthemepack", L".wsb", L".inf", L".shb",
+        L".jnlp", L".vsto", L".iqy", L".slk",
+        L".rdp", L".website", L".xll", L".wll", L".xbap",
+        L".iso", L".img", L".vhd", L".vhdx", L".py", L".pyw", L".jar"
+    };
+    const WCHAR *ext = PathFindExtension(filePath);
+
+    if (!ext || *ext == L'\0')
+        return FALSE;
+
+    for (const WCHAR *p = ext + 1; *p; p++)
+    {
+        if (!((*p >= L'a' && *p <= L'z') ||
+              (*p >= L'A' && *p <= L'Z') ||
+              (*p >= L'0' && *p <= L'9') ||
+              *p == L'-' || *p == L'_'))
+            return TRUE;
+    }
+
+    for (size_t i = 0; i < ARRAYSIZE(blocked); i++)
+    {
+        if (_wcsicmp(ext, blocked[i]) == 0)
+            return TRUE;
+    }
+
+    return AssocIsDangerous(ext);
+}
+
 int wmain(int argc, WCHAR *argv[])
 {
     UNREFERENCED_PARAMETER(argc);
@@ -239,6 +293,15 @@ int wmain(int argc, WCHAR *argv[])
     filePath = GetTempFilePath(&tempDir);
     if (!filePath)
         goto cleanup;
+
+    // don't let the calling qube start programs here
+    if (IsDangerousFileExtension(filePath))
+    {
+        fprintf(stderr, "Refusing to open a file of a potentially dangerous type\n");
+        exitCode = ERROR_ACCESS_DENIED;
+        goto cleanup;
+    }
+
     if (!ReceiveFile(filePath))
         goto cleanup;
 
diff --git a/vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj b/vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj
index 9ab12ff..4c97574 100644
--- a/vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj
+++ b/vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj
@@ -77,7 +77,7 @@
     <Link>
       <SubSystem>Console</SubSystem>
       <GenerateDebugInformation>true</GenerateDebugInformation>
-      <AdditionalDependencies>$(CoreLibraryDependencies);%(AdditionalDependencies);windows-utils.lib;rpcrt4.lib</AdditionalDependencies>
+      <AdditionalDependencies>$(CoreLibraryDependencies);%(AdditionalDependencies);windows-utils.lib;rpcrt4.lib;shlwapi.lib</AdditionalDependencies>
     </Link>
   </ItemDefinitionGroup>
   <ItemDefinitionGroup Condition="'$(Configuration)|$(Platform)'=='Release|x64'">
@@ -96,7 +96,7 @@
       <EnableCOMDATFolding>true</EnableCOMDATFolding>
       <OptimizeReferences>true</OptimizeReferences>
       <GenerateDebugInformation>true</GenerateDebugInformation>
-      <AdditionalDependencies>$(CoreLibraryDependencies);%(AdditionalDependencies);windows-utils.lib;rpcrt4.lib</AdditionalDependencies>
+      <AdditionalDependencies>$(CoreLibraryDependencies);%(AdditionalDependencies);windows-utils.lib;rpcrt4.lib;shlwapi.lib</AdditionalDependencies>
     </Link>
   </ItemDefinitionGroup>
   <Import Project="$(VCTargetsPath)\Microsoft.Cpp.targets" />
-- 
2.43.0


```

## vm-file-editor.c on main 02d51a15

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
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <shellapi.h>
#include <rpc.h>
#include <strsafe.h>

#include <log.h>
#include <utf8-conv.h>
#include <qubes-io.h>

#include "dvm2.h"

HANDLE g_stdIn = INVALID_HANDLE_VALUE;
HANDLE g_stdOut = INVALID_HANDLE_VALUE;

BOOL GetTempDirectory(OUT WCHAR **dirPath, OUT size_t *cchDirPath)
{
    BOOL retval = FALSE;
    size_t cchPath = 0, cchSubdirPath = 0;
    WCHAR *subdirPath = NULL;
    UUID uuid;
    WCHAR *subdirName = NULL;

    // subdir will be a uuid
    if (UuidCreate(&uuid) != RPC_S_OK)
        goto cleanup;

    if (RPC_S_OK != UuidToString(&uuid, &subdirName))
    {
        LogError("UuidToString failed");
        goto cleanup;
    }

    cchPath = GetTempPath(0, NULL);
    if (!cchPath)
        goto cleanup;

    cchSubdirPath = cchPath + wcslen(subdirName);
    subdirPath = (WCHAR*) malloc(cchSubdirPath * sizeof(WCHAR));
    if (!subdirPath)
        goto cleanup;

    cchPath = GetTempPath((DWORD)cchPath, subdirPath);
    if (!cchPath)
        goto cleanup;

    if (FAILED(StringCchCat(subdirPath, cchSubdirPath, subdirName)))
        goto cleanup;

    if (!CreateDirectory(subdirPath, NULL) && GetLastError() != ERROR_ALREADY_EXISTS)
    {
        fprintf(stderr, "Failed to create tmp subdir: 0x%x\n", GetLastError());
        goto cleanup;
    }

    // todo? check if directory already exists
    // This is extremely unlikely, GUIDs v4 are totally PRNG-based.
    retval = TRUE;

cleanup:
    if (!retval)
    {
        free(subdirPath);
        subdirPath = NULL;
        RpcStringFree(&subdirName);
    }

    *dirPath = subdirPath;
    *cchDirPath = cchSubdirPath;
    return retval;
}

// returns base file name
WCHAR *GetTempFilePath(OUT WCHAR **tempDirPath)
{
    char fileNameUtf8[DVM_FILENAME_SIZE + 1];
    DWORD read = 0;

    // read file name from stdin
    if (!ReadFile(g_stdIn, fileNameUtf8, DVM_FILENAME_SIZE, &read, NULL) || read != DVM_FILENAME_SIZE)
    {
        fprintf(stderr, "Failed get filename: 0x%x\n", GetLastError());
        return NULL;
    }

    fileNameUtf8[DVM_FILENAME_SIZE] = 0;
    if (strchr(fileNameUtf8, '/'))
    {
        fprintf(stderr, "filename contains /");
        return NULL;
    }

    if (strchr(fileNameUtf8, '\\'))
    {
        fprintf(stderr, "filename contains \\");
        return NULL;
    }

    for (int i = 0; i < DVM_FILENAME_SIZE && fileNameUtf8[i] != 0; i++)
    {
        // replace some characters with _ (eg mimeopen have problems with some of them)
        if (strchr(" !?\"#$%^&*()[]<>;`~", fileNameUtf8[i]))
            fileNameUtf8[i] = '_';
    }

    WCHAR* fileName;
    size_t cchFileName;
    // convert to utf16
    if (ERROR_SUCCESS != ConvertUTF8ToUTF16Static(fileNameUtf8, &fileName, &cchFileName))
    {
        fprintf(stderr, "Invalid file name\n");
        return NULL;
    }

    size_t cchTempDirPath;
    if (!GetTempDirectory(tempDirPath, &cchTempDirPath))
    {
        fprintf(stderr, "Failed to get tmpdir\n");
        return NULL;
    }

    size_t cchFullPath = cchTempDirPath + cchFileName + 1;
    WCHAR* fullPath = malloc(sizeof(WCHAR) * cchFullPath);
    if (!fullPath)
        exit(ERROR_OUTOFMEMORY);

    StringCchPrintf(fullPath, cchFullPath, L"%s%s", *tempDirPath, fileName);
    return fullPath;
}

BOOL ReceiveFile(IN const WCHAR *localFilePath)
{
    BOOL retval = FALSE;
    HANDLE localFile = CreateFile(localFilePath, GENERIC_WRITE, 0, NULL, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, NULL);

    if (localFile == INVALID_HANDLE_VALUE)
    {
        if (GetLastError() == ERROR_FILE_EXISTS)
            fprintf(stderr, "File already exists, cleanup temp directory\n");
        else
            fprintf(stderr, "Failed to create file '%S': 0x%x\n", localFilePath, GetLastError());

        goto cleanup;
    }

    if (!QioCopyUntilEof(localFile, g_stdIn))
    {
        fprintf(stderr, "Failed to read/write file: 0x%x\n", GetLastError());
        goto cleanup;
    }

    retval = TRUE;

cleanup:
    CloseHandle(localFile);
    return retval;
}

BOOL SendFile(IN const WCHAR *localFilePath)
{
    BOOL retval = FALSE;
    HANDLE localFile = CreateFile(localFilePath, GENERIC_READ, 0, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);

    if (localFile == INVALID_HANDLE_VALUE)
    {
        fprintf(stderr, "Failed to open file '%S': 0x%x\n", localFilePath, GetLastError());
        goto cleanup;
    }

    if (g_stdOut == INVALID_HANDLE_VALUE)
    {
        fprintf(stderr, "Failed to open STDOUT: 0x%x\n", GetLastError());
        goto cleanup;
    }

    if (!QioCopyUntilEof(g_stdOut, localFile))
    {
        fprintf(stderr, "Failed read/write file: 0x%x\n", GetLastError());
        goto cleanup;
    }

    retval = TRUE;

cleanup:
    CloseHandle(localFile);
    if (g_stdOut != INVALID_HANDLE_VALUE)
        CloseHandle(g_stdOut);
    return retval;
}

int wmain(int argc, WCHAR *argv[])
{
    UNREFERENCED_PARAMETER(argc);
    UNREFERENCED_PARAMETER(argv);

    WCHAR *filePath = NULL;
    int	exitCode = 1;
    WCHAR *tempDir = NULL;

    g_stdIn = GetStdHandle(STD_INPUT_HANDLE);
    if (g_stdIn == INVALID_HANDLE_VALUE)
    {
        exitCode = win_perror("GetStdHandle(STD_INPUT_HANDLE)");
        fprintf(stderr, "Failed to open STDIN: 0x%x\n", exitCode);
        goto cleanup;
    }

    g_stdOut = GetStdHandle(STD_OUTPUT_HANDLE);
    if (g_stdOut == INVALID_HANDLE_VALUE)
    {
        exitCode = win_perror("GetStdHandle(STD_OUTPUT_HANDLE)");
        fprintf(stderr, "Failed to open STDOUT: 0x%x\n", exitCode);
        goto cleanup;
    }

    filePath = GetTempFilePath(&tempDir);
    if (!filePath)
        goto cleanup;
    if (!ReceiveFile(filePath))
        goto cleanup;

    WIN32_FILE_ATTRIBUTE_DATA attributesPre;
    if (!GetFileAttributesEx(filePath, GetFileExInfoStandard, &attributesPre))
    {
        exitCode = win_perror("GetFileAttributesEx pre");
        fprintf(stderr, "Failed to get file attributes pre: 0x%x\n", exitCode);
        goto cleanup;
    }

    SHELLEXECUTEINFO sei;
    sei.cbSize = sizeof(sei);
    sei.fMask = SEE_MASK_NOCLOSEPROCESS | SEE_MASK_NOASYNC | SEE_MASK_UNICODE;
    sei.hwnd = NULL;
    sei.lpVerb = L"open";
    sei.lpFile = filePath;
    sei.lpParameters = NULL;
    sei.lpDirectory = NULL;
    sei.nShow = SW_SHOW;
    sei.hProcess = NULL;

    LogDebug("Opening '%s'", filePath);

    if (!ShellExecuteEx(&sei))
    {
        exitCode = win_perror("ShellExecuteEx");
        fprintf(stderr, "Editor startup failed: 0x%x\n", exitCode);
        goto cleanup;
    }

    if (sei.hProcess == NULL)
    {
        fprintf(stderr, "Failed to start editor process\n");
        exitCode = ERROR_UNIDENTIFIED_ERROR;
        goto cleanup;
    }

    // Wait until child process exits.
    WaitForSingleObject(sei.hProcess, INFINITE);

    DWORD childExitCode;
    if (!GetExitCodeProcess(sei.hProcess, &childExitCode))
    {
        exitCode = win_perror("GetExitCodeProcess");
        fprintf(stderr, "Cannot get editor exit code: 0x%x\n", exitCode);
        goto cleanup;
    }

    // Close child process handle.
    CloseHandle(sei.hProcess);

    if (childExitCode != ERROR_SUCCESS)
    {
        LogError("Process exit code: 0x%x", childExitCode);
        fprintf(stderr, "Editor failed: 0x%x\n", childExitCode);
        exitCode = childExitCode;
        goto cleanup;
    }

    WIN32_FILE_ATTRIBUTE_DATA attributesPost;
    if (!GetFileAttributesEx(filePath, GetFileExInfoStandard, &attributesPost))
    {
        exitCode = win_perror("GetFileAttributesEx post");
        fprintf(stderr, "Failed to get file attributes post: 0x%x\n", exitCode);
        goto cleanup;
    }

    // send file if it changed
    if (attributesPre.ftLastWriteTime.dwLowDateTime != attributesPost.ftLastWriteTime.dwLowDateTime ||
        attributesPre.ftLastWriteTime.dwHighDateTime != attributesPost.ftLastWriteTime.dwHighDateTime)
    {
        SendFile(filePath);
    }

    exitCode = ERROR_SUCCESS;

cleanup:
    if (filePath)
        DeleteFile(filePath);
    if (tempDir)
        RemoveDirectory(tempDir);
    return exitCode;
}

```

## qubes-windows-utils include/config.h (registry config API)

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

#pragma once
#include <windows.h>

#ifdef __cplusplus
extern "C" {
#endif

#ifdef WINDOWSUTILS_EXPORTS
#    define WINDOWSUTILS_API __declspec(dllexport)
#else
#    define WINDOWSUTILS_API __declspec(dllimport)
#endif

// Main registry configuration key.
#define REG_CONFIG_KEY L"Software\\Invisible Things Lab\\Qubes Tools"

// Maximum characters for a registry key path.
// Tests show that the real limit is higher, but let's stick to what MSDN says.
#define CFG_PATH_MAX 256

// Maximum characters for a module name.
#define CFG_MODULE_MAX (CFG_PATH_MAX - RTL_NUMBER_OF(REG_CONFIG_KEY) - 1)

// Get current executable's module name (base file name without extension).
WINDOWSUTILS_API
DWORD CfgGetModuleName(OUT WCHAR *moduleName, IN DWORD cchModuleName);

// Read a string value from registry config.
WINDOWSUTILS_API
DWORD CfgReadString(IN const WCHAR *moduleName OPTIONAL, IN const WCHAR *valueName, OUT WCHAR *value, IN DWORD valueLength, OUT BOOL *rootFallback OPTIONAL);

// Read a multi-string value from registry config. It's a sequence of C-strings terminated by an additional '\0'.
WINDOWSUTILS_API
DWORD CfgReadMultiString(
    IN const WCHAR* moduleName OPTIONAL,
    IN const WCHAR* valueName,
    OUT WCHAR* value,
    IN DWORD valueLength,
    OUT BOOL* rootFallback OPTIONAL
);

// Read a DWORD value from registry config.
WINDOWSUTILS_API
DWORD CfgReadDword(IN const WCHAR *moduleName OPTIONAL, IN const WCHAR *valueName, OUT DWORD *value, OUT BOOL *rootFallback OPTIONAL);

// Read a 64-bit value from registry config.
WINDOWSUTILS_API
DWORD CfgReadQword(IN const WCHAR *moduleName OPTIONAL, IN const WCHAR *valueName, OUT LARGE_INTEGER *value, OUT BOOL *rootFallback OPTIONAL);

// Write a DWORD value to registry config.
WINDOWSUTILS_API
DWORD CfgWriteDword(IN const WCHAR *moduleName OPTIONAL, IN const WCHAR *valueName, IN DWORD value, OUT BOOL *rootFallback OPTIONAL);

// Creates the registry config key if not present.
// NOTE: this will fail for non-administrators if the key doesn't exist.
WINDOWSUTILS_API
DWORD CfgEnsureKeyExists(IN const WCHAR *moduleName OPTIONAL);

// Returns full path to QWT installation directory.
WINDOWSUTILS_API
const WCHAR* CfgGetToolsDir(void);

#ifdef __cplusplus
}
#endif

```

## Facts from the code (lane notes)

- qrexec-agent starts qubes.OpenInVM services with the logged-on user's token: qubes-windows-utils src/exec.c, GetLoggedOnUserToken() -> WTSQueryUserToken(WTSGetActiveConsoleSessionId()).
- qvm-create-windows-qube sets EnableLUA=false (UAC off) in its answer files, so in those qubes the user's token can write HKLM; with UAC on it can't.
- The QWT installer (qubes-installer-qubes-os-windows-tools, WiX 4) writes registry config with RegistryValue elements in CoreComponents.wxs and runs three deferred custom actions as SYSTEM (Package.wxs: RunInstallHelper, PreparePrivateImg, PrepareAutologon).
- No job objects are used anywhere in the QWT sources today.
