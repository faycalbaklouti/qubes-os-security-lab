#include "winshim_rx.h"
#include "io/netif.h"

unsigned long harness_log_count;

#include "gnttab_macro.inc"
#include "evtchn_macro.inc"
#include "debug_macro.inc"
#include "cache_macro.inc"
#include "hash_algo.inc"
#include "hash_type.inc"
#include "packet_hash.inc"
typedef struct _XENVIF_PACKET_HASH_V2 XENVIF_PACKET_HASH, *PXENVIF_PACKET_HASH;
#include "packet_info.inc"
typedef struct _XENVIF_PACKET_INFO_V2 XENVIF_PACKET_INFO, *PXENVIF_PACKET_INFO;
#include "checksum_flags.inc"
typedef struct _XENVIF_PACKET_CHECKSUM_FLAGS_V1 XENVIF_PACKET_CHECKSUM_FLAGS, *PXENVIF_PACKET_CHECKSUM_FLAGS;
#include "offload_options.inc"
typedef struct _XENVIF_VIF_OFFLOAD_OPTIONS_V1 XENVIF_VIF_OFFLOAD_OPTIONS, *PXENVIF_VIF_OFFLOAD_OPTIONS;
#include "vif_statistic.inc"

#include "rx_ring_size.inc"
#include "rx_max_frag_id.inc"
#include "rx_fragment.inc"
#include "rx_hash.inc"
#include "rx_ring.inc"
#include "rx_packet.inc"
#include "rx_receiver.inc"

#define MAX_GRANTS 16

typedef struct _GRANT_STATE {
    int   active;
    int   peer_mapped;
    char *page;
    int   freed;
} GRANT_STATE;

static GRANT_STATE              g_grant[MAX_GRANTS];
static XENBUS_GNTTAB_ENTRY      g_entries[MAX_GRANTS];
static unsigned                 g_num_grants;

static PXENVIF_RECEIVER_PACKET  g_packets[MAX_GRANTS];
static MDL                      g_sys_mdls[MAX_GRANTS];
static PXENVIF_RECEIVER_FRAGMENT g_frags[MAX_GRANTS];
static unsigned                 g_posted_slots;

static PXENVIF_RECEIVER_PACKET  g_queued[MAX_GRANTS];
static unsigned                 g_queued_count;

static unsigned g_revoke_calls;
static unsigned g_revoke_failures;
static unsigned g_destroy_cache_calls;
static unsigned g_evtchn_close_calls;
static unsigned g_debug_trigger_calls;
static unsigned g_debug_deregister_calls;
static unsigned g_put_fragment_calls;
static unsigned g_cache_put_calls;
static unsigned g_free_page_calls;
static unsigned g_return_packet_calls;
static unsigned g_return_mdl_calls;
static unsigned g_backend_errors;
static unsigned g_fill_calls;
static unsigned g_dpc_calls;

static PXENVIF_RECEIVER_RING g_ring;
static XENVIF_RECEIVER       g_receiver;

static int
find_grant_by_page(const void *page)
{
    unsigned i;

    for (i = 0; i < g_num_grants; i++) {
        if (g_grant[i].page == (const char *)page)
            return (int)i;
    }
    return -1;
}

static NTSTATUS
mock_revoke(PINTERFACE Interface, PXENBUS_GNTTAB_CACHE Cache, BOOLEAN Locked,
            PXENBUS_GNTTAB_ENTRY Entry)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    UNREFERENCED_PARAMETER(Locked);

    g_revoke_calls++;
    if (g_grant[Entry->index].peer_mapped) {
        g_revoke_failures++;
        return STATUS_UNSUCCESSFUL;
    }
    g_grant[Entry->index].active = 0;
    return STATUS_SUCCESS;
}

static VOID
mock_destroy_cache(PINTERFACE Interface, PXENBUS_GNTTAB_CACHE Cache)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    g_destroy_cache_calls++;
}

static VOID
mock_evtchn_close(PINTERFACE Interface, PXENBUS_EVTCHN_CHANNEL Channel)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Channel);
    g_evtchn_close_calls++;
}

static VOID
mock_debug_trigger(PINTERFACE Interface, PXENBUS_DEBUG_CALLBACK Callback)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Callback);
    g_debug_trigger_calls++;
}

static VOID
mock_debug_deregister(PINTERFACE Interface, PXENBUS_DEBUG_CALLBACK Callback)
{
    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Callback);
    g_debug_deregister_calls++;
}

static VOID
mock_cache_put(PINTERFACE Interface, PXENBUS_CACHE Cache, PVOID Object, BOOLEAN Locked)
{
    PXENVIF_RECEIVER_PACKET pkt = (PXENVIF_RECEIVER_PACKET)Object;
    void *page = pkt->SystemMdl->StartVa;
    int idx = find_grant_by_page(page);

    UNREFERENCED_PARAMETER(Interface);
    UNREFERENCED_PARAMETER(Cache);
    UNREFERENCED_PARAMETER(Locked);

    g_cache_put_calls++;
    if (idx >= 0 && !g_grant[idx].freed) {
        g_grant[idx].freed = 1;
        free(page);
    }
}

static VOID
__FreePage(PMDL Mdl)
{
    void *page = Mdl->StartVa;
    int idx = find_grant_by_page(page);

    g_free_page_calls++;
    if (idx >= 0 && !g_grant[idx].freed) {
        g_grant[idx].freed = 1;
        free(page);
    }
}

static VOID
__ReceiverPacketMdlInit(PXENVIF_RECEIVER_PACKET Packet)
{
    PMDL Mdl = Packet->SystemMdl;

    Packet->Mdl.Size = (SHORT)(sizeof (MDL) + sizeof (PFN_NUMBER));
    Packet->Mdl.MdlFlags = Mdl->MdlFlags;
    Packet->Mdl.StartVa = Mdl->StartVa;
    Packet->Mdl.MappedSystemVa = Mdl->MappedSystemVa;
}

#include "put_packet.inc"
#include "put_mdl.inc"

static VOID
__ReceiverRingPutFragment(PXENVIF_RECEIVER_RING Ring, PXENVIF_RECEIVER_FRAGMENT Fragment)
{
    UNREFERENCED_PARAMETER(Ring);
    UNREFERENCED_PARAMETER(Fragment);
    g_put_fragment_calls++;
}

static VOID
__ReceiverRingQueuePacket(PXENVIF_RECEIVER_RING Ring, PXENVIF_RECEIVER_PACKET Packet)
{
    if (g_queued_count < MAX_GRANTS)
        g_queued[g_queued_count] = Packet;
    g_queued_count++;
    Packet->ListEntry.Blink = Ring->PacketQueue;
    Ring->PacketQueue = &Packet->ListEntry;
}

static VOID
__ReceiverRingReturnPacket(PXENVIF_RECEIVER_RING Ring, PXENVIF_RECEIVER_PACKET Packet,
                           BOOLEAN Locked)
{
    PMDL mdl = &Packet->Mdl;

    g_return_packet_calls++;
    while (mdl != NULL) {
        PMDL next = mdl->Next;
        mdl->Next = NULL;
        g_return_mdl_calls++;
        __ReceiverRingPutMdl(Ring, mdl, Locked);
        mdl = next;
    }
}

static BOOLEAN
__ReceiverRingIsStopped(PXENVIF_RECEIVER_RING Ring)
{
    return Ring->Stopped;
}

static NTSTATUS
ReceiverRingFill(PXENVIF_RECEIVER_RING Ring)
{
    UNREFERENCED_PARAMETER(Ring);
    g_fill_calls++;
    return STATUS_SUCCESS;
}

static VOID
FrontendIncrementStatistic(PXENVIF_FRONTEND Frontend, XENVIF_VIF_STATISTIC Index, ULONG Value)
{
    UNREFERENCED_PARAMETER(Frontend);
    if (Index == XENVIF_RECEIVER_BACKEND_ERRORS)
        g_backend_errors += Value;
}

static BOOLEAN
KeInsertQueueDpc(PKDPC Dpc, PVOID SystemArgument1, PVOID SystemArgument2)
{
    UNREFERENCED_PARAMETER(Dpc);
    UNREFERENCED_PARAMETER(SystemArgument1);
    UNREFERENCED_PARAMETER(SystemArgument2);
    g_dpc_calls++;
    return TRUE;
}

#include "rx_revoke_fragment.inc"
#include "rx_empty.inc"
#include "rx_poll.inc"
#include "rx_disconnect.inc"

static void
setup_ring(int shared_peer_mapped, int *ring_grant_idx_out)
{
    char *shared_page = calloc(1, PAGE_SIZE);
    unsigned idx = g_num_grants++;

    if (!shared_page)
        abort();

    g_ring = calloc(1, sizeof (*g_ring));
    g_ring->Receiver = &g_receiver;
    g_ring->Shared = (netif_rx_sring_t *)shared_page;
    g_ring->Enabled = TRUE;
    g_ring->Connected = TRUE;
    g_ring->Paused = FALSE;
    g_ring->Stopped = FALSE;
    g_ring->Channel = (PXENBUS_EVTCHN_CHANNEL)(uintptr_t)0x1111;
    g_ring->DebugCallback = (PXENBUS_DEBUG_CALLBACK)(uintptr_t)0x2222;
    g_ring->GnttabCache = (PXENBUS_GNTTAB_CACHE)(uintptr_t)0x3333;

    g_sys_mdls[idx].Size = (SHORT)(sizeof (MDL) + sizeof (PFN_NUMBER));
    g_sys_mdls[idx].MdlFlags = MDL_MAPPED_TO_SYSTEM_VA;
    g_sys_mdls[idx].StartVa = shared_page;
    g_sys_mdls[idx].MappedSystemVa = shared_page;
    g_ring->Mdl = &g_sys_mdls[idx];

    g_entries[idx].index = idx;
    g_grant[idx].active = 1;
    g_grant[idx].peer_mapped = shared_peer_mapped;
    g_grant[idx].page = shared_page;
    g_grant[idx].freed = 0;
    g_ring->Entry = &g_entries[idx];

    g_receiver.GnttabInterface.GnttabRevokeForeignAccess = mock_revoke;
    g_receiver.GnttabInterface.GnttabDestroyCache = mock_destroy_cache;
    g_receiver.EvtchnInterface.EvtchnClose = mock_evtchn_close;
    g_receiver.DebugInterface.DebugTrigger = mock_debug_trigger;
    g_receiver.DebugInterface.DebugDeregister = mock_debug_deregister;
    g_receiver.CacheInterface.CachePut = mock_cache_put;

    FRONT_RING_INIT(&g_ring->Front, g_ring->Shared, PAGE_SIZE);
    if (ring_grant_idx_out)
        *ring_grant_idx_out = (int)idx;
}

static void
post_slot(unsigned slot, int peer_mapped)
{
    char *page = calloc(1, PAGE_SIZE);
    PXENVIF_RECEIVER_PACKET pkt = calloc(1, sizeof (*pkt));
    PXENVIF_RECEIVER_FRAGMENT frag = calloc(1, sizeof (*frag));
    unsigned idx = g_num_grants++;

    if (!page || !pkt || !frag)
        abort();

    g_entries[idx].index = idx;
    g_grant[idx].active = 1;
    g_grant[idx].peer_mapped = peer_mapped;
    g_grant[idx].page = page;
    g_grant[idx].freed = 0;

    g_sys_mdls[idx].Size = (SHORT)(sizeof (MDL) + sizeof (PFN_NUMBER));
    g_sys_mdls[idx].MdlFlags = MDL_MAPPED_TO_SYSTEM_VA;
    g_sys_mdls[idx].StartVa = page;
    g_sys_mdls[idx].MappedSystemVa = page;

    pkt->Ring = g_ring;
    pkt->SystemMdl = &g_sys_mdls[idx];
    __ReceiverPacketMdlInit(pkt);

    frag->Context = &pkt->Mdl;
    frag->Entry = &g_entries[idx];

    g_packets[slot] = pkt;
    g_frags[slot] = frag;
    g_ring->Pending[slot] = frag;
    g_posted_slots++;
    g_ring->Front.req_prod_pvt = g_posted_slots;
    g_ring->Shared->req_prod = g_posted_slots;
    g_ring->RequestsPosted = g_posted_slots;
    g_ring->RequestsPushed = g_posted_slots;
}

static void
write_rsp(unsigned slot, uint16_t id, uint16_t offset, uint16_t flags, int16_t status)
{
    netif_rx_response_t *rsp = RING_GET_RESPONSE(&g_ring->Front, slot);

    rsp->id = id;
    rsp->offset = offset;
    rsp->flags = flags;
    rsp->status = status;
}

static unsigned
peer_write_still_mapped(unsigned start_idx)
{
    unsigned i;
    unsigned writes = 0;

    for (i = start_idx; i < g_num_grants; i++) {
        if (g_grant[i].active || g_grant[i].peer_mapped) {
            volatile char *mapped = g_grant[i].page;
            *mapped = 0x41;
            writes++;
        }
    }
    return writes;
}

static unsigned
count_pending(void)
{
    unsigned i;
    unsigned n = 0;

    for (i = 0; i <= XENVIF_RECEIVER_MAXIMUM_FRAGMENT_ID; i++) {
        if (g_ring->Pending[i] != NULL)
            n++;
    }
    return n;
}

static void
cleanup(void)
{
    unsigned i;

    for (i = 0; i < g_num_grants; i++) {
        if (!g_grant[i].freed)
            free(g_grant[i].page);
    }
    for (i = 0; i < g_posted_slots; i++) {
        free(g_packets[i]);
        free(g_frags[i]);
    }
    free(g_ring);
}

static int
run_empty(int fail_slot)
{
    unsigned peer_writes;
    unsigned pending_left;
    int violation = 0;

    setup_ring(0, NULL);
    post_slot(0, fail_slot == 0);
    post_slot(1, fail_slot == 1);
    post_slot(2, fail_slot == 2);

    __ReceiverRingEmpty(g_ring);

    peer_writes = peer_write_still_mapped(1);
    pending_left = count_pending();

    printf("fn=empty fail_slot=%d revokes=%u revoke_failures=%u put_frags=%u "
           "cache_puts=%u pending_left=%u req_posted=%u req_pushed=%u peer_writes=%u\n",
           fail_slot, g_revoke_calls, g_revoke_failures, g_put_fragment_calls,
           g_cache_put_calls, pending_left, g_ring->RequestsPosted,
           g_ring->RequestsPushed, peer_writes);

    if (g_revoke_calls != 3 || g_put_fragment_calls != 3 || pending_left != 0 ||
        g_ring->RequestsPosted != 0 || g_ring->RequestsPushed != 0)
        violation = 1;
    if (fail_slot < 0) {
        if (g_cache_put_calls != 3 || peer_writes != 0)
            violation = 1;
    } else {
        if (g_cache_put_calls != 2 || peer_writes != 1 || g_grant[1 + fail_slot].freed != 0)
            violation = 1;
    }
    if (violation)
        printf("VIOLATION: empty bookkeeping mismatch\n");

    cleanup();
    return violation ? 3 : 0;
}

static int
run_disconnect(int fail_ring)
{
    int ring_idx = 0;
    unsigned peer_writes;
    unsigned pending_left;
    int violation = 0;

    setup_ring(fail_ring, &ring_idx);
    post_slot(0, 0);
    post_slot(1, 0);

    __ReceiverRingDisconnect(g_ring);

    peer_writes = peer_write_still_mapped(0);
    pending_left = count_pending();

    printf("fn=disconnect fail_ring=%d revokes=%u revoke_failures=%u put_frags=%u "
           "cache_puts=%u free_page=%u evtchn_close=%u dbg_trigger=%u dbg_dereg=%u "
           "destroy_cache=%u pending_left=%u req_posted=%u req_pushed=%u rsp_proc=%u "
           "peer_writes=%u\n",
           fail_ring, g_revoke_calls, g_revoke_failures, g_put_fragment_calls,
           g_cache_put_calls, g_free_page_calls, g_evtchn_close_calls,
           g_debug_trigger_calls, g_debug_deregister_calls, g_destroy_cache_calls,
           pending_left, g_ring->RequestsPosted, g_ring->RequestsPushed,
           g_ring->ResponsesProcessed, peer_writes);

    if (g_revoke_calls != 3 || g_put_fragment_calls != 2 || g_cache_put_calls != 2 ||
        g_evtchn_close_calls != 1 || g_debug_trigger_calls != 0 ||
        g_debug_deregister_calls != 1 || g_destroy_cache_calls != 1 ||
        pending_left != 0 || g_ring->Connected != FALSE || g_ring->Channel != NULL ||
        g_ring->Shared != NULL || g_ring->Mdl != NULL || g_ring->Entry != NULL ||
        g_ring->GnttabCache != NULL || g_ring->RequestsPosted != 0 ||
        g_ring->RequestsPushed != 0 || g_ring->ResponsesProcessed != 0)
        violation = 1;

    if (!fail_ring) {
        if (g_free_page_calls != 1 || peer_writes != 0 || g_grant[ring_idx].freed != 1)
            violation = 1;
    } else {
        if (g_free_page_calls != 0 || peer_writes != 1 || g_grant[ring_idx].freed != 0)
            violation = 1;
    }
    if (violation)
        printf("VIOLATION: disconnect bookkeeping mismatch\n");

    cleanup();
    return violation ? 3 : 0;
}

static int
run_poll(const char *scenario)
{
    ULONG polled;
    unsigned i;
    unsigned peer_writes;
    unsigned pending_left;
    unsigned return_calls_during_poll;
    unsigned return_mdls_during_poll;
    unsigned cache_puts_during_poll;
    int violation = 0;

    setup_ring(0, NULL);

    if (strcmp(scenario, "poll_revoke_ok") == 0) {
        post_slot(0, 0);
        post_slot(1, 0);
        post_slot(2, 0);
        post_slot(3, 0);
        write_rsp(0, 0, 0, 0, 64);
        write_rsp(1, 1, 0, NETRXF_more_data, 64);
        write_rsp(2, 2, 0, 0, 64);
        write_rsp(3, 3, 0, 0, 64);
        g_ring->Shared->rsp_prod = 4;
    } else if (strcmp(scenario, "poll_revoke_fails_single") == 0) {
        post_slot(0, 1);
        post_slot(1, 0);
        post_slot(2, 0);
        write_rsp(0, 0, 0, 0, 64);
        write_rsp(1, 1, 0, 0, 64);
        write_rsp(2, 2, 0, 0, 64);
        g_ring->Shared->rsp_prod = 3;
    } else if (strcmp(scenario, "poll_revoke_fails_first") == 0) {
        post_slot(0, 1);
        post_slot(1, 0);
        post_slot(2, 0);
        write_rsp(0, 0, 0, NETRXF_more_data, 64);
        write_rsp(1, 1, 0, 0, 64);
        write_rsp(2, 2, 0, 0, 64);
        g_ring->Shared->rsp_prod = 3;
    } else if (strcmp(scenario, "poll_revoke_fails_last") == 0) {
        post_slot(0, 0);
        post_slot(1, 1);
        post_slot(2, 0);
        write_rsp(0, 0, 0, NETRXF_more_data, 64);
        write_rsp(1, 1, 0, 0, 64);
        write_rsp(2, 2, 0, 0, 64);
        g_ring->Shared->rsp_prod = 3;
    } else if (strcmp(scenario, "poll_revoke_fails_last_eob") == 0) {
        post_slot(0, 0);
        post_slot(1, 1);
        write_rsp(0, 0, 0, NETRXF_more_data, 64);
        write_rsp(1, 1, 0, 0, 64);
        g_ring->Shared->rsp_prod = 2;
    } else if (strcmp(scenario, "poll_revoke_fails_err_rsp") == 0) {
        post_slot(0, 1);
        write_rsp(0, 0, 0, 0, NETIF_RSP_ERROR);
        g_ring->Shared->rsp_prod = 1;
    } else {
        fprintf(stderr, "unknown poll scenario '%s'\n", scenario);
        cleanup();
        return 2;
    }

    polled = ReceiverRingPoll(g_ring);
    return_calls_during_poll = g_return_packet_calls;
    return_mdls_during_poll = g_return_mdl_calls;
    cache_puts_during_poll = g_cache_put_calls;

    for (i = 0; i < g_queued_count; i++)
        __ReceiverRingReturnPacket(g_ring, g_queued[i], FALSE);

    peer_writes = peer_write_still_mapped(1);
    pending_left = count_pending();

    printf("fn=poll scenario=%s polled=%u rsp_proc=%u rsp_cons=%u req_posted=%u "
           "req_pushed=%u revokes=%u revoke_failures=%u put_frags=%u queued=%u "
           "ret_during_poll=%u ret_mdls_during_poll=%u cache_puts_poll=%u "
           "cache_puts_total=%u backend_errors=%u pending_left=%u peer_writes=%u",
           scenario, polled, g_ring->ResponsesProcessed, g_ring->Front.rsp_cons,
           g_ring->RequestsPosted, g_ring->RequestsPushed, g_revoke_calls,
           g_revoke_failures, g_put_fragment_calls, g_queued_count,
           return_calls_during_poll, return_mdls_during_poll, cache_puts_during_poll,
           g_cache_put_calls, g_backend_errors, pending_left, peer_writes);
    printf(" freed=[");
    for (i = 1; i < g_num_grants; i++)
        printf("%s%d", (i > 1) ? "," : "", g_grant[i].freed);
    printf("]\n");
    fflush(stdout);

    if (strcmp(scenario, "poll_revoke_ok") == 0) {
        if (polled != 4 || g_ring->ResponsesProcessed != 4 || g_ring->Front.rsp_cons != 4 ||
            g_queued_count != 3 || return_calls_during_poll != 0 || g_backend_errors != 0 ||
            g_cache_put_calls != 4 || pending_left != 0 || peer_writes != 0)
            violation = 1;
    } else if (strcmp(scenario, "poll_revoke_fails_single") == 0) {
        if (polled != 3 || g_ring->ResponsesProcessed != 3 || g_ring->Front.rsp_cons != 3 ||
            pending_left != 0 || g_grant[1].freed != 0 || peer_writes != 1) {
            printf("VIOLATION: poll_revoke_fails_single revoke/bookkeeping error\n");
            violation = 1;
        } else if (g_queued_count != 2 || g_grant[2].freed != 1 || g_grant[3].freed != 1) {
            printf("VIOLATION: poll_revoke_fails_single sticky Error dropped subsequent "
                   "valid packet (queued=%u expected=2, ret_during_poll=%u, backend_errors=%u)\n",
                   g_queued_count, return_calls_during_poll, g_backend_errors);
            violation = 1;
        }
    } else if (strcmp(scenario, "poll_revoke_fails_first") == 0) {
        if (polled != 3 || g_ring->ResponsesProcessed != 3 || g_ring->Front.rsp_cons != 3 ||
            pending_left != 0 || g_grant[1].freed != 0 || g_grant[2].freed != 1 ||
            g_grant[3].freed != 1 || g_queued_count != 1 || return_calls_during_poll != 1 ||
            g_backend_errors != 1 || peer_writes != 1) {
            printf("VIOLATION: poll_revoke_fails_first unexpected loop state "
                   "(queued=%u expected=1, backend_errors=%u)\n",
                   g_queued_count, g_backend_errors);
            violation = 1;
        }
    } else if (strcmp(scenario, "poll_revoke_fails_last") == 0) {
        if (polled != 3 || g_ring->ResponsesProcessed != 3 || g_ring->Front.rsp_cons != 3 ||
            pending_left != 0 || g_grant[2].freed != 0 || peer_writes != 1) {
            printf("VIOLATION: poll_revoke_fails_last revoke/bookkeeping error\n");
            violation = 1;
        } else if (g_queued_count != 1 || g_grant[1].freed != 1 || g_grant[3].freed != 1) {
            printf("VIOLATION: poll_revoke_fails_last unclosed Packet swallowed subsequent "
                   "valid packet (queued=%u expected=1, ret_mdls_during_poll=%u)\n",
                   g_queued_count, return_mdls_during_poll);
            violation = 1;
        }
    } else if (strcmp(scenario, "poll_revoke_fails_last_eob") == 0) {
        if (polled != 2 || g_ring->ResponsesProcessed != 2 || g_ring->Front.rsp_cons != 2 ||
            pending_left != 0 || g_grant[2].freed != 0 || peer_writes != 1) {
            printf("VIOLATION: poll_revoke_fails_last_eob revoke/bookkeeping error\n");
            violation = 1;
        } else if (g_grant[1].freed != 1 || g_backend_errors != 1) {
            printf("VIOLATION: poll_revoke_fails_last_eob leaked clean prior fragment "
                   "(clean_frag0_freed=%d expected=1, backend_errors=%u expected=1)\n",
                   g_grant[1].freed, g_backend_errors);
            violation = 1;
        }
    } else if (strcmp(scenario, "poll_revoke_fails_err_rsp") == 0) {
        if (polled != 1 || g_ring->ResponsesProcessed != 1 || g_ring->Front.rsp_cons != 1 ||
            pending_left != 0 || g_grant[1].freed != 0 || g_queued_count != 0 ||
            cache_puts_during_poll != 0 || peer_writes != 1) {
            printf("VIOLATION: poll_revoke_fails_err_rsp revoke/bookkeeping error\n");
            violation = 1;
        }
    }

    cleanup();
    return violation ? 3 : 0;
}

int
main(int argc, char **argv)
{
    const char *scenario = (argc > 1) ? argv[1] : "";

    if (strcmp(scenario, "empty_revoke_ok") == 0)
        return run_empty(-1);
    if (strcmp(scenario, "empty_revoke_fails") == 0)
        return run_empty(1);
    if (strcmp(scenario, "disconnect_revoke_ok") == 0)
        return run_disconnect(0);
    if (strcmp(scenario, "disconnect_revoke_fails") == 0)
        return run_disconnect(1);
    if (strncmp(scenario, "poll_", 5) == 0)
        return run_poll(scenario);

    fprintf(stderr, "unknown scenario '%s'\n", scenario);
    return 2;
}
