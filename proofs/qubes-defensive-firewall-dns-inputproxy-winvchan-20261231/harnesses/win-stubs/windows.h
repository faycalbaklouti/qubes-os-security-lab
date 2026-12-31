/* Minimal stand-ins for the Windows types that libxenvchan uses, so that its
 * real source builds on Linux. */
#ifndef STUB_WINDOWS_H
#define STUB_WINDOWS_H
#include <stdint.h>
#include <wchar.h>
#define IN
#define OUT
#define __declspec(x)
typedef uint32_t DWORD;
typedef uint32_t ULONG;
typedef char CHAR;
typedef wchar_t WCHAR;
typedef WCHAR *PWCHAR;
typedef const char *LPCSTR;
typedef void *HANDLE;
#define INFINITE 0xFFFFFFFFu
#define WAIT_OBJECT_0 0
#define ERROR_SUCCESS 0
DWORD WaitForSingleObject(HANDLE handle, DWORD milliseconds);
#endif
