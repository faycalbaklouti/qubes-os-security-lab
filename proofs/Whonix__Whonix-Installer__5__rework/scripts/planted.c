/* planted.c: stand-in for a VBoxManage.exe planted by a standard user in a folder under C:\.
   When something runs it, it records who ran it, whether the token is elevated, and its command line. */
#include <windows.h>
#include <stdio.h>
int main(void)
{
    char user[256] = "?", path[MAX_PATH] = "?";
    DWORD n = sizeof(user);
    TOKEN_ELEVATION el = {0};
    HANDLE tok;
    DWORD len;
    GetUserNameA(user, &n);
    GetModuleFileNameA(NULL, path, sizeof(path));
    if (OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &tok)) {
        GetTokenInformation(tok, TokenElevation, &el, sizeof(el), &len);
        CloseHandle(tok);
    }
    FILE *f = fopen("C:\\Users\\Public\\l7b-planted-ran.txt", "a");
    if (f) {
        SYSTEMTIME t;
        GetSystemTime(&t);
        fprintf(f, "%04d-%02d-%02dT%02d:%02d:%02dZ planted %s ran as user=%s elevated=%s cmdline=%s\n",
                t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, path, user,
                el.TokenIsElevated ? "yes" : "no", GetCommandLineA());
        fclose(f);
    }
    return 0;
}
