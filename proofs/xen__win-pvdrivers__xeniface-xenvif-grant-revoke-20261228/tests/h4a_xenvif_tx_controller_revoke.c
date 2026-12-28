/*
 * Revoke-failure verification harness for xenvif transmitter.c and controller.c:
 *   - TransmitterRingPoll()        (BUFFER and PACKET fragment paths, batch
 *                                   continuation, and Extra > 0 NULL skipping)
 *   - __TransmitterRingDisconnect()
 *   - ControllerDisconnect()
 *   - ControllerSetHashKey()       (success, post-request GetResponse failure,
 *                                   and pre-post PutRequest / Permit failures)
 *   - ControllerSetHashMapping()   (success, post-request GetResponse failure,
 *                                   and pre-post PutRequest / Permit failures)
 *
 * All five driver functions and the real XENVIF_TRANSMITTER_*, _XENVIF_TRANSMITTER,
 * and _XENVIF_CONTROLLER structures are extracted unchanged from git and compiled
 * against the real Xen ring.h / netif.h headers.
 *
 * Every granted page (ring shared page, controller request page, TX bounce buffer
 * page, or NDIS packet page) is an exact 4096-byte malloc() allocation tracked
 * in a peer grant model {active, peer_mapped, page}. When peer_mapped is set,
 * GnttabRevokeForeignAccess returns STATUS_UNSUCCESSFUL. Recycling a TX bounce
 * buffer (__TransmitterPutBuffer) or completing an in-place TX packet back to
 * NDIS (__TransmitterRingCompletePacket) frees its 4096-byte page, just as
 * __FreePage() frees ring and controller pages. After the driver function
 * returns, the peer writes through every page that remains active or mapped;
 * any premature free/recycle/completion immediately triggers an AddressSanitizer
 * heap-use-after-free report.
 */
#include "winshim_tx.h"
#include "io/netif.h"

unsigned long harness_log_count;

typedef void *PXENBUS_CACHE, *PXENBUS_GNTTAB_CACHE, *PXENBUS_RANGE_SET,
             *PXENBUS_EVTCHN_CHANNEL, *PXENBUS_DEBUG_CALLBACK, *PXENVIF_THREAD,
             *PKTHREAD, *PINTERFACE, *PXENVIF_FRONTEND;
typedef struct { char opaque[64]; } KDPC;
typedef struct { UCHAR Byte[6]; } ETHERNET_ADDRESS;

typedef struct _XENBUS_GNTTAB_ENTRY {
    unsigned index;
} XENBUS_GNTTAB_ENTRY, *PXENBUS_GNTTAB_ENTRY;

typedef NTSTATUS (*XENBUS_GNTTAB_PERMIT_FOREIGN_ACCESS)(
    PINTERFACE, PXENBUS_GNTTAB_CACHE, BOOLEAN, USHORT, PFN_NUMBER, BOOLEAN,
    PXENBUS_GNTTAB_ENTRY *);
typedef NTSTATUS (*XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS)(
    PINTERFACE, PXENBUS_GNTTAB_CACHE, BOOLEAN, PXENBUS_GNTTAB_ENTRY);
typedef ULONG (*XENBUS_GNTTAB_GET_REFERENCE)(
    PINTERFACE, PXENBUS_GNTTAB_ENTRY);
typedef VOID (*XENBUS_GNTTAB_DESTROY_CACHE)(
    PINTERFACE, PXENBUS_GNTTAB_CACHE);
typedef VOID (*XENBUS_GNTTAB_RELEASE)(PINTERFACE);

typedef struct _XENBUS_GNTTAB_INTERFACE {
    XENBUS_GNTTAB_PERMIT_FOREIGN_ACCESS GnttabPermitForeignAccess;
    XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS GnttabRevokeForeignAccess;
    XENBUS_GNTTAB_GET_REFERENCE         GnttabGetReference;
    XENBUS_GNTTAB_DESTROY_CACHE         GnttabDestroyCache;
    XENBUS_GNTTAB_RELEASE               GnttabRelease;
} XENBUS_GNTTAB_INTERFACE;

typedef VOID (*XENBUS_EVTCHN_CLOSE)(PINTERFACE, PXENBUS_EVTCHN_CHANNEL);
typedef VOID (*XENBUS_EVTCHN_RELEASE)(PINTERFACE);

typedef struct _XENBUS_EVTCHN_INTERFACE {
    XENBUS_EVTCHN_CLOSE   EvtchnClose;
    XENBUS_EVTCHN_RELEASE EvtchnRelease;
} XENBUS_EVTCHN_INTERFACE;

typedef VOID (*XENBUS_STORE_RELEASE)(PINTERFACE);

typedef struct _XENBUS_STORE_INTERFACE {
    XENBUS_STORE_RELEASE StoreRelease;
} XENBUS_STORE_INTERFACE;

typedef VOID (*XENBUS_DEBUG_DEREGISTER)(PINTERFACE, PXENBUS_DEBUG_CALLBACK);
typedef VOID (*XENBUS_DEBUG_RELEASE)(PINTERFACE);

typedef struct _XENBUS_DEBUG_INTERFACE {
    XENBUS_DEBUG_DEREGISTER DebugDeregister;
    XENBUS_DEBUG_RELEASE    DebugRelease;
} XENBUS_DEBUG_INTERFACE;

typedef struct { int unused; } XENBUS_CACHE_INTERFACE;
typedef struct { int unused; } XENBUS_RANGE_SET_INTERFACE;

typedef struct _XENVIF_TRANSMITTER XENVIF_TRANSMITTER, *PXENVIF_TRANSMITTER;
typedef struct _XENVIF_CONTROLLER  XENVIF_CONTROLLER,  *PXENVIF_CONTROLLER;

typedef enum {
    XENVIF_TRANSMITTER_PACKET_OK = 2,
    XENVIF_TRANSMITTER_PACKET_DROPPED,
    XENVIF_TRANSMITTER_PACKET_ERROR
} XENVIF_TRANSMITTER_PACKET_STATUS;

typedef struct _XENVIF_TRANSMITTER_PACKET {
    LIST_ENTRY ListEntry;
    ULONG      Reference;
    struct {
        UCHAR Status;
    } Completion;
    PMDL       Mdl;
} XENVIF_TRANSMITTER_PACKET, *PXENVIF_TRANSMITTER_PACKET;

#include "fragment_id.inc"
#include "fragment_type.inc"
#include "fragment.inc"
#include "state.inc"
#include "ring_size.inc"
#include "buffer.inc"
#include "mc_type.inc"
#include "mc.inc"
#include "ring.inc"
#include "transmitter_struct.inc"
#include "controller_struct.inc"

#define MAX_PAGES  16
#define MAX_GRANTS 16

static struct {
    int   allocated;
    int   freed;
    PMDL  mdl;
    char *page;
} g_pages[MAX_PAGES];
static unsigned g_next_pfn = 1;

static struct {
    int   active;
    int   peer_mapped;
    char *page;
} g_grant[MAX_GRANTS];
static XENBUS_GNTTAB_ENTRY g_entries[MAX_GRANTS];
static unsigned            g_next_grant;

static unsigned g_alloc_page_calls;
static unsigned g_free_page_calls;
static unsigned g_permit_calls;
static unsigned g_get_ref_calls;
static unsigned g_revoke_calls;
static unsigned g_destroy_cache_calls;
static unsigned g_gnttab_release_calls;
static unsigned g_evtchn_close_calls;
static unsigned g_evtchn_release_calls;
static unsigned g_store_release_calls;
static unsigned g_debug_deregister_calls;
static unsigned g_debug_release_calls;

static unsigned g_buffers_put;
static unsigned g_fragments_put;
static unsigned g_mc_put;
static unsigned g_packets_completed;
static UCHAR    g_last_packet_status;

static unsigned g_lock_acquires;
static unsigned g_lock_releases;
static int      g_lock_held;
static int      g_lock_error;

static unsigned g_backend_dom_calls;
static unsigned g_ctrl_put_req_calls;
static unsigned g_ctrl_get_resp_calls;
static USHORT   g_last_ctrl_type;
static ULONG    g_last_ctrl_data0;
static ULONG    g_last_ctrl_data1;
static ULONG    g_last_ctrl_data2;

static int      g_new_grant_peer_mapped;
static int      g_fail_alloc_page;
static NTSTATUS g_fail_permit_status;
static NTSTATUS g_fail_put_req_status;
static NTSTATUS g_fail_get_resp_status;
static char    *g_last_allocated_page;

static PMDL
__AllocatePage(void)
{
    unsigned pfn;
    PMDL     mdl;
    char    *page;

    g_alloc_page_calls++;
    if (g_fail_alloc_page)
        return NULL;

    if (g_next_pfn >= MAX_PAGES)
        abort();

    pfn = g_next_pfn++;
    mdl = calloc(1, sizeof (*mdl));
    page = malloc(PAGE_SIZE);
    if (mdl == NULL || page == NULL)
        abort();
    memset(page, 0, PAGE_SIZE);

    mdl->Size = (CSHORT)sizeof (*mdl);
    mdl->MdlFlags = MDL_MAPPED_TO_SYSTEM_VA;
    mdl->MappedSystemVa = page;
    mdl->StartVa = page;
    mdl->ByteCount = PAGE_SIZE;
    mdl->ByteOffset = 0;
    mdl->PfnArray[0] = pfn;

    g_pages[pfn].allocated = 1;
    g_pages[pfn].freed = 0;
    g_pages[pfn].mdl = mdl;
    g_pages[pfn].page = page;
    g_last_allocated_page = page;

    return mdl;
}

static VOID
__FreePage(PMDL Mdl)
{
    PFN_NUMBER pfn;

    if (Mdl == NULL)
        abort();
    pfn = Mdl->PfnArray[0];
    if (pfn == 0 || pfn >= g_next_pfn || !g_pages[pfn].allocated ||
        g_pages[pfn].freed || g_pages[pfn].mdl != Mdl)
        abort();

    g_pages[pfn].freed = 1;
    g_free_page_calls++;

    free(Mdl->MappedSystemVa);
    free(Mdl);
}

static PXENBUS_GNTTAB_ENTRY
grant_mdl_page(PMDL Mdl, int peer_mapped)
{
    unsigned idx;

    if (g_next_grant >= MAX_GRANTS || Mdl == NULL)
        abort();

    idx = g_next_grant++;
    g_entries[idx].index = idx;
    g_grant[idx].active = 1;
    g_grant[idx].peer_mapped = peer_mapped;
    g_grant[idx].page = (char *)Mdl->MappedSystemVa;
    return &g_entries[idx];
}

static unsigned
peer_write_mapped_pages(void)
{
    unsigned i;
    unsigned writes = 0;

    for (i = 0; i < g_next_grant; i++) {
        if (g_grant[i].active || g_grant[i].peer_mapped) {
            volatile char *mapped = g_grant[i].page;

            *mapped = 0x41;
            writes++;
        }
    }
    return writes;
}

static void
cleanup_leaked_pages(void)
{
    unsigned pfn;

    for (pfn = 1; pfn < g_next_pfn; pfn++) {
        if (g_pages[pfn].allocated && !g_pages[pfn].freed) {
            free(g_pages[pfn].page);
            free(g_pages[pfn].mdl);
            g_pages[pfn].freed = 1;
        }
    }
}

static NTSTATUS
mock_gnttab_permit(PINTERFACE Interface, PXENBUS_GNTTAB_CACHE Cache,
                   BOOLEAN Locked, USHORT Domain, PFN_NUMBER Pfn,
                   BOOLEAN ReadOnly, PXENBUS_GNTTAB_ENTRY *Entry)
{
    unsigned idx;

    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    UNREFERENCED_PARAMETER(Locked);
    UNREFERENCED_PARAMETER(Domain);
    UNREFERENCED_PARAMETER(ReadOnly);

    g_permit_calls++;
    if (!NT_SUCCESS(g_fail_permit_status)) {
        *Entry = NULL;
        return g_fail_permit_status;
    }

    if (Pfn == 0 || Pfn >= g_next_pfn || !g_pages[Pfn].allocated ||
        g_pages[Pfn].freed || g_next_grant >= MAX_GRANTS)
        abort();

    idx = g_next_grant++;
    g_entries[idx].index = idx;
    g_grant[idx].active = 1;
    g_grant[idx].peer_mapped = g_new_grant_peer_mapped;
    g_grant[idx].page = g_pages[Pfn].page;
    *Entry = &g_entries[idx];
    return STATUS_SUCCESS;
}

static NTSTATUS
mock_gnttab_revoke(PINTERFACE Interface, PXENBUS_GNTTAB_CACHE Cache,
                   BOOLEAN Locked, PXENBUS_GNTTAB_ENTRY Entry)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    UNREFERENCED_PARAMETER(Locked);

    if (Entry == NULL || Entry->index >= g_next_grant ||
        !g_grant[Entry->index].active)
        abort();

    g_revoke_calls++;
    if (g_grant[Entry->index].peer_mapped)
        return STATUS_UNSUCCESSFUL;

    g_grant[Entry->index].active = 0;
    return STATUS_SUCCESS;
}

static ULONG
mock_gnttab_get_reference(PINTERFACE Interface, PXENBUS_GNTTAB_ENTRY Entry)
{
    UNREFERENCED_PARAMETER(Interface);

    if (Entry == NULL || Entry->index >= g_next_grant)
        abort();

    g_get_ref_calls++;
    return 100u + Entry->index;
}

static VOID
mock_gnttab_destroy_cache(PINTERFACE Interface, PXENBUS_GNTTAB_CACHE Cache)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    g_destroy_cache_calls++;
}

static VOID
mock_gnttab_release(PINTERFACE Interface)
{
    UNREFERENCED_PARAMETER(Interface);
    g_gnttab_release_calls++;
}

static VOID
mock_evtchn_close(PINTERFACE Interface, PXENBUS_EVTCHN_CHANNEL Channel)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Channel);
    g_evtchn_close_calls++;
}

static VOID
mock_evtchn_release(PINTERFACE Interface)
{
    UNREFERENCED_PARAMETER(Interface);
    g_evtchn_release_calls++;
}

static VOID
mock_store_release(PINTERFACE Interface)
{
    UNREFERENCED_PARAMETER(Interface);
    g_store_release_calls++;
}

static VOID
mock_debug_deregister(PINTERFACE Interface, PXENBUS_DEBUG_CALLBACK Callback)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Callback);
    g_debug_deregister_calls++;
}

static VOID
mock_debug_release(PINTERFACE Interface)
{
    UNREFERENCED_PARAMETER(Interface);
    g_debug_release_calls++;
}

static void
wire_gnttab(XENBUS_GNTTAB_INTERFACE *g)
{
    g->GnttabPermitForeignAccess = mock_gnttab_permit;
    g->GnttabRevokeForeignAccess = mock_gnttab_revoke;
    g->GnttabGetReference = mock_gnttab_get_reference;
    g->GnttabDestroyCache = mock_gnttab_destroy_cache;
    g->GnttabRelease = mock_gnttab_release;
}

static void
wire_evtchn(XENBUS_EVTCHN_INTERFACE *e)
{
    e->EvtchnClose = mock_evtchn_close;
    e->EvtchnRelease = mock_evtchn_release;
}

static void
wire_store(XENBUS_STORE_INTERFACE *s)
{
    s->StoreRelease = mock_store_release;
}

static void
wire_debug(XENBUS_DEBUG_INTERFACE *d)
{
    d->DebugDeregister = mock_debug_deregister;
    d->DebugRelease = mock_debug_release;
}

static VOID
__TransmitterPutBuffer(PXENVIF_TRANSMITTER_RING Ring,
                       PXENVIF_TRANSMITTER_BUFFER Buffer)
{
    UNREFERENCED_PARAMETER(Ring);

    g_buffers_put++;
    /*
     * Returning a bounce buffer to BufferCache makes its page immediately
     * reusable for another TX copy or slab reclamation; free() the 4096-byte
     * page so ASan catches any lingering backend grant mapping.
     */
    if (Buffer->Reference == 0 && Buffer->Mdl != NULL) {
        __FreePage(Buffer->Mdl);
        Buffer->Mdl = NULL;
    }
}

static VOID
__TransmitterPutMulticastControl(PXENVIF_TRANSMITTER_RING Ring,
                                 PXENVIF_TRANSMITTER_MULTICAST_CONTROL Control)
{
    UNREFERENCED_PARAMETER(Ring);
    UNREFERENCED_PARAMETER(Control);
    g_mc_put++;
}

static VOID
__TransmitterPutFragment(PXENVIF_TRANSMITTER_RING Ring,
                         PXENVIF_TRANSMITTER_FRAGMENT Fragment)
{
    UNREFERENCED_PARAMETER(Ring);
    UNREFERENCED_PARAMETER(Fragment);
    g_fragments_put++;
}

static VOID
__TransmitterRingCompletePacket(PXENVIF_TRANSMITTER_RING Ring,
                                PXENVIF_TRANSMITTER_PACKET Packet)
{
    PMDL mdl;
    PMDL next;

    UNREFERENCED_PARAMETER(Ring);

    g_packets_completed++;
    g_last_packet_status = Packet->Completion.Status;
    /*
     * Completing an in-place TX packet returns ownership of the NDIS
     * NET_BUFFER_LIST MDL page to NDIS / the upper protocol or user process,
     * which frees or reuses it immediately.
     */
    mdl = Packet->Mdl;
    Packet->Mdl = NULL;
    while (mdl != NULL) {
        next = mdl->Next;
        __FreePage(mdl);
        mdl = next;
    }
}

static VOID
__ControllerAcquireLock(PXENVIF_CONTROLLER Controller)
{
    UNREFERENCED_PARAMETER(Controller);

    g_lock_acquires++;
    if (g_lock_held != 0)
        g_lock_error = 1;
    g_lock_held++;
}

static VOID
__ControllerReleaseLock(PXENVIF_CONTROLLER Controller)
{
    UNREFERENCED_PARAMETER(Controller);

    g_lock_releases++;
    if (g_lock_held != 1)
        g_lock_error = 1;
    g_lock_held--;
}

static USHORT
FrontendGetBackendDomain(PXENVIF_FRONTEND Frontend)
{
    UNREFERENCED_PARAMETER(Frontend);
    g_backend_dom_calls++;
    return 1;
}

static NTSTATUS
ControllerPutRequest(PXENVIF_CONTROLLER Controller, USHORT Type,
                     ULONG Data0, ULONG Data1, ULONG Data2)
{
    UNREFERENCED_PARAMETER(Controller);

    g_ctrl_put_req_calls++;
    g_last_ctrl_type = Type;
    g_last_ctrl_data0 = Data0;
    g_last_ctrl_data1 = Data1;
    g_last_ctrl_data2 = Data2;

    if (!NT_SUCCESS(g_fail_put_req_status))
        return g_fail_put_req_status;
    return STATUS_SUCCESS;
}

static NTSTATUS
ControllerGetResponse(PXENVIF_CONTROLLER Controller, PULONG Data)
{
    UNREFERENCED_PARAMETER(Controller);

    g_ctrl_get_resp_calls++;
    if (Data != NULL)
        *Data = 0;
    if (!NT_SUCCESS(g_fail_get_resp_status))
        return g_fail_get_resp_status;
    return STATUS_SUCCESS;
}

#include "tx_poll.inc"
#include "tx_disconnect.inc"
#include "ctrl_disconnect.inc"
#include "ctrl_sethashkey.inc"
#include "ctrl_sethashmapping.inc"

static int
violation(const char *msg)
{
    printf("VIOLATION: %s\n", msg);
    cleanup_leaked_pages();
    return 3;
}

static PXENVIF_TRANSMITTER_RING
setup_tx_ring(XENVIF_TRANSMITTER *tx, PMDL *ring_mdl_out, int ring_peer_mapped)
{
    PXENVIF_TRANSMITTER_RING ring;
    PMDL                     ring_mdl;

    memset(tx, 0, sizeof (*tx));
    wire_gnttab(&tx->GnttabInterface);
    wire_evtchn(&tx->EvtchnInterface);
    wire_store(&tx->StoreInterface);
    wire_debug(&tx->DebugInterface);

    ring = calloc(1, sizeof (*ring));
    ring_mdl = __AllocatePage();
    if (ring == NULL)
        abort();

    ring->Transmitter = tx;
    ring->Mdl = ring_mdl;
    ring->Shared = (netif_tx_sring_t *)ring_mdl->MappedSystemVa;
    SHARED_RING_INIT(ring->Shared);
    FRONT_RING_INIT(&ring->Front, ring->Shared, PAGE_SIZE);
    ring->Entry = grant_mdl_page(ring_mdl, ring_peer_mapped);
    ring->Channel = (PXENBUS_EVTCHN_CHANNEL)(uintptr_t)0x1001;
    ring->GnttabCache = (PXENBUS_GNTTAB_CACHE)(uintptr_t)0x1002;
    ring->DebugCallback = (PXENBUS_DEBUG_CALLBACK)(uintptr_t)0x1003;
    ring->Connected = TRUE;
    ring->Enabled = TRUE;

    if (ring_mdl_out != NULL)
        *ring_mdl_out = ring_mdl;
    return ring;
}

static void
post_tx_slots(PXENVIF_TRANSMITTER_RING ring, unsigned total_slots)
{
    ring->Front.req_prod_pvt = total_slots;
    ring->Shared->req_prod = total_slots;
    ring->RequestsPosted = total_slots;
    ring->RequestsPushed = total_slots;
}

static void
write_tx_response(PXENVIF_TRANSMITTER_RING ring, unsigned slot,
                  unsigned id, int status)
{
    netif_tx_response_t *rsp = RING_GET_RESPONSE(&ring->Front, slot);

    rsp->id = (uint16_t)id;
    rsp->status = (int16_t)status;
    if (ring->Shared->rsp_prod < slot + 1)
        ring->Shared->rsp_prod = slot + 1;
}

static int
run_tx_poll_single(XENVIF_TRANSMITTER_FRAGMENT_TYPE type, int peer_mapped)
{
    XENVIF_TRANSMITTER           tx;
    PXENVIF_TRANSMITTER_RING     ring;
    PXENVIF_TRANSMITTER_FRAGMENT frag;
    XENVIF_TRANSMITTER_BUFFER    buf;
    XENVIF_TRANSMITTER_PACKET    pkt;
    PMDL                         data_mdl;
    ULONG                        polled;
    unsigned                     peer_writes;

    ring = setup_tx_ring(&tx, NULL, 0);
    g_grant[ring->Entry->index].active = 0;

    memset(&buf, 0, sizeof (buf));
    memset(&pkt, 0, sizeof (pkt));
    frag = calloc(1, sizeof (*frag));
    data_mdl = __AllocatePage();

    frag->Id = 5;
    frag->Type = type;
    frag->Length = 64;
    frag->Extra = 0;
    frag->Entry = grant_mdl_page(data_mdl, peer_mapped);

    pkt.Reference = 1;
    if (type == XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER) {
        buf.Mdl = data_mdl;
        buf.Context = &pkt;
        buf.Reference = 1;
        frag->Context = &buf;
    } else {
        pkt.Mdl = data_mdl;
        frag->Context = &pkt;
    }

    ring->Pending[5] = frag;
    post_tx_slots(ring, 1);
    write_tx_response(ring, 0, 5, NETIF_RSP_OKAY);

    polled = TransmitterRingPoll(ring);
    peer_writes = peer_write_mapped_pages();

    printf("polled=%u rsp_cons=%u revoke=%u buf_put=%u frag_put=%u "
           "pkt_done=%u free_pages=%u peer_writes=%u\n",
           polled, ring->Front.rsp_cons, g_revoke_calls, g_buffers_put,
           g_fragments_put, g_packets_completed, g_free_page_calls,
           peer_writes);

    if (polled != 1 || ring->ResponsesProcessed != 1 ||
        ring->Front.rsp_cons != 1 || g_revoke_calls != 1) {
        free(frag);
        free(ring);
        return violation("TransmitterRingPoll did not process the response or call revoke");
    }

    if (!peer_mapped) {
        unsigned want_buf = (type == XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER) ? 1u : 0u;
        if (g_buffers_put != want_buf || g_fragments_put != 1 ||
            g_packets_completed != 1 || g_free_page_calls != 1 ||
            peer_writes != 0 || ring->Pending[5] != NULL) {
            free(frag);
            free(ring);
            return violation("revoke_ok regression check failed");
        }
    } else {
        /*
         * The fragment always goes back to its cache. A bounce buffer is not
         * reused; its packet still completes because its own pages were never
         * granted. A packet that was granted in place is not completed.
         */
        unsigned want_done = (type == XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER) ? 1u : 0u;
        unsigned want_ref = (type == XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER) ? 0u : 1u;

        if (g_buffers_put != 0 || g_fragments_put != 1 ||
            g_packets_completed != want_done || g_free_page_calls != 0 ||
            pkt.Reference != want_ref || peer_writes != 1) {
            free(frag);
            free(ring);
            return violation("buffer recycled or packet granted in place completed while peer still maps page");
        }
    }

    free(frag);
    free(ring);
    cleanup_leaked_pages();
    return 0;
}

/*
 * Multi-response batch in TransmitterRingPoll: fragment 5 (with `extra_slots`
 * trailing NETIF_RSP_NULL responses) fails revoke when `first_peer_mapped` is
 * set, followed in the same batch by fragment 6 for a second packet whose
 * revoke succeeds. Exercises post-failure batch continuation and Extra == 0
 * NETIF_RSP_NULL skipping under unsigned-integer-overflow sanitization.
 */
static int
run_tx_poll_batch(ULONG extra_slots, int first_peer_mapped)
{
    XENVIF_TRANSMITTER           tx;
    PXENVIF_TRANSMITTER_RING     ring;
    PXENVIF_TRANSMITTER_FRAGMENT frag1, frag2;
    XENVIF_TRANSMITTER_BUFFER    buf1;
    XENVIF_TRANSMITTER_PACKET    pkt1, pkt2;
    PMDL                         mdl1, mdl2;
    unsigned                     total_slots = 2u + (unsigned)extra_slots;
    unsigned                     s;
    ULONG                        polled;
    unsigned                     peer_writes;

    ring = setup_tx_ring(&tx, NULL, 0);
    g_grant[ring->Entry->index].active = 0;

    memset(&buf1, 0, sizeof (buf1));
    memset(&pkt1, 0, sizeof (pkt1));
    memset(&pkt2, 0, sizeof (pkt2));
    frag1 = calloc(1, sizeof (*frag1));
    frag2 = calloc(1, sizeof (*frag2));
    mdl1 = __AllocatePage();
    mdl2 = __AllocatePage();

    frag1->Id = 5;
    frag1->Type = XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER;
    frag1->Length = 64;
    frag1->Extra = extra_slots;
    frag1->Entry = grant_mdl_page(mdl1, first_peer_mapped);
    pkt1.Reference = 1;
    buf1.Mdl = mdl1;
    buf1.Context = &pkt1;
    buf1.Reference = 1;
    frag1->Context = &buf1;
    ring->Pending[5] = frag1;

    frag2->Id = 6;
    frag2->Type = XENVIF_TRANSMITTER_FRAGMENT_TYPE_PACKET;
    frag2->Length = 128;
    frag2->Extra = 0;
    frag2->Entry = grant_mdl_page(mdl2, 0);
    pkt2.Reference = 1;
    pkt2.Mdl = mdl2;
    frag2->Context = &pkt2;
    ring->Pending[6] = frag2;

    post_tx_slots(ring, total_slots);
    write_tx_response(ring, 0, 5, NETIF_RSP_OKAY);
    for (s = 0; s < extra_slots; s++)
        write_tx_response(ring, 1u + s, 0, NETIF_RSP_NULL);
    write_tx_response(ring, 1u + (unsigned)extra_slots, 6, NETIF_RSP_OKAY);

    polled = TransmitterRingPoll(ring);
    peer_writes = peer_write_mapped_pages();

    printf("polled=%u rsp_cons=%u revoke=%u buf_put=%u frag_put=%u "
           "pkt_done=%u free_pages=%u peer_writes=%u\n",
           polled, ring->Front.rsp_cons, g_revoke_calls, g_buffers_put,
           g_fragments_put, g_packets_completed, g_free_page_calls,
           peer_writes);

    if (polled != total_slots || ring->ResponsesProcessed != total_slots ||
        ring->Front.rsp_cons != total_slots || g_revoke_calls != 2) {
        free(frag1);
        free(frag2);
        free(ring);
        return violation("batch responses were not all processed");
    }

    if (!first_peer_mapped) {
        if (g_buffers_put != 1 || g_fragments_put != 2 ||
            g_packets_completed != 2 || g_free_page_calls != 2 ||
            peer_writes != 0) {
            free(frag1);
            free(frag2);
            free(ring);
            return violation("batch revoke_ok regression check failed");
        }
    } else {
        if (g_buffers_put != 0 || g_fragments_put != 2 ||
            g_packets_completed != 2 || g_free_page_calls != 1 ||
            pkt1.Reference != 0 || pkt2.Reference != 0 || peer_writes != 1) {
            free(frag1);
            free(frag2);
            free(ring);
            return violation("batch post-failure continuation or leak invariant broken");
        }
    }

    free(frag1);
    free(frag2);
    free(ring);
    cleanup_leaked_pages();
    return 0;
}

static int
run_tx_poll_multipkt(int first_peer_mapped)
{
    XENVIF_TRANSMITTER           tx;
    PXENVIF_TRANSMITTER_RING     ring;
    PXENVIF_TRANSMITTER_FRAGMENT frag1, frag2;
    XENVIF_TRANSMITTER_PACKET    pkt;
    PMDL                         mdl1, mdl2;
    ULONG                        polled;
    unsigned                     peer_writes;

    ring = setup_tx_ring(&tx, NULL, 0);
    g_grant[ring->Entry->index].active = 0;

    memset(&pkt, 0, sizeof (pkt));
    frag1 = calloc(1, sizeof (*frag1));
    frag2 = calloc(1, sizeof (*frag2));
    mdl1 = __AllocatePage();
    mdl2 = __AllocatePage();
    mdl1->Next = mdl2;

    pkt.Reference = 2;
    pkt.Mdl = mdl1;

    frag1->Id = 5;
    frag1->Type = XENVIF_TRANSMITTER_FRAGMENT_TYPE_PACKET;
    frag1->Length = 1500;
    frag1->Entry = grant_mdl_page(mdl1, first_peer_mapped);
    frag1->Context = &pkt;
    ring->Pending[5] = frag1;

    frag2->Id = 6;
    frag2->Type = XENVIF_TRANSMITTER_FRAGMENT_TYPE_PACKET;
    frag2->Length = 500;
    frag2->Entry = grant_mdl_page(mdl2, 0);
    frag2->Context = &pkt;
    ring->Pending[6] = frag2;

    post_tx_slots(ring, 2);
    write_tx_response(ring, 0, 5, NETIF_RSP_OKAY);
    write_tx_response(ring, 1, 6, NETIF_RSP_OKAY);

    polled = TransmitterRingPoll(ring);
    peer_writes = peer_write_mapped_pages();

    printf("polled=%u rsp_cons=%u revoke=%u frag_put=%u pkt_done=%u "
           "pkt_ref=%u free_pages=%u peer_writes=%u\n",
           polled, ring->Front.rsp_cons, g_revoke_calls, g_fragments_put,
           g_packets_completed, pkt.Reference, g_free_page_calls, peer_writes);

    if (polled != 2 || ring->ResponsesProcessed != 2 ||
        ring->Front.rsp_cons != 2 || g_revoke_calls != 2) {
        free(frag1);
        free(frag2);
        free(ring);
        return violation("multipkt responses were not all processed");
    }

    if (!first_peer_mapped) {
        if (g_fragments_put != 2 || g_packets_completed != 1 ||
            pkt.Reference != 0 || g_free_page_calls != 2 || peer_writes != 0) {
            free(frag1);
            free(frag2);
            free(ring);
            return violation("multipkt revoke_ok regression check failed");
        }
    } else {
        if (g_fragments_put != 2 || g_packets_completed != 0 ||
            pkt.Reference != 1 || g_free_page_calls != 0 || peer_writes != 1) {
            free(frag1);
            free(frag2);
            free(ring);
            return violation("2-fragment packet completed while first fragment still mapped");
        }
    }

    free(frag1);
    free(frag2);
    free(ring);
    cleanup_leaked_pages();
    return 0;
}

static int
run_tx_disconnect(int peer_mapped)
{
    XENVIF_TRANSMITTER       tx;
    PXENVIF_TRANSMITTER_RING ring;
    unsigned                 peer_writes;

    ring = setup_tx_ring(&tx, NULL, peer_mapped);

    __TransmitterRingDisconnect(ring);
    peer_writes = peer_write_mapped_pages();

    printf("revoke=%u free_pages=%u evtchn_close=%u debug_dereg=%u "
           "destroy_cache=%u peer_writes=%u\n",
           g_revoke_calls, g_free_page_calls, g_evtchn_close_calls,
           g_debug_deregister_calls, g_destroy_cache_calls, peer_writes);

    if (g_revoke_calls != 1 || g_evtchn_close_calls != 1 ||
        g_debug_deregister_calls != 1 || g_destroy_cache_calls != 1 ||
        ring->Connected != FALSE || ring->Entry != NULL ||
        ring->Shared != NULL || ring->Mdl != NULL ||
        ring->GnttabCache != NULL) {
        free(ring);
        return violation("__TransmitterRingDisconnect teardown state mismatch");
    }

    if (!peer_mapped) {
        if (g_free_page_calls != 1 || peer_writes != 0) {
            free(ring);
            return violation("__TransmitterRingDisconnect revoke_ok did not free ring page");
        }
    } else {
        if (g_free_page_calls != 0 || peer_writes != 1) {
            free(ring);
            return violation("__TransmitterRingDisconnect freed ring page while peer mapped");
        }
    }

    free(ring);
    cleanup_leaked_pages();
    return 0;
}

static int
run_ctrl_disconnect(int peer_mapped)
{
    XENVIF_CONTROLLER ctrl;
    PMDL              ring_mdl;
    unsigned          peer_writes;

    memset(&ctrl, 0, sizeof (ctrl));
    wire_gnttab(&ctrl.GnttabInterface);
    wire_evtchn(&ctrl.EvtchnInterface);
    wire_store(&ctrl.StoreInterface);
    wire_debug(&ctrl.DebugInterface);

    ring_mdl = __AllocatePage();
    ctrl.Mdl = ring_mdl;
    ctrl.Shared = (xen_netif_ctrl_sring_t *)ring_mdl->MappedSystemVa;
    SHARED_RING_INIT(ctrl.Shared);
    FRONT_RING_INIT(&ctrl.Front, ctrl.Shared, PAGE_SIZE);
    ctrl.Entry = grant_mdl_page(ring_mdl, peer_mapped);
    ctrl.Channel = (PXENBUS_EVTCHN_CHANNEL)(uintptr_t)0x2001;
    ctrl.GnttabCache = (PXENBUS_GNTTAB_CACHE)(uintptr_t)0x2002;
    ctrl.DebugCallback = (PXENBUS_DEBUG_CALLBACK)(uintptr_t)0x2003;
    ctrl.Connected = TRUE;
    ctrl.Enabled = TRUE;

    ControllerDisconnect(&ctrl);
    peer_writes = peer_write_mapped_pages();

    printf("revoke=%u free_pages=%u lock_acq=%u lock_rel=%u evtchn_close=%u "
           "debug_dereg=%u destroy_cache=%u releases=%u/%u/%u/%u peer_writes=%u\n",
           g_revoke_calls, g_free_page_calls, g_lock_acquires, g_lock_releases,
           g_evtchn_close_calls, g_debug_deregister_calls, g_destroy_cache_calls,
           g_gnttab_release_calls, g_evtchn_release_calls,
           g_store_release_calls, g_debug_release_calls, peer_writes);

    if (g_lock_error || g_lock_held != 0 ||
        g_lock_acquires != 1 || g_lock_releases != 1 ||
        g_revoke_calls != 1 || g_evtchn_close_calls != 1 ||
        g_debug_deregister_calls != 1 || g_destroy_cache_calls != 1 ||
        g_gnttab_release_calls != 1 || g_evtchn_release_calls != 1 ||
        g_store_release_calls != 1 || g_debug_release_calls != 1 ||
        ctrl.Connected != FALSE || ctrl.Entry != NULL ||
        ctrl.Shared != NULL || ctrl.Mdl != NULL || ctrl.GnttabCache != NULL)
        return violation("ControllerDisconnect teardown or lock count mismatch");

    if (!peer_mapped) {
        if (g_free_page_calls != 1 || peer_writes != 0)
            return violation("ControllerDisconnect revoke_ok did not free page");
    } else {
        if (g_free_page_calls != 0 || peer_writes != 1)
            return violation("ControllerDisconnect freed page while peer mapped");
    }

    cleanup_leaked_pages();
    return 0;
}

static int
run_ctrl_hash_op(int is_mapping, ULONG mapping_size, int fail_alloc,
                 int peer_mapped, NTSTATUS permit_st, NTSTATUS put_st,
                 NTSTATUS resp_st)
{
    XENVIF_CONTROLLER ctrl;
    UCHAR             key[40];
    ULONG             mapping[16];
    NTSTATUS          status;
    NTSTATUS          want_status;
    unsigned          want_alloc;
    unsigned          want_permit;
    unsigned          want_revoke;
    unsigned          want_free;
    unsigned          peer_writes;
    unsigned          i;

    memset(&ctrl, 0, sizeof (ctrl));
    wire_gnttab(&ctrl.GnttabInterface);
    wire_evtchn(&ctrl.EvtchnInterface);
    wire_store(&ctrl.StoreInterface);
    wire_debug(&ctrl.DebugInterface);
    ctrl.Frontend = (PXENVIF_FRONTEND)(uintptr_t)0x3001;
    ctrl.GnttabCache = (PXENBUS_GNTTAB_CACHE)(uintptr_t)0x3002;
    ctrl.Connected = TRUE;
    ctrl.Enabled = TRUE;

    for (i = 0; i < sizeof (key); i++)
        key[i] = (UCHAR)(0xA0u + i);
    for (i = 0; i < 16; i++)
        mapping[i] = 0x100u + i;

    g_fail_alloc_page = fail_alloc;
    g_new_grant_peer_mapped = peer_mapped;
    g_fail_permit_status = permit_st;
    g_fail_put_req_status = put_st;
    g_fail_get_resp_status = resp_st;

    if (!is_mapping)
        status = ControllerSetHashKey(&ctrl, key, sizeof (key));
    else
        status = ControllerSetHashMapping(&ctrl, mapping, mapping_size, 4);

    peer_writes = peer_write_mapped_pages();

    printf("status=0x%08x alloc=%u permit=%u put_req=%u get_resp=%u "
           "revoke=%u free_pages=%u lock_acq=%u lock_rel=%u peer_writes=%u\n",
           (unsigned)status, g_alloc_page_calls, g_permit_calls,
           g_ctrl_put_req_calls, g_ctrl_get_resp_calls, g_revoke_calls,
           g_free_page_calls, g_lock_acquires, g_lock_releases, peer_writes);

    if (is_mapping && mapping_size * sizeof (ULONG) > PAGE_SIZE) {
        want_status = STATUS_INVALID_PARAMETER;
        want_alloc = 0;
        want_permit = 0;
        want_revoke = 0;
        want_free = 0;
    } else if (fail_alloc) {
        want_status = STATUS_NO_MEMORY;
        want_alloc = 1;
        want_permit = 0;
        want_revoke = 0;
        want_free = 0;
    } else if (!NT_SUCCESS(permit_st)) {
        want_status = permit_st;
        want_alloc = 1;
        want_permit = 1;
        want_revoke = 0;
        want_free = 1;
    } else if (!NT_SUCCESS(put_st)) {
        want_status = put_st;
        want_alloc = 1;
        want_permit = 1;
        want_revoke = 1;
        want_free = peer_mapped ? 0 : 1;
    } else if (!NT_SUCCESS(resp_st)) {
        want_status = resp_st;
        want_alloc = 1;
        want_permit = 1;
        want_revoke = 1;
        want_free = peer_mapped ? 0 : 1;
    } else {
        want_status = STATUS_SUCCESS;
        want_alloc = 1;
        want_permit = 1;
        want_revoke = 1;
        want_free = peer_mapped ? 0 : 1;
    }

    if (g_lock_error || g_lock_held != 0 ||
        g_lock_acquires != 1 || g_lock_releases != 1)
        return violation("controller lock was not acquired and released once");

    if (status != want_status)
        return violation("returned NTSTATUS did not preserve original status");

    if (g_alloc_page_calls != want_alloc || g_permit_calls != want_permit ||
        g_revoke_calls != want_revoke || g_free_page_calls != want_free)
        return violation("unexpected page/grant call counts");

    if (want_permit == 1 && NT_SUCCESS(permit_st)) {
        USHORT want_type = is_mapping ? XEN_NETIF_CTRL_TYPE_SET_HASH_MAPPING
                                      : XEN_NETIF_CTRL_TYPE_SET_HASH_KEY;
        ULONG  want_d1 = is_mapping ? mapping_size : (ULONG)sizeof (key);
        ULONG  want_d2 = is_mapping ? 4u : 0u;

        if (g_ctrl_put_req_calls != 1 || g_get_ref_calls != 1 ||
            g_last_ctrl_type != want_type || g_last_ctrl_data0 != 100u ||
            g_last_ctrl_data1 != want_d1 || g_last_ctrl_data2 != want_d2)
            return violation("ControllerPutRequest arguments mismatch");

        if (peer_mapped && g_last_allocated_page != NULL) {
            /* byte 0 was overwritten with 0x41 by peer_write_mapped_pages(); check remaining payload bytes */
            if (!is_mapping && memcmp(g_last_allocated_page + 1, key + 1, sizeof (key) - 1) != 0)
                return violation("hash key payload was not copied into request page");
            if (is_mapping && memcmp(g_last_allocated_page + sizeof (ULONG),
                                     &mapping[1], (mapping_size - 1) * sizeof (ULONG)) != 0)
                return violation("hash mapping payload was not copied into request page");
        }

        if (peer_writes != (peer_mapped ? 1u : 0u))
            return violation("peer mapping state mismatch");
    }

    cleanup_leaked_pages();
    return 0;
}

int
main(int argc, char **argv)
{
    const char *sc = (argc > 1) ? argv[1] : "";

    if (strcmp(sc, "poll_buffer_revoke_ok") == 0)
        return run_tx_poll_single(XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER, 0);
    if (strcmp(sc, "poll_buffer_revoke_fails") == 0)
        return run_tx_poll_single(XENVIF_TRANSMITTER_FRAGMENT_TYPE_BUFFER, 1);

    if (strcmp(sc, "poll_packet_revoke_ok") == 0)
        return run_tx_poll_single(XENVIF_TRANSMITTER_FRAGMENT_TYPE_PACKET, 0);
    if (strcmp(sc, "poll_packet_revoke_fails") == 0)
        return run_tx_poll_single(XENVIF_TRANSMITTER_FRAGMENT_TYPE_PACKET, 1);

    if (strcmp(sc, "poll_multipkt_revoke_ok") == 0)
        return run_tx_poll_multipkt(0);
    if (strcmp(sc, "poll_multipkt_revoke_fails") == 0)
        return run_tx_poll_multipkt(1);

    if (strcmp(sc, "poll_batch_revoke_ok") == 0)
        return run_tx_poll_batch(0, 0);
    if (strcmp(sc, "poll_batch_revoke_fails") == 0)
        return run_tx_poll_batch(0, 1);

    if (strcmp(sc, "poll_extra_revoke_ok") == 0)
        return run_tx_poll_batch(2, 0);
    if (strcmp(sc, "poll_extra_revoke_fails") == 0)
        return run_tx_poll_batch(2, 1);

    if (strcmp(sc, "tx_disconnect_revoke_ok") == 0)
        return run_tx_disconnect(0);
    if (strcmp(sc, "tx_disconnect_revoke_fails") == 0)
        return run_tx_disconnect(1);

    if (strcmp(sc, "ctrl_disconnect_revoke_ok") == 0)
        return run_ctrl_disconnect(0);
    if (strcmp(sc, "ctrl_disconnect_revoke_fails") == 0)
        return run_ctrl_disconnect(1);

    if (strcmp(sc, "hashkey_revoke_ok") == 0)
        return run_ctrl_hash_op(0, 0, 0, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashkey_revoke_fails") == 0)
        return run_ctrl_hash_op(0, 0, 0, 1, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashkey_respfail_revoke_ok") == 0)
        return run_ctrl_hash_op(0, 0, 0, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_IO_TIMEOUT);
    if (strcmp(sc, "hashkey_respfail_revoke_fails") == 0)
        return run_ctrl_hash_op(0, 0, 0, 1, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_IO_TIMEOUT);
    if (strcmp(sc, "hashkey_putfail_revoke_ok") == 0)
        return run_ctrl_hash_op(0, 0, 0, 0, STATUS_SUCCESS, STATUS_INSUFFICIENT_RESOURCES, STATUS_SUCCESS);
    if (strcmp(sc, "hashkey_putfail_revoke_fails") == 0)
        return run_ctrl_hash_op(0, 0, 0, 1, STATUS_SUCCESS, STATUS_INSUFFICIENT_RESOURCES, STATUS_SUCCESS);
    if (strcmp(sc, "hashkey_permitfail") == 0)
        return run_ctrl_hash_op(0, 0, 0, 0, STATUS_INSUFFICIENT_RESOURCES, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashkey_allocfail") == 0)
        return run_ctrl_hash_op(0, 0, 1, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);

    if (strcmp(sc, "hashmap_revoke_ok") == 0)
        return run_ctrl_hash_op(1, 16, 0, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashmap_revoke_fails") == 0)
        return run_ctrl_hash_op(1, 16, 0, 1, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashmap_respfail_revoke_ok") == 0)
        return run_ctrl_hash_op(1, 16, 0, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_IO_TIMEOUT);
    if (strcmp(sc, "hashmap_respfail_revoke_fails") == 0)
        return run_ctrl_hash_op(1, 16, 0, 1, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_IO_TIMEOUT);
    if (strcmp(sc, "hashmap_putfail_revoke_ok") == 0)
        return run_ctrl_hash_op(1, 16, 0, 0, STATUS_SUCCESS, STATUS_INSUFFICIENT_RESOURCES, STATUS_SUCCESS);
    if (strcmp(sc, "hashmap_putfail_revoke_fails") == 0)
        return run_ctrl_hash_op(1, 16, 0, 1, STATUS_SUCCESS, STATUS_INSUFFICIENT_RESOURCES, STATUS_SUCCESS);
    if (strcmp(sc, "hashmap_permitfail") == 0)
        return run_ctrl_hash_op(1, 16, 0, 0, STATUS_INSUFFICIENT_RESOURCES, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashmap_allocfail") == 0)
        return run_ctrl_hash_op(1, 16, 1, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);
    if (strcmp(sc, "hashmap_sizefail") == 0)
        return run_ctrl_hash_op(1, 1025, 0, 0, STATUS_SUCCESS, STATUS_SUCCESS, STATUS_SUCCESS);

    fprintf(stderr, "unknown scenario '%s'\n", sc);
    return 2;
}
