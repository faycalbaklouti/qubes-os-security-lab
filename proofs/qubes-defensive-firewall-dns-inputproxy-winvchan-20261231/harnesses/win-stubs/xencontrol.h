/* The part of the Xen control library interface that libxenvchan/io.c uses. */
#ifndef STUB_XENCONTROL_H
#define STUB_XENCONTROL_H
#include <windows.h>
#include <stdarg.h>

struct _XENCONTROL_CONTEXT;
typedef struct _XENCONTROL_CONTEXT *PXENCONTROL_CONTEXT;

typedef enum {
    XLL_ERROR = 1,
    XLL_WARNING,
    XLL_INFO,
    XLL_DEBUG,
    XLL_TRACE,
} XENCONTROL_LOG_LEVEL;

typedef void XENCONTROL_LOGGER(XENCONTROL_LOG_LEVEL LogLevel,
                               const CHAR *Function, const WCHAR *Message,
                               va_list Args);

DWORD XcEvtchnNotify(PXENCONTROL_CONTEXT Xc, ULONG LocalPort);
DWORD XcEvtchnClose(PXENCONTROL_CONTEXT Xc, ULONG LocalPort);
DWORD XcGnttabRevokeForeignAccess(PXENCONTROL_CONTEXT Xc, void *Address);
DWORD XcGnttabUnmapForeignPages(PXENCONTROL_CONTEXT Xc, void *Address);
void XcClose(PXENCONTROL_CONTEXT Xc);
#endif
