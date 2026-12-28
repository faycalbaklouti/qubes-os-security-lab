/*
 * Minimal Windows/WDK shim: driver functions are compiled unchanged with
 * gcc/clang and run under ASan/UBSan. Only what the extracted functions need
 * is defined. Behaviour of the surroundings (page allocation, grant
 * revocation, the peer domain) is modelled in each harness, not here.
 */
#ifndef WINSHIM_H
#define WINSHIM_H

#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

typedef void            VOID, *PVOID;
typedef char            CHAR;
typedef short           SHORT;
typedef int32_t         LONG;
typedef unsigned char   UCHAR, *PUCHAR, BOOLEAN, *PBOOLEAN;
typedef unsigned short  USHORT;
typedef unsigned int    ULONG, *PULONG;
typedef uint64_t        ULONG64;
typedef int64_t         LONG64;
typedef uintptr_t       ULONG_PTR;
typedef intptr_t        LONG_PTR;
typedef char            *PCHAR;
typedef uintptr_t       PFN_NUMBER;
typedef int32_t         NTSTATUS;

#define TRUE  1
#define FALSE 0

#define STATUS_SUCCESS                ((NTSTATUS)0x00000000)
#define STATUS_UNSUCCESSFUL           ((NTSTATUS)0xC0000001)
#define STATUS_INVALID_PARAMETER      ((NTSTATUS)0xC000000D)
#define STATUS_NO_MEMORY              ((NTSTATUS)0xC0000017)
#define STATUS_INSUFFICIENT_RESOURCES ((NTSTATUS)0xC000009A)
#define STATUS_DEVICE_BUSY            ((NTSTATUS)0x80000011)
#define NT_SUCCESS(_s)                (((NTSTATUS)(_s)) >= 0)

#define PAGE_SIZE 0x1000
#define MAXULONG  0xffffffffU

#define _In_
#define _In_opt_
#define _Out_
#define _Out_opt_
#define _Inout_
#define _Outptr_
#define _Use_decl_annotations_
#define _IRQL_requires_(x)
#define _IRQL_requires_max_(x)
#define _IRQL_requires_min_(x)
#define _IRQL_requires_same_
#define _Function_class_(x)
#define _Acquires_exclusive_lock_(x)
#define _Releases_exclusive_lock_(x)
#define _Requires_lock_not_held_(x)
#define _Check_return_
#define __in
#define __in_opt
#define __out
#define __out_opt
#define __inout
#define __inout_opt
#define DECLSPEC_NOINLINE __attribute__((noinline))
#define FORCEINLINE       static inline __attribute__((always_inline))
#define UNREFERENCED_PARAMETER(x) ((void)(x))

/* The harnesses never raise, so the exception handler branch is dead. */
#define try        if (1)
#define except(x)  else if (0)
#define EXCEPTION_EXECUTE_HANDLER 1
#define GetExceptionCode() ((NTSTATUS)0)

/*
 * Free build (DBG == 0) assertions, as in the drivers' assert.h: the
 * expression is not evaluated, so anything done inside an ASSERT is lost.
 */
#define __analysis_assume(_exp)
#define ASSERT(_exp)             do { __analysis_assume(_exp); } while (FALSE)
#define ASSERT3U(_x, _op, _y)    do { __analysis_assume((_x) _op (_y)); } while (FALSE)
#define ASSERT3S(_x, _op, _y)    do { __analysis_assume((_x) _op (_y)); } while (FALSE)
#define ASSERT3P(_x, _op, _y)    do { __analysis_assume((_x) _op (_y)); } while (FALSE)
#define BUG_ON(_exp)             do { if (_exp) abort(); } while (FALSE)

#define RtlZeroMemory(_d, _l)     memset((_d), 0, (_l))
#define RtlCopyMemory(_d, _s, _l) memcpy((_d), (_s), (_l))
#define __min(a, b)               (((a) < (b)) ? (a) : (b))

#define KeMemoryBarrier()        __sync_synchronize()
#define xen_mb()                 __sync_synchronize()
#define xen_wmb()                __sync_synchronize()
#define xen_rmb()                __sync_synchronize()

extern unsigned long harness_log_count;
#define Error(...)   do { harness_log_count++; } while (FALSE)
#define Warning(...) do { harness_log_count++; } while (FALSE)
#define Info(...)    do { } while (FALSE)
#define Trace(...)   do { } while (FALSE)

typedef struct _LIST_ENTRY {
    struct _LIST_ENTRY *Flink;
    struct _LIST_ENTRY *Blink;
} LIST_ENTRY, *PLIST_ENTRY;

#define __XEN_INTERFACE_VERSION__ 0x00040d00
typedef uint32_t grant_ref_t;

#endif
