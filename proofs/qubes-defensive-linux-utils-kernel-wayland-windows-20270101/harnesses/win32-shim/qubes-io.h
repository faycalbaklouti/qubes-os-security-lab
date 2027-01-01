/* Stand-in for the I/O header of qubes-windows-utils. */
#ifndef WIN32_SHIM_QUBES_IO_H
#define WIN32_SHIM_QUBES_IO_H
#include <windows.h>

BOOL QioWriteBuffer(IN HANDLE file, IN const void *buffer, IN DWORD bufferSize);
#endif
