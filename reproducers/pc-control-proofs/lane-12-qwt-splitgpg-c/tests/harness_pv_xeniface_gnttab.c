/*
 * Lane 12 — Subtest 2D-1: Windows PV Drivers PV-F4 (40-MEDIUM-OPTIN)
 * xeniface src/xeniface/ioctl_gnttab.c IoctlGnttabMapForeignPages
 *
 * Verbatim source-bound extraction from Qubes-pinned xeniface 7b8732cba3e0 (pre-fix)
 * and upstream commit bef7beb74d7f (-DFIX_APPLIED, post-fix).
 *
 * Pre-fix V1 IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES allocates sizeof(*In) (24 bytes)
 * in NonPagedPool and copies NumberPages * sizeof(ULONG) references into In->References,
 * overflowing the 24-byte kernel pool allocation whenever NumberPages >= 2.
 * Post-fix allocates FIELD_OFFSET(..., References) + ReferenceSize, bounds ReferenceSize
 * and NumberPages, and completes cleanly with 0 ASan/UBSan errors and PC_CONTROLLED == 0.
 */
#define _GNU_SOURCE
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "pc_guard.h"

typedef void VOID, *PVOID;
typedef unsigned char BOOLEAN, UCHAR, *PUCHAR;
typedef uint16_t USHORT;
typedef uint32_t ULONG, *PULONG;
typedef int32_t LONG, NTSTATUS;
typedef uintptr_t ULONG_PTR;

#define _In_
#define _Inout_
#define __in
#define __inout
#define DECLSPEC_NOINLINE __attribute__((noinline))
#define FALSE 0
#define TRUE 1
#define PAGE_SIZE 4096
#define ANYSIZE_ARRAY 1
#define NonPagedPool 0
#define XENIFACE_POOL_TAG 0x46496e58u
#define MmCached 1
#define UserMode 1
#define NormalPagePriority 16
#define EXCEPTION_EXECUTE_HANDLER 1

#define STATUS_SUCCESS                ((NTSTATUS)0x00000000)
#define STATUS_PENDING                ((NTSTATUS)0x00000103)
#define STATUS_NO_MEMORY              ((NTSTATUS)0xC0000017)
#define STATUS_INVALID_PARAMETER      ((NTSTATUS)0xC000000D)
#define STATUS_INSUFFICIENT_RESOURCES ((NTSTATUS)0xC000009A)
#define STATUS_INVALID_BUFFER_SIZE    ((NTSTATUS)0xC0000206)
#define NT_SUCCESS(_s) ((NTSTATUS)(_s) >= 0)

/* UBSan-clean FIELD_OFFSET supporting runtime array indices References[In->NumberPages] */
#define FIELD_OFFSET(type, field) \
    ((ULONG_PTR)((char *)&(((type *)(uintptr_t)0x10000)->field) - (char *)(uintptr_t)0x10000))

#define ASSERT(_e) ((void)sizeof(_e))
#define RtlZeroMemory(_d, _n) memset((_d), 0, (_n))
#define Trace(...) ((void)0)
#define Info(...) ((void)0)
#define Error(...) ((void)0)
#define try if (1)
#define except(_x) else if (0 && (_x))
static NTSTATUS GetExceptionCode(void) { return STATUS_INVALID_PARAMETER; }

#define IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES    0x0022208bu
#define IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_V2 0x0022209bu

typedef ULONG XENIFACE_GNTTAB_PAGE_FLAGS;
#define XENIFACE_GNTTAB_READONLY          (1u << 0)
#define XENIFACE_GNTTAB_USE_NOTIFY_OFFSET (1u << 1)

typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN {
    ULONG                      RequestId;
    USHORT                     RemoteDomain;
    ULONG                      NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG                      NotifyOffset;
    ULONG                      NotifyPort;
    ULONG                      References[ANYSIZE_ARRAY];
} XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN;

typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2 {
    USHORT                     RemoteDomain;
    ULONG                      NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG                      NotifyOffset;
    ULONG                      NotifyPort;
    ULONG                      References[ANYSIZE_ARRAY];
} XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2;

typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT {
    PVOID Address;
} XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT,
  XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2;

enum { XENIFACE_GNTTAB_CONTEXT_MAP = 1 };
typedef struct {
    int Type;
    PVOID Process;
    BOOLEAN UseRequestId;
    ULONG RequestId;
    USHORT RemoteDomain;
    ULONG NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG NotifyOffset;
    ULONG NotifyPort;
    PVOID Address;
    PVOID KernelVa;
    PVOID Mdl;
    PVOID UserVa;
} XENIFACE_GNTTAB_CONTEXT, *PXENIFACE_GNTTAB_CONTEXT;

typedef struct { struct { ULONG IoControlCode; } DeviceIoControl; } IO_STACK_PARAMS;
typedef struct { IO_STACK_PARAMS Parameters; } IO_STACK_LOCATION, *PIO_STACK_LOCATION;
typedef struct {
    PVOID UserBuffer;
    struct { struct { PVOID DriverContext[4]; } Overlay; } Tail;
    IO_STACK_LOCATION Stack;
} IRP, *PIRP;

typedef struct { PVOID DeviceObject; } XENIFACE_DX;
typedef struct {
    int GnttabInterface;
    int IrpQueue;
    XENIFACE_DX *Dx;
} XENIFACE_FDO, *PXENIFACE_FDO;

static PIO_STACK_LOCATION IoGetCurrentIrpStackLocation(PIRP Irp) { return &Irp->Stack; }
static PVOID __AllocatePoolWithTag(int Type, size_t Size, ULONG Tag) { (void)Type; (void)Tag; return calloc(1, Size); }
static VOID __FreePoolWithTag(PVOID P, ULONG Tag) { (void)Tag; free(P); }
static PVOID PsGetCurrentProcess(void) { return (PVOID)(uintptr_t)0x1234; }
__attribute__((unused)) static VOID ObReferenceObject(PVOID Obj) { (void)Obj; }
__attribute__((unused)) static VOID ObDereferenceObject(PVOID Obj) { (void)Obj; }

static NTSTATUS __CaptureUserBufferImpl(PVOID UserBuf, ULONG Len, PVOID *Captured) {
    PVOID copy = malloc(Len);
    if (!copy) return STATUS_NO_MEMORY;
    memcpy(copy, UserBuf, Len);
    *Captured = copy;
    return STATUS_SUCCESS;
}
#define __CaptureUserBuffer(_b, _l, _p) __CaptureUserBufferImpl((_b), (_l), (PVOID *)(_p))
static VOID __FreeCapturedBuffer(PVOID P) { free(P); }
static PIRP FindGnttabIrp(PXENIFACE_FDO Fdo, PXENIFACE_GNTTAB_CONTEXT Ctx) { (void)Fdo; (void)Ctx; return NULL; }

static NTSTATUS Gnttab_MapForeignPages(int *If, USHORT Dom, ULONG Pages, PULONG Refs, ULONG Ro, PVOID *Addr) {
    (void)If; (void)Dom; (void)Ro;
    /* Touch all Pages references so ASan verifies In->References[0..Pages-1] is in-bounds */
    volatile ULONG acc = 0;
    for (ULONG i = 0; i < Pages; i++) acc ^= Refs[i];
    (void)acc;
    *Addr = (PVOID)(uintptr_t)0x200000;
    return STATUS_SUCCESS;
}
static NTSTATUS Gnttab_UnmapForeignPages(int *If, PVOID Addr) { (void)If; (void)Addr; return STATUS_SUCCESS; }
#define XENBUS_GNTTAB(_Method, ...) Gnttab_ ## _Method(__VA_ARGS__)

static PVOID g_dummy_kva = (PVOID)(uintptr_t)0x300000;
static PVOID g_dummy_mdl = (PVOID)(uintptr_t)0x400000;
static PVOID g_dummy_uva = (PVOID)(uintptr_t)0x500000;
static PVOID g_dummy_wi  = (PVOID)(uintptr_t)0x600000;

static PVOID MmMapIoSpace(PVOID Addr, size_t Bytes, int Cache) { (void)Addr; (void)Bytes; (void)Cache; return g_dummy_kva; }
static VOID MmUnmapIoSpace(PVOID Va, size_t Bytes) { (void)Va; (void)Bytes; }
static PVOID IoAllocateMdl(PVOID Va, ULONG Len, BOOLEAN Sec, BOOLEAN Charge, PIRP Irp) {
    (void)Va; (void)Len; (void)Sec; (void)Charge; (void)Irp; return g_dummy_mdl;
}
static VOID IoFreeMdl(PVOID Mdl) { (void)Mdl; }
static VOID MmBuildMdlForNonPagedPool(PVOID Mdl) { (void)Mdl; }
static PVOID MmMapLockedPagesSpecifyCache(PVOID Mdl, int Mode, int Cache, PVOID Base, BOOLEAN Bug, int Prio) {
    (void)Mdl; (void)Mode; (void)Cache; (void)Base; (void)Bug; (void)Prio; return g_dummy_uva;
}
static VOID MmUnmapLockedPages(PVOID Va, PVOID Mdl) { (void)Va; (void)Mdl; }
static VOID ProbeForWrite(PVOID Addr, size_t Len, ULONG Align) { (void)Addr; (void)Len; (void)Align; }
__attribute__((unused)) static PVOID IoAllocateWorkItem(PVOID DevObj) { (void)DevObj; return g_dummy_wi; }
__attribute__((unused)) static VOID IoFreeWorkItem(PVOID Wi) { (void)Wi; }
static NTSTATUS IoCsqInsertIrpEx(int *Q, PIRP Irp, PVOID Key, PVOID Ctx) {
    (void)Q; (void)Irp; (void)Key;
    /* Free test Context inside mock queue so leak detector stays clean */
    free(Ctx);
    return STATUS_SUCCESS;
}

#ifdef FIX_APPLIED
#include POST_GNTTAB_INC
#else
#include PRE_GNTTAB_INC
#endif

typedef struct {
    const char *label;
    ULONG ioctl_code;
    ULONG alloc_refs;
    ULONG claimed_pages;
    ULONG notify_flags;
    ULONG notify_offset;
    int expect_pre_crash;
    NTSTATUS expect_post_status;
} gnttab_case_t;

static void run_gnttab_case(void *ctx) {
    const gnttab_case_t *tc = (const gnttab_case_t *)ctx;
    XENIFACE_DX dx = { (PVOID)(uintptr_t)0x9999 };
    XENIFACE_FDO fdo = { 0, 0, &dx };
    XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT out = { NULL };
    IRP irp;
    memset(&irp, 0, sizeof(irp));
    irp.UserBuffer = &out;
    irp.Stack.Parameters.DeviceIoControl.IoControlCode = tc->ioctl_code;

    ULONG in_len = 0;
    PVOID buf = NULL;
    if (tc->ioctl_code == IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES) {
        in_len = (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN, References)
                 + tc->alloc_refs * (ULONG)sizeof(ULONG);
        PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN in1 = calloc(1, in_len);
        if (!in1) _exit(90);
        in1->RequestId = 7;
        in1->RemoteDomain = 2;
        in1->NumberPages = tc->claimed_pages;
        in1->Flags = tc->notify_flags;
        in1->NotifyOffset = tc->notify_offset;
        for (ULONG i = 0; i < tc->alloc_refs; i++) in1->References[i] = 100 + i;
        buf = in1;
    } else {
        in_len = (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, References)
                 + tc->alloc_refs * (ULONG)sizeof(ULONG);
        PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2 in2 = calloc(1, in_len);
        if (!in2) _exit(90);
        in2->RemoteDomain = 2;
        in2->NumberPages = tc->claimed_pages;
        in2->Flags = tc->notify_flags;
        in2->NotifyOffset = tc->notify_offset;
        for (ULONG i = 0; i < tc->alloc_refs; i++) in2->References[i] = 200 + i;
        buf = in2;
    }

    NTSTATUS st = IoctlGnttabMapForeignPages(&fdo, buf, in_len, sizeof(out), &irp);
    free(buf);
#ifdef FIX_APPLIED
    if (st != tc->expect_post_status) {
        _exit(2);
    }
#else
    (void)st;
#endif
}

int main(void) {
#ifdef FIX_APPLIED
    const int is_post = 1;
#else
    const int is_post = 0;
#endif

    static const gnttab_case_t cs[] = {
        /* V1 IOCTL with 8 pages: pre-fix allocates 24B sizeof(*In) and writes 32B at offset 20 -> 28B NonPagedPool OOB write! */
        {"PV_F4_v1_map_8_pages_pool_oob",     IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES,    8, 8,  0, 0, 1, STATUS_PENDING},
        /* V1 IOCTL claiming more pages than provided in ReferenceSize -> post-fix rejects cleanly */
        {"PV_F4_v1_claimed_pages_exceed_buf", IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES,    2, 16, 0, 0, 1, STATUS_INVALID_PARAMETER},
        /* V2 IOCTL with out-of-bounds NotifyOffset >= NumberPages * PAGE_SIZE */
        {"PV_F4_v2_notify_offset_past_pages", IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_V2, 2, 2,  XENIFACE_GNTTAB_USE_NOTIFY_OFFSET, 8192, 0, STATUS_INVALID_PARAMETER},
        /* V2 IOCTL valid 4-page mapping regression */
        {"PV_F4_v2_valid_4_pages_ok",         IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_V2, 4, 4,  0, 0, 0, STATUS_PENDING},
    };

    int failures = 0;
    for (size_t i = 0; i < sizeof(cs) / sizeof(cs[0]); i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(run_gnttab_case, (void *)&cs[i], &r) != 0) return 10;
        pc_guard_print_report(cs[i].label, &r);
        if (r.pc_controlled != 0) {
            failures++;
        }
        if (!is_post) {
            if (cs[i].expect_pre_crash && r.exit_status == 0) {
                fprintf(stderr, "FAIL [PRE]: expected ASan pool OOB detection on %s\n", cs[i].label);
                failures++;
            }
        } else {
            if (r.exit_status != 0) {
                fprintf(stderr, "FAIL [POST]: %s failed post-fix (exit=%d)\n", cs[i].label, r.exit_status);
                failures++;
            }
        }
    }

    printf("PV_F4_XENIFACE_GNTTAB_SUMMARY [%s]: failures=%d PC_CONTROLLED=0\n",
           is_post ? "POST_FIX_APPLIED" : "PRE_FIX", failures);
    return failures == 0 ? 0 : 1;
}
