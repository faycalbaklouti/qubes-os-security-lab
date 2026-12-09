#line 76 "src/xenvif/receiver.c"
#define XENVIF_RECEIVER_RING_SIZE   (__CONST_RING_SIZE(netif_rx, PAGE_SIZE))
#line 78 "src/xenvif/receiver.c"
#define XENVIF_RECEIVER_MAXIMUM_FRAGMENT_ID (XENVIF_RECEIVER_RING_SIZE - 1)
#line 64 "src/xenvif/receiver.c"
typedef struct _XENVIF_RECEIVER_FRAGMENT {
    LIST_ENTRY              ListEntry;
    ULONG                   Next;
    PVOID                   Context;
    PXENBUS_GNTTAB_ENTRY    Entry;
} XENVIF_RECEIVER_FRAGMENT, *PXENVIF_RECEIVER_FRAGMENT;

#line 71 "src/xenvif/receiver.c"
typedef struct _XENVIF_RECEIVER_HASH {
    XENVIF_PACKET_HASH_ALGORITHM    Algorithm;
    ULONG                           Types;
} XENVIF_RECEIVER_HASH, *PXENVIF_RECEIVER_HASH;

#line 82 "src/xenvif/receiver.c"
typedef struct _XENVIF_RECEIVER_RING {
    PXENVIF_RECEIVER            Receiver;
    ULONG                       Index;
    PCHAR                       Path;
    KSPIN_LOCK                  Lock;
    PXENBUS_CACHE               PacketCache;
    PXENBUS_CACHE               FragmentCache;
    PXENBUS_GNTTAB_CACHE        GnttabCache;
    PMDL                        Mdl;
    netif_rx_front_ring_t       Front;
    netif_rx_sring_t            *Shared;
    PXENBUS_GNTTAB_ENTRY        Entry;
    PXENBUS_EVTCHN_CHANNEL      Channel;
    KDPC                        PollDpc;
    ULONG                       PollDpcs;
    ULONG                       Events;
    PXENVIF_RECEIVER_FRAGMENT   Pending[XENVIF_RECEIVER_MAXIMUM_FRAGMENT_ID + 1];
    ULONG                       RequestsPosted;
    ULONG                       RequestsPushed;
    ULONG                       ResponsesProcessed;
    BOOLEAN                     Connected;
    BOOLEAN                     Enabled;
    BOOLEAN                     Stopped;
    XENVIF_VIF_OFFLOAD_OPTIONS  OffloadOptions;
    ULONG                       BackfillSize;
    PXENBUS_DEBUG_CALLBACK      DebugCallback;
    PXENVIF_THREAD              WatchdogThread;
    PLIST_ENTRY                 PacketQueue;
    KDPC                        QueueDpc;
    ULONG                       QueueDpcs;
    PROCESSOR_NUMBER            TargetProcessor;
    LIST_ENTRY                  PacketComplete;
    XENVIF_RECEIVER_HASH        Hash;
    BOOLEAN                     Paused;
    BOOLEAN                     Flush;
} XENVIF_RECEIVER_RING, *PXENVIF_RECEIVER_RING;

#line 119 "src/xenvif/receiver.c"
typedef struct _XENVIF_RECEIVER_PACKET {
    LIST_ENTRY                      ListEntry;
    XENVIF_PACKET_INFO              Info;
    XENVIF_PACKET_HASH              Hash;
    ULONG                           Offset;
    ULONG                           Length;
    XENVIF_PACKET_CHECKSUM_FLAGS    Flags;
    USHORT                          MaximumSegmentSize;
    USHORT                          TagControlInformation;
    PXENVIF_RECEIVER_RING           Ring;
    MDL                             Mdl;
    PFN_NUMBER                      __Pfn;
    PMDL                            SystemMdl;
} XENVIF_RECEIVER_PACKET, *PXENVIF_RECEIVER_PACKET;

#line 134 "src/xenvif/receiver.c"
struct _XENVIF_RECEIVER {
    PXENVIF_FRONTEND                Frontend;
    XENBUS_CACHE_INTERFACE          CacheInterface;
    XENBUS_GNTTAB_INTERFACE         GnttabInterface;
    XENBUS_EVTCHN_INTERFACE         EvtchnInterface;
    PXENVIF_RECEIVER_RING           *Ring;
    LONG                            Loaned;
    LONG                            Returned;
    KEVENT                          Event;
    ULONG                           CalculateChecksums;
    ULONG                           AllowGsoPackets;
    ULONG                           DisableIpVersion4Gso;
    ULONG                           DisableIpVersion6Gso;
    ULONG                           IpAlignOffset;
    ULONG                           AlwaysPullup;
    XENBUS_STORE_INTERFACE          StoreInterface;
    XENBUS_DEBUG_INTERFACE          DebugInterface;
    PXENBUS_DEBUG_CALLBACK          DebugCallback;
};
