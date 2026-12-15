# Context for the patch round of QubesOS/qubes-core-agent-windows#21

The artifact is the full commit series as it would be pushed (git format-patch against main 02d51a15). Everything below is reference material: the PR thread, the plan choice and the answers to the plan round, the file on main, the helper APIs, and the whole file after the series.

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



## Choice after council round 1 (15 Dec)

A, with the changes in round-1/RESPONSES.md: the list is filled under `Handlers.new` and renamed when complete; each value holds the program and its fixed arguments with `%1` for the file (normalised from `%0`, `%L`, `%V`; `%*` dropped; any other placeholder refuses the handler); programs must be existing absolute local files and not one of the shells, script hosts or loaders; `CreateProcess()` gets the program as `lpApplicationName`. The job wait is its own commit and polls the job once a second after the launcher exits. Where the list is built (first run or QWT setup) and whether an update rebuilds it are asked in the reply (omeg, https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649). Commits `c3eca52`, `de6adce`, `dfa5e47`, tree `a8ea3c53`, +235 -24.

## Answers to the plan round (round-1 RESPONSES.md)


Author: Claude Opus 5.5. Critics with a valid answer: GPT 6.3 Astra, Gemini 4 Neon, and the Claude Fable 5.2 slot, which actually ran on Claude Opus 5.5 (the author's family; its points are answered but it isn't the independent review).

`git diff --shortstat 02d51a15`: first draft 2 files, 239 insertions, 24 deletions (two commits); after this round 2 files, 235 insertions, 24 deletions in three commits (`c3eca52` separator, `de6adce` handlers, `dfa5e47` job; tree `a8ea3c53`). The posted head was 110 insertions, 26 deletions for a different design; the size follows omeg's six points (C3.1 reason).

## Points raised by more than one critic

- Building the list on the first run (A) instead of at QWT setup (B), Gemini B1, GPT B1: rejected with evidence, and asked. omeg wrote "Initialize that list either during QWT setup or on the first run of `vm-file-editor`" (https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649), so both are his options. The brief lists where an installer hook belongs as a point to ask about rather than guess. Qubes' own tool, qvm-create-windows-qube, turns UAC off; the test qube has `EnableLUA 0` and the user can write HKLM (probe log). B runs as SYSTEM at install time, usually before the user installs LibreOffice or Office, so it would miss the handlers that make `.docx` usable (Opus point). With UAC on, A stores nothing and every file opens in the text editor, which is safe; the PR says so, the lane tests it, and the reply asks omeg which he prefers and whether a QWT update should rebuild the list.
- A partial list after an interrupted first run, Gemini B1, GPT B4: accepted, fixed. The list is filled under `Handlers.new` and renamed to `Handlers` with `RegRenameKey()` when complete; lookups never write; an existing `Handlers` key is never rewritten.
- Dangerous handlers judged only by extension, Gemini B2, Opus B1: accepted, fixed. `IsDangerousHandler()` also refuses handler programs by base name: shells, script hosts and loaders (`cmd`, `powershell`, `pwsh`, `wscript`, `cscript`, `mshta`, `rundll32`, `regsvr32`, `msiexec`, `msdt`, `mmc`, `regedit`, `hh`, `msra`, `explorer`, `wsl`, `bash`, `git-bash`, `sh`, `py`, `pyw`, `python`, `pythonw`, `java`, `javaw`, `perl`, `ruby`, `rubyw`, `php`, `node`). The test registers a test-only type mapped to `wscript.exe` before the first run and shows it opens in the text editor.
- The job wait relying on `JOB_OBJECT_MSG_ACTIVE_PROCESS_ZERO`, GPT B5, Gemini B5, Opus NB: accepted, fixed. No completion port: vm-file-editor waits for the launcher, then checks `ActiveProcesses` once a second until it is 0. Assignment or resume failure terminates the suspended child and closes its handles. A background process that never exits keeps the call open; the PR states it, and the test covers a cold and a warm Edge.
- Verification, Gemini B6, GPT B6: accepted. Release and Debug builds; stock, patched and stock again for `.pdf` (Edge, cold and warm), `.docx` (LibreOffice, edited after its launcher exits), `.txt` (edit round trip and an unchanged file), `.bat` and `.exe` (text editor); the stored list after the first run; a type registered after the list exists is ignored; a hand-edited entry is used; a custom `FileEditor`; the wscript test type; `x.bat.` and `x.pdf:y.bat` names; a run with UAC on. Spaces in `%TEMP%` are not tested and the PR says so.

## Gemini 4 Neon, other points

- B3 filename checks in `GetTempFilePath()`: rejected with analysis (C3.3, omeg didn't ask). `x.bat.` and `x.pdf:y.bat` have no list entry and open in the text editor; `foo.exe:bar.pdf` opens the stream in the PDF viewer, which runs nothing; `.` and `..` resolve to existing directories, so `CreateFile(CREATE_NEW)` fails; `/` and `\` are refused on `main`.
- B4 command-line assembly: (1) accepted, the command line starts with the quoted program and `lpApplicationName` is the program; (2) rejected adding quotes around the path: `%1` is replaced as it stands, so the handler keeps its own quoting (Edge's `--single-argument %1` takes the raw rest of the line, LibreOffice's `-o "%1"` already quotes), as `ShellExecute` did on `main`; (3) accepted, `%0`, `%L`, `%l`, `%V`, `%v` become `%1`, `%*` is dropped, anything else refuses the handler; (4) accepted, a program part that isn't an existing absolute local file is refused, which covers unquoted paths with spaces; `AssocQueryString()` returns environment variables expanded (probe: `.csv` gives `C:\WINDOWS\system32\NOTEPAD.EXE %1`).
- B2 remainder: `ASSOCF_INIT_IGNOREUNKNOWN` and the explicit `open` verb were already planned; UNC and missing programs are now refused; DDE-only and packaged-app commands without `%1` are refused by the file rule (probe: `.txt`, `.ps1`, `.inf`). Restricting extension characters: rejected, the lookup is by the received file's extension and any name not in the list opens in the text editor.
- NB helpers: `MAX_PATH_LONG` buffers aren't needed; commands are read with `ASSOCF_NOTRUNCATE` into 2048-character buffers and longer ones are skipped. Reads use `CfgReadMultiString()` with its documented root-key fallback (only administrators can write either key). Writes use `RegCreateKeyEx()`/`RegSetValueEx()`/`RegRenameKey()` in vm-file-editor: qubes-windows-utils has no string writer, and an export with one caller is new machinery (C3.2).
- NB style, EOL, linker: kept (LF `.c`, CRLF `.vcxproj`, `shlwapi.lib` in both configurations, Allman, no `version` change, no tool trailer). Value names are not lowercased: registry value names are case-insensitive.
- NB writer model: Fable 5.1 isn't reachable from this lane; the writer gate chose Opus 5.5 (lane `family.note`), and the model line will say so.
- NB and D0 prose points: for the prose step.

## GPT 6.3 Astra, other points

- B2 allow-list of document types: rejected. omeg proposed the blocklist and named the guard against it going out of date: "I guess blocklist similar to the first version of this PR can work, but we need to guard against it going out of date" followed by "The list stays immutable until a QWT update (or a user) changes it." The program check (above) strengthens it.
- B3 what is stored: accepted. Each value is a `REG_MULTI_SZ` with the program and its fixed arguments, `%1` marking the file; the build step normalises the command, and at run time only `%1` is replaced.
- NB size, commits: the size reason is the maintainer's design. Three commits instead of two: the separator, the approved handlers with `CreateProcess()` and the text editor, and the job wait are separate logical changes (C1.6, C5.2), as the Opus critic suggested.
- NB prose: for the prose step.

## Opus (Fable 5.2 slot), other points

- B2 how the list is written and the root fallback: answered in Neon NB helpers.
- NB exit code: the launcher's exit code is still the one checked, as on `main`.
- NB UAC cost: creating `Handlers.new` fails before any enumeration, so a qube with UAC on pays one failed registry call per file.
- NB `:` and dot checks: dropped, reasons in Neon B3.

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


## qubes-windows-utils include/log.h (macros used)

```c
// This is better than the C standard which defines __func__ as a char[] variable,
// but we need this to compile with GCC...

// Helpers to not need to stick TEXT everywhere...
#define LogVerbose(format, ...)     _LogFormat(LOG_LEVEL_VERBOSE, FALSE, __FUNCTION__, L##format, ##__VA_ARGS__)
#define LogVerboseRaw(format, ...)  _LogFormat(LOG_LEVEL_VERBOSE,  TRUE,         NULL, L##format, ##__VA_ARGS__)

#define LogDebug(format, ...)       _LogFormat(LOG_LEVEL_DEBUG,   FALSE, __FUNCTION__, L##format, ##__VA_ARGS__)
#define LogDebugRaw(format, ...)    _LogFormat(LOG_LEVEL_DEBUG,    TRUE,         NULL, L##format, ##__VA_ARGS__)

#define LogInfo(format, ...)        _LogFormat(LOG_LEVEL_INFO,    FALSE, __FUNCTION__, L##format, ##__VA_ARGS__)
#define LogInfoRaw(format, ...)     _LogFormat(LOG_LEVEL_INFO,     TRUE,         NULL, L##format, ##__VA_ARGS__)

#define LogWarning(format, ...)     _LogFormat(LOG_LEVEL_WARNING, FALSE, __FUNCTION__, L##format, ##__VA_ARGS__)
#define LogWarningRaw(format, ...)  _LogFormat(LOG_LEVEL_WARNING,  TRUE,         NULL, L##format, ##__VA_ARGS__)

#define LogError(format, ...)       _LogFormat(LOG_LEVEL_ERROR,   FALSE, __FUNCTION__, L##format, ##__VA_ARGS__)
#define LogErrorRaw(format, ...)    _LogFormat(LOG_LEVEL_ERROR,    TRUE,         NULL, L##format, ##__VA_ARGS__)

// Returns last error code.
WINDOWSUTILS_API
DWORD _win_perror(IN const char *functionName, IN const WCHAR *prefix);
#define win_perror(prefix) _win_perror(__FUNCTION__, L##prefix)

WINDOWSUTILS_API
DWORD _win_perror2(IN const char *functionName, IN DWORD errorCode, IN const WCHAR *prefix);
#define win_perror2(error, prefix) _win_perror2(__FUNCTION__, error, L##prefix)

// hex_dump only logs if DEBUG is defined.
// You can define LOG_NO_HEX_DUMP to disable it even in DEBUG build (it can generate massive log files).
WINDOWSUTILS_API
```

## qubes-windows-utils src/config.c CfgOpenKey and CfgReadMultiString

```c
static DWORD CfgOpenKey(IN const WCHAR *moduleName OPTIONAL, OUT HKEY *key, IN const WCHAR *valueName, OUT BOOL *rootFallback OPTIONAL)
{
    DWORD status;
    WCHAR keyPath[CFG_PATH_MAX];

    if (moduleName)
    {
        if (rootFallback)
            *rootFallback = FALSE;

        // Try to open module-specific key.
        StringCchPrintf(keyPath, RTL_NUMBER_OF(keyPath), L"%s\\%s", REG_CONFIG_KEY, moduleName);

        SetLastError(status = RegOpenKeyEx(HKEY_LOCAL_MACHINE, keyPath, 0, KEY_READ | KEY_WRITE, key));
        if (status == ERROR_ACCESS_DENIED) // try read-only
        {
            SetLastError(status = RegOpenKeyEx(HKEY_LOCAL_MACHINE, keyPath, 0, KEY_READ, key));
        }

        if (status == ERROR_SUCCESS)
        {
            // Check if the requested value exists.
            SetLastError(status = RegQueryValueEx(*key, valueName, NULL, NULL, NULL, NULL));
            if (status == ERROR_SUCCESS)
                return status;
            RegCloseKey(*key); // value not found, try the root key
        }
    }

    if (rootFallback)
        *rootFallback = TRUE;

    // Open root key.
    SetLastError(status = RegOpenKeyEx(HKEY_LOCAL_MACHINE, REG_CONFIG_KEY, 0, KEY_READ | KEY_WRITE, key));
    if (status == ERROR_ACCESS_DENIED)
    {
        SetLastError(status = RegOpenKeyEx(HKEY_LOCAL_MACHINE, REG_CONFIG_KEY, 0, KEY_READ, key));
    }
    return status;
}

// Read a string value from registry config.
DWORD CfgReadString(IN const WCHAR* moduleName OPTIONAL, IN const WCHAR* valueName, OUT WCHAR* value, IN DWORD valueLength, OUT BOOL* rootFallback OPTIONAL)
{
    HKEY key = NULL;
    DWORD status;
    DWORD type;
    DWORD size;

    status = CfgOpenKey(moduleName, &key, valueName, rootFallback);
    if (status != ERROR_SUCCESS)
        goto cleanup;

    size = sizeof(WCHAR) * (valueLength - 1);
    ZeroMemory(value, sizeof(WCHAR) * valueLength);

    SetLastError(status = RegQueryValueEx(key, valueName, NULL, &type, (BYTE*)value, &size));
    if (status != ERROR_SUCCESS)
        goto cleanup;

    if (type != REG_SZ)
    {
        status = ERROR_DATATYPE_MISMATCH;
        goto cleanup;
    }

cleanup:
    if (key)
        RegCloseKey(key);

    return status;
}

// Read a multi-string value from registry config. It's a sequence of C-strings terminated by an additional '\0'.
DWORD CfgReadMultiString(
    IN const WCHAR* moduleName OPTIONAL,
    IN const WCHAR* valueName,
    OUT WCHAR* value,
    IN DWORD valueLength,
    OUT BOOL* rootFallback OPTIONAL
)
{
    HKEY key = NULL;
    DWORD status;
    DWORD type;
    DWORD size;

    status = CfgOpenKey(moduleName, &key, valueName, rootFallback);
    if (status != ERROR_SUCCESS)
        goto cleanup;

    size = sizeof(WCHAR) * (valueLength - 1);
    ZeroMemory(value, sizeof(WCHAR) * valueLength);

    SetLastError(status = RegQueryValueEx(key, valueName, NULL, &type, (BYTE*)value, &size));
    if (status != ERROR_SUCCESS)
        goto cleanup;

    if (type != REG_MULTI_SZ)
    {
        status = ERROR_DATATYPE_MISMATCH;
        goto cleanup;
```


## src/qubes-rpc-services/vm-file-editor/vm-file-editor.c after the series (whole file)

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
#include <shlwapi.h>
#include <rpc.h>
#include <strsafe.h>

#include <config.h>
#include <log.h>
#include <utf8-conv.h>
#include <qubes-io.h>

#include "dvm2.h"

// Registry config of this service. FileEditor: path of the text editor for files without an
// approved handler. Handlers: one REG_MULTI_SZ value per file extension (".pdf") with the
// program and its fixed arguments, in which %1 stands for the file. vm-file-editor builds the
// list on its first run.
#define REG_CONFIG_MODULE L"vm-file-editor"
#define REG_CONFIG_EDITOR_VALUE L"FileEditor"
#define REG_CONFIG_HANDLERS_KEY L"Handlers"
#define REG_CONFIG_HANDLERS_MODULE REG_CONFIG_MODULE L"\\" REG_CONFIG_HANDLERS_KEY

#define HANDLER_MAX 2048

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

    StringCchPrintf(fullPath, cchFullPath, L"%s\\%s", *tempDirPath, fileName);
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

// Handlers that run, install or apply the file: types that "open" runs or applies, and
// programs that run scripts or load code. AssocIsDangerous() knows the types Windows itself
// warns about; the lists add the others.
static BOOL IsDangerousHandler(IN const WCHAR *extension, IN const WCHAR *program)
{
    static const WCHAR *const types[] = {
        L".exe", L".com", L".scr", L".pif", L".cpl", L".msc", L".bat", L".cmd", L".lnk", L".url",
        L".scf", L".reg", L".chm", L".hta", L".js", L".jse", L".vbs", L".vbe", L".wsf", L".wsh",
        L".wsc", L".sct", L".ps1", L".psm1", L".psd1", L".ps1xml", L".psc1", L".psc2", L".msh",
        L".msi", L".msp", L".mst", L".msu", L".appref-ms", L".application", L".gadget",
        L".settingcontent-ms", L".diagcab", L".msix", L".msixbundle", L".appx", L".appxbundle",
        L".appinstaller", L".library-ms", L".search-ms", L".searchconnector-ms", L".theme",
        L".themepack", L".deskthemepack", L".wsb", L".inf", L".shb", L".jnlp", L".vsto", L".iqy",
        L".slk", L".rdp", L".website", L".xll", L".wll", L".xbap", L".iso", L".img", L".vhd",
        L".vhdx", L".py", L".pyw", L".jar",
    };
    static const WCHAR *const programs[] = {
        L"bash.exe", L"cmd.exe", L"cscript.exe", L"explorer.exe", L"git-bash.exe", L"hh.exe",
        L"java.exe", L"javaw.exe", L"mmc.exe", L"msdt.exe", L"mshta.exe", L"msiexec.exe",
        L"msra.exe", L"node.exe", L"perl.exe", L"php.exe", L"powershell.exe", L"pwsh.exe",
        L"py.exe", L"pyw.exe", L"python.exe", L"pythonw.exe", L"regedit.exe", L"regsvr32.exe",
        L"ruby.exe", L"rubyw.exe", L"rundll32.exe", L"sh.exe", L"wscript.exe", L"wsl.exe",
    };
    const WCHAR *programName = PathFindFileName(program);

    for (size_t i = 0; i < ARRAYSIZE(types); i++)
    {
        if (_wcsicmp(extension, types[i]) == 0)
            return TRUE;
    }

    for (size_t i = 0; i < ARRAYSIZE(programs); i++)
    {
        if (_wcsicmp(programName, programs[i]) == 0)
            return TRUE;
    }

    return AssocIsDangerous(extension);
}

// On the first run, approve the handlers Windows has for each file type, except dangerous ones
// and handlers that need more than the file. Later runs only read the list, so types and
// handlers added to Windows afterwards aren't approved unless the list is removed.
static void ApproveSystemHandlers(void)
{
    HKEY key;
    LSTATUS status;

    if (RegOpenKeyEx(HKEY_LOCAL_MACHINE, REG_CONFIG_KEY L"\\" REG_CONFIG_HANDLERS_MODULE, 0, KEY_QUERY_VALUE, &key) == ERROR_SUCCESS)
    {
        RegCloseKey(key);
        return;
    }

    // Fill the list under another name and rename it when it is complete.
    status = RegCreateKeyEx(HKEY_LOCAL_MACHINE, REG_CONFIG_KEY L"\\" REG_CONFIG_HANDLERS_MODULE L".new", 0, NULL, 0,
        KEY_WRITE, NULL, &key, NULL);
    if (status != ERROR_SUCCESS)
    {
        win_perror2(status, "RegCreateKeyEx(" REG_CONFIG_HANDLERS_MODULE L".new)");
        return;
    }

    WCHAR extension[256];
    WCHAR command[HANDLER_MAX];
    // the program and the arguments, never longer than the command and two NULs
    WCHAR handler[HANDLER_MAX + 2];

    for (DWORD i = 0; ; i++)
    {
        DWORD cch = ARRAYSIZE(extension);
        if (RegEnumKeyEx(HKEY_CLASSES_ROOT, i, extension, &cch, NULL, NULL, NULL, NULL) != ERROR_SUCCESS)
            break;

        cch = ARRAYSIZE(command);
        if (extension[0] != L'.' || FAILED(AssocQueryString(ASSOCF_NOTRUNCATE | ASSOCF_INIT_IGNOREUNKNOWN,
            ASSOCSTR_COMMAND, extension, L"open", command, &cch)))
            continue;

        // The program is what comes before the arguments, without blanks and quotes around it.
        const WCHAR *args = PathGetArgs(command);
        StringCchCopyN(handler, ARRAYSIZE(handler), command, (size_t)(args - command));
        PathRemoveBlanks(handler);
        PathUnquoteSpaces(handler);
        if (PathIsRelative(handler) || PathIsUNC(handler) || GetFileAttributes(handler) == INVALID_FILE_ATTRIBUTES ||
            IsDangerousHandler(extension, handler))
            continue;

        // The fixed arguments, with %1 where the file goes. %0, %L and %V also stand for the file
        // and %* is dropped; any other placeholder needs the shell, so the handler isn't used.
        WCHAR *out = handler + wcslen(handler) + 1;
        BOOL hasFile = FALSE;
        BOOL usable = TRUE;
        for (const WCHAR *c = args; *c && usable; c++)
        {
            if (*c != L'%')
            {
                *out++ = *c;
            }
            else if (c[1] && wcschr(L"01LlVv", c[1]) && !hasFile)
            {
                *out++ = L'%';
                *out++ = L'1';
                hasFile = TRUE;
                c++;
            }
            else if (c[1] == L'*')
            {
                c++;
            }
            else
            {
                usable = FALSE;
            }
        }
        *out++ = L'\0';
        *out++ = L'\0';

        if (!usable || !hasFile)
            continue;

        status = RegSetValueEx(key, extension, 0, REG_MULTI_SZ, (const BYTE *)handler, (DWORD)((out - handler) * sizeof(WCHAR)));
        if (status != ERROR_SUCCESS)
            win_perror2(status, "RegSetValueEx");
    }

    status = RegRenameKey(key, NULL, REG_CONFIG_HANDLERS_KEY);
    if (status != ERROR_SUCCESS)
        win_perror2(status, "RegRenameKey");
    RegCloseKey(key);
}

// "<program>" and its arguments with %1 replaced by the file's path, or with the path appended
// in quotes when the arguments don't contain %1.
static WCHAR *BuildCommandLine(IN const WCHAR *program, IN const WCHAR *arguments, IN const WCHAR *filePath)
{
    size_t cchCommandLine = wcslen(program) + wcslen(arguments) + wcslen(filePath) + 7;
    WCHAR *commandLine = malloc(cchCommandLine * sizeof(WCHAR));
    if (!commandLine)
        return NULL;

    const WCHAR *file = wcsstr(arguments, L"%1");
    if (file)
        StringCchPrintf(commandLine, cchCommandLine, L"\"%s\" %.*s%s%s", program, (int)(file - arguments), arguments, filePath, file + 2);
    else
        StringCchPrintf(commandLine, cchCommandLine, L"\"%s\" %s%s\"%s\"", program, arguments, *arguments ? L" " : L"", filePath);
    return commandLine;
}

// Program and command line that open the file: the approved handler for its type, or else the
// text editor.
static WCHAR *GetEditorCommandLine(IN const WCHAR *filePath, OUT WCHAR *program, IN DWORD cchProgram)
{
    const WCHAR *extension = PathFindExtension(filePath);
    WCHAR handler[HANDLER_MAX];

    if (*extension && CfgReadMultiString(REG_CONFIG_HANDLERS_MODULE, extension, handler, ARRAYSIZE(handler), NULL) == ERROR_SUCCESS &&
        SUCCEEDED(StringCchCopy(program, cchProgram, handler)))
    {
        return BuildCommandLine(program, handler + wcslen(handler) + 1, filePath);
    }

    if (CfgReadString(REG_CONFIG_MODULE, REG_CONFIG_EDITOR_VALUE, program, cchProgram, NULL) != ERROR_SUCCESS || !program[0])
    {
        UINT cch = GetSystemDirectory(program, cchProgram);
        if (!cch || cch >= cchProgram || FAILED(StringCchCat(program, cchProgram, L"\\notepad.exe")))
            return NULL;
    }

    return BuildCommandLine(program, L"", filePath);
}

int wmain(int argc, WCHAR *argv[])
{
    UNREFERENCED_PARAMETER(argc);
    UNREFERENCED_PARAMETER(argv);

    WCHAR *filePath = NULL;
    int	exitCode = 1;
    WCHAR *tempDir = NULL;
    WCHAR *commandLine = NULL;
    HANDLE job = NULL;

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

    ApproveSystemHandlers();

    WCHAR program[HANDLER_MAX];
    commandLine = GetEditorCommandLine(filePath, program, ARRAYSIZE(program));
    if (!commandLine)
    {
        fprintf(stderr, "Failed to get the editor command line\n");
        goto cleanup;
    }

    // The editor may start other processes and exit before they do, so it runs in a job.
    job = CreateJobObject(NULL, NULL);
    if (!job)
    {
        exitCode = win_perror("CreateJobObject");
        fprintf(stderr, "Editor startup failed: 0x%x\n", exitCode);
        goto cleanup;
    }

    STARTUPINFO si = { .cb = sizeof(si) };
    PROCESS_INFORMATION pi;

    LogDebug("Opening '%s': %s", filePath, commandLine);

    if (!CreateProcess(program, commandLine, NULL, NULL, FALSE, CREATE_SUSPENDED, NULL, NULL, &si, &pi))
    {
        exitCode = win_perror("CreateProcess");
        fprintf(stderr, "Editor startup failed: 0x%x\n", exitCode);
        goto cleanup;
    }

    if (!AssignProcessToJobObject(job, pi.hProcess) || ResumeThread(pi.hThread) == (DWORD)-1)
    {
        exitCode = win_perror("AssignProcessToJobObject");
        fprintf(stderr, "Editor startup failed: 0x%x\n", exitCode);
        TerminateProcess(pi.hProcess, exitCode);
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
        goto cleanup;
    }

    CloseHandle(pi.hThread);

    // Wait until child process exits, then until the processes it started have exited.
    WaitForSingleObject(pi.hProcess, INFINITE);
    JOBOBJECT_BASIC_ACCOUNTING_INFORMATION jobInfo;
    while (QueryInformationJobObject(job, JobObjectBasicAccountingInformation, &jobInfo, sizeof(jobInfo), NULL) &&
        jobInfo.ActiveProcesses > 0)
    {
        Sleep(1000);
    }

    DWORD childExitCode;
    if (!GetExitCodeProcess(pi.hProcess, &childExitCode))
    {
        exitCode = win_perror("GetExitCodeProcess");
        fprintf(stderr, "Cannot get editor exit code: 0x%x\n", exitCode);
        goto cleanup;
    }

    // Close child process handle.
    CloseHandle(pi.hProcess);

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
    if (job)
        CloseHandle(job);
    free(commandLine);
    if (filePath)
        DeleteFile(filePath);
    if (tempDir)
        RemoveDirectory(tempDir);
    return exitCode;
}
```
