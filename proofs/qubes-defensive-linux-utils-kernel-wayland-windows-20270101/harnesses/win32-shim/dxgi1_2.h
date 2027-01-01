/* Stand-in for <dxgi1_2.h>: the interface and frame types that capture.h names. */
#ifndef WIN32_SHIM_DXGI1_2_H
#define WIN32_SHIM_DXGI1_2_H
#include <windows.h>

typedef struct IDXGIResource IDXGIResource;
typedef struct IDXGIAdapter IDXGIAdapter;
typedef struct IDXGIOutput1 IDXGIOutput1;
typedef struct IDXGIOutputDuplication IDXGIOutputDuplication;

typedef struct DXGI_OUTDUPL_FRAME_INFO {
    uint64_t LastPresentTime;
    UINT AccumulatedFrames;
} DXGI_OUTDUPL_FRAME_INFO;

typedef struct DXGI_MAPPED_RECT {
    int Pitch;
    BYTE *pBits;
} DXGI_MAPPED_RECT;

typedef struct DXGI_OUTDUPL_MOVE_RECT {
    RECT SourceRect;
} DXGI_OUTDUPL_MOVE_RECT;

extern int g_shim_com_releases;
#define IDXGIAdapter_Release(p) (g_shim_com_releases++)
#define IDXGIOutput1_Release(p) (g_shim_com_releases++)
#define IDXGIOutputDuplication_Release(p) (g_shim_com_releases++)
#endif
