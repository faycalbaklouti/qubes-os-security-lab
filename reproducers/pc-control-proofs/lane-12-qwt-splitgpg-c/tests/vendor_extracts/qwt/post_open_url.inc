#line 28 "src/qubes-rpc-services/open-url/open-url.c"
static BOOL IsAllowedUrl(IN const char *url)
{
    const char *allowedPrefixes[] = { "http://", "https://", "ftp://" };
    BOOL allowed = FALSE;

    for (size_t i = 0; i < ARRAYSIZE(allowedPrefixes); i++)
    {
        if (_strnicmp(url, allowedPrefixes[i], strlen(allowedPrefixes[i])) == 0)
            allowed = TRUE;
    }

    // ShellExecute puts the URL into the handler's command line. Accept only printable
    // ASCII without spaces, quotes and backslashes (URLs encode anything else as %XX),
    // so that the URL can't split or end the handler's argument.
    for (const char *c = url; allowed && *c; c++)
    {
        if (*c == '"' || *c == '\\' || (unsigned char)*c <= 0x20 || (unsigned char)*c >= 0x7f)
            allowed = FALSE;
    }

    return allowed;
}

#line 51 "src/qubes-rpc-services/open-url/open-url.c"
int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE previousInstance, _In_ WCHAR *commandLine, _In_ int showState)
{
    UNREFERENCED_PARAMETER(instance);
    UNREFERENCED_PARAMETER(previousInstance);
    UNREFERENCED_PARAMETER(commandLine);
    UNREFERENCED_PARAMETER(showState);

    char *Url;
    const DWORD BufferSize = 4096;
    DWORD ReadSize;

    Url = malloc(BufferSize + 1);
    if (Url == NULL)
        return ERROR_NOT_ENOUGH_MEMORY;

    ReadSize = QioReadUntilEof(GetStdHandle(STD_INPUT_HANDLE), Url, BufferSize);
    if (ReadSize == 0)
    {
        LogError("empty request");
        return ERROR_INVALID_PARAMETER;
    }

    Url[ReadSize] = '\0';
    // like `read -r url` in the Linux service: use only the first line
    Url[strcspn(Url, "\r\n")] = '\0';

    LogDebug("request: %S", Url);

    if (!IsAllowedUrl(Url))
    {
        LogError("refusing to open: not an http(s) or ftp URL");
        return ERROR_INVALID_PARAMETER;
    }

/* MSVC pragma stripped */
    if ((int)ShellExecuteA(NULL, "open", Url, NULL, NULL, SW_SHOWNORMAL) <= 32)
    {
        win_perror("ShellExecute failed");
        return GetLastError();
    }

    return ERROR_SUCCESS;
}
