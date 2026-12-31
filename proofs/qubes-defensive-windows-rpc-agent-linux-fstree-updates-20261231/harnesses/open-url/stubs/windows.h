/* Minimal model of the Win32 types and calls used by open-url.c. */
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define _In_
#define _In_opt_
#define _In_z_
#define _In_reads_(n)
#define APIENTRY
#define STD_INPUT_HANDLE 0
#define SW_SHOWNORMAL 1
#define ERROR_SUCCESS 0
#define ERROR_NOT_ENOUGH_MEMORY 8
#define ERROR_INVALID_PARAMETER 87
#define ARRAYSIZE(a) (sizeof(a) / sizeof((a)[0]))
#define UNREFERENCED_PARAMETER(p) ((void)(p))

typedef unsigned int DWORD;
typedef int BOOL;
typedef unsigned short WCHAR;
typedef void *HANDLE;
typedef void *HINSTANCE;
#define TRUE 1
#define FALSE 0

static inline HANDLE GetStdHandle(DWORD n)
{
    return (HANDLE)(intptr_t)n;
}

static inline DWORD GetLastError(void)
{
    return 1;
}

/* Every call that reaches ShellExecuteA is the observable result. */
static inline long long ShellExecuteA(void *w, const char *op, const char *file,
    const char *params, const char *dir, int show)
{
    (void)w; (void)op; (void)params; (void)dir; (void)show;
    printf("SHELLEXECUTE:%s\n", file);
    return 33;
}

int wWinMain(HINSTANCE, HINSTANCE, WCHAR *, int);
