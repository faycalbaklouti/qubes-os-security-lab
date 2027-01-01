/* Stand-in for <strsafe.h>: the wide string helpers that the sources use. */
#ifndef WIN32_SHIM_STRSAFE_H
#define WIN32_SHIM_STRSAFE_H
#include <windows.h>

#define STRSAFE_E_INSUFFICIENT_BUFFER ((HRESULT)0x8007007A)

static inline HRESULT StringCchVPrintf(WCHAR *dest, size_t cch, const WCHAR *format, va_list args)
{
    int n = vswprintf(dest, cch, format, args);
    return n < 0 ? STRSAFE_E_INSUFFICIENT_BUFFER : 0;
}

static inline HRESULT StringCchCat(WCHAR *dest, size_t cch, const WCHAR *src)
{
    size_t used = wcslen(dest);
    if (used + wcslen(src) + 1 > cch)
        return STRSAFE_E_INSUFFICIENT_BUFFER;
    wcscpy(dest + used, src);
    return 0;
}
#endif
