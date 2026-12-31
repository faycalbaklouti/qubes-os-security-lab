#include "model.h"

DWORD g_asUserResult;
int g_systemCalls;
int g_userCalls;

static int failures;

static void check(const char *name, PWSTR user, BOOL piped, DWORD asUserResult, int expectOk, int expectSystemCalls)
{
    CHILD_STATE child = { 0 };
    WCHAR cmd[] = L"cmd.exe";
    DWORD status;

    g_asUserResult = asUserResult;
    g_systemCalls = 0;
    g_userCalls = 0;
    status = StartChild(&child, user, cmd, TRUE, piped);

    if ((status == ERROR_SUCCESS) != expectOk || g_systemCalls != expectSystemCalls)
    {
        printf("FAIL %s: status %u, started as SYSTEM %d time(s), expected status %s and %d\n",
            name, status, g_systemCalls, expectOk ? "0" : "not 0", expectSystemCalls);
        failures++;
    }
    else
        printf("ok   %s (status %u, started as SYSTEM %d time(s))\n", name, status, g_systemCalls);
}

int main(void)
{
    WCHAR alice[] = L"alice";

    check("user not logged on, not piped", alice, 0, ERROR_LOGON_FAILURE, 0, 0);
    check("user not logged on, piped", alice, 1, ERROR_LOGON_FAILURE, 0, 0);
    check("user logged on, not piped", alice, 0, ERROR_SUCCESS, 1, 0);
    check("SYSTEM requested, not piped", NULL, 0, ERROR_LOGON_FAILURE, 1, 1);
    check("SYSTEM requested, piped", NULL, 1, ERROR_LOGON_FAILURE, 1, 1);

    printf("failed cases: %d\n", failures);
    return failures;
}
