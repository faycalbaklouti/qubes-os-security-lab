/* Stand-in for the conversion header of qubes-windows-utils. The real
 * functions return a Win32 error code: ERROR_SUCCESS (0) or a positive error
 * such as ERROR_INSUFFICIENT_BUFFER. */
#ifndef WIN32_SHIM_UTF8_CONV_H
#define WIN32_SHIM_UTF8_CONV_H
#include <windows.h>

#define CONVERT_MAX_BUFFER_LENGTH 65536

DWORD ConvertUTF16ToUTF8Static(IN const WCHAR *inputUtf16, OUT char **outputUtf8, OUT size_t *cchOutput OPTIONAL);
#endif
