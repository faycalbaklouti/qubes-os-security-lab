/*
 * A very small stand-in for <windows.h>, enough to compile a few Qubes Windows
 * Tools sources with gcc on Linux. It declares only what those sources use.
 * Types are not ABI compatible with Windows (WCHAR is wchar_t, 4 bytes), so
 * results say something about the logic of the code, not about Windows.
 */
#ifndef WIN32_SHIM_WINDOWS_H
#define WIN32_SHIM_WINDOWS_H

#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define IN
#define OUT
#define OPTIONAL
#define _In_
#define _In_opt_
#define WINAPI
#define APIENTRY
#define __cdecl
#define __declspec(x) __attribute__((x))
#define UNREFERENCED_PARAMETER(p) ((void)(p))
#define RTL_NUMBER_OF(a) (sizeof(a) / sizeof((a)[0]))
#define TRUE 1
#define FALSE 0

typedef int BOOL;
typedef uint8_t BYTE;
typedef uint16_t WORD;
typedef uint32_t DWORD;
typedef uint32_t UINT;
typedef uint32_t ULONG;
typedef int32_t LONG;
typedef int32_t HRESULT;
typedef wchar_t WCHAR;
typedef char CHAR;
typedef void *HANDLE;
typedef void *HWND;
typedef void *HINSTANCE;
typedef void *PVOID;
typedef WCHAR *LPWSTR;
typedef size_t SIZE_T;

#define INVALID_HANDLE_VALUE ((HANDLE)(intptr_t)-1)
#define PAGE_SIZE 4096
#define MAX_PATH 260

#define FAILED(hr) (((HRESULT)(hr)) < 0)
#define SUCCEEDED(hr) (((HRESULT)(hr)) >= 0)

#define ERROR_SUCCESS 0UL
#define ERROR_INSUFFICIENT_BUFFER 122UL
#define ERROR_INVALID_DATA 13UL
#define ERROR_OUTOFMEMORY 14UL
#define ERROR_BAD_ARGUMENTS 160UL
#define ERROR_UNIDENTIFIED_ERROR 1287UL

#define CF_UNICODETEXT 13

#define MB_OK 0x0UL
#define MB_ICONERROR 0x10UL
#define FORMAT_MESSAGE_ALLOCATE_BUFFER 0x100
#define FORMAT_MESSAGE_FROM_SYSTEM 0x1000
#define FORMAT_MESSAGE_IGNORE_INSERTS 0x200
#define LANG_NEUTRAL 0
#define SUBLANG_DEFAULT 1
#define MAKELANGID(p, s) ((((WORD)(s)) << 10) | (WORD)(p))
#define STD_OUTPUT_HANDLE ((DWORD)-11)

typedef struct _RECT {
    LONG left, top, right, bottom;
} RECT;

typedef struct _CRITICAL_SECTION {
    int unused;
} CRITICAL_SECTION;

/* Functions that a check may observe are defined by the check itself. */
void *LocalFree(void *memory);
DWORD FormatMessage(DWORD flags, const void *source, DWORD message_id, DWORD language_id, WCHAR *buffer,
                    DWORD size, va_list *arguments);
int MessageBox(HWND window, const WCHAR *text, const WCHAR *caption, UINT type);
HANDLE GetStdHandle(DWORD which);
BOOL IsClipboardFormatAvailable(UINT format);
BOOL OpenClipboard(HWND window);
BOOL CloseClipboard(void);
HANDLE GetClipboardData(UINT format);
void *GlobalLock(HANDLE memory);
BOOL GlobalUnlock(HANDLE memory);
DWORD GetLastError(void);
void SetLastError(DWORD error);
BOOL VirtualFree(void *address, SIZE_T size, DWORD type);
#define MEM_RELEASE 0x8000
BOOL CloseHandle(HANDLE handle);
BOOL DeleteCriticalSection(CRITICAL_SECTION *section);
#define NOERROR 0

#endif
