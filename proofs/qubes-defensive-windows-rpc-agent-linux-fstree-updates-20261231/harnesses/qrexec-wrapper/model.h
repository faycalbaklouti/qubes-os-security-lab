#pragma once
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <wchar.h>

#define _In_
#define _In_opt_
#define _Inout_
#define ERROR_SUCCESS 0
#define ERROR_LOGON_FAILURE 1326
#define DEFAULT_USER_PASSWORD_UNICODE L"password"

typedef unsigned int DWORD;
typedef int BOOL;
#define TRUE 1
#define FALSE 0
typedef wchar_t WCHAR;
typedef WCHAR *PWSTR;
typedef void *HANDLE;

typedef struct { HANDLE ReadEndpoint, WriteEndpoint; } PIPE_ENDS;
typedef struct
{
    PIPE_ENDS Stdin, Stdout, Stderr;
    HANDLE Process;
} CHILD_STATE, *PCHILD_STATE;

extern DWORD g_asUserResult;
extern int g_systemCalls;
extern int g_userCalls;

#define LogDebug(...) ((void)0)
#define LogInfo(...) ((void)0)

static inline DWORD win_perror2(DWORD status, const char *what)
{
    fprintf(stderr, "ERROR: %s: %u\n", what, status);
    return status;
}

static inline void CloseHandle(HANDLE h)
{
    (void)h;
}

static inline DWORD CreateChildPipes(PCHILD_STATE c)
{
    (void)c;
    return ERROR_SUCCESS;
}

static inline DWORD CreateNormalProcessAsUser(PWSTR user, const WCHAR *password, PWSTR cmd, BOOL interactive, HANDLE *process)
{
    (void)user; (void)password; (void)cmd; (void)interactive; (void)process;
    g_userCalls++;
    return g_asUserResult;
}

static inline DWORD CreatePipedProcessAsUser(PWSTR user, const WCHAR *password, PWSTR cmd, BOOL interactive,
    HANDLE in, HANDLE out, HANDLE err, HANDLE *process)
{
    (void)user; (void)password; (void)cmd; (void)interactive; (void)in; (void)out; (void)err; (void)process;
    g_userCalls++;
    return g_asUserResult;
}

static inline DWORD CreateNormalProcessAsCurrentUser(PWSTR cmd, HANDLE *process)
{
    (void)cmd; (void)process;
    g_systemCalls++;
    return ERROR_SUCCESS;
}

static inline DWORD CreatePipedProcessAsCurrentUser(PWSTR cmd, BOOL interactive, HANDLE in, HANDLE out, HANDLE err, HANDLE *process)
{
    (void)cmd; (void)interactive; (void)in; (void)out; (void)err; (void)process;
    g_systemCalls++;
    return ERROR_SUCCESS;
}

DWORD StartChild(PCHILD_STATE child, const PWSTR userName, PWSTR commandLine, BOOL interactive, BOOL piped);
