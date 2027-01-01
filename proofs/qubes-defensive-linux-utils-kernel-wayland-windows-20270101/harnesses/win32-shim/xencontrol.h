/* Stand-in for <xencontrol.h>: the grant revocation calls of the Windows Xen
 * PV drivers. The checks define the functions. */
#ifndef WIN32_SHIM_XENCONTROL_H
#define WIN32_SHIM_XENCONTROL_H
#include <windows.h>

typedef struct XENCONTROL_CONTEXT *PXENCONTROL_CONTEXT;

DWORD XcGnttabRevokeForeignAccess(PXENCONTROL_CONTEXT xc, void *address);
void XcClose(PXENCONTROL_CONTEXT xc);
#endif
