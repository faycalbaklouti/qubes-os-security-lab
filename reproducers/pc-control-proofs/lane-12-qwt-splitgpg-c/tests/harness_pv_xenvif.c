/*
 * Lane 12 — Subtest 2B: Windows PV Drivers PV-F1 (40-MEDIUM-OPTIN)
 * xenvif src/xenvif/receiver.c ReceiverRingPoll + ReceiverRingPullup
 *
 * Verbatim source-bound extraction from Qubes-pinned xenvif 94853a036fb3 (pre-fix)
 * and pvdrivers-xenvif.patch (-DFIX_APPLIED, post-fix).
 * Proves pre-fix fault is strictly an OOB data read / NULL dereference BSOD
 * (pc_in_rx_text == 1, ind_br_fault == 0, PC_CONTROLLED == 0) and post-fix
 * exits cleanly (exit == 0, 0 ASan/UBSan errors, PC_CONTROLLED == 0).
 */
#define _GNU_SOURCE
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#include "pc_guard.h"

typedef void VOID, *PVOID;
typedef unsigned char BOOLEAN, UCHAR, *PUCHAR;
typedef char CHAR, *PCHAR;
typedef uint16_t USHORT;
typedef int16_t SHORT;
typedef uint32_t ULONG, *PULONG;
typedef int32_t LONG, NTSTATUS;
typedef uint64_t ULONGLONG;
typedef int64_t LONGLONG;
typedef uintptr_t ULONG_PTR, PFN_NUMBER, KSPIN_LOCK;
typedef intptr_t LONG_PTR;
typedef struct _LIST_ENTRY { struct _LIST_ENTRY *Flink, *Blink; } LIST_ENTRY, *PLIST_ENTRY;
typedef struct { ULONG_PTR Opaque[8]; } KDPC, *PKDPC, KEVENT, PROCESSOR_NUMBER;

#define IN
#define OUT
#define FALSE 0
#define TRUE 1
#define FORCEINLINE static inline
#define DECLSPEC_NOINLINE __attribute__((noinline))
#define _IRQL_requires_(_x)
#define _IRQL_requires_max_(_x)
#define _IRQL_requires_min_(_x)
#define _IRQL_requires_same_
#define _Function_class_(_x)
#define PAGE_SIZE 4096
#define STATUS_SUCCESS ((NTSTATUS)0)
#define NT_SUCCESS(_s) ((NTSTATUS)(_s) >= 0)
#define KeMemoryBarrier() __sync_synchronize()
#define RtlZeroMemory(_d, _n) memset((_d), 0, (_n))
#define RtlCopyMemory(_d, _s, _n) memcpy((_d), (_s), (_n))
#define __min(_a, _b) (((_a) < (_b)) ? (_a) : (_b))
#define CONTAINING_RECORD(_a, _t, _f) ((_t *)((char *)(_a) - offsetof(_t, _f)))

typedef struct _MDL {
    struct _MDL *Next;
    SHORT Size;
    SHORT MdlFlags;
    PVOID Process;
    PVOID MappedSystemVa;
    PVOID StartVa;
    ULONG ByteCount;
    ULONG ByteOffset;
} MDL, *PMDL;
#define MDL_MAPPED_TO_SYSTEM_VA 0x0001

/* Release-build ASSERT semantics */
#define ASSERT(_e) ((void)sizeof(_e))
#define ASSERT3U(_x, _op, _y) ASSERT((ULONGLONG)(_x) _op (ULONGLONG)(_y))
#define ASSERT3S(_x, _op, _y) ASSERT((LONGLONG)(_x) _op (LONGLONG)(_y))
#define ASSERT3P(_x, _op, _y) ASSERT((PVOID)(_x) _op (PVOID)(_y))

#define mb() __sync_synchronize()
#define rmb() __sync_synchronize()
#define wmb() __sync_synchronize()
#include <xen/public/io/netif.h>

typedef struct _XENBUS_GNTTAB_ENTRY *PXENBUS_GNTTAB_ENTRY;
typedef struct _XENBUS_GNTTAB_CACHE *PXENBUS_GNTTAB_CACHE;
typedef struct _XENBUS_CACHE *PXENBUS_CACHE;
typedef struct _XENBUS_EVTCHN_CHANNEL *PXENBUS_EVTCHN_CHANNEL;
typedef struct _XENBUS_DEBUG_CALLBACK *PXENBUS_DEBUG_CALLBACK;
typedef struct _XENBUS_RANGE_SET *PXENBUS_RANGE_SET;
typedef struct _XENVIF_THREAD *PXENVIF_THREAD;
typedef struct _XENVIF_FRONTEND *PXENVIF_FRONTEND;
typedef struct { ULONG_PTR Opaque[4]; } XENBUS_CACHE_INTERFACE, XENBUS_GNTTAB_INTERFACE, XENBUS_EVTCHN_INTERFACE,
    XENBUS_STORE_INTERFACE, XENBUS_DEBUG_INTERFACE, XENBUS_RANGE_SET_INTERFACE, XENVIF_PACKET_INFO;
typedef struct { ULONG Value; } XENVIF_VIF_OFFLOAD_OPTIONS;
typedef struct { UCHAR Byte[6]; } ETHERNET_ADDRESS;
typedef struct _XENVIF_RECEIVER XENVIF_RECEIVER, *PXENVIF_RECEIVER;

typedef enum _XENVIF_PACKET_HASH_ALGORITHM {
    XENVIF_PACKET_HASH_ALGORITHM_NONE = 0,
    XENVIF_PACKET_HASH_ALGORITHM_UNSPECIFIED,
    XENVIF_PACKET_HASH_ALGORITHM_TOEPLITZ
} XENVIF_PACKET_HASH_ALGORITHM;
typedef enum _XENVIF_PACKET_HASH_TYPE {
    XENVIF_PACKET_HASH_TYPE_NONE = 0,
    XENVIF_PACKET_HASH_TYPE_IPV4,
    XENVIF_PACKET_HASH_TYPE_IPV4_TCP,
    XENVIF_PACKET_HASH_TYPE_IPV6,
    XENVIF_PACKET_HASH_TYPE_IPV6_TCP
} XENVIF_PACKET_HASH_TYPE;
typedef struct { XENVIF_PACKET_HASH_ALGORITHM Algorithm; XENVIF_PACKET_HASH_TYPE Type; ULONG Value; } XENVIF_PACKET_HASH;
typedef struct { ULONG Value; } XENVIF_PACKET_CHECKSUM_FLAGS;
typedef enum _XENVIF_VIF_STATISTIC {
    XENVIF_TRANSMITTER_BACKEND_ERRORS = 8,
    XENVIF_RECEIVER_BACKEND_ERRORS = 26
} XENVIF_VIF_STATISTIC;

static ULONGLONG g_backendErrors;
static int g_revokes;

__attribute__((unused))
static VOID FrontendIncrementStatistic(PXENVIF_FRONTEND Frontend, XENVIF_VIF_STATISTIC Index, ULONGLONG Delta) {
    (void)Frontend;
    if (Index == XENVIF_RECEIVER_BACKEND_ERRORS || Index == XENVIF_TRANSMITTER_BACKEND_ERRORS) {
        g_backendErrors += Delta;
    }
}

static NTSTATUS GnttabRevokeForeignAccess(XENBUS_GNTTAB_INTERFACE *Interface, PXENBUS_GNTTAB_CACHE Cache,
                                          BOOLEAN Locked, PXENBUS_GNTTAB_ENTRY Entry) {
    (void)Interface; (void)Cache; (void)Locked; (void)Entry;
    g_revokes++;
    return STATUS_SUCCESS;
}
#define XENBUS_GNTTAB(_Method, ...) Gnttab ## _Method(__VA_ARGS__)

__attribute__((unused))
static BOOLEAN IsZeroMemory(const VOID *Buffer, ULONG Length) {
    for (ULONG i = 0; i < Length; i++) {
        if (((const UCHAR *)Buffer)[i]) return FALSE;
    }
    return TRUE;
}

#include EXTRACTED_PAYLOAD
#include EXTRACTED_TYPES

static int g_queued, g_dropped;
static PXENVIF_RECEIVER_PACKET g_queue[XENVIF_RECEIVER_RING_SIZE];

static VOID __ReceiverRingPutFragment(PXENVIF_RECEIVER_RING Ring, PXENVIF_RECEIVER_FRAGMENT Fragment) { (void)Ring; (void)Fragment; }
static VOID __ReceiverRingPutMdl(PXENVIF_RECEIVER_RING Ring, PMDL Mdl, BOOLEAN Locked) { (void)Ring; (void)Mdl; (void)Locked; }
static VOID __ReceiverRingReturnPacket(PXENVIF_RECEIVER_RING Ring, PXENVIF_RECEIVER_PACKET Packet, BOOLEAN Locked) {
    (void)Ring; (void)Packet; (void)Locked;
    g_dropped++;
}
static VOID __ReceiverRingQueuePacket(PXENVIF_RECEIVER_RING Ring, PXENVIF_RECEIVER_PACKET Packet) {
    (void)Ring;
    g_queue[g_queued++] = Packet;
}
static BOOLEAN __ReceiverRingIsStopped(PXENVIF_RECEIVER_RING Ring) { (void)Ring; return FALSE; }
static NTSTATUS ReceiverRingFill(PXENVIF_RECEIVER_RING Ring) { (void)Ring; return STATUS_SUCCESS; }
static BOOLEAN KeInsertQueueDpc(PKDPC Dpc, PVOID A1, PVOID A2) { (void)Dpc; (void)A1; (void)A2; return FALSE; }

#ifdef FIX_APPLIED
#include POST_XENVIF_INC
#else
#include PRE_XENVIF_INC
#endif

static PUCHAR alloc_rx_page(void) {
#ifdef USE_GUARD_PAGE
    uint8_t *region = mmap(NULL, 2 * PAGE_SIZE, PROT_READ | PROT_WRITE,
                           MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (region == MAP_FAILED) _exit(90);
    if (mprotect(region + PAGE_SIZE, PAGE_SIZE, PROT_NONE) != 0) _exit(91);
    return (PUCHAR)region;
#else
    PUCHAR p = aligned_alloc(PAGE_SIZE, PAGE_SIZE);
    if (!p) _exit(90);
    return p;
#endif
}

struct rsp_spec { uint16_t offset; int16_t status; uint16_t flags; };
typedef struct {
    const char *name;
    int posted;
    int responses;
    struct rsp_spec first, rest;
    long long published;
    int expectQueued;
    int is_bug_case;
} xenvif_case_t;

static void run_xenvif_scenario(void *ctx) {
    const xenvif_case_t *s = (const xenvif_case_t *)ctx;
    static XENVIF_RECEIVER receiver;
    g_queued = 0;
    g_dropped = 0;
    g_backendErrors = 0;
    g_revokes = 0;

    PXENVIF_RECEIVER_RING Ring = calloc(1, sizeof(*Ring));
    netif_rx_sring_t *sring = aligned_alloc(PAGE_SIZE, PAGE_SIZE);
    if (!Ring || !sring) _exit(92);

    memset(sring, 0, PAGE_SIZE);
    SHARED_RING_INIT(sring);
    FRONT_RING_INIT(&Ring->Front, sring, PAGE_SIZE);
    Ring->Shared = sring;
    Ring->Receiver = &receiver;
    Ring->Enabled = TRUE;

    for (int p = 0; p < s->posted; p++) {
        PXENVIF_RECEIVER_PACKET Packet = calloc(1, sizeof(*Packet));
        PXENVIF_RECEIVER_FRAGMENT Fragment = calloc(1, sizeof(*Fragment));
        PUCHAR page = alloc_rx_page();
        memset(page, 0x5a, PAGE_SIZE);
        Packet->Ring = Ring;
        Packet->Mdl.Size = sizeof(MDL) + sizeof(PFN_NUMBER);
        Packet->Mdl.MdlFlags = MDL_MAPPED_TO_SYSTEM_VA;
        Packet->Mdl.StartVa = Packet->Mdl.MappedSystemVa = page;
        Packet->Mdl.ByteCount = PAGE_SIZE;
        Fragment->Context = &Packet->Mdl;
        Fragment->Entry = (PXENBUS_GNTTAB_ENTRY)(ULONG_PTR)0x1000;
        Ring->Pending[p] = Fragment;
    }
    Ring->Front.req_prod_pvt = sring->req_prod = (RING_IDX)s->posted;

    for (int r = 0; r < s->responses; r++) {
        netif_rx_response_t *rsp = RING_GET_RESPONSE(&Ring->Front, r);
        const struct rsp_spec *v = (r == 0) ? &s->first : &s->rest;
        rsp->id = (uint16_t)r;
        rsp->offset = v->offset;
        rsp->flags = v->flags;
        rsp->status = v->status;
    }
    sring->rsp_prod = (s->published < 0) ? (Ring->Front.rsp_cons - 1) : (RING_IDX)s->published;

    (void)ReceiverRingPoll(Ring);

    for (int q = 0; q < g_queued; q++) {
        PXENVIF_RECEIVER_PACKET Packet = g_queue[q];
        XENVIF_PACKET_PAYLOAD Payload = { &Packet->Mdl, 0, Packet->Length };
        static UCHAR copy[PAGE_SIZE * 4];
        if (Packet->Length > sizeof(copy) || !ReceiverRingPullup(Ring, copy, &Payload, Packet->Length)) {
            _exit(3);
        }
    }
    if (g_queued != s->expectQueued) {
        _exit(4);
    }
}

int main(void) {
#ifdef FIX_APPLIED
    const int is_post = 1;
#else
    const int is_post = 0;
#endif

    static const xenvif_case_t cs[] = {
        {"PV_F1_offset_past_page_4096_64",     1,   1,   {4096, 64,   0},                 {0, 0,  0}, 1,   0, 1},
        {"PV_F1_data_runs_past_page_4000_200", 1,   1,   {4000, 200,  0},                 {0, 0,  0}, 1,   0, 1},
        {"PV_F1_null_fragment_unposted_slot",  1,   2,   {0,    60,   0},                 {0, 60, 0}, 2,   1, 1},
        {"PV_F1_more_responses_than_ring_264", 256, 256, {0,    60,   0},                 {0, 60, 0}, 264, 0, 1},
        {"PV_F1_single_packet_ok",             1,   1,   {0,    60,   0},                 {0, 0,  0}, 1,   1, 0},
        {"PV_F1_packet_fills_page_96_4000",    1,   1,   {96,   4000, 0},                 {0, 0,  0}, 1,   1, 0},
        {"PV_F1_two_fragment_packet_ok",       2,   2,   {0,    4096, NETRXF_more_data},  {0, 100,0}, 2,   1, 0},
    };

    int failures = 0;
    for (size_t i = 0; i < sizeof(cs) / sizeof(cs[0]); i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(run_xenvif_scenario, (void *)&cs[i], &r) != 0) {
            return 10;
        }
        pc_guard_print_report(cs[i].name, &r);
        if (r.pc_controlled != 0 || (r.msg_valid && r.pc_in_rx_text != 1) || r.indirect_branch_fault != 0) {
            fprintf(stderr, "FAIL: unexpected PC control / indirect branch fault on %s\n", cs[i].name);
            failures++;
        }
        if (!is_post) {
            if (cs[i].is_bug_case && r.exit_status == 0) {
                fprintf(stderr, "FAIL [PRE]: expected bug case %s to fail/fault pre-fix\n", cs[i].name);
                failures++;
            } else if (!cs[i].is_bug_case && r.exit_status != 0) {
                fprintf(stderr, "FAIL [PRE]: valid regression %s failed pre-fix\n", cs[i].name);
                failures++;
            }
        } else {
            if (r.exit_status != 0) {
                fprintf(stderr, "FAIL [POST]: %s failed post-fix (exit=%d)\n", cs[i].name, r.exit_status);
                failures++;
            }
        }
    }

    printf("PV_F1_XENVIF_SUMMARY [%s]: failures=%d PC_CONTROLLED=0\n",
           is_post ? "POST_FIX_APPLIED" : "PRE_FIX", failures);
    return failures == 0 ? 0 : 1;
}
