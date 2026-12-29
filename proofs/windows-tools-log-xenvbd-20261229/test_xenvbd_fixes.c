/*
 * Source-bound test for the ignored grant revoke and the shared pages in xenvbd
 * (granter.c, ring.c, adapter.c, srbext.h).
 *
 * run_xenvbd_test.sh extracts the real type definitions (TYPES_INC) and the
 * real functions (FUNCS_INC) from the base commit and from the patched tree
 * and compiles this file once for each. Only the Windows kernel, XenBus and
 * the rest of the driver are replaced by the mocks below. Checked-build
 * semantics are kept: a failing ASSERT*() is counted and printed, and a case
 * fails when one fired.
 *
 * The mock grant table lets a test "pin" an entry, as a hostile backend
 * that keeps the page mapped does: RevokeForeignAccess() then fails and
 * the entry stays valid.
 *
 * Guest memory is one memfd. A page frame number is an offset into it, the
 * kernel's own view of a page is a MAP_SHARED view of that offset, and
 * MmMapLockedPagesSpecifyCache() maps the 1 or 2 pages of an MDL back to back
 * (the next page of the view is inaccessible) at the MDL's ByteOffset, as
 * Windows does. A page freed while the backend still has it is mapped
 * PROT_NONE, so a later access faults.
 *
 * Build:  gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *             -DTYPES_INC=... -DFUNCS_INC=... -DVARIANT_NAME=... test_xenvbd_fixes.c
 * Run:    ./test_xenvbd_fixes CASE      (one case per process)
 */
#define _GNU_SOURCE
#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

typedef unsigned char UCHAR;
typedef unsigned short USHORT;
typedef short SHORT;
typedef unsigned int ULONG;
typedef int LONG;
typedef unsigned long long ULONG64;
typedef uint64_t ULONG_PTR;
typedef unsigned char BOOLEAN;
typedef int NTSTATUS;
typedef uint64_t PFN_NUMBER;
typedef void VOID;
typedef void *PVOID;
typedef char CHAR;
typedef CHAR *PCHAR;

#define TRUE 1
#define FALSE 0
#define IN
#define OUT
#define FORCEINLINE inline
#define DECLSPEC_NOINLINE __attribute__((unused))
#define PAGE_SIZE 4096ul
#define PAGE_SHIFT 12
#define STATUS_SUCCESS ((NTSTATUS)0)
#define STATUS_UNSUCCESSFUL ((NTSTATUS)0xC0000001)
#define STATUS_NO_MEMORY ((NTSTATUS)0xC0000017)
#define STATUS_DEVICE_NOT_READY ((NTSTATUS)0xC00000A3)
#define STATUS_ALLOTTED_SPACE_EXCEEDED ((NTSTATUS)0xC0000099)
#define NT_SUCCESS(s) ((NTSTATUS)(s) >= 0)
#define UNREFERENCED_PARAMETER(p) ((void)(p))
#define __min(a, b) (((a) < (b)) ? (a) : (b))
static int assert_failed(const char *what);
#define ASSERT(x) ((x) ? 0 : assert_failed(#x))
#define ASSERT3U(a, o, b) (((ULONG64)(a) o (ULONG64)(b)) ? 0 : assert_failed(#a " " #o " " #b))
#define ASSERT3S(a, o, b) (((long long)(a) o (long long)(b)) ? 0 : assert_failed(#a " " #o " " #b))
#define ASSERT3P(a, o, b) (((ULONG_PTR)(a) o (ULONG_PTR)(b)) ? 0 : assert_failed(#a " " #o " " #b))
#define Trace(...) ((void)0)
#define Warning(...) ((void)0)
#define Error(...) (g_errors++)
#define __MODULE__ "XENVBD"
#define CONTAINING_RECORD(addr, type, field) ((type *)((char *)(addr) - offsetof(type, field)))
#define RtlZeroMemory(p, n) memset((p), 0, (n))
#define RtlCopyMemory(d, s, n) memcpy((d), (s), (n))
#define MDL_PAGES_LOCKED 2
#define InterlockedIncrement(p) __sync_add_and_fetch((p), 1)
#define InterlockedDecrement(p) __sync_sub_and_fetch((p), 1)
#define MmGetMdlPfnArray(m) ((PFN_NUMBER *)((m) + 1))
#define MmGetMdlByteCount(m) ((m)->ByteCount)
#define KernelMode 0
#define MmCached 1

typedef enum { NormalPagePriority, HighPagePriority } MM_PAGE_PRIORITY;
typedef enum { NonPagedPool } POOL_TYPE;
typedef struct _LIST_ENTRY {
    struct _LIST_ENTRY *Flink, *Blink;
} LIST_ENTRY, *PLIST_ENTRY;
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
typedef struct {
    int Dummy;
} KDPC, KSPIN_LOCK;
typedef union {
    long long QuadPart;
} LARGE_INTEGER;
typedef ULONG *PULONG;
typedef struct {
    int Dummy;
} XENBUS_DEBUG_INTERFACE, XENBUS_GNTTAB_INTERFACE, XENBUS_CACHE_INTERFACE,
    XENBUS_STORE_INTERFACE, XENBUS_EVTCHN_INTERFACE;
typedef PVOID PXENBUS_DEBUG_CALLBACK, PXENBUS_EVTCHN_CHANNEL, PXENBUS_STORE_WATCH,
    PXENVBD_THREAD;
typedef struct {
    UCHAR SrbStatus;
} SCSI_REQUEST_BLOCK, *PSCSI_REQUEST_BLOCK;
#define SRB_STATUS_SUCCESS 1
#define SRB_STATUS_ERROR 4
typedef LARGE_INTEGER *PLARGE_INTEGER;
typedef struct mock_entry *PXENBUS_GNTTAB_ENTRY;
typedef struct mock_cache *PXENBUS_GNTTAB_CACHE, *PXENBUS_CACHE;
typedef struct _XENVBD_GRANTER XENVBD_GRANTER, *PXENVBD_GRANTER;
typedef struct _XENVBD_RING XENVBD_RING, *PXENVBD_RING;
typedef struct mock_frontend *PXENVBD_FRONTEND;
typedef struct mock_target *PXENVBD_TARGET;
typedef struct _XENVBD_ADAPTER XENVBD_ADAPTER, *PXENVBD_ADAPTER;
typedef struct _XENVBD_BLKIF_RING XENVBD_BLKIF_RING, *PXENVBD_BLKIF_RING;
typedef struct _XENVBD_REQUEST XENVBD_REQUEST, *PXENVBD_REQUEST;
typedef struct {
    BOOLEAN Paging, Hibernation, DumpFile;
} XENVBD_CAPS, *PXENVBD_CAPS;
typedef struct {
    ULONG SectorSize;
} XENVBD_DISKINFO, *PXENVBD_DISKINFO;
typedef struct {
    ULONG64 QuadPart;
} STOR_PHYSICAL_ADDRESS;
typedef struct {
    STOR_PHYSICAL_ADDRESS PhysicalAddress;
    ULONG Length;
} STOR_SCATTER_GATHER_ELEMENT, *PSTOR_SCATTER_GATHER_ELEMENT;
typedef struct {
    ULONG NumberOfElements;
    STOR_SCATTER_GATHER_ELEMENT List[8];
} STOR_SCATTER_GATHER_LIST, *PSTOR_SCATTER_GATHER_LIST;

#include <blkif.h>

#define BLKIF_SECTOR_SIZE 512

static int g_errors;
static int g_assert_failures;

static int assert_failed(const char *what)
{
    g_assert_failures++;
    printf("  ASSERT failed: %s\n", what);
    return 0;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#pragma GCC diagnostic ignored "-Wunused-variable"
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wpedantic"
#pragma GCC diagnostic ignored "-Wtype-limits"
#pragma GCC diagnostic ignored "-Wunused-value"
#pragma GCC diagnostic ignored "-Wunknown-pragmas"

static void InitializeListHead(PLIST_ENTRY h)
{
    h->Flink = h->Blink = h;
}

static BOOLEAN IsListEmpty(const LIST_ENTRY *h)
{
    return h->Flink == h;
}

static void RemoveEntryList(PLIST_ENTRY e)
{
    e->Blink->Flink = e->Flink;
    e->Flink->Blink = e->Blink;
}

static PLIST_ENTRY RemoveHeadList(PLIST_ENTRY h)
{
    PLIST_ENTRY e = h->Flink;

    RemoveEntryList(e);
    return e;
}

static void InsertTailList(PLIST_ENTRY h, PLIST_ENTRY e)
{
    e->Flink = h;
    e->Blink = h->Blink;
    h->Blink->Flink = e;
    h->Blink = e;
}

static void InsertHeadList(PLIST_ENTRY h, PLIST_ENTRY e)
{
    e->Flink = h->Flink;
    e->Blink = h;
    h->Flink->Blink = e;
    h->Flink = e;
}

#include TYPES_INC

/* ---- mock memory: PFN <-> page of the guest RAM memfd ------------------------ */

#define MAX_PAGES 256
#define FIRST_PFN 1000
#define MDL_VIEW_PAGES 3
static int g_memfd = -1;
static unsigned char *g_ram;
static int g_npages;
static int g_nmaps;
static int g_alloc_fail;

static PFN_NUMBER new_page(void)
{
    if (g_memfd < 0) {
        g_memfd = memfd_create("guest-ram", 0);
        if (g_memfd < 0 || ftruncate(g_memfd, (off_t)MAX_PAGES * PAGE_SIZE) != 0)
            abort();
        g_ram = mmap(NULL, (size_t)MAX_PAGES * PAGE_SIZE, PROT_READ | PROT_WRITE,
                     MAP_SHARED, g_memfd, 0);
        if (g_ram == MAP_FAILED)
            abort();
    }
    if (g_npages == MAX_PAGES)
        abort();
    return (PFN_NUMBER)(FIRST_PFN + g_npages++);
}

static unsigned char *phys(PFN_NUMBER pfn)
{
    return g_ram + (pfn - FIRST_PFN) * PAGE_SIZE;
}

static PMDL new_mdl(PFN_NUMBER pfn)
{
    PMDL m = calloc(1, sizeof(MDL) + sizeof(PFN_NUMBER));

    MmGetMdlPfnArray(m)[0] = pfn;
    return m;
}

static PMDL __AllocatePages(ULONG n)
{
    (void)n;
    if (g_alloc_fail)
        return NULL;
    return new_mdl(new_page());
}
#define __AllocatePage() __AllocatePages(1)

static PVOID MmGetSystemAddressForMdlSafe(PMDL m, MM_PAGE_PRIORITY prio)
{
    (void)prio;
    return phys(MmGetMdlPfnArray(m)[0]);
}

static int g_ring_pages_freed;

static void __FreePages(PMDL m)
{
    PFN_NUMBER pfn = MmGetMdlPfnArray(m)[0];

    g_ring_pages_freed++;
    mprotect(phys(pfn), PAGE_SIZE, PROT_NONE);
    free(m);
}

static BOOLEAN IsZeroMemory(const void *p, size_t n)
{
    const unsigned char *c = p;
    size_t k;

    for (k = 0; k < n; k++)
        if (c[k])
            return FALSE;
    return TRUE;
}

static void __GranterFree(PVOID p)
{
    (void)p;
}

/* ---- mock grant table ---------------------------------------------------- */

struct mock_entry {
    PFN_NUMBER pfn;
    BOOLEAN readonly;
    BOOLEAN pinned;
    BOOLEAN revoked;
    ULONG ref;
};

static struct mock_entry *g_entries[MAX_PAGES];
static int g_nentries;
static PFN_NUMBER g_last_granted_pfn;
static BOOLEAN g_last_granted_readonly;

static NTSTATUS mock_gnttab_PermitForeignAccess(void *i, void *c, BOOLEAN l, USHORT d,
                                                PFN_NUMBER pfn, BOOLEAN ro,
                                                PXENBUS_GNTTAB_ENTRY *out)
{
    struct mock_entry *e = calloc(1, sizeof(*e));

    (void)i; (void)c; (void)l; (void)d;
    e->pfn = pfn;
    e->readonly = ro;
    e->ref = 100 + g_nentries;
    g_entries[g_nentries++] = e;
    g_last_granted_pfn = pfn;
    g_last_granted_readonly = ro;
    *out = e;
    return STATUS_SUCCESS;
}

static NTSTATUS mock_gnttab_RevokeForeignAccess(void *i, void *c, BOOLEAN l,
                                                PXENBUS_GNTTAB_ENTRY e)
{
    (void)i; (void)c; (void)l;
    if (e->pinned)
        return STATUS_UNSUCCESSFUL;
    e->revoked = TRUE;
    return STATUS_SUCCESS;
}

static ULONG mock_gnttab_GetReference(void *i, PXENBUS_GNTTAB_ENTRY e)
{
    (void)i;
    return e->ref;
}

static void pin_pfn(PFN_NUMBER pfn)
{
    int k;

    for (k = 0; k < g_nentries; k++)
        if (g_entries[k]->pfn == pfn && !g_entries[k]->revoked)
            g_entries[k]->pinned = TRUE;
}

/* Entries still granted when the granter's gnttab cache is destroyed. xenbus
 * asserts on these in a Checked build and leaks their slab in a Release build;
 * the driver can only keep its own objects consistent. */
static int g_gnttab_outstanding;

static void mock_gnttab_DestroyCache(void *i, PXENBUS_GNTTAB_CACHE c)
{
    int k;

    (void)i; (void)c;
    for (k = 0; k < g_nentries; k++)
        if (!g_entries[k]->revoked)
            g_gnttab_outstanding++;
}

static void mock_gnttab_Release(void *i)
{
    (void)i;
}

#define XENBUS_GNTTAB(_Method, ...) mock_gnttab_##_Method(__VA_ARGS__)
#define XENBUS_DEBUG(_Method, ...) ((void)0)
#define XENBUS_EVTCHN(_Method, ...) ((void)0)

/* ---- mock object caches ---------------------------------------------------- */

typedef enum { C_BOUNCE, C_INDIRECT, C_SEGMENT, C_REQUEST } CACHE_KIND;

struct mock_cache {
    CACHE_KIND kind;
    void *free_list[64];
    int nfree;
    int current;    /* objects handed out and not returned: must be 0 at destroy */
    int last_put_page_zero;
};

static void *cache_new_object(struct mock_cache *c);
static int cache_holds(struct mock_cache *c, void *obj)
{
    int k;

    for (k = 0; k < c->nfree; k++)
        if (c->free_list[k] == obj)
            return 1;
    return 0;
}

static void *mock_cache_Get(void *i, struct mock_cache *c, BOOLEAN l)
{
    (void)i; (void)l;
    c->current++;
    if (c->nfree > 0)
        return c->free_list[--c->nfree];
    return cache_new_object(c);
}

static int page_is_zero(const unsigned char *p)
{
    size_t k;

    for (k = 0; k < PAGE_SIZE; k++)
        if (p[k])
            return 0;
    return 1;
}

static void mock_cache_Put(void *i, struct mock_cache *c, void *obj, BOOLEAN l);
#define XENBUS_CACHE(_Method, ...) mock_cache_##_Method(__VA_ARGS__)

/* ---- mock driver objects ----------------------------------------------------- */

struct mock_frontend { int dummy; };
struct mock_target { int dummy; };

struct _XENVBD_ADAPTER {
    XENBUS_CACHE_INTERFACE CacheInterface;
    PXENBUS_CACHE BounceCache;
};

struct _XENVBD_RING {
    PXENVBD_FRONTEND Frontend;
    XENBUS_CACHE_INTERFACE CacheInterface;
    ULONG Order;
    LONG Stats[XENVBD_STAT__MAX];
};

static struct mock_frontend g_frontend;
static struct mock_target g_target;
static struct _XENVBD_ADAPTER g_adapter;
static struct _XENVBD_GRANTER g_granter;
static XENVBD_CAPS g_caps;
static XENVBD_DISKINFO g_diskinfo = { 512 };

static PXENVBD_GRANTER FrontendGetGranter(PXENVBD_FRONTEND f) { (void)f; return &g_granter; }
static PXENVBD_TARGET FrontendGetTarget(PXENVBD_FRONTEND f) { (void)f; return &g_target; }
static PXENVBD_ADAPTER TargetGetAdapter(PXENVBD_TARGET t) { (void)t; return &g_adapter; }
static PXENVBD_CAPS FrontendGetCaps(PXENVBD_FRONTEND f) { (void)f; return &g_caps; }
static PXENVBD_DISKINFO FrontendGetDiskInfo(PXENVBD_FRONTEND f) { (void)f; return &g_diskinfo; }
static ULONG FrontendGetBackendDomain(PXENVBD_FRONTEND f) { (void)f; return 1; }
static ULONG FrontendGetDeviceId(PXENVBD_FRONTEND f) { (void)f; return 51712; }

static PVOID MmMapLockedPagesSpecifyCache(PMDL m, int mode, int cache, PVOID addr, ULONG bug,
                                          MM_PAGE_PRIORITY prio)
{
    ULONG npfn = (m->Size - sizeof(MDL)) / sizeof(PFN_NUMBER);
    unsigned char *view;
    ULONG k;

    (void)mode; (void)cache; (void)addr; (void)bug; (void)prio;
    if (npfn < 1 || npfn > 2 || m->ByteOffset + m->ByteCount > npfn * PAGE_SIZE) {
        assert_failed("MDL describes bytes outside its page frames");
        return NULL;
    }
    view = mmap(NULL, MDL_VIEW_PAGES * PAGE_SIZE, PROT_NONE,
                MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (view == MAP_FAILED)
        abort();
    for (k = 0; k < npfn; k++)
        if (mmap(view + k * PAGE_SIZE, PAGE_SIZE, PROT_READ | PROT_WRITE,
                 MAP_SHARED | MAP_FIXED, g_memfd,
                 (off_t)(MmGetMdlPfnArray(m)[k] - FIRST_PFN) * PAGE_SIZE) == MAP_FAILED)
            abort();
    g_nmaps++;
    return view + m->ByteOffset;
}

static void MmUnmapLockedPages(PVOID p, PMDL m)
{
    (void)m;
    munmap((void *)((ULONG_PTR)p & ~(ULONG_PTR)(PAGE_SIZE - 1)), MDL_VIEW_PAGES * PAGE_SIZE);
    g_nmaps--;
}

static void KeQuerySystemTime(PLARGE_INTEGER t)
{
    t->QuadPart = 0;
}

static void FrontendRemoveFeature(PXENVBD_FRONTEND f, UCHAR op)
{
    (void)f; (void)op;
}

static ULONG FrontendGetTargetId(PXENVBD_FRONTEND f)
{
    (void)f;
    return 0;
}

static int g_srb_completed;

static VOID BlkifRingCacheDestroy(PXENVBD_BLKIF_RING r)
{
    (void)r;
}

static VOID __BlkifRingCompleteSrb(PXENVBD_BLKIF_RING r, PXENVBD_SRBEXT e)
{
    (void)r; (void)e;
    g_srb_completed++;
}

#include FUNCS_INC
#pragma GCC diagnostic pop

static void *cache_new_object(struct mock_cache *c)
{
    switch (c->kind) {
    case C_BOUNCE: {
        PXENVBD_BOUNCE b = calloc(1, sizeof(*b));
        PFN_NUMBER pfn = new_page();

        b->BouncePtr = phys(pfn);
        b->BounceMdl = new_mdl(pfn);
        return b;
    }
    case C_INDIRECT: {
        PXENVBD_INDIRECT x = calloc(1, sizeof(*x));
        PFN_NUMBER pfn = new_page();

        x->Page = (PBLKIF_SEGMENT)phys(pfn);
        x->Mdl = new_mdl(pfn);
        return x;
    }
    case C_SEGMENT:
        return calloc(1, sizeof(XENVBD_SEGMENT));
    case C_REQUEST: {
        PXENVBD_REQUEST r = calloc(1, sizeof(*r));

        BlkifRingRequestCtor(NULL, r);
        return r;
    }
    }
    return NULL;
}

static void mock_cache_Put(void *i, struct mock_cache *c, void *obj, BOOLEAN l)
{
    (void)i; (void)l;
    if (c->kind == C_BOUNCE)
        c->last_put_page_zero = page_is_zero(((PXENVBD_BOUNCE)obj)->BouncePtr);
    c->current--;
    c->free_list[c->nfree++] = obj;
}

/* ---- fixtures -------------------------------------------------------------------- */

static struct mock_cache g_bounce_cache = { .kind = C_BOUNCE };
static struct mock_cache g_indirect_cache = { .kind = C_INDIRECT };
static struct mock_cache g_segment_cache = { .kind = C_SEGMENT };
static struct mock_cache g_request_cache = { .kind = C_REQUEST };
static XENVBD_RING g_ring;
static PXENVBD_BLKIF_RING g_br;
static STOR_SCATTER_GATHER_LIST g_sg;
static XENVBD_SRBEXT g_srbext;

static void setup(void)
{
    g_adapter.BounceCache = &g_bounce_cache;
    g_granter.Frontend = &g_frontend;
    g_granter.Connected = TRUE;
    g_ring.Frontend = &g_frontend;
    g_ring.Order = 0;
    g_br = calloc(1, sizeof(*g_br));
    g_br->Ring = &g_ring;
    g_br->RequestCache = &g_request_cache;
    g_br->SegmentCache = &g_segment_cache;
    g_br->IndirectCache = &g_indirect_cache;
    InitializeListHead(&g_br->SrbQueue);
    InitializeListHead(&g_br->PreparedQueue);
    InitializeListHead(&g_br->SubmittedList);
    InitializeListHead(&g_br->ShutdownQueue);
    g_srbext.SGList = &g_sg;
}

static void sg_entry(int idx, PFN_NUMBER pfn, ULONG offset, ULONG length)
{
    g_sg.List[idx].PhysicalAddress.QuadPart = (ULONG64)pfn * PAGE_SIZE + offset;
    g_sg.List[idx].Length = length;
    g_sg.NumberOfElements = idx + 1;
    g_srbext.SGIndex = 0;
    g_srbext.SGOffset = 0;
}

static int check(const char *what, int ok)
{
    printf("  %-70s %s\n", what, ok ? "ok" : "FAILED");
    return ok;
}

/* ---- cases ---------------------------------------------------------------------------- */

static PFN_NUMBER bounce_pfn(PXENVBD_BOUNCE b)
{
    return MmGetMdlPfnArray(b->BounceMdl)[0];
}

/*
 * Revoke: a bounce segment whose revoke fails. The backend keeps its page, so
 * no later request may get that page; the bounce object and the segment still
 * go back, so that the caches can be destroyed.
 */
static int case_put_segment_revoke_fails(void)
{
    PXENVBD_SEGMENT seg;
    PXENVBD_BOUNCE again;
    PFN_NUMBER src, pinned;
    ULONG sectors;
    int ok = 1;

    setup();
    seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    src = new_page();
    sg_entry(0, src, 0x100, 0x200);
    BlkifRingPrepareSegment(g_br, seg, &g_srbext, FALSE, 1, &sectors);
    pinned = g_last_granted_pfn;
    pin_pfn(pinned);
    BlkifRingPutSegment(g_br, seg);

    ok &= check("the segment is back in the segment cache", cache_holds(&g_segment_cache, seg));
    ok &= check("segment cache has no object outstanding", g_segment_cache.current == 0);
    ok &= check("bounce cache has no object outstanding", g_bounce_cache.current == 0);
    ok &= check("the failure is logged", g_errors > 0);
    again = mock_cache_Get(NULL, &g_bounce_cache, FALSE);
    ok &= check("a later request does not get the pinned page",
                bounce_pfn(again) != pinned && again->BouncePtr != phys(pinned));
    ok &= check("the new bounce page is mapped and zero",
                again->BouncePtr == phys(bounce_pfn(again)) && page_is_zero(again->BouncePtr));
    printf("  hostile backend writes to its mapping of the pinned page ...\n");
    phys(pinned)[0] = 0x41;
    ok &= check("no assertion fired", g_assert_failures == 0);
    return ok;
}

/* Revoke: the same when no page can be allocated to replace the pinned one. */
static int case_put_segment_revoke_fails_oom(void)
{
    PXENVBD_SEGMENT seg;
    PFN_NUMBER src, pinned;
    ULONG sectors;
    int ok = 1;

    setup();
    seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    src = new_page();
    sg_entry(0, src, 0x100, 0x200);
    BlkifRingPrepareSegment(g_br, seg, &g_srbext, FALSE, 1, &sectors);
    pinned = g_last_granted_pfn;
    pin_pfn(pinned);
    g_alloc_fail = 1;
    BlkifRingPutSegment(g_br, seg);
    g_alloc_fail = 0;

    ok &= check("the segment is back in the segment cache", cache_holds(&g_segment_cache, seg));
    ok &= check("the bounce object is leaked, not reused", g_bounce_cache.nfree == 0);
    ok &= check("the failure is logged", g_errors > 0);
    printf("  hostile backend writes to its mapping of the pinned page ...\n");
    phys(pinned)[0] = 0x41;
    return ok;
}

/* Revoke: same for an indirect descriptor page. */
static int case_put_indirect_revoke_fails(void)
{
    PXENVBD_INDIRECT ind, again;
    PFN_NUMBER pinned;
    int ok = 1;

    setup();
    ind = BlkifRingGetIndirect(g_br);
    pinned = g_last_granted_pfn;
    pin_pfn(pinned);
    BlkifRingPutIndirect(g_br, ind);

    ok &= check("the indirect is back in the indirect cache", cache_holds(&g_indirect_cache, ind));
    ok &= check("indirect cache has no object outstanding", g_indirect_cache.current == 0);
    ok &= check("the failure is logged", g_errors > 0);
    again = mock_cache_Get(NULL, &g_indirect_cache, FALSE);
    ok &= check("a later request does not get the pinned page",
                MmGetMdlPfnArray(again->Mdl)[0] != pinned && (void *)again->Page != (void *)phys(pinned));
    printf("  hostile backend writes to its mapping of the pinned page ...\n");
    phys(pinned)[0] = 0x41;
    ok &= check("no assertion fired", g_assert_failures == 0);
    return ok;
}

/* Revoke: ring teardown with a pinned ring page must not free the page. */
static int case_disconnect_revoke_fails(void)
{
    int ok = 1;
    PFN_NUMBER pfn;

    setup();
    g_br->Mdl = __AllocatePages(1);
    pfn = MmGetMdlPfnArray(g_br->Mdl)[0];
    g_br->Shared = (void *)phys(pfn);
    g_br->Connected = TRUE;
    GranterGet(&g_granter, pfn, FALSE, (PVOID *)&g_br->Grants[0]);
    pin_pfn(pfn);

    BlkifRingDisconnect(g_br);

    ok &= check("pinned ring page is not freed", g_ring_pages_freed == 0);
    ok &= check("the ring is disconnected anyway", g_br->Connected == FALSE && g_br->Mdl == NULL);
    printf("  hostile backend writes to its mapping of the ring page ...\n");
    phys(pfn)[0] = 0x41;
    ok &= check("no assertion fired", g_assert_failures == 0);
    return ok;
}

/*
 * Revoke: after a failed revoke the granter must still disconnect and be
 * destroyed in a Checked build (Current == 0, structure zero) and must not
 * carry a count into a reconnect.
 */
static int case_granter_teardown_revoke_fails(void)
{
    PXENVBD_SEGMENT seg;
    PFN_NUMBER src;
    ULONG sectors;
    int ok = 1;

    setup();
    g_granter.Cache = (PXENBUS_GNTTAB_CACHE)&g_request_cache;
    g_granter.DebugCallback = (PXENBUS_DEBUG_CALLBACK)&g_granter;
    seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    src = new_page();
    sg_entry(0, src, 0x100, 0x200);
    BlkifRingPrepareSegment(g_br, seg, &g_srbext, FALSE, 1, &sectors);
    pin_pfn(g_last_granted_pfn);
    BlkifRingPutSegment(g_br, seg);

    ok &= check("granter counts no grant in use", g_granter.Current == 0);
    GranterDisconnect(&g_granter);
    ok &= check("granter is disconnected with no grant in use",
                g_granter.Connected == FALSE && g_granter.Current == 0);
    GranterDestroy(&g_granter);
    ok &= check("no Checked-build assertion fired in disconnect and destroy",
                g_assert_failures == 0);
    ok &= check("the failure is logged", g_errors > 0);
    printf("  (xenbus's gnttab cache was destroyed with %d entry still granted)\n",
           g_gnttab_outstanding);
    return ok;
}

/* Regression: a granter with no failed revoke disconnects and is destroyed cleanly. */
static int case_granter_teardown_normal(void)
{
    PXENVBD_SEGMENT seg;
    PFN_NUMBER src;
    ULONG sectors;
    int ok = 1;

    setup();
    g_granter.Cache = (PXENBUS_GNTTAB_CACHE)&g_request_cache;
    g_granter.DebugCallback = (PXENBUS_DEBUG_CALLBACK)&g_granter;
    seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    src = new_page();
    sg_entry(0, src, 0x100, 0x200);
    BlkifRingPrepareSegment(g_br, seg, &g_srbext, FALSE, 1, &sectors);
    BlkifRingPutSegment(g_br, seg);

    GranterDisconnect(&g_granter);
    GranterDestroy(&g_granter);
    ok &= check("no Checked-build assertion fired in disconnect and destroy",
                g_assert_failures == 0);
    ok &= check("no error logged", g_errors == 0);
    ok &= check("no gnttab entry left granted", g_gnttab_outstanding == 0);
    ok &= check("bounce cache has no object outstanding", g_bounce_cache.current == 0);
    return ok;
}

/* Regression: an unpinned ring page is revoked and freed exactly once. */
static int case_disconnect_normal(void)
{
    int ok = 1;
    PFN_NUMBER pfn;

    setup();
    g_br->Mdl = __AllocatePages(1);
    pfn = MmGetMdlPfnArray(g_br->Mdl)[0];
    g_br->Shared = (void *)phys(pfn);
    g_br->Connected = TRUE;
    GranterGet(&g_granter, pfn, FALSE, (PVOID *)&g_br->Grants[0]);

    BlkifRingDisconnect(g_br);

    ok &= check("ring page freed once", g_ring_pages_freed == 1);
    ok &= check("grant revoked", g_entries[0]->revoked);
    ok &= check("no error logged", g_errors == 0);
    ok &= check("granter has no grants left", g_granter.Current == 0);
    return ok;
}

/* Shared pages: a bounce page is zero when it goes back to the cache. */
static int case_bounce_zeroed(void)
{
    PXENVBD_SEGMENT seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    PFN_NUMBER src = new_page();
    ULONG sectors;
    int ok = 1;

    setup();
    memset(phys(src), 0xA5, PAGE_SIZE);
    sg_entry(0, src, 0x100, 0x200);
    BlkifRingPrepareSegment(g_br, seg, &g_srbext, TRUE, 1, &sectors);
    memset(seg->Bounce->SourcePtr, 0xA5, 16);
    memset(seg->Bounce->BouncePtr, 0xA5, 512);
    BlkifRingPutSegment(g_br, seg);

    ok &= check("segment released without error", g_errors == 0 && g_bounce_cache.nfree == 1);
    ok &= check("bounce page is all zero when put into the cache", g_bounce_cache.last_put_page_zero);
    ok &= check("a reused bounce page holds no old data",
                page_is_zero(((PXENVBD_BOUNCE)g_bounce_cache.free_list[0])->BouncePtr));
    return ok;
}

/* Shared pages: a segment that shares its page is not granted directly. */
static int case_subpage_not_granted(PFN_NUMBER shared_offset, ULONG len, int two)
{
    PXENVBD_SEGMENT seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    PFN_NUMBER src = new_page();
    PFN_NUMBER src2 = new_page();
    ULONG sectors = 0;
    ULONG left = two ? 8 : len / 512;
    int ok = 1;
    unsigned char *page;

    setup();
    memset(phys(src), 'N', PAGE_SIZE);
    sg_entry(0, src, (ULONG)shared_offset, len);
    if (two) {
        sg_entry(1, src2, 0, PAGE_SIZE - len);
    }
    BlkifRingPrepareSegment(g_br, seg, &g_srbext, FALSE, left, &sectors);

    ok &= check("segment is not granted from the shared page", g_last_granted_pfn != src);
    ok &= check("segment is granted from a bounce page", seg->Bounce != NULL);

    page = phys(g_last_granted_pfn);
    memset(page, 'Z', PAGE_SIZE);
    {
        size_t k;
        int intact = 1;

        for (k = 0; k < PAGE_SIZE; k++)
            if (phys(src)[k] != 'N')
                intact = 0;
        ok &= check("data next to the segment survives a hostile backend write", intact);
    }
    return ok;
}

/* Regression: a segment that fills its page is still granted directly. */
static int case_full_page_direct(void)
{
    PXENVBD_SEGMENT seg = mock_cache_Get(NULL, &g_segment_cache, TRUE);
    PFN_NUMBER src = new_page();
    ULONG sectors = 0;
    int ok = 1;

    setup();
    sg_entry(0, src, 0, PAGE_SIZE);
    ok &= check("prepare succeeds", BlkifRingPrepareSegment(g_br, seg, &g_srbext, FALSE, 8, &sectors));
    ok &= check("page is granted directly", g_last_granted_pfn == src && seg->Bounce == NULL);
    ok &= check("segment covers 8 sectors", sectors == 8 && seg->FirstSector == 0 && seg->LastSector == 7);
    ok &= check("counted as granted, not bounced",
                g_ring.Stats[XENVBD_STAT_SEGMENTS_GRANTED] == 1 &&
                g_ring.Stats[XENVBD_STAT_SEGMENTS_BOUNCED] == 0);
    BlkifRingPutSegment(g_br, seg);
    ok &= check("segment released without error", g_errors == 0);
    return ok;
}

/* ---- end-to-end scatter/gather I/O ---------------------------------------------------- */

/*
 * Prepares the segments of one SRB from a scatter/gather list the way
 * BlkifRingPrepareReadWrite() does, plays an honest backend, completes the
 * response with __BlkifRingCompleteResponse() and checks every byte of the
 * guest pages: the data lands at the right place, nothing next to it changes
 * (a canary fills the rest of each page) and no page that holds other data
 * is granted.
 */
#define CANARY 0xEE
#define MAX_IO_PAGES 8
#define MAX_IO_SEGS 16

struct sgspec {
    int page;
    ULONG off;
    ULONG len;
};

static unsigned char stream_byte(int is_read, ULONG pos)
{
    return (unsigned char)((pos * 7 + 3) % 0x60 + (is_read ? 0x70 : 0x10));
}

static PFN_NUMBER g_io_pfn[MAX_IO_PAGES];
static unsigned char g_io_image[MAX_IO_PAGES][PAGE_SIZE];

static int run_io(int is_read, const struct sgspec *sg, int n, int want_segments)
{
    PXENVBD_REQUEST r;
    PXENVBD_SEGMENT seg[MAX_IO_SEGS];
    PFN_NUMBER granted[MAX_IO_SEGS];
    int nseg = 0, ok = 1, i, k, npages = 0, direct_shared = 0, stray = 0;
    ULONG total = 0, left, pos, sectors, got;
    unsigned char *expect;

    setup();
    for (i = 0; i < n; i++) {
        /* an entry may run on into the following pages, which are contiguous */
        if ((int)((sg[i].off + sg[i].len + PAGE_SIZE - 1) / PAGE_SIZE) + sg[i].page > npages)
            npages = (int)((sg[i].off + sg[i].len + PAGE_SIZE - 1) / PAGE_SIZE) + sg[i].page;
        total += sg[i].len;
    }
    for (i = 0; i < npages; i++) {
        g_io_pfn[i] = new_page();
        memset(phys(g_io_pfn[i]), CANARY, PAGE_SIZE);
        memset(g_io_image[i], CANARY, PAGE_SIZE);
    }
    expect = malloc(total);

    for (i = 0, pos = 0; i < n; i++) {
        g_sg.List[i].PhysicalAddress.QuadPart =
            (ULONG64)g_io_pfn[sg[i].page] * PAGE_SIZE + sg[i].off;
        g_sg.List[i].Length = sg[i].len;
        for (k = 0; k < (int)sg[i].len; k++, pos++) {
            expect[pos] = stream_byte(is_read, pos);
            if (is_read)
                ((unsigned char *)g_io_image)[sg[i].page * PAGE_SIZE + sg[i].off + k] = expect[pos];
            else
                phys(g_io_pfn[sg[i].page])[sg[i].off + k] = expect[pos];
        }
    }
    g_sg.NumberOfElements = n;
    g_srbext.SGIndex = 0;
    g_srbext.SGOffset = 0;
    if (!is_read)
        for (i = 0; i < npages; i++)
            memcpy(g_io_image[i], phys(g_io_pfn[i]), PAGE_SIZE);

    static SCSI_REQUEST_BLOCK srb;
    g_srbext.Srb = &srb;
    g_srbext.RequestCount = 1;
    r = mock_cache_Get(NULL, &g_request_cache, TRUE);
    r->Operation = is_read ? BLKIF_OP_READ : BLKIF_OP_WRITE;
    r->SrbExt = &g_srbext;

    for (left = total / 512; left > 0 && nseg < MAX_IO_SEGS; nseg++) {
        seg[nseg] = mock_cache_Get(NULL, &g_segment_cache, TRUE);
        InsertTailList(&r->Segments, &seg[nseg]->ListEntry);
        r->NrSegments++;
        if (!BlkifRingPrepareSegment(g_br, seg[nseg], &g_srbext, !is_read, left, &sectors)) {
            ok &= check("segment prepared", 0);
            return ok;
        }
        granted[nseg] = g_last_granted_pfn;
        if (sectors > left || sectors != (ULONG)(seg[nseg]->LastSector - seg[nseg]->FirstSector + 1)) {
            ok &= check("segment sector count is consistent", 0);
            return ok;
        }
        left -= sectors;
    }
    ok &= check("every sector is covered by a segment", left == 0);
    ok &= check("every scatter/gather entry is consumed", g_srbext.SGIndex == (ULONG)n);
    if (want_segments)
        ok &= check("expected number of segments", nseg == want_segments);

    for (i = 0; i < nseg; i++) {
        if (seg[i]->Bounce == NULL) {
            /* granted straight from guest memory: its page must be all ours */
            int whole = 0;

            for (k = 0; k < n; k++) {
                ULONG64 start = (ULONG64)g_io_pfn[sg[k].page] * PAGE_SIZE + sg[k].off;

                if ((ULONG64)granted[i] * PAGE_SIZE >= start &&
                    ((ULONG64)granted[i] + 1) * PAGE_SIZE <= start + sg[k].len)
                    whole = 1;
            }
            if (!whole)
                direct_shared = 1;
        }
    }
    ok &= check("no page that holds other data is granted to the backend", !direct_shared);

    if (!is_read) {
        /* the backend reads the granted pages */
        unsigned char *seen = malloc(total);

        for (i = 0, pos = 0; i < nseg; i++) {
            ULONG bytes = (seg[i]->LastSector - seg[i]->FirstSector + 1) * 512;
            unsigned char *page = phys(granted[i]);

            memcpy(seen + pos, page + seg[i]->FirstSector * 512, bytes);
            if (seg[i]->Bounce)
                for (k = (int)(seg[i]->LastSector + 1) * 512; k < (int)PAGE_SIZE; k++)
                    if (page[k])
                        stray = 1;
            pos += bytes;
        }
        ok &= check("the backend sees exactly the data of the SRB", pos == total && !memcmp(seen, expect, total));
        ok &= check("the rest of each bounce page holds no data", !stray);
        free(seen);
    } else {
        /* the backend writes the granted pages */
        for (i = 0, pos = 0; i < nseg; i++) {
            ULONG bytes = (seg[i]->LastSector - seg[i]->FirstSector + 1) * 512;
            unsigned char *page = phys(granted[i]);

            for (k = 0; k < (int)bytes; k++, pos++)
                page[seg[i]->FirstSector * 512 + k] = stream_byte(1, pos);
        }
    }

    __BlkifRingCompleteResponse(g_br, r, BLKIF_RSP_OKAY);

    got = 0;
    for (i = 0; i < npages; i++)
        if (memcmp(phys(g_io_pfn[i]), g_io_image[i], PAGE_SIZE))
            got |= 1u << i;
    ok &= check(is_read ? "guest pages hold the data, the rest is untouched"
                        : "guest pages are unchanged", got == 0);
    ok &= check("the SRB completed once", g_srb_completed == 1);
    ok &= check("segment, bounce and request caches have no object outstanding",
                g_segment_cache.current == 0 && g_bounce_cache.current == 0 &&
                g_request_cache.current == 0);
    ok &= check("no mapping of a guest buffer is left", g_nmaps == 0);
    ok &= check("no error logged", g_errors == 0);
    ok &= check("no assertion fired", g_assert_failures == 0);
    free(expect);
    return ok;
}

static const struct sgspec io_two_512[] = { { 0, 512, 512 }, { 1, 1024, 512 } };
static const struct sgspec io_split_end[] = { { 0, 0xE00, 512 }, { 1, 0, 512 } };
static const struct sgspec io_split_next_off[] = { { 0, 0xE00, 512 }, { 1, 0x200, 512 } };
/* The second entry starts further into its page than the first one, and
 * runs over two contiguous pages. */
static const struct sgspec io_split_next_off_long[] = { { 0, 0x200, 0xE00 }, { 1, 0x400, 0x1C00 } };
static const struct sgspec io_four_1024[] = {
    { 0, 0, 1024 }, { 1, 1024, 1024 }, { 2, 2048, 1024 }, { 3, 3072, 1024 }
};
static const struct sgspec io_full_pages[] = { { 0, 0, 4096 }, { 1, 0, 4096 } };
static const struct sgspec io_split_full[] = { { 0, 0xE00, 512 }, { 1, 0, 3584 } };

static ULONG64 ring_id(int slot)
{
    return RING_GET_REQUEST(&g_br->Front, slot)->id;
}

static PXENVBD_REQUEST new_flush_request(void)
{
    PXENVBD_REQUEST r = mock_cache_Get(NULL, &g_request_cache, TRUE);

    r->Operation = BLKIF_OP_FLUSH_DISKCACHE;
    InsertTailList(&g_br->PreparedQueue, &r->ListEntry);
    return r;
}

static void setup_ring(void)
{
    setup();
    g_br->Shared = calloc(1, PAGE_SIZE);
    SHARED_RING_INIT(g_br->Shared);
    FRONT_RING_INIT(&g_br->Front, g_br->Shared, PAGE_SIZE);
}

/* Shared pages: req->id is a bounded slot number, not a kernel pointer. */
static int case_request_id_not_pointer(void)
{
    PXENVBD_REQUEST r[3];
    int k, ok = 1, bounded = 1, leak = 0, unique = 1, trip = 1;

    setup_ring();
    for (k = 0; k < 3; k++)
        r[k] = new_flush_request();
    __BlkifRingPostRequests(g_br);

    for (k = 0; k < 3; k++) {
        ULONG64 id = ring_id(k);
        int j;

        if (id >= __CONST_RING_SIZE(blkif, PAGE_SIZE << 4))
            bounded = 0;
        if (id == (ULONG64)(ULONG_PTR)r[k])
            leak = 1;
        for (j = 0; j < k; j++)
            if (id == ring_id(j))
                unique = 0;
    }
    ok &= check("ids are below the table size", bounded);
    ok &= check("no id equals the address of its XENVBD_REQUEST", !leak);
    ok &= check("ids of requests in flight are unique", unique);

    for (k = 2; k >= 0; k--) {
        ULONG64 id = ring_id(k);

        if (__BlkifRingGetSubmittedRequest(g_br, id) != r[k])
            trip = 0;
#ifdef XENVBD_NO_ID
        ok &= check("the slot is free once the response is taken off the list",
                    g_br->Requests[id] == NULL && r[k]->Id == XENVBD_NO_ID);
#endif
        BlkifRingPutRequest(g_br, r[k]);
    }
    ok &= check("each response id finds its own request", trip);
    ok &= check("a response id of a pointer value is ignored",
                __BlkifRingGetSubmittedRequest(g_br, (ULONG64)(ULONG_PTR)r[0]) == NULL);
    ok &= check("a response id past the table is ignored",
                __BlkifRingGetSubmittedRequest(g_br, 0xFFFFFFFF00000001ull) == NULL);
    ok &= check("a repeated response id is ignored",
                __BlkifRingGetSubmittedRequest(g_br, ring_id(0)) == NULL);
    return ok;
}

/* Shared pages: a slot is reused only after its request completed. */
static int case_request_id_reuse(void)
{
    PXENVBD_REQUEST r[40];
    ULONG64 id[40];
    ULONG64 fresh;
    int n, k, ok = 1, unique = 1;
    ULONG size;

    setup_ring();
    size = RING_SIZE(&g_br->Front);
    for (n = 0; n < (int)size; n++)
        r[n] = new_flush_request();
    __BlkifRingPostRequests(g_br);
    for (k = 0; k < n; k++)
        id[k] = ring_id(k);

    /* the backend completes only request 5; the frontend consumes one response */
    if (__BlkifRingGetSubmittedRequest(g_br, id[5]) != r[5])
        return check("request 5 found by its id", 0);
    BlkifRingPutRequest(g_br, r[5]);
    g_br->Front.rsp_cons++;
    new_flush_request();
    ok &= check("ring accepts one more request", __BlkifRingPostRequests(g_br) == STATUS_SUCCESS);

    fresh = ring_id(size);
    for (k = 0; k < n; k++)
        if (k != 5 && id[k] == fresh)
            unique = 0;
    ok &= check("the new request does not share an id with one in flight", unique);
    return ok;
}

int main(int argc, char **argv)
{
    const char *n = argc > 1 ? argv[1] : "";
    int ok;

    setvbuf(stdout, NULL, _IONBF, 0);
    printf("[%s] case %s\n", VARIANT_NAME, n);
    if (!strcmp(n, "put_segment_revoke_fails"))
        ok = case_put_segment_revoke_fails();
    else if (!strcmp(n, "put_segment_revoke_fails_oom"))
        ok = case_put_segment_revoke_fails_oom();
    else if (!strcmp(n, "put_indirect_revoke_fails"))
        ok = case_put_indirect_revoke_fails();
    else if (!strcmp(n, "granter_teardown_revoke_fails"))
        ok = case_granter_teardown_revoke_fails();
    else if (!strcmp(n, "granter_teardown_normal"))
        ok = case_granter_teardown_normal();
    else if (!strcmp(n, "write_subpage_2x512"))
        ok = run_io(0, io_two_512, 2, 2);
    else if (!strcmp(n, "read_subpage_2x512"))
        ok = run_io(1, io_two_512, 2, 2);
    else if (!strcmp(n, "write_page_end_then_start"))
        ok = run_io(0, io_split_end, 2, 1);
    else if (!strcmp(n, "read_page_end_then_start"))
        ok = run_io(1, io_split_end, 2, 1);
    else if (!strcmp(n, "write_page_end_then_offset"))
        ok = run_io(0, io_split_next_off, 2, 2);
    else if (!strcmp(n, "read_page_end_then_offset"))
        ok = run_io(1, io_split_next_off, 2, 2);
    else if (!strcmp(n, "write_page_end_then_long_offset"))
        ok = run_io(0, io_split_next_off_long, 2, 3);
    else if (!strcmp(n, "read_page_end_then_long_offset"))
        ok = run_io(1, io_split_next_off_long, 2, 3);
    else if (!strcmp(n, "write_4x1024"))
        ok = run_io(0, io_four_1024, 4, 4);
    else if (!strcmp(n, "read_4x1024"))
        ok = run_io(1, io_four_1024, 4, 4);
    else if (!strcmp(n, "write_split_full_page"))
        ok = run_io(0, io_split_full, 2, 1);
    else if (!strcmp(n, "read_split_full_page"))
        ok = run_io(1, io_split_full, 2, 1);
    else if (!strcmp(n, "write_full_pages"))
        ok = run_io(0, io_full_pages, 2, 2);
    else if (!strcmp(n, "read_full_pages"))
        ok = run_io(1, io_full_pages, 2, 2);
    else if (!strcmp(n, "disconnect_revoke_fails"))
        ok = case_disconnect_revoke_fails();
    else if (!strcmp(n, "disconnect_normal"))
        ok = case_disconnect_normal();
    else if (!strcmp(n, "bounce_zeroed"))
        ok = case_bounce_zeroed();
    else if (!strcmp(n, "subpage_read_not_granted"))
        ok = case_subpage_not_granted(0x200, 0x200, 0);
    else if (!strcmp(n, "subpage_split_not_granted"))
        ok = case_subpage_not_granted(0xE00, 0x200, 1);
    else if (!strcmp(n, "full_page_direct"))
        ok = case_full_page_direct();
    else if (!strcmp(n, "request_id_not_pointer"))
        ok = case_request_id_not_pointer();
    else if (!strcmp(n, "request_id_reuse"))
        ok = case_request_id_reuse();
    else {
        fprintf(stderr, "unknown case\n");
        return 2;
    }
    printf("  => %s\n", ok ? "PASS" : "FAIL");
    return ok ? 0 : 1;
}
