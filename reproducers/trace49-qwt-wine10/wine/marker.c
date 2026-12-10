/* Harmless stand-in for "a program the other qube chose": records that it ran. */
#include <windows.h>
#include <stdio.h>

int wmain(int argc, WCHAR *argv[])
{
    WCHAR user[256];
    DWORD cch = ARRAYSIZE(user);
    WCHAR self[MAX_PATH];
    FILE *f = _wfopen(L"C:\\qwt-test\\marker-log.txt", L"a, ccs=UTF-8");

    GetUserNameW(user, &cch);
    GetModuleFileNameW(NULL, self, ARRAYSIZE(self));
    if (f)
    {
        fwprintf(f, L"RAN %s as user '%s'", self, user);
        for (int i = 1; i < argc; i++)
            fwprintf(f, L" arg%d='%s'", i, argv[i]);
        fwprintf(f, L"\n");
        fclose(f);
    }
    return 0;
}
