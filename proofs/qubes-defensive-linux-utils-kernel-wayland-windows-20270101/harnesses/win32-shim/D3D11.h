/* Stand-in for <D3D11.h>: opaque interface types with a counted Release. */
#ifndef WIN32_SHIM_D3D11_H
#define WIN32_SHIM_D3D11_H
#include <windows.h>

typedef struct ID3D11Device ID3D11Device;
extern int g_shim_com_releases;
#define ID3D11Device_Release(p) (g_shim_com_releases++)
#endif
