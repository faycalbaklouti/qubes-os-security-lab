/*
 * Extended Windows/WDK + XENBUS shim for xenvif transmitter.c and controller.c
 * revoke-failure harnesses (h4a). Includes the shared winshim.h unchanged and
 * adds MDL/PFN types, SAL annotations, status codes, and GNU C11 variadic
 * XENBUS_* dispatch macros (needed when a method such as Release takes zero
 * arguments after the interface pointer).
 */
#ifndef WINSHIM_TX_H
#define WINSHIM_TX_H

#include "winshim.h"

#undef FORCEINLINE
#define FORCEINLINE                   inline __attribute__((always_inline))

#define _In_reads_bytes_(x)

#define STATUS_IO_TIMEOUT             ((NTSTATUS)0xC00000B5)
#define STATUS_NOT_SUPPORTED          ((NTSTATUS)0xC00000BB)

typedef short           CSHORT;
typedef ULONG_PTR       KSPIN_LOCK;

#define MDL_MAPPED_TO_SYSTEM_VA       0x0001

typedef struct _MDL {
    struct _MDL *Next;
    CSHORT       Size;
    CSHORT       MdlFlags;
    PVOID        MappedSystemVa;
    PVOID        StartVa;
    ULONG        ByteCount;
    ULONG        ByteOffset;
    PFN_NUMBER   PfnArray[1];
} MDL, *PMDL;

#define MmGetMdlPfnArray(_Mdl)        ((_Mdl)->PfnArray)

#define XENBUS_GNTTAB(_Method, _Interface, ...) \
    (_Interface)->Gnttab ## _Method((PINTERFACE)(_Interface), ##__VA_ARGS__)

#define XENBUS_EVTCHN(_Method, _Interface, ...) \
    (_Interface)->Evtchn ## _Method((PINTERFACE)(_Interface), ##__VA_ARGS__)

#define XENBUS_STORE(_Method, _Interface, ...) \
    (_Interface)->Store ## _Method((PINTERFACE)(_Interface), ##__VA_ARGS__)

#define XENBUS_DEBUG(_Method, _Interface, ...) \
    (_Interface)->Debug ## _Method((PINTERFACE)(_Interface), ##__VA_ARGS__)

#endif
