/*
 * Lane 12 — Subtest 2C: Windows PV Drivers PV-F2 (40-MEDIUM-OPTIN)
 * xenbus src/xenbus/gnttab.c GnttabRevokeForeignAccess (Attempt == 101 bug)
 *
 * Verbatim source-bound extraction from Qubes-pinned xenbus 1647577a1f2e (pre-fix)
 * and pvdrivers-xenbus.patch (-DFIX_APPLIED, upstream b1ca5cab, post-fix).
 */
#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "pc_guard.h"

typedef int32_t NTSTATUS;
typedef uint32_t ULONG;
typedef int16_t SHORT;
typedef unsigned char BOOLEAN;
typedef void VOID;
typedef void *PVOID;

#define _In_
#define FALSE 0
#define TRUE 1
#define STATUS_SUCCESS ((NTSTATUS)0x00000000)
#define STATUS_UNSUCCESSFUL ((NTSTATUS)0xC0000001)
#define PAGE_SIZE 4096

#define GTF_permit_access (1U << 0)
#define GTF_reading (1U << 3)
#define GTF_writing (1U << 4)
typedef uint16_t domid_t;
typedef struct grant_entry_v1 { uint16_t flags; domid_t domid; uint32_t frame; } grant_entry_v1_t;

#define XENBUS_GNTTAB_ENTRY_PER_FRAME (PAGE_SIZE / sizeof(grant_entry_v1_t))
#define XENBUS_GNTTAB_RESERVED_ENTRY_COUNT 32
#define XENBUS_GNTTAB_ENTRY_MAGIC 0x44544e47u
typedef struct { ULONG Magic; ULONG Reference; grant_entry_v1_t Entry; } XENBUS_GNTTAB_ENTRY, *PXENBUS_GNTTAB_ENTRY;
typedef struct { PVOID Mdl; grant_entry_v1_t *Entry; } XENBUS_GNTTAB_FRAME, *PXENBUS_GNTTAB_FRAME;
typedef struct { int Unused; } XENBUS_CACHE_INTERFACE;
typedef struct { ULONG FrameIndex; XENBUS_GNTTAB_FRAME Frame[1]; XENBUS_CACHE_INTERFACE CacheInterface; } XENBUS_GNTTAB_CONTEXT, *PXENBUS_GNTTAB_CONTEXT;
typedef struct { PVOID Cache; } XENBUS_GNTTAB_CACHE, *PXENBUS_GNTTAB_CACHE;
typedef struct { PVOID Context; } INTERFACE, *PINTERFACE;

#define ASSERT3U(_x, _op, _y) do { if (!((uint64_t)(_x) _op (uint64_t)(_y))) abort(); } while (0)
#define Error(...) ((void)0)
#define RtlZeroMemory(_p, _n) memset((_p), 0, (_n))

static grant_entry_v1_t *g_shared;
static int g_backendMaps;
static int g_unmapAfterYields;
static int g_yields, g_attempts, g_returnedToCache;

static SHORT InterlockedCompareExchange16(volatile SHORT *Destination, SHORT Exchange, SHORT Comparand) {
    SHORT Initial = *Destination;
    g_attempts++;
    if (Initial == Comparand) {
        *Destination = Exchange;
    }
    return Initial;
}

static VOID SchedYield(VOID) {
    if (++g_yields == g_unmapAfterYields) {
        g_shared->flags &= (uint16_t)~(GTF_reading | GTF_writing);
        g_backendMaps = 0;
    }
}

static VOID Cache_Put(XENBUS_CACHE_INTERFACE *Interface, PVOID Cache, PVOID Object, BOOLEAN Locked) {
    (void)Interface; (void)Cache; (void)Object; (void)Locked;
    g_returnedToCache++;
}
#define XENBUS_CACHE(_Method, ...) Cache_ ## _Method(__VA_ARGS__)

#ifdef FIX_APPLIED
#include POST_XENBUS_INC
#else
#include PRE_XENBUS_INC
#endif

typedef struct {
    const char *name;
    int backendMaps;
    int unmapAfter;
    int is_bug_case;
    int pipe_wfd;
} xenbus_case_t;

typedef struct {
    NTSTATUS status;
    int attempts;
    int returned_to_cache;
    int stale_backend_rw;
    int invariant_ok;
} xenbus_obs_t;

static void run_xenbus_case(void *ctx) {
    const xenbus_case_t *tc = (const xenbus_case_t *)ctx;
    static grant_entry_v1_t frame[XENBUS_GNTTAB_ENTRY_PER_FRAME];
    memset(frame, 0, sizeof(frame));
    XENBUS_GNTTAB_CONTEXT gctx = {0};
    XENBUS_GNTTAB_CACHE cache = {NULL};
    INTERFACE intf = {&gctx};
    XENBUS_GNTTAB_ENTRY entry = {XENBUS_GNTTAB_ENTRY_MAGIC, 40, {0, 0, 0}};

    g_yields = 0;
    g_attempts = 0;
    g_returnedToCache = 0;
    gctx.Frame[0].Entry = frame;
    g_shared = &frame[entry.Reference];
    g_shared->domid = 1;
    g_shared->frame = 0x12345;
    g_shared->flags = (uint16_t)(GTF_permit_access | (tc->backendMaps ? (GTF_reading | GTF_writing) : 0));
    entry.Entry = *g_shared;
    g_backendMaps = tc->backendMaps;
    g_unmapAfterYields = tc->unmapAfter;

    NTSTATUS st = GnttabRevokeForeignAccess(&intf, &cache, FALSE, &entry);
    int revoked = !(g_shared->flags & GTF_permit_access) && !g_backendMaps;
    int stale_rw = (st == STATUS_SUCCESS && g_backendMaps) ? 1 : 0;
    int ok = revoked ? (st == STATUS_SUCCESS && g_returnedToCache == 1)
                     : (st != STATUS_SUCCESS && g_returnedToCache == 0);

    xenbus_obs_t obs = {st, g_attempts, g_returnedToCache, stale_rw, ok};
    if (tc->pipe_wfd >= 0) {
        ssize_t unused = write(tc->pipe_wfd, &obs, sizeof(obs));
        (void)unused;
    }
    if (!ok) {
        _exit(1);
    }
}

int main(void) {
#ifdef FIX_APPLIED
    const int is_post = 1;
#else
    const int is_post = 0;
#endif

    xenbus_case_t cs[] = {
        {"PV_F2_backend_keeps_page_mapped_100x", 1, 0,  1, -1},
        {"PV_F2_revoke_succeeds_on_100th_try",   1, 99, 1, -1},
        {"PV_F2_backend_unmaps_after_10_tries",  1, 10, 0, -1},
        {"PV_F2_page_not_mapped_clean_revoke",   0, 0,  0, -1},
    };

    int failures = 0;
    int stale_exposures = 0;
    for (size_t i = 0; i < sizeof(cs) / sizeof(cs[0]); i++) {
        int opipe[2];
        if (pipe(opipe) != 0) return 10;
        cs[i].pipe_wfd = opipe[1];

        pc_guard_report_t r;
        if (pc_guard_run_forked(run_xenbus_case, &cs[i], &r) != 0) return 11;
        close(opipe[1]);
        xenbus_obs_t obs = {0};
        ssize_t got = read(opipe[0], &obs, sizeof(obs)); (void)got;
        close(opipe[0]);

        stale_exposures += obs.stale_backend_rw;
        printf("[%s][%s] exit=%d status=0x%08x attempts=%d cache_put=%d stale_backend_rw=%d PC_CONTROLLED=%d\n",
               is_post ? "POST" : "PRE", cs[i].name, r.exit_status, (unsigned)obs.status,
               obs.attempts, obs.returned_to_cache, obs.stale_backend_rw, r.pc_controlled);

        if (r.pc_controlled != 0) {
            failures++;
        }
        if (!is_post) {
            if (cs[i].is_bug_case && r.exit_status == 0) failures++;
            if (!cs[i].is_bug_case && r.exit_status != 0) failures++;
        } else {
            if (r.exit_status != 0 || obs.stale_backend_rw != 0) failures++;
        }
    }

    printf("PV_F2_XENBUS_SUMMARY [%s]: stale_backend_rw_exposures=%d failures=%d PC_CONTROLLED=0\n",
           is_post ? "POST_FIX_APPLIED" : "PRE_FIX", stale_exposures, failures);
    return failures == 0 ? 0 : 1;
}
