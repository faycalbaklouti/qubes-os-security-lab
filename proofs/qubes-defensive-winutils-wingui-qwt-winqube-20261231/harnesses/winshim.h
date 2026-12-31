/*
 * Minimal Windows and CRT shim for the verification harnesses.
 *
 * The harnesses compile functions that verify.sh cuts out of the real
 * sources (extract_c.py), so the code under test is the shipped code. This
 * header gives that code the Windows types, macros and error codes it uses.
 * Each harness adds the few API calls it needs and models only what it
 * checks. The models follow the documented behaviour of the Windows APIs. No
 * harness shows that a driver or an agent builds or runs on Windows.
 *
 * WCHAR is wchar_t, which is 4 bytes here and 2 bytes on Windows. DWORD,
 * ULONG and LONG are 32 bits wide, as on Windows.
 *
 * A harness may define SecureZeroMemory, HARNESS_CUSTOM_CS or
 * HARNESS_CUSTOM_LASTERROR before including this file to replace the default.
 */
#pragma once

#define _GNU_SOURCE
#include <assert.h>
#include <errno.h>
#include <limits.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#include <wctype.h>

/* The sources use MSVC pragmas, which gcc does not know, and a 16 bit wchar_t. */
#pragma GCC diagnostic ignored "-Wunknown-pragmas"
#undef WCHAR_MAX
#define WCHAR_MAX 0xFFFF

typedef int BOOL;
typedef unsigned char BOOLEAN;
typedef unsigned char BYTE;
typedef unsigned short WORD;
typedef unsigned short USHORT;
typedef short SHORT;
typedef unsigned int DWORD;
typedef unsigned int UINT;
typedef unsigned int ULONG;
typedef unsigned int UINT32;
typedef int LONG;
typedef int INT;
typedef int HRESULT;
typedef long long LONGLONG;
typedef long long INT64;
typedef unsigned long long ULONGLONG;
typedef unsigned long long UINT64;
typedef size_t SIZE_T;
typedef uintptr_t ULONG_PTR;
typedef wchar_t WCHAR;
typedef WCHAR *PWCHAR, *PWSTR, *LPWSTR;
typedef const WCHAR *PCWSTR, *LPCWSTR;
typedef char CHAR;
typedef char *PCHAR, *PSTR;
typedef const char *PCSTR;
typedef void VOID;
typedef void *PVOID, *LPVOID, *HANDLE, *HWND;
typedef const void *LPCVOID;
typedef DWORD *PDWORD, *LPDWORD;
typedef ULONG *PULONG;

#define VARIANT_SHIM __attribute__((unused))
#define IN
#define OUT
#define OPTIONAL
#define _In_
#define _In_opt_
#define _Outptr_
#define _Outptr_result_maybenull_
#define _Success_(condition)
#define _In_z_
#define _Out_
#define _Inout_
#define _Out_writes_z_(n)
#define WINAPI
#define CALLBACK
#define APIENTRY
#define DECLSPEC_NORETURN __attribute__((noreturn))
#define FORCEINLINE static inline
#define TRUE 1
#define FALSE 0
#define INVALID_HANDLE_VALUE ((HANDLE)(intptr_t)-1)
#define MAX_PATH 260
#define MAX_PATH_LONG 32768
#define MAX_PATH_LONG_WSIZE (MAX_PATH_LONG * sizeof(WCHAR))
#define ARRAYSIZE(a) (sizeof(a) / sizeof((a)[0]))
#define RTL_NUMBER_OF(a) ARRAYSIZE(a)
#define ZeroMemory(p, n) memset((p), 0, (n))
#define CONTAINING_RECORD(address, type, field) ((type *)((char *)(address) - offsetof(type, field)))
#define FAILED(hr) ((HRESULT)(hr) < 0)
#define SUCCEEDED(hr) ((HRESULT)(hr) >= 0)
#define UNREFERENCED_PARAMETER(p) ((void)(p))
#define FIELD_OFFSET(type, field) offsetof(type, field)
#define _wcsicmp wcscasecmp
#define _wcsnicmp wcsncasecmp
#define _wcsdup wcsdup
#define _snprintf snprintf

#define ERROR_SUCCESS 0
#define ERROR_FILE_NOT_FOUND 2
#define ERROR_ACCESS_DENIED 5
#define ERROR_INVALID_HANDLE 6
#define ERROR_NOT_ENOUGH_MEMORY 8
#define ERROR_INVALID_DATA 13
#define ERROR_OUTOFMEMORY 14
#define ERROR_NOT_READY 21
#define ERROR_READ_FAULT 30
#define ERROR_HANDLE_EOF 38
#define ERROR_FILE_EXISTS 80
#define ERROR_INVALID_PARAMETER 87
#define ERROR_BROKEN_PIPE 109
#define ERROR_INSUFFICIENT_BUFFER 122
#define ERROR_ALREADY_EXISTS 183
#define ERROR_NO_DATA 232
#define ERROR_PIPE_CONNECTED 535
#define ERROR_IO_PENDING 997
#define ERROR_NOT_FOUND 1168
#define ERROR_UNIDENTIFIED_ERROR 1287
#define ERROR_NO_SUCH_USER 1317
#define ERROR_INTERNAL_ERROR 1359
#define ERROR_NOT_CONNECTED 2250
#define ERROR_INVALID_OPERATION 4317
#define NO_ERROR 0
#define ERROR_BUFFER_OVERFLOW 111

#ifndef HARNESS_CUSTOM_LASTERROR
static DWORD g_last_error;
static inline DWORD GetLastError(void) { return g_last_error; }
static inline void SetLastError(DWORD error) { g_last_error = error; }
#endif

#ifndef SecureZeroMemory
#define SecureZeroMemory(p, n) memset((p), 0, (n))
#endif

#ifndef HARNESS_CUSTOM_CS
typedef struct { int depth; } CRITICAL_SECTION;
static inline void InitializeCriticalSection(CRITICAL_SECTION *cs) { cs->depth = 0; }
static inline void DeleteCriticalSection(CRITICAL_SECTION *cs) { (void)cs; }
static inline void EnterCriticalSection(CRITICAL_SECTION *cs) { cs->depth++; }
static inline void LeaveCriticalSection(CRITICAL_SECTION *cs) { cs->depth--; }
#endif

static inline void harness_log(int level, const wchar_t *format, ...)
{
    (void)level;
    (void)format;
}
static inline DWORD harness_win_perror(const wchar_t *prefix)
{
    (void)prefix;
    return GetLastError();
}
static inline DWORD harness_win_perror2(DWORD error, const wchar_t *prefix)
{
    (void)prefix;
    SetLastError(error);
    return error;
}
#define LogVerbose(format, ...) harness_log(0, L##format, ##__VA_ARGS__)
#define LogDebug(format, ...) harness_log(1, L##format, ##__VA_ARGS__)
#define LogInfo(format, ...) harness_log(2, L##format, ##__VA_ARGS__)
#define LogWarning(format, ...) harness_log(3, L##format, ##__VA_ARGS__)
#define LogError(format, ...) harness_log(4, L##format, ##__VA_ARGS__)
#define win_perror(prefix) harness_win_perror(L##prefix)
#define win_perror2(error, prefix) harness_win_perror2((error), L##prefix)

/*
 * Case dispatcher: HARNESS_MAIN(cases) defines main(), which runs the case that is named by argv[1].
 */
struct harness_case
{
    const char *name;
    int (*run)(void);
};
#define HARNESS_MAIN(cases)                                                     \
    int main(int argc, char **argv)                                             \
    {                                                                           \
        for (size_t i = 0; argc > 1 && i < ARRAYSIZE(cases); i++)               \
        {                                                                       \
            if (strcmp(argv[1], cases[i].name) == 0)                            \
            {                                                                   \
                printf("[%s] case %s\n", VARIANT_NAME, cases[i].name);          \
                return cases[i].run();                                          \
            }                                                                   \
        }                                                                       \
        fprintf(stderr, "usage: %s CASE\n", argv[0]);                           \
        return 2;                                                               \
    }

/*
 * The harness runs one case per process. Every check prints one line, as in
 * "  text    ok" or "  text    FAILED", and harness_finish() prints the verdict
 * and returns the exit status: 0 for PASS, 1 for FAIL.
 */
static int g_failures;
static void harness_unbuffer(void) __attribute__((constructor));
static void harness_unbuffer(void)
{
    setvbuf(stdout, NULL, _IONBF, 0);
}
#define CHECK(condition, text)                                                  \
    do {                                                                        \
        int ok_ = !!(condition);                                                \
        printf("  %-66s %s\n", (text), ok_ ? "ok" : "FAILED");                  \
        if (!ok_)                                                               \
            g_failures++;                                                       \
    } while (0)

static inline int harness_finish(void)
{
    printf("  => %s\n", g_failures ? "FAIL" : "PASS");
    return g_failures ? 1 : 0;
}

/*
 * A function that writes a pattern over the stack below the caller. A harness
 * calls it right before the function under test, so that a local variable
 * the function leaves uninitialized holds the pattern, as it holds stale
 * stack contents in a running process.
 */
#define STACK_PATTERN 0xCA
static void dirty_stack(void) __attribute__((noinline, unused));
static void dirty_stack(void)
{
    volatile unsigned char junk[16384];

    for (size_t i = 0; i < sizeof(junk); i++)
        junk[i] = STACK_PATTERN;
}
