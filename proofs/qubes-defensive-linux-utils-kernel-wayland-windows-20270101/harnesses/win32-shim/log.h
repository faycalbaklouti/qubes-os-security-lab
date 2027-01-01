/* Stand-in for the logging header of qubes-windows-utils: messages are dropped. */
#ifndef WIN32_SHIM_LOG_H
#define WIN32_SHIM_LOG_H
#include <windows.h>

#define LogVerbose(...) ((void)0)
#define LogDebug(...) ((void)0)
#define LogInfo(...) ((void)0)
#define LogWarning(...) ((void)0)
#define LogError(...) ((void)0)

static inline DWORD win_perror(const char *message)
{
    (void)message;
    return GetLastError();
}

static inline DWORD win_perror2(DWORD error, const char *message)
{
    (void)message;
    return error;
}
#endif
