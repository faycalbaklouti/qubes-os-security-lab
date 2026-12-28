/*
 * GnttabStopSharing() from xeniface, compiled unchanged.
 *
 * The harness models what the function touches: the guest's grant entries,
 * a peer domain that may hold a mapping of a granted page, the pool/MDL/lock
 * calls that release memory, and the process that owns user memory. After
 * GnttabStopSharing() returns, the peer writes through every grant that is
 * still active or mapped. If the driver released that memory, AddressSanitizer
 * reports the write as a use after free. IoFreeMdl() also checks the rule in
 * its documentation: the pages of an MDL must be unlocked before it is freed.
 */
#include "winshim.h"

unsigned long harness_log_count;

typedef void *PEPROCESS, *PINTERFACE, *PXENBUS_GNTTAB_CACHE;
typedef ULONG XENIFACE_GNTTAB_PAGE_FLAGS;
typedef uint64_t PHYSICAL_ADDRESS;
typedef struct _MDL { int unused; } MDL, *PMDL;
typedef struct _XENBUS_GNTTAB_ENTRY { unsigned index; } XENBUS_GNTTAB_ENTRY, *PXENBUS_GNTTAB_ENTRY;

typedef NTSTATUS (*XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS)(PINTERFACE, PXENBUS_GNTTAB_CACHE,
                                                       BOOLEAN, PXENBUS_GNTTAB_ENTRY);
typedef struct _XENBUS_GNTTAB_INTERFACE {
    XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS GnttabRevokeForeignAccess;
} XENBUS_GNTTAB_INTERFACE;

typedef struct _XENIFACE_FDO {
    XENBUS_GNTTAB_INTERFACE GnttabInterface;
    PXENBUS_GNTTAB_CACHE    GnttabCache;
} XENIFACE_FDO, *PXENIFACE_FDO;

#define XENIFACE_POOL_TAG 0x58496663u

#include "gnttab_macro.inc"
#include "ctx_enum.inc"
#include "ctx_struct.inc"

#define MAX_PAGES 8

static struct {
    int   active;
    int   peer_mapped;
    char *page;
} g_grant[MAX_PAGES];

static char     *g_region;
static int       g_region_freed;
static int       g_pages_locked;
static int       g_user_mapping;
static unsigned  g_revoke_calls;
static PMDL      g_mdl;
static int       g_mdl_freed;
static int       g_mdl_freed_locked;

static NTSTATUS
mock_revoke(PINTERFACE Interface, PXENBUS_GNTTAB_CACHE Cache, BOOLEAN Locked,
            PXENBUS_GNTTAB_ENTRY Entry)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    UNREFERENCED_PARAMETER(Locked);

    g_revoke_calls++;
    if (g_grant[Entry->index].peer_mapped)
        return STATUS_UNSUCCESSFUL;

    g_grant[Entry->index].active = 0;
    return STATUS_SUCCESS;
}

static VOID
__FreePoolWithTag(PVOID Buffer, ULONG Tag)
{
    UNREFERENCED_PARAMETER(Tag);

    if (Buffer == g_region)
        g_region_freed = 1;
    free(Buffer);
}

static VOID
MmUnmapLockedPages(PVOID BaseAddress, PMDL Mdl)
{
    UNREFERENCED_PARAMETER(BaseAddress);
    UNREFERENCED_PARAMETER(Mdl);
    g_user_mapping = 0;
}

static VOID
MmUnlockPages(PMDL Mdl)
{
    UNREFERENCED_PARAMETER(Mdl);
    g_pages_locked = 0;
}

static VOID
IoFreeMdl(PMDL Mdl)
{
    if (g_pages_locked)
        g_mdl_freed_locked = 1;
    g_mdl_freed = 1;
    free(Mdl);
}

#include "stopsharing.inc"

static int
run(int kernel_memory, unsigned pages, int peer_page)
{
    PXENBUS_GNTTAB_ENTRY *grants;
    PXENBUS_GNTTAB_ENTRY entries;
    PXENIFACE_GNTTAB_CONTEXT context;
    XENIFACE_FDO fdo;
    unsigned i;
    int peer_writes = 0;

    g_region = calloc(pages, PAGE_SIZE);
    entries = calloc(pages, sizeof (*entries));
    grants = calloc(pages, sizeof (*grants));
    context = calloc(1, sizeof (*context));
    g_mdl = calloc(1, sizeof (*g_mdl));
    fdo.GnttabInterface.GnttabRevokeForeignAccess = mock_revoke;
    fdo.GnttabCache = NULL;

    for (i = 0; i < pages; i++) {
        entries[i].index = i;
        grants[i] = &entries[i];
        g_grant[i].active = 1;
        g_grant[i].peer_mapped = ((int)i == peer_page);
        g_grant[i].page = g_region + i * PAGE_SIZE;
    }

    context->NumberPages = pages;
    context->Grants = grants;
    context->Mdl = g_mdl;
    if (kernel_memory) {
        context->KernelVa = g_region;
        context->UserVa = (PVOID)(uintptr_t)0x10000;
        g_user_mapping = 1;
    } else {
        context->KernelVa = NULL;
        context->UserVa = g_region;
        g_pages_locked = 1;
    }

    GnttabStopSharing(&fdo, context, pages);

    if (!kernel_memory && !g_pages_locked) {
        g_region_freed = 1;
        free(g_region);
    }

    for (i = 0; i < pages; i++) {
        if (g_grant[i].active || g_grant[i].peer_mapped) {
            volatile char *mapped = g_grant[i].page;

            *mapped = 0x41;
            peer_writes++;
        }
    }

    printf("revoke_calls=%u memory_released=%d pages_still_locked=%d "
           "user_mapping_left=%d peer_writes=%d\n",
           g_revoke_calls, g_region_freed, g_pages_locked, g_user_mapping,
           peer_writes);
    if (g_mdl_freed_locked)
        printf("VIOLATION: IoFreeMdl called while the pages are still locked\n");

    if (!g_region_freed)
        free(g_region);
    free(entries);
    free(context);
    if (!g_mdl_freed)
        free(g_mdl);
    return g_mdl_freed_locked ? 3 : 0;
}

int
main(int argc, char **argv)
{
    const char *scenario = (argc > 1) ? argv[1] : "";

    if (strcmp(scenario, "normal_kernel") == 0)
        return run(1, 3, -1);
    if (strcmp(scenario, "normal_user") == 0)
        return run(0, 3, -1);
    if (strcmp(scenario, "kernel_revoke_fails") == 0)
        return run(1, 3, 1);
    if (strcmp(scenario, "user_revoke_fails") == 0)
        return run(0, 3, 1);

    fprintf(stderr, "unknown scenario '%s'\n", scenario);
    return 2;
}
