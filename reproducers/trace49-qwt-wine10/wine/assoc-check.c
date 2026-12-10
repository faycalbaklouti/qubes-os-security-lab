#include <windows.h>
#include <shlwapi.h>
#include <stdio.h>
int wmain(void)
{
    const WCHAR *ext[] = { L".exe", L".bat", L".lnk", L".js", L".txt" };
    for (int i = 0; i < 5; i++)
        wprintf(L"AssocIsDangerous(%s) = %d\n", ext[i], AssocIsDangerous(ext[i]));
    return 0;
}
